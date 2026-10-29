#!/usr/bin/env bash
set -e

VPS_IP="103.181.143.205"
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
    --exclude=".git" \
    backend

echo "📤 [2/4] Mengunggah backend ke VPS ($VPS_USER@$VPS_IP)..."
scp /tmp/prakira_backend.tar.gz "$VPS_USER@$VPS_IP:~/"

echo "⚙️ [3/4] Menjalankan instalasi & setup Docker di VPS..."
ssh -t "$VPS_USER@$VPS_IP" << 'EOF'
set -e
echo "📦 Mengupdate server dan menginstal Docker..."
sudo apt update -y
sudo apt install -y curl git ufw

# Install Docker jika belum terpasang
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com | sudo sh
    sudo usermod -aG docker $USER
fi

echo "📂 Mengekstrak backend..."
tar -xzf ~/prakira_backend.tar.gz -C ~/

cd ~/backend

# Pastikan path firebase admin sdk di .env mengarah ke path di dalam container
sed -i 's|FIREBASE__CREDENTIALS_PATH=.*|FIREBASE__CREDENTIALS_PATH=/app/prakira-firebase-adminsdk.json|g' .env
# Tambahkan wildcard CORS agar bisa diakses dari perangkat mobile mana saja
if ! grep -q 'SECURITY__CORS_ORIGINS' .env; then
    echo 'SECURITY__CORS_ORIGINS=["*"]' >> .env
else
    sed -i "s|SECURITY__CORS_ORIGINS=.*|SECURITY__CORS_ORIGINS='[\"*\"]'|g" .env
fi

echo "🐳 Membangun dan menjalankan Docker container..."
sudo docker build -t prakira_backend .
sudo docker stop prakira_backend 2>/dev/null || true
sudo docker rm prakira_backend 2>/dev/null || true

sudo docker run -d \
    --name prakira_backend \
    --restart unless-stopped \
    -p 8000:8000 \
    --env-file .env \
    prakira_backend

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
