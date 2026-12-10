"""Unit tests for R-12 field smoke verification script."""
from datetime import datetime, timezone
from scripts.verify_reports_field_smoke import build_smoke_payloads, run_smoke


def test_build_smoke_payloads_respects_geofence_and_dry_run():
    now = datetime(2026, 12, 9, 10, 0, tzinfo=timezone.utc)
    payloads = build_smoke_payloads(now=now)

    assert payloads["valid_jabodetabek"]["lat"] == -6.2568
    assert payloads["valid_jabodetabek"]["lng"] == 106.6871
    assert payloads["outside_geofence"]["lat"] == -6.9175
    assert payloads["valid_jabodetabek"]["client_report_id"] != payloads["outside_geofence"]["client_report_id"]

    assert run_smoke("http://localhost:8000/api/v1", "", dry_run=True) == 0
