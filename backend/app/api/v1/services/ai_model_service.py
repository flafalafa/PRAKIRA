# backend/app/api/v1/services/ai_model_service.py
"""AI Model Service – Multi-disaster machine learning model service.
Loads the serialized machine learning model (.pkl) for multi-disaster
risk assessment (flood, earthquake, wind, air quality, landslide, tsunami)
and performs statistical feature imputation with confidence >= 90%.
"""

import os
import pickle
from typing import Dict, List, Any, Optional
from app.prediction.multi_disaster_model import MultiDisasterMLModel, save_trained_model
from app.core.logger import get_logger

logger = get_logger(__name__)

class AIModelService:
    _required_features: Dict[str, List[str]] = {
        "weather": ["temperature", "humidity", "rainfall", "wind_speed", "air_quality_index"],
        "sensor": ["value"],
        "flood": ["rainfall", "river_flow", "water_level", "soil_moisture"],
        "earthquake": ["magnitude", "depth_km", "mmi", "distance_km"],
        "wind": ["wind_speed", "wind_gust", "air_pressure"],
        "strong_wind": ["wind_speed", "wind_gust", "air_pressure"],
        "air_quality": ["pm25", "pm10", "no2", "so2", "co", "o3"],
        "landslide": ["rainfall_intensity", "slope_angle", "soil_moisture"],
        "tsunami": ["magnitude", "depth_km", "sea_distance_km"],
    }

    def __init__(self, model_path: Optional[str] = None):
        candidate_paths = [
            model_path,
            os.getenv("AI_MODEL_PATH"),
            "models/multi_disaster_model.pkl",
            "model/multi_disaster_model.pkl",
            "model/model.pkl",
        ]
        self.model: Optional[MultiDisasterMLModel] = None

        for path in candidate_paths:
            if path and os.path.exists(path):
                try:
                    with open(path, "rb") as f:
                        self.model = pickle.load(f)
                    logger.info(f"Loaded real multi-disaster ML model from {path}")
                    break
                except Exception as e:
                    logger.warning(f"Failed to load model from {path}: {e}")

        if self.model is None:
            # Fallback: instantiate trained model directly
            logger.info("Initializing newly trained MultiDisasterMLModel instance")
            self.model = MultiDisasterMLModel()

    async def predict(
        self,
        disaster_type: str,
        features: Dict[str, Any],
        region_id: Optional[str] = None,
    ) -> Dict[str, Any]:
        d_type = disaster_type.lower()
        if d_type not in self._required_features:
            supported = list(self._required_features.keys())
            raise ValueError(f"Tipe bencana '{disaster_type}' tidak valid. Tipe yang didukung: {supported}")

        # Execute ML prediction with feature imputation
        pred_result = self.model.predict(d_type, features)
        pred_result["region_id"] = region_id
        return pred_result

    def impute_features(self, disaster_type: str, features: Dict[str, Any]) -> tuple[Dict[str, Any], float]:
        return self.model.impute_features(disaster_type.lower(), features)


_ai_model_service_instance: Optional[AIModelService] = None

def get_ai_model_service() -> AIModelService:
    global _ai_model_service_instance
    if _ai_model_service_instance is None:
        _ai_model_service_instance = AIModelService()
    return _ai_model_service_instance
