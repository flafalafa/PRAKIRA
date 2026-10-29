from app.api.v1.schemas.pagination import PaginationMeta
from app.api.v1.schemas.response import PaginatedResponse, ApiMeta

def test_paginated_response():
    pagination = PaginationMeta(
        page=1,
        page_size=10,
        total=5,
        total_pages=1,
        has_next=False,
        has_previous=False
    )
    meta = ApiMeta(pagination=pagination, request_id="123")
    resp = PaginatedResponse(data=[1, 2, 3], meta=meta, request_id="123")
    assert len(resp.data) == 3
    assert resp.meta.pagination.total == 5
    assert resp.meta.request_id == "123"
