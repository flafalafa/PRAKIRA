"""Integration and security tests for Web Admin Dashboard (/admin, /admin/users, /admin/login-activity)."""
from datetime import datetime, timezone
import uuid
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.auth_service import pwd_context
from app.domain.entities.device_token import DevicePlatform
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.device_token import DeviceTokenModel
from app.persistence.models.user import UserModel


@pytest_asyncio.fixture
async def admin_session():
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        pw_hash = pwd_context.hash("AdminPass123!")
        session.add_all(
            [
                UserModel(
                    id="admin-1",
                    username="admin@prakira.my.id",
                    email="admin@prakira.my.id",
                    full_name="PRAKIRA Admin",
                    password_hash=pw_hash,
                    role=Role.ADMIN,
                    is_active=True,
                    is_verified=True,
                    auth_provider="local",
                ),
                UserModel(
                    id="user-local-1",
                    username="warga@prakira.id",
                    email="warga@prakira.id",
                    full_name="Warga Lokal",
                    password_hash=pw_hash,
                    role=Role.USER,
                    is_active=True,
                    is_verified=True,
                    auth_provider="local",
                ),
                DeviceTokenModel(
                    id=uuid.uuid4(),
                    user_id="user-local-1",
                    token="secret-fcm-token-must-never-leak",
                    platform=DevicePlatform.ANDROID,
                    device_identifier="pixel-8-pro",
                    is_active=True,
                    last_seen_at=datetime.now(timezone.utc),
                ),
            ]
        )
        await session.commit()
        yield session

    await engine.dispose()


@pytest.mark.asyncio
async def test_admin_static_ui_routes_and_csp():
    async with AsyncClient(
        transport=ASGITransport(app=app), base_url="http://test"
    ) as client:
        r_html = await client.get("/admin")
        assert r_html.status_code == 200
        assert "text/html" in r_html.headers["content-type"]
        assert "PRAKIRA Admin Console" in r_html.text
        assert "<script>" not in r_html.text
        assert "img-src 'self' data: blob:" in r_html.headers.get("content-security-policy", "")

        r_css = await client.get("/admin/styles.css")
        assert r_css.status_code == 200
        assert "text/css" in r_css.headers["content-type"]

        r_js = await client.get("/admin/app.js")
        assert r_js.status_code == 200
        assert "javascript" in r_js.headers["content-type"]


@pytest.mark.asyncio
async def test_admin_users_and_login_activity_rbac_and_device_tracking(
    admin_session: AsyncSession,
):
    current_user = {"id": "user-local-1", "role": Role.USER}
    app.dependency_overrides[get_session_dependency] = lambda: admin_session
    app.dependency_overrides[get_current_user] = lambda: SecurityContext(
        principal_id=current_user["id"],
        principal_type="user",
        authentication_method="jwt",
        roles=[current_user["role"]],
    )

    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            # 1. Non-admin forbidden
            assert (await client.get("/api/v1/admin/users")).status_code == 403
            assert (await client.get("/api/v1/admin/login-activity")).status_code == 403

            # 2. Simulate Google SSO login from Android device + email login from Web
            r_sso = await client.post(
                "/api/v1/auth/sso",
                json={
                    "provider": "google",
                    "id_token": "",
                    "email": "budi.google@gmail.com",
                    "full_name": "Budi Santoso",
                    "device_name": "Samsung Galaxy A55",
                    "device_platform": "android",
                    "os_version": "Android 15",
                    "app_version": "1.4.0+5",
                },
                headers={
                    "User-Agent": "Dart/3.6 (dart:io)",
                    "CF-Connecting-IP": "114.10.20.30",
                },
            )
            assert r_sso.status_code == 200

            r_login = await client.post(
                "/api/v1/auth/login",
                json={
                    "email": "warga@prakira.id",
                    "password": "AdminPass123!",
                },
                headers={
                    "X-Device-Platform": "android",
                    "X-Device-Name": "Xiaomi Redmi Note 13",
                    "X-OS-Version": "Android 14",
                },
            )
            assert r_login.status_code == 200

            # 3. Switch to ADMIN role and verify /admin/users
            current_user["id"], current_user["role"] = "admin-1", Role.ADMIN
            r_users = await client.get("/api/v1/admin/users")
            assert r_users.status_code == 200
            body = r_users.json()
            assert body["summary"]["total_users"] == 3
            assert body["summary"]["google_users"] == 1
            assert body["summary"]["local_users"] == 2
            assert "password_hash" not in r_users.text

            # Filter Google users
            r_google = await client.get("/api/v1/admin/users?auth_provider=google&q=budi")
            assert r_google.status_code == 200
            assert len(r_google.json()["items"]) == 1
            budi = r_google.json()["items"][0]
            assert budi["last_login_device"] == "Samsung Galaxy A55"
            assert budi["last_login_platform"] == "android"
            assert budi["last_login_method"] == "google"

            # 4. Self-deactivation rejected; toggling another user succeeds
            r_self = await client.patch(
                "/api/v1/admin/users/admin-1/status",
                json={"is_active": False},
            )
            assert r_self.status_code == 400

            r_disable = await client.patch(
                "/api/v1/admin/users/user-local-1/status",
                json={"is_active": False},
            )
            assert r_disable.status_code == 200
            assert r_disable.json()["is_active"] is False

            # 5. Verify /admin/login-activity returns both events and registered devices without leaking FCM token
            r_act = await client.get("/api/v1/admin/login-activity")
            assert r_act.status_code == 200
            act = r_act.json()
            assert act["total_events"] == 2
            assert act["total_active_devices"] == 1
            assert "secret-fcm-token-must-never-leak" not in r_act.text
            devices = {ev["device_name"] for ev in act["events"]}
            assert "Samsung Galaxy A55" in devices
            assert "Xiaomi Redmi Note 13" in devices
            assert any(ev["ip_address"] == "114.10.20.30" for ev in act["events"])
    finally:
        app.dependency_overrides.clear()
