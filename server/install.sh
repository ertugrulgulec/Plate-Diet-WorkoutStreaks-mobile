#!/bin/bash
# Sunucuda root olarak çalıştırılır. seri_api.py ve seri-takip.service
# önceden /tmp/seri-takip-kurulum/ klasörüne kopyalanmış olmalı.
# Tekrar çalıştırmak güvenlidir: veritabanı, sertifika ve env korunur.
set -euo pipefail
SRC=/tmp/seri-takip-kurulum
DIR=/opt/seri-takip
IP=161.35.78.22

id seritakip >/dev/null 2>&1 || \
  useradd --system --home-dir "$DIR" --shell /usr/sbin/nologin seritakip

install -d -o root -g root -m 755 "$DIR"
install -d -o seritakip -g seritakip -m 750 "$DIR/data"
install -d -o root -g seritakip -m 750 "$DIR/tls"
install -o root -g root -m 644 "$SRC/seri_api.py" "$DIR/seri_api.py"

if [ ! -f "$DIR/tls/cert.pem" ]; then
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
    -nodes -days 3650 -subj "/CN=$IP" -addext "subjectAltName=IP:$IP" \
    -keyout "$DIR/tls/key.pem" -out "$DIR/tls/cert.pem" 2>/dev/null
  chown root:seritakip "$DIR/tls/key.pem" "$DIR/tls/cert.pem"
  chmod 640 "$DIR/tls/key.pem"; chmod 644 "$DIR/tls/cert.pem"
fi

if [ ! -f "$DIR/env" ]; then
  cat > "$DIR/env" <<EOF
SERI_DB=$DIR/data/seri.db
SERI_PORT=8443
SERI_CERT=$DIR/tls/cert.pem
SERI_KEY=$DIR/tls/key.pem
GOOGLE_CLIENT_IDS=
EOF
  chown root:seritakip "$DIR/env"; chmod 640 "$DIR/env"
fi

install -o root -g root -m 644 "$SRC/seri-takip.service" \
  /etc/systemd/system/seri-takip.service
systemctl daemon-reload
systemctl enable seri-takip >/dev/null 2>&1
systemctl restart seri-takip

ufw status | grep -q '^8443/tcp' || ufw allow 8443/tcp comment 'seri-takip' >/dev/null
rm -rf "$SRC"

sleep 2
systemctl is-active seri-takip
echo "sertifika SHA-256:"
openssl x509 -in "$DIR/tls/cert.pem" -noout -fingerprint -sha256
