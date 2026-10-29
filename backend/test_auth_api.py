import asyncio
import os
import sys

# Ensure backend root is in PYTHONPATH
sys.path.insert(0, os.path.abspath(os.path.dirname(__file__)))

from httpx import AsyncClient, ASGITransport
from app.main import app

async def run_tests():
    os.environ["JWT__SECRET_KEY"] = "test-secret-key-for-sprint-9e36"
    
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        print("=== PHASE 10: API SERVER RUNTIME VERIFICATION ===")
        r = await client.get("/docs")
        print(f"GET /docs: {r.status_code}")
        
        r = await client.get("/api/v1/health/live")
        print(f"GET /api/v1/health/live: {r.status_code}")
        
        print("\n=== PHASE 11: PUBLIC API VERIFICATION ===")
        r = await client.get("/api/v1/areas")
        print(f"GET /api/v1/areas (no token): {r.status_code}")
        
        print("\n=== PHASE 12: PROTECTED API WITHOUT TOKEN ===")
        r = await client.post("/api/v1/areas", json={"code":"A", "name":"B"})
        print(f"POST /api/v1/areas (no token): {r.status_code}")
        
        print("\n=== PHASE 13: INVALID LOGIN TEST ===")
        r = await client.post("/api/v1/auth/login", json={"username": "admin", "password": "wrongpassword"})
        print(f"POST /api/v1/auth/login (wrong password): {r.status_code}")
        
        print("\n=== PHASE 14: VALID LOGIN TEST ===")
        r = await client.post("/api/v1/auth/login", json={"username": "admin", "password": "supersecretpassword"})
        print(f"POST /api/v1/auth/login (valid): {r.status_code}")
        
        if r.status_code == 200:
            data = r.json().get("data", {})
            access_token = data.get("access_token")
            refresh_token = data.get("refresh_token")
            print("Got access_token and refresh_token")
            
            print("\n=== PHASE 15: PROTECTED API WITH VALID ADMIN TOKEN ===")
            r2 = await client.post("/api/v1/areas", headers={"Authorization": f"Bearer {access_token}"}, json={"code":"A", "name":"B"})
            print(f"POST /api/v1/areas (with admin token): {r2.status_code}")
            
            print("\n=== PHASE 9: TOKEN TYPE SECURITY TEST ===")
            r3 = await client.post("/api/v1/auth/refresh", json={"refresh_token": access_token})
            print(f"POST /api/v1/auth/refresh (using access token): {r3.status_code}")
            
            r4 = await client.post("/api/v1/areas", headers={"Authorization": f"Bearer {refresh_token}"}, json={"code":"A", "name":"B"})
            print(f"POST /api/v1/areas (using refresh token for auth): {r4.status_code}")
            
            print("\n=== PHASE 19: REFRESH TOKEN FLOW ===")
            r5 = await client.post("/api/v1/auth/refresh", json={"refresh_token": refresh_token})
            print(f"POST /api/v1/auth/refresh (valid refresh token): {r5.status_code}")
        else:
            print(f"Login failed: {r.text}")

        print("\n=== PHASE 16: INVALID JWT TEST ===")
        r = await client.post("/api/v1/areas", headers={"Authorization": f"Bearer invalid_jwt_token"})
        print(f"POST /api/v1/areas (invalid jwt): {r.status_code}")

if __name__ == "__main__":
    asyncio.run(run_tests())
