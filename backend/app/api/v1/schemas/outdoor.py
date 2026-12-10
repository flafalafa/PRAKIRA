"""Pydantic schemas for Outdoor Activities, Rain Window (Section II.6), Warnings & Reminders (O-07)."""
from datetime import datetime
from enum import Enum
from typing import List, Literal, Optional
from pydantic import BaseModel, ConfigDict, Field


class ActivityProfileItemSchema(BaseModel):
    key: str
    label: str
    durations_min: List[int]
    default_duration_min: int
    threshold_class: int
    buffer_min: int
    static_advice: str


class ActivityProfileListResponse(BaseModel):
    items: List[ActivityProfileItemSchema]
    generated_at: datetime


class RainNowSchema(BaseModel):
    class_: int = Field(..., alias="class", serialization_alias="class")
    label: str

    model_config = ConfigDict(populate_by_name=True)


class FirstRainSchema(BaseModel):
    eta_min: int
    eta_min_low: int
    eta_min_high: int
    peak_class: int
    peak_label: str


class TimelinePointSchema(BaseModel):
    t_min: int
    class_: int = Field(..., alias="class", serialization_alias="class")

    model_config = ConfigDict(populate_by_name=True)


class ConfidenceSchema(BaseModel):
    score: float
    level: Literal["tinggi", "sedang", "rendah"]
    reasons: List[str] = Field(default_factory=list)


class OfficialWarningSchema(BaseModel):
    active: bool
    headline: Optional[str] = None
    event: Optional[str] = None
    expires_at: Optional[datetime] = None
    source: str = "BMKG"


class RadarSourceSchema(BaseModel):
    radar: str = "rainviewer"
    attribution: str = "Weather data by RainViewer"
    attribution_url: str = "https://www.rainviewer.com"
    max_zoom: int = 7
    latest_tile_url_template: Optional[str] = None


class RainWindowResponse(BaseModel):
    generated_at: datetime
    data_time: Optional[datetime] = None
    data_age_min: Optional[int] = None
    status: Literal["ok", "degraded", "unavailable"]
    verdict: Literal["go", "tight", "wait", "raining_now", "unavailable"]
    activity: str
    duration_min: int
    static_advice: str = ""
    rain_now: RainNowSchema
    first_rain: Optional[FirstRainSchema] = None
    clear_after_min: Optional[int] = None
    timeline: List[TimelinePointSchema]
    confidence: ConfidenceSchema
    official_warning: OfficialWarningSchema
    notes: List[str] = Field(default_factory=list)
    source: RadarSourceSchema


class BMKGWarningItemSchema(BaseModel):
    identifier: str
    event: str
    urgency: str
    severity: str
    certainty: str
    headline: str
    description: str
    area_desc: str
    effective: Optional[datetime] = None
    expires: Optional[datetime] = None
    source: str = "BMKG"


class OutdoorWarningsResponse(BaseModel):
    active: bool
    items: List[BMKGWarningItemSchema]
    generated_at: datetime


class OutdoorActivityKey(str, Enum):
    RUN = "run"
    WALK = "walk"
    BIKE = "bike"
    HIKE = "hike"
    COMMUTE = "commute"
    EXERCISE = "exercise"
    OUTDOOR_WORK = "outdoor_work"
    EVENT = "event"


class OutdoorReminderCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    lat: float = Field(..., ge=-90.0, le=90.0)
    lng: float = Field(..., ge=-180.0, le=180.0)
    activity_type: OutdoorActivityKey = OutdoorActivityKey.RUN
    target_time: datetime
    notify_before_minutes: int = Field(default=30, ge=5, le=180)


class OutdoorReminderItemResponse(BaseModel):
    id: str
    lat_rounded: float
    lng_rounded: float
    activity_type: str
    target_time: datetime
    notify_before_minutes: int
    notify_at: datetime
    status: str
    last_rain_risk: Optional[str] = None
    sent_at: Optional[datetime] = None
    created_at: datetime


class OutdoorReminderListResponse(BaseModel):
    items: List[OutdoorReminderItemResponse]
    generated_at: datetime


class RainEvalThresholdMetricsSchema(BaseModel):
    threshold_class: int
    sample_count: int
    hits: int
    false_alarms: int
    misses: int
    pod: Optional[float] = None
    far: Optional[float] = None
    csi: Optional[float] = None


class RainEvalLeadSummarySchema(BaseModel):
    lead_min: int
    thresholds: List[RainEvalThresholdMetricsSchema]


class RainEvalSummaryResponse(BaseModel):
    days: int
    reference_point_count: int
    total_evaluated_rows: int
    by_lead: List[RainEvalLeadSummarySchema]
    generated_at: datetime
