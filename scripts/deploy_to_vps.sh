#!/usr/bin/env bash
set -e

VPS_IP="103.193.177.88"
VPS_USER="fiqihaziz"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "🚀 [1/4] Menyiapkan paket backend PRAKIRA..."
cd "$PROJECT_DIR"

# Buat arsip backend (termasuk .env dan firebase admin sdk)
tar -czf /tmp/prakira_backend.tar.gz \
    --exclude=".venv" \
    --exclude="__pycache__" \
    --exclude=".pytest_cache" \
    --exclude="*.pyc" \
    --exclude="*.db" \
    --exclude="logfile" \
    --exclude=".git" \
    backend

echo "📤 [2/4] Mengunggah backend ke VPS ($VPS_USER@$VPS_IP)..."
scp /tmp/prakira_backend.tar.gz "$VPS_USER@$VPS_IP:~/"

echo "⚙️ [3/4] Menjalankan instalasi & setup Docker di VPS..."
ssh -t "$VPS_USER@$VPS_IP" << 'EOF'
set -e
echo "📦 Mengupdate server dan menginstal Docker..."
sudo apt-get update -y
sudo apt-get install -y curl git ufw

# Install Docker jika belum terpasang (fallback docker.io untuk Ubuntu terbaru)
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com | sudo sh || sudo apt-get install -y docker.io
    sudo systemctl enable --now docker
    sudo usermod -aG docker "$USER" || true
fi

echo "📂 Mengekstrak backend..."
tar -xzf ~/prakira_backend.tar.gz -C ~/

cd ~/backend

# Pastikan path firebase admin sdk di .env mengarah ke path di dalam container
sed -i 's|FIREBASE__CREDENTIALS_PATH=.*|FIREBASE__CREDENTIALS_PATH=/app/prakira-firebase-adminsdk.json|g' .env
# Gunakan explicit CORS origins (backend menolak wildcard '*')
if ! grep -q 'SECURITY__CORS_ORIGINS' .env; then
    echo 'SECURITY__CORS_ORIGINS=["http://localhost:3000","http://localhost:8080","http://103.193.177.88:8000","https://api.prakira.my.id","https://api.prakira.id"]' >> .env
fi

# Buat .env.docker tanpa outer quotes karena docker --env-file tidak men-strip quote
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
        lines.append(f"{k}={v}\n")
with open('.env.docker', 'w', encoding='utf-8') as f:
    f.writelines(lines)
PYEOF

# Pastikan port 22 dan 8000 dibuka jika UFW aktif
if sudo ufw status | grep -q "Status: active"; then
    sudo ufw allow 22/tcp
    sudo ufw allow 8000/tcp
fi

echo "🐳 Membangun dan menjalankan Docker container..."
sudo docker build -t prakira_backend .
sudo docker stop prakira_backend 2>/dev/null || true
sudo docker rm prakira_backend 2>/dev/null || true

sudo docker run -d \
    --name prakira_backend \
    --restart unless-stopped \
    -p 8000:8000 \
    -v prakira_report_photos:/data/report_photos \
    --env-file .env.docker \
    prakira_backend

echo "🗄️ Menjalankan migrasi Alembic ke head..."
sudo docker exec prakira_backend alembic upgrade head

echo "⏳ Menunggu backend siap..."
sleep 5

echo "🔍 Memeriksa status kesehatan backend..."
curl -s http://localhost:8000/api/v1/health || curl -s http://localhost:8000/docs
echo ""
echo "✅ Backend PRAKIRA berhasil berjalan di VPS!"
EOF

echo ""
echo "🎉 [4/4] Deployment Berhasil!"
echo "Backend Anda kini aktif di: http://$VPS_IP:8000"
echo "Healthcheck: http://$VPS_IP:8000/api/v1/health"
