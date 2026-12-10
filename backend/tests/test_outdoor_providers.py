"""Unit tests for O-02 RadarProvider (RainViewer) and BMKGNowcastClient (RSS + CAP 1.2)."""
from datetime import datetime, timezone
import httpx
import pytest

from app.collectors.providers.outdoor.bmkg_nowcast_client import (
    BMKGNowcastClient,
    point_in_polygon,
)
from app.collectors.providers.outdoor.radar_provider import (
    RadarProvider,
    RainViewerRadarProvider,
)

SAMPLE_RAINVIEWER_PAYLOAD = {
    "version": "2.0",
    "generated": 1796810128,
    "host": "https://tilecache.rainviewer.com",
    "radar": {
        "past": [
            {"time": 1796809200, "path": "/v2/radar/f2a2443042cf"},
            {"time": 1796809800, "path": "/v2/radar/3c75f15783fe"},
        ],
        "nowcast": [],
    },
    "satellite": {"infrared": []},
}

SAMPLE_RSS_XML = """<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
  <channel>
    <title>Peringatan Dini Cuaca BMKG</title>
    <item>
      <title>Hujan Lebat disertai Petir di DKI Jakarta</title>
      <link>https://www.bmkg.go.id/alerts/nowcast/id/JKT_alert.xml</link>
      <description>Hujan lebat di Jakarta Selatan dan Tangerang Selatan</description>
    </item>
    <item>
      <title>Hujan Lebat di Bali</title>
      <link>https://www.bmkg.go.id/alerts/nowcast/id/BAL_alert.xml</link>
      <description>Hujan lebat di Denpasar</description>
    </item>
  </channel>
</rss>
"""

SAMPLE_CAP_XML = """<?xml version="1.0" ?>
<alert xmlns="urn:oasis:names:tc:emergency:cap:1.2">
  <identifier>2.49.0.1.360.0.2026.12.09.08.32.003</identifier>
  <status>Actual</status>
  <msgType>Alert</msgType>
  <info>
    <event>Hujan Lebat dan Petir</event>
    <urgency>Immediate</urgency>
    <severity>Moderate</severity>
    <certainty>Observed</certainty>
    <effective>2026-12-09T15:05:00+07:00</effective>
    <expires>2026-12-09T18:20:00+07:00</expires>
    <headline>Hujan Lebat disertai Petir di DKI Jakarta</headline>
    <description>Potensi hujan lebat disertai petir di Jakarta Selatan.</description>
    <area>
      <areaDesc>DKI Jakarta</areaDesc>
      <polygon>-6.30,106.65 -6.30,106.90 -6.15,106.90 -6.15,106.65 -6.30,106.65</polygon>
    </area>
  </info>
</alert>
"""


@pytest.mark.asyncio
async def test_rainviewer_provider_enforces_zoom_and_no_nowcast():
    RainViewerRadarProvider.invalidate_cache()
    transport = httpx.MockTransport(
        lambda req: httpx.Response(200, json=SAMPLE_RAINVIEWER_PAYLOAD)
    )
    async with httpx.AsyncClient(transport=transport) as client:
        provider: RadarProvider = RainViewerRadarProvider(http_client=client)
        meta = await provider.get_radar_metadata()

    assert meta.provider_name == "RainViewer"
    assert meta.supports_nowcast is False
    assert meta.max_zoom == 7
    assert "RainViewer" in meta.attribution
    assert len(meta.frames) == 2
    assert all(f.frame_type == "past" for f in meta.frames)

    url = provider.build_tile_url(meta.frames[-1].path, 7, 102, 66)
    assert url == "https://tilecache.rainviewer.com/v2/radar/3c75f15783fe/256/7/102/66/2/1_1.png"

    with pytest.raises(ValueError):
        provider.build_tile_url(meta.frames[-1].path, 8, 204, 132)


@pytest.mark.asyncio
async def test_bmkg_nowcast_client_parses_rss_cap_and_matches_polygon():
    BMKGNowcastClient.invalidate_cache()

    def _handler(req: httpx.Request) -> httpx.Response:
        if str(req.url).endswith("rss.xml"):
            return httpx.Response(200, text=SAMPLE_RSS_XML)
        return httpx.Response(200, text=SAMPLE_CAP_XML)

    async with httpx.AsyncClient(transport=httpx.MockTransport(_handler)) as client:
        bmkg = BMKGNowcastClient(http_client=client)
        alerts = await bmkg.fetch_active_alerts(jabodetabek_only=True)

    assert len(alerts) == 1
    alert = alerts[0]
    assert alert.event == "Hujan Lebat dan Petir"
    assert alert.severity == "Moderate"
    assert alert.urgency == "Immediate"
    assert len(alert.polygons) == 1

    active_now = datetime(2026, 12, 9, 9, 0, tzinfo=timezone.utc)  # 16:00 WIB
    expired_now = datetime(2026, 12, 9, 12, 0, tzinfo=timezone.utc)  # 19:00 WIB

    assert point_in_polygon(-6.25, 106.75, alert.polygons[0]) is True
    assert BMKGNowcastClient.alert_matches_location(
        alert, -6.25, 106.75, now=active_now
    ) is True
    assert BMKGNowcastClient.alert_matches_location(
        alert, -6.90, 107.60, now=active_now
    ) is False
    assert BMKGNowcastClient.alert_matches_location(
        alert, -6.25, 106.75, now=expired_now
    ) is False
