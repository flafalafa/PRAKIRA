"""Area domain exceptions."""
from app.exceptions.base import AppException

class AreaDomainError(AppException):
    """Base exception for all area domain errors."""
    pass

class AreaValidationError(AreaDomainError):
    """Raised when an area violates a business rule."""
    def __init__(self, message: str):
        super().__init__(
            message=message,
            error_code="AREA_VALIDATION_ERROR",
            status_code=422
        )

class AreaStateError(AreaDomainError):
    """Raised when an invalid state transition is attempted on an Area."""
    def __init__(self, message: str):
        super().__init__(
            message=message,
            error_code="AREA_STATE_ERROR",
            status_code=409
        )

class AreaNotFound(AreaDomainError):
    """Raised when an Area cannot be found."""
    def __init__(self, message: str = "Area not found"):
        super().__init__(
            message=message,
            error_code="AREA_NOT_FOUND",
            status_code=404
        )

class AreaArchived(AreaDomainError):
    """Raised when attempting an operation not allowed on an archived Area."""
    def __init__(self, message: str = "Area is archived"):
        super().__init__(
            message=message,
            error_code="AREA_ARCHIVED",
            status_code=409
        )

class AreaProviderMappingNotFound(AreaDomainError):
    """Raised when an Area does not have a required provider mapping."""
    def __init__(self, message: str):
        super().__init__(
            message=message, 
            error_code="AREA_PROVIDER_MAPPING_NOT_FOUND", 
            status_code=422
        )

class AreaCodeAlreadyExists(AreaDomainError):
    """Raised when attempting to create an Area with a code that already exists."""
    def __init__(self, message: str):
        super().__init__(
            message=message, 
            error_code="AREA_CODE_ALREADY_EXISTS", 
            status_code=409
        )

class AreaProviderMappingAlreadyExists(AreaDomainError):
    """Raised when attempting to create a duplicate provider mapping for an Area."""
    def __init__(self, message: str):
        super().__init__(
            message=message, 
            error_code="AREA_PROVIDER_MAPPING_ALREADY_EXISTS", 
            status_code=409
        )
