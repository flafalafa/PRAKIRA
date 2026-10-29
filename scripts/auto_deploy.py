#!/usr/bin/env python3
import sys
import os
import tarfile
import paramiko
import time

VPS_IP = "103.181.143.205"
VPS_USER = "fiqihaziz"
PROJECT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BACKEND_DIR = os.path.join(PROJECT_DIR, "backend")
ARCHIVE_PATH = "/tmp/prakira_backend.tar.gz"

if len(sys.argv) < 2:
    print("Usage: python3 auto_deploy.py <PASSWORD>")
    sys.exit(1)

password = sys.argv[1]

print("📦 [1/4] Membuat arsip backend...")
with tarfile.open(ARCHIVE_PATH, "w:gz") as tar:
    for root, dirs, files in os.walk(BACKEND_DIR):
        dirs[:] = [d for d in dirs if d not in [".venv", "__pycache__", ".pytest_cache", ".git"]]
        for f in files:
            if f.endswith(".pyc"):
                continue
            full_path = os.path.join(root, f)
            rel_path = os.path.relpath(full_path, PROJECT_DIR)
            tar.add(full_path, arcname=rel_path)

print(f"📤 [2/4] Menghubungkan ke VPS {VPS_USER}@{VPS_IP}...")
ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect(VPS_IP, port=22, username=VPS_USER, password=password, timeout=15)

print("📁 Mengunggah file backend ke VPS...")
sftp = ssh.open_sftp()
sftp.put(ARCHIVE_PATH, f"/home/{VPS_USER}/prakira_backend.tar.gz")
sftp.close()

print("⚙️ [3/4] Menjalankan instalasi Docker & deploy container...")

def run_cmd(cmd, sudo=False):
    if sudo:
        full_cmd = f"echo '{password}' | sudo -S {cmd}"
    else:
        full_cmd = cmd
    stdin, stdout, stderr = ssh.exec_command(full_cmd)
    out = stdout.read().decode()
    err = stderr.read().decode()
    return out, err

print("  -> Ekstrak file...")
run_cmd("tar -xzf ~/prakira_backend.tar.gz -C ~/")

print("  -> Update & install Docker...")
run_cmd("DEBIAN_FRONTEND=noninteractive apt-get update -y && apt-get install -y curl", sudo=True)
run_cmd("which docker || (curl -fsSL https://get.docker.com | sh)", sudo=True)

print("  -> Konfigurasi .env & CORS...")
script = """
cd ~/backend
sed -i 's|FIREBASE__CREDENTIALS_PATH=.*|FIREBASE__CREDENTIALS_PATH=/app/prakira-firebase-adminsdk.json|g' .env
if ! grep -q 'SECURITY__CORS_ORIGINS' .env; then
    echo 'SECURITY__CORS_ORIGINS=["*"]' >> .env
else
    sed -i 's|SECURITY__CORS_ORIGINS=.*|SECURITY__CORS_ORIGINS=["*"]|g' .env
fi
"""
run_cmd(script)

print("  -> Membangun & menjalankan Docker container...")
run_cmd("cd ~/backend && docker build -t prakira_backend .", sudo=True)
run_cmd("docker stop prakira_backend || true", sudo=True)
run_cmd("docker rm prakira_backend || true", sudo=True)
run_cmd("docker run -d --name prakira_backend --restart unless-stopped -p 8000:8000 --env-file ~/backend/.env prakira_backend", sudo=True)

print("⏳ Menunggu server siap...")
time.sleep(5)

out, _ = run_cmd("curl -s http://localhost:8000/api/v1/health")
print("🔍 Healthcheck backend di VPS:")
print(out)

ssh.close()
print(f"✅ Backend PRAKIRA berhasil aktif di http://{VPS_IP}:8000 !")
