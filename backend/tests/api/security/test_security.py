import pytest
import jwt
from datetime import datetime, timezone, timedelta
from fastapi import FastAPI, Depends, Request
from fastapi.testclient import TestClient
from app.api.security.dependencies import get_current_user, require_role, require_permission
from app.api.security.roles import Role
from app.api.security.permissions import Permission
from app.api.v1.error_handler import setup_exception_handlers
from app.config.settings import settings

app = FastAPI()
setup_exception_handlers(app)

@app.get("/public")
async def public_route():
    return {"message": "public"}

@app.get("/protected")
async def protected_route(user = Depends(get_current_user)):
    return {"user": user.principal_id}
    
@app.get("/admin")
async def admin_route(user = Depends(require_role(Role.ADMIN))):
    return {"user": user.principal_id}

client = TestClient(app)

def create_test_token(sub: str = "user_123", role: str = "USER", expired: bool = False) -> str:
    secret = settings.jwt.secret_key.get_secret_value() if settings.jwt.secret_key else "unsafe-dev-secret"
    exp = datetime.now(timezone.utc) + (timedelta(hours=-1) if expired else timedelta(hours=1))
    return jwt.encode(
        {"sub": sub, "token_type": "access", "role": role, "exp": exp},
        secret,
        algorithm=settings.jwt.algorithm
    )

def test_public_route():
    resp = client.get("/public")
    assert resp.status_code == 200

def test_protected_route_no_auth():
    resp = client.get("/protected")
    assert resp.status_code == 401

def test_protected_route_invalid_token():
    resp = client.get("/protected", headers={"Authorization": "Bearer invalid_token"})
    assert resp.status_code == 401
    
def test_protected_route_expired_token():
    token = create_test_token(expired=True)
    resp = client.get("/protected", headers={"Authorization": f"Bearer {token}"})
    assert resp.status_code == 401

def test_protected_route_valid_token():
    token = create_test_token(sub="user_123", role="USER")
    resp = client.get("/protected", headers={"Authorization": f"Bearer {token}"})
    assert resp.status_code == 200
    assert resp.json()["user"] == "user_123"

def test_protected_route_api_key():
    resp = client.get("/protected", headers={"X-API-Key": "valid_api_key"})
    assert resp.status_code == 200
    assert resp.json()["user"] == "service_account"
    
def test_protected_route_invalid_api_key():
    resp = client.get("/protected", headers={"X-API-Key": "wrong"})
    assert resp.status_code == 401

def test_admin_route_forbidden():
    token = create_test_token(sub="user_123", role="USER")
    resp = client.get("/admin", headers={"Authorization": f"Bearer {token}"})
    assert resp.status_code == 403
