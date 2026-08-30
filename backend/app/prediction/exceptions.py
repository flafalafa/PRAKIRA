"""Prediction Pipeline specific exceptions."""
from app.core.exceptions import AppBaseException

from app.exceptions.api import CONFLICT

class PredictionException(AppBaseException):
    pass

class PredictionGenerationFailure(PredictionException):
    pass

class PredictionGenerationConflict(PredictionException):
    def __init__(self, message: str) -> None:
        super().__init__(message, error_code="PREDICTION_GENERATION_CONFLICT", status_code=409)

class PredictionValidationFailure(PredictionException):
    pass

class InvalidDecisionResult(PredictionException):
    pass

class ClassificationFailure(PredictionException):
    pass

class RecommendationFailure(PredictionException):
    pass

class ExplanationFailure(PredictionException):
    pass
