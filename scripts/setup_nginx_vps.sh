#!/usr/bin/env bash
# ==============================================================================
# PRAKIRA - Skrip Otomasi Nginx Reverse Proxy & SSL (Certbot) di VPS
# ==============================================================================
# Skrip ini dijalankan di dalam server VPS Ubuntu untuk mengarahkan port 80/443
# (api.prakira.id atau IP Publik) ke backend FastAPI container (port 8000).
# ==============================================================================

set -e

DOMAIN="${1:-api.prakira.id}"

echo "🚀 [1/4] Menginstal Nginx dan Certbot..."
sudo apt update -y
sudo apt install -y nginx certbot python3-certbot-nginx

echo "⚙️ [2/4] Membuat konfigurasi Nginx untuk $DOMAIN..."
cat << 'EOF' | sudo tee /etc/nginx/sites-available/prakira-api > /dev/null
server {
    listen 80;
    listen [::]:80;
    server_name api.prakira.id 103.181.143.205;

    client_max_body_size 25M;

    # Gzip Compression
    gzip on;
    gzip_types text/plain application/json application/javascript text/css application/xml;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # Timeout settings
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    # Healthcheck khusus tanpa cache
    location /api/v1/health {
        proxy_pass http://127.0.0.1:8000/api/v1/health;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
EOF

echo "🔗 [3/4] Mengaktifkan konfigurasi Nginx..."
sudo ln -sf /etc/nginx/sites-available/prakira-api /etc/nginx/sites-enabled/
# Hapus default jika ada
sudo rm -f /etc/nginx/sites-enabled/default

sudo nginx -t
sudo systemctl reload nginx
sudo systemctl enable --now nginx

echo "✅ Nginx berhasil dikonfigurasi dan aktif!"
echo "Port 80 sekarang meneruskan request ke Backend port 8000."
echo ""
echo "🔒 [4/4] Untuk memasang SSL HTTPS otomatis setelah DNS $DOMAIN mengarah ke IP ini:"
echo "Jalankan: sudo certbot --nginx -d $DOMAIN --non-interactive --agree-tos -m admin@prakira.id --redirect"

