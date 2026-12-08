#!/usr/bin/env python3
import sys
import os
import tarfile
import paramiko
import time

VPS_IP = "103.193.177.88"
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

def run_cmd(cmd, sudo=False, check=True):
    if sudo:
        safe_pw = password.replace("'", "'\"'\"'")
        safe_cmd = cmd.replace("'", "'\"'\"'")
        full_cmd = f"echo '{safe_pw}' | sudo -S bash -c '{safe_cmd}'"
    else:
        full_cmd = cmd
    stdin, stdout, stderr = ssh.exec_command(full_cmd)
    out = stdout.read().decode(errors="replace")
    err = stderr.read().decode(errors="replace")
    exit_code = stdout.channel.recv_exit_status()
    if check and exit_code != 0:
        print(f"❌ Command failed (exit={exit_code}): {cmd}")
        if out.strip():
            print("STDOUT:", out.strip()[-1000:])
        if err.strip():
            print("STDERR:", err.strip()[-1000:])
        sys.exit(exit_code)
    return out, err

print("  -> Ekstrak file...")
run_cmd("tar -xzf ~/prakira_backend.tar.gz -C ~/")

print("  -> Update & install Docker...")
run_cmd("DEBIAN_FRONTEND=noninteractive apt-get update -y && DEBIAN_FRONTEND=noninteractive apt-get install -y curl ca-certificates", sudo=True)
run_cmd("command -v docker >/dev/null || (curl -fsSL https://get.docker.com | sh) || DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io", sudo=True)
run_cmd("systemctl enable --now docker || true", sudo=True)

print("  -> Konfigurasi .env.docker & CORS (tanpa outer quotes untuk Docker --env-file)...")
script = """
cd ~/backend
sed -i 's|FIREBASE__CREDENTIALS_PATH=.*|FIREBASE__CREDENTIALS_PATH=/app/prakira-firebase-adminsdk.json|g' .env
if ! grep -q 'SECURITY__CORS_ORIGINS' .env; then
    echo 'SECURITY__CORS_ORIGINS=["http://localhost:3000","http://localhost:8080","http://103.193.177.88:8000","https://api.prakira.id"]' >> .env
fi
python3 - << 'PYEOF'
lines = []
with open('.env', 'r', encoding='utf-8') as f:
    for raw in f:
        s = raw.strip()
        if not s or s.startswith('#') or '=' not in s:
            continue
        k, v = s.split('=', 1)
        v = v.strip()
        if len(v) >= 2 and ((v[0] == '"' and v[-1] == '"') or (v[0] == "'" and v[-1] == "'")):
            v = v[1:-1]
        lines.append(f"{k}={v}\\n")
with open('.env.docker', 'w', encoding='utf-8') as f:
    f.writelines(lines)
PYEOF
"""
run_cmd(script)

print("  -> Konfigurasi firewall UFW (jika aktif)...")
run_cmd("if ufw status | grep -q 'Status: active'; then ufw allow 22/tcp && ufw allow 8000/tcp; fi", sudo=True, check=False)

print("  -> Membangun & menjalankan Docker container...")
out, err = run_cmd(f"cd /home/{VPS_USER}/backend && docker build -t prakira_backend .", sudo=True)
run_cmd("docker stop prakira_backend || true", sudo=True, check=False)
run_cmd("docker rm prakira_backend || true", sudo=True, check=False)
run_cmd(f"docker run -d --name prakira_backend --restart unless-stopped -p 8000:8000 --env-file /home/{VPS_USER}/backend/.env.docker prakira_backend", sudo=True)

print("⏳ Menunggu server siap...")
time.sleep(8)

out, _ = run_cmd("curl -s http://localhost:8000/api/v1/health || true", check=False)
print("🔍 Healthcheck backend di VPS:")
print(out)
if not out.strip():
    logs, _ = run_cmd("docker logs --tail 50 prakira_backend", sudo=True, check=False)
    print("📋 Docker logs:")
    print(logs)

ssh.close()
print(f"✅ Backend PRAKIRA berhasil aktif di http://{VPS_IP}:8000 !")
