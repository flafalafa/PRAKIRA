"""Staging/field smoke verification script for Citizen Reports (R-12).

Reads configuration strictly from environment variables (never hardcode secrets):
- PRAKIRA_BASE_URL (default: http://localhost:8000/api/v1)
- PRAKIRA_USER_TOKEN (Bearer token for reporter user)
- PRAKIRA_SUPPORTER_TOKEN (optional second Bearer token for confirmation check)
"""
from __future__ import annotations

import argparse
import os
import sys
import uuid
from datetime import datetime, timezone
from typing import Any, Dict

import httpx


def build_smoke_payloads(now: datetime | None = None) -> Dict[str, Dict[str, Any]]:
    ts = (now or datetime.now(timezone.utc)).isoformat()
    return {
        "valid_jabodetabek": {
            "client_report_id": str(uuid.uuid4()),
            "lat": -6.2568,
            "lng": 106.6871,
            "gps_accuracy_m": 15.0,
            "location_source": "gps",
            "level_code": 2,
            "trend": "rising",
            "spot_type": "street",
            "observed_at": ts,
        },
        "outside_geofence": {
            "client_report_id": str(uuid.uuid4()),
            "lat": -6.9175,
            "lng": 107.6191,
            "gps_accuracy_m": 15.0,
            "location_source": "gps",
            "level_code": 2,
            "trend": "steady",
            "spot_type": "street",
            "observed_at": ts,
        },
    }


def run_smoke(base_url: str, user_token: str, dry_run: bool = False) -> int:
    payloads = build_smoke_payloads()
    if dry_run:
        print("DRY RUN payloads built successfully (no HTTP calls sent):")
        print(f"- valid_jabodetabek level={payloads['valid_jabodetabek']['level_code']}")
        print(f"- outside_geofence level={payloads['outside_geofence']['level_code']}")
        return 0

    headers = {"Authorization": f"Bearer {user_token}"}
    with httpx.Client(base_url=base_url.rstrip("/"), timeout=10.0) as client:
        # 1. Feature flags check
        r_flags = client.get("/config/flags", headers=headers)
        r_flags.raise_for_status()
        flags = r_flags.json().get("flags", {})
        if not flags.get("citizen_reports_enabled"):
            print("ABORT: citizen_reports_enabled is false for this account/environment.")
            return 2

        # 2. Geofence rejection check (outside Jabodetabek -> 422)
        r_out = client.post("/reports", json=payloads["outside_geofence"], headers=headers)
        if r_out.status_code != 422:
            print(f"FAIL: expected 422 outside Jabodetabek, got {r_out.status_code}")
            return 1

        # 3. Valid report + idempotent retry check
        valid = payloads["valid_jabodetabek"]
        r_create = client.post("/reports", json=valid, headers=headers)
        if r_create.status_code != 201:
            print(f"FAIL: expected 201 on create, got {r_create.status_code}")
            return 1
        report_id = r_create.json()["id"]

        r_retry = client.post("/reports", json=valid, headers=headers)
        if r_retry.status_code != 200 or r_retry.json().get("id") != report_id:
            print(f"FAIL: idempotency retry mismatch ({r_retry.status_code})")
            return 1

        # 4. Cleanup test report
        r_del = client.delete(f"/reports/{report_id}", headers=headers)
        if r_del.status_code != 204:
            print(f"WARN: cleanup delete returned {r_del.status_code}")

    print("PASS: Jabodetabek Citizen Report smoke checks succeeded.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="PRAKIRA Citizen Reports field smoke script")
    parser.add_argument("--dry-run", action="store_true", help="Build payloads without HTTP calls")
    args = parser.parse_args()

    base_url = os.environ.get("PRAKIRA_BASE_URL", "http://localhost:8000/api/v1")
    token = os.environ.get("PRAKIRA_USER_TOKEN", "")
    if not args.dry_run and not token:
        print("ERROR: PRAKIRA_USER_TOKEN environment variable is required unless --dry-run is set.")
        return 1

    return run_smoke(base_url, token, dry_run=args.dry_run)


if __name__ == "__main__":
    sys.exit(main())
