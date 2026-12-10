"""Pydantic Schemas for Citizen Flood Reports (R-02)."""
from datetime import datetime
from enum import Enum
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field


class ReportTrend(str, Enum):
    RISING = "rising"
    STEADY = "steady"
    FALLING = "falling"


class ReportSpot(str, Enum):
    STREET = "street"
    YARD = "yard"
    INSIDE_HOUSE = "inside_house"
    RIVER_GAUGE = "river_gauge"


class ReportLocationSource(str, Enum):
    GPS = "gps"
    MANUAL = "manual"


class ReportStatus(str, Enum):
    PENDING = "pending"
    CORROBORATED = "corroborated"
    REJECTED = "rejected"
    EXPIRED = "expired"


class ConfirmationKind(str, Enum):
    STILL_THERE = "still_there"
    RECEDED = "receded"


class FlagReason(str, Enum):
    WRONG_INFO = "wrong_info"
    ABUSE = "abuse"
    PRIVACY = "privacy"
    OTHER = "other"


class ReportCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    client_report_id: str = Field(..., min_length=8, max_length=36)
    lat: float = Field(..., ge=-90.0, le=90.0)
    lng: float = Field(..., ge=-180.0, le=180.0)
    gps_accuracy_m: Optional[float] = Field(default=None, ge=0.0, le=50000.0)
    location_source: ReportLocationSource = ReportLocationSource.GPS
    level_code: int = Field(..., ge=0, le=5)
    trend: ReportTrend = ReportTrend.STEADY
    spot_type: ReportSpot = ReportSpot.STREET
    observed_at: datetime


class ReportNearbySummary(BaseModel):
    radius_m: int = 1000
    reports_last_2h: int = 0
    max_level_code: Optional[int] = None


class ReportCreateResponse(BaseModel):
    id: str
    client_report_id: str
    status: str
    trust_score: float
    level_code: int
    level_label: str
    nearby_summary: ReportNearbySummary


class ConfirmationCounts(BaseModel):
    still_there: int = 0
    receded: int = 0


class NearbyReportItem(BaseModel):
    id: str
    lat: float
    lng: float
    distance_m: int
    level_code: int
    level_label: str
    trend: str
    spot_type: str
    observed_at: datetime
    status: str
    confirmations: ConfirmationCounts
    is_mine: bool
    has_photo: bool


class NearbyReportsResponse(BaseModel):
    items: List[NearbyReportItem]
    generated_at: datetime


class MyReportItem(BaseModel):
    id: str
    client_report_id: str
    lat: float
    lng: float
    level_code: int
    level_label: str
    trend: str
    spot_type: str
    observed_at: datetime
    status: str
    trust_score: float
    confirmations: ConfirmationCounts
    has_photo: bool


class MyReportsResponse(BaseModel):
    items: List[MyReportItem]
    generated_at: datetime


class ReportConfirmRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    kind: ConfirmationKind


class ReportConfirmResponse(BaseModel):
    report_id: str
    status: str
    confirmations: ConfirmationCounts


class ReportFlagRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    reason: FlagReason


class AreaReportSummaryResponse(BaseModel):
    area_id: str
    window_hours: int = 6
    report_count: int = 0
    corroborated_count: int = 0
    max_level_code: Optional[int] = None
    dominant_trend: Optional[str] = None
    latest_observed_at: Optional[datetime] = None


class ReportPhotoResponse(BaseModel):
    photo_id: str
    width: int
    height: int


class AdminModerateAction(str, Enum):
    HIDE = "hide"
    UNHIDE = "unhide"
    REJECT = "reject"
    VERIFY = "verify"


class AdminModerateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    action: AdminModerateAction
    reason: Optional[str] = Field(default=None, max_length=255)


class AdminReportItem(BaseModel):
    id: str
    user_id: str
    area_id: Optional[str] = None
    lat: float
    lng: float
    level_code: int
    level_label: str
    trend: str
    spot_type: str
    status: str
    trust_score: float
    hidden: bool
    flag_count: int
    has_photo: bool
    observed_at: datetime
    created_at: datetime


class AdminReportListResponse(BaseModel):
    items: List[AdminReportItem]
    generated_at: datetime
