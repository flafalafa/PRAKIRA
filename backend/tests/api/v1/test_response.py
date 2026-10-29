from app.api.v1.schemas.response import SuccessResponse, ApiMeta
from app.api.v1.schemas.errors import ErrorResponse, ErrorDetail

def test_success_response():
    meta = ApiMeta(request_id="123")
    resp = SuccessResponse(data={"foo": "bar"}, request_id="123", meta=meta)
    assert resp.data["foo"] == "bar"
    assert resp.request_id == "123"
    assert resp.meta.request_id == "123"

def test_error_response():
    error_detail = ErrorDetail(error_code="ERR_001", message="Not found")
    resp = ErrorResponse(error=error_detail, request_id="123")
    assert resp.error.error_code == "ERR_001"
    assert resp.request_id == "123"
