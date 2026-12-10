"""BMKG Nowcast RSS + CAP 1.2 XML parser and spatial matcher (O-02).

Verified in O-01 (2026-12-09):
- RSS feed: https://www.bmkg.go.id/alerts/nowcast/id/rss.xml
- CAP 1.2 XML (`urn:oasis:names:tc:emergency:cap:1.2`) linked from RSS <item><link>
  with <info> (<event>, <urgency>, <severity>, <certainty>, <effective>, <expires>,
  <headline>, <description>) and <area><areaDesc> + <polygon> coordinates.
"""
from __future__ import annotations

import logging
import time
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import List, Optional, Tuple

import httpx

logger = logging.getLogger(__name__)

CAP_NS = {"cap": "urn:oasis:names:tc:emergency:cap:1.2"}
JABODETABEK_KEYWORDS = (
    "jakarta",
    "banten",
    "jawa barat",
    "bogor",
    "depok",
    "tangerang",
    "bekasi",
)


@dataclass(frozen=True)
class BMKGRssItem:
    title: str
    link: str
    description: str


@dataclass(frozen=True)
class BMKGCapAlert:
    identifier: str
    event: str
    urgency: str
    severity: str
    certainty: str
    effective: Optional[datetime]
    expires: Optional[datetime]
    headline: str
    description: str
    area_desc: str
    polygons: List[List[Tuple[float, float]]]
    source_url: Optional[str] = None


def _parse_iso_dt(raw: Optional[str]) -> Optional[datetime]:
    if not raw or not raw.strip():
        return None
    try:
        dt = datetime.fromisoformat(raw.strip())
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        return dt.astimezone(timezone.utc)
    except ValueError:
        return None


def _parse_polygon_str(raw: str) -> List[Tuple[float, float]]:
    ring: List[Tuple[float, float]] = []
    for token in raw.strip().split():
        parts = token.split(",")
        if len(parts) != 2:
            continue
        try:
            ring.append((float(parts[0]), float(parts[1])))
        except ValueError:
            continue
    return ring


def point_in_polygon(
    lat: float, lng: float, polygon: List[Tuple[float, float]]
) -> bool:
    """Ray-casting point-in-polygon check for CAP (lat, lng) coordinate rings."""
    if len(polygon) < 3:
        return False
    inside = False
    j = len(polygon) - 1
    for i in range(len(polygon)):
        xi, yi = polygon[i]
        xj, yj = polygon[j]
        intersects = ((yi > lng) != (yj > lng)) and (
            lat < (xj - xi) * (lng - yi) / ((yj - yi) or 1e-12) + xi
        )
        if intersects:
            inside = not inside
        j = i
    return inside


class BMKGNowcastClient:
    """Fetches and parses BMKG Nowcast RSS + CAP 1.2 weather warnings."""

    RSS_URL = "https://www.bmkg.go.id/alerts/nowcast/id/rss.xml"
    CACHE_TTL_S = 300.0
    MAX_CAP_FETCH_PER_CYCLE = 6

    _cache: Optional[Tuple[float, List[BMKGCapAlert]]] = None

    def __init__(self, http_client: Optional[httpx.AsyncClient] = None) -> None:
        self._http_client = http_client

    @classmethod
    def invalidate_cache(cls) -> None:
        cls._cache = None

    @staticmethod
    def parse_rss_items(rss_xml: str) -> List[BMKGRssItem]:
        root = ET.fromstring(rss_xml)
        items: List[BMKGRssItem] = []
        for item_el in root.findall("./channel/item"):
            title = (item_el.findtext("title") or "").strip()
            link = (item_el.findtext("link") or "").strip()
            desc = (item_el.findtext("description") or "").strip()
            if link:
                items.append(BMKGRssItem(title=title, link=link, description=desc))
        return items

    @staticmethod
    def parse_cap_alert(
        cap_xml: str, *, source_url: Optional[str] = None
    ) -> Optional[BMKGCapAlert]:
        root = ET.fromstring(cap_xml)
        identifier = (root.findtext("cap:identifier", default="", namespaces=CAP_NS)).strip()
        info = root.find("cap:info", CAP_NS)
        if info is None:
            return None

        event = info.findtext("cap:event", default="", namespaces=CAP_NS).strip()
        urgency = info.findtext("cap:urgency", default="", namespaces=CAP_NS).strip()
        severity = info.findtext("cap:severity", default="", namespaces=CAP_NS).strip()
        certainty = info.findtext("cap:certainty", default="", namespaces=CAP_NS).strip()
        effective = _parse_iso_dt(
            info.findtext("cap:effective", default="", namespaces=CAP_NS)
        )
        expires = _parse_iso_dt(
            info.findtext("cap:expires", default="", namespaces=CAP_NS)
        )
        headline = info.findtext("cap:headline", default="", namespaces=CAP_NS).strip()
        description = info.findtext(
            "cap:description", default="", namespaces=CAP_NS
        ).strip()

        area_descs: List[str] = []
        polygons: List[List[Tuple[float, float]]] = []
        for area_el in info.findall("cap:area", CAP_NS):
            desc = area_el.findtext("cap:areaDesc", default="", namespaces=CAP_NS).strip()
            if desc:
                area_descs.append(desc)
            for poly_el in area_el.findall("cap:polygon", CAP_NS):
                if poly_el.text:
                    ring = _parse_polygon_str(poly_el.text)
                    if len(ring) >= 3:
                        polygons.append(ring)

        return BMKGCapAlert(
            identifier=identifier,
            event=event,
            urgency=urgency,
            severity=severity,
            certainty=certainty,
            effective=effective,
            expires=expires,
            headline=headline,
            description=description,
            area_desc=", ".join(area_descs),
            polygons=polygons,
            source_url=source_url,
        )

    @staticmethod
    def alert_matches_location(
        alert: BMKGCapAlert,
        lat: float,
        lng: float,
        *,
        now: Optional[datetime] = None,
    ) -> bool:
        current = now or datetime.now(timezone.utc)
        if current.tzinfo is None:
            current = current.replace(tzinfo=timezone.utc)
        if alert.expires is not None and current > alert.expires:
            return False
        if alert.polygons:
            return any(point_in_polygon(lat, lng, poly) for poly in alert.polygons)
        return False

    async def _get_text(self, url: str) -> str:
        if self._http_client is not None:
            resp = await self._http_client.get(url)
            resp.raise_for_status()
            return resp.text
        async with httpx.AsyncClient(timeout=8.0) as client:
            resp = await client.get(url)
            resp.raise_for_status()
            return resp.text

    async def fetch_active_alerts(
        self, *, jabodetabek_only: bool = True
    ) -> List[BMKGCapAlert]:
        now = time.monotonic()
        cached = self.__class__._cache
        if cached is not None and now < cached[0]:
            return cached[1]

        rss_xml = await self._get_text(self.RSS_URL)
        items = self.parse_rss_items(rss_xml)
        if jabodetabek_only:
            filtered = [
                it
                for it in items
                if any(
                    kw in f"{it.title} {it.description}".lower()
                    for kw in JABODETABEK_KEYWORDS
                )
            ]
        else:
            filtered = items

        alerts: List[BMKGCapAlert] = []
        for item in filtered[: self.MAX_CAP_FETCH_PER_CYCLE]:
            try:
                cap_xml = await self._get_text(item.link)
                alert = self.parse_cap_alert(cap_xml, source_url=item.link)
                if alert is not None:
                    alerts.append(alert)
            except Exception as exc:
                logger.warning(f"Failed fetching BMKG CAP {item.link}: {exc}")

        self.__class__._cache = (now + self.CACHE_TTL_S, alerts)
        return alerts
