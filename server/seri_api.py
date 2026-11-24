#!/usr/bin/env python3
"""Seri Takip yedekleme API'si.

Yalnızca Python standart kütüphanesiyle çalışır (ek paket yok).

Uç noktalar (hepsi JSON):
  GET  /health                -> {"ok": true}
  POST /v1/auth/google        {"idToken": "..."} -> {"token", "user"}
  POST /v1/auth/logout        (Bearer)
  GET  /v1/data               (Bearer) -> {"diet": [...], "workout": [...], "start": ...}
  PUT  /v1/data               (Bearer) aynı biçim; kaydı değiştirir

Google ID token'ı Google'ın tokeninfo uç noktasıyla doğrulanır; sonra
uygulamaya kendi oturum anahtarımız verilir (veritabanında yalnızca
SHA-256 özeti tutulur).

Ortam değişkenleri:
  SERI_DB            SQLite dosyası
  SERI_PORT          dinlenecek port (varsayılan 8443)
  SERI_CERT/SERI_KEY TLS sertifikası ve anahtarı (yoksa düz HTTP; sadece test)
  GOOGLE_CLIENT_IDS  kabul edilen OAuth istemci kimlikleri (virgülle)
"""

import contextlib
import hashlib
import json
import os
import re
import secrets
import sqlite3
import ssl
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MAX_BODY = 64 * 1024
MAX_DAYS = 20000
SESSION_SECONDS = 180 * 24 * 3600
DAY_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
HABITS = ("diet", "workout")
LOGIN_LIMIT_PER_MIN = 20


class AuthError(Exception):
    pass


def verify_google_token(id_token, client_ids):
    """Google ID token'ını doğrular, iddiaları (claims) döndürür."""
    if not client_ids:
        raise AuthError("sunucuda GOOGLE_CLIENT_IDS ayarlı değil")
    url = "https://oauth2.googleapis.com/tokeninfo?" + urllib.parse.urlencode(
        {"id_token": id_token})
    try:
        with urllib.request.urlopen(url, timeout=10) as r:
            claims = json.load(r)
    except urllib.error.HTTPError as e:
        raise AuthError("geçersiz token") from e
    if claims.get("aud") not in client_ids:
        raise AuthError("yanlış istemci")
    if claims.get("iss") not in ("accounts.google.com",
                                 "https://accounts.google.com"):
        raise AuthError("yanlış yayıncı")
    if int(claims.get("exp", 0)) < time.time():
        raise AuthError("süresi dolmuş")
    if not claims.get("sub"):
        raise AuthError("kullanıcı yok")
    return claims


def clean_data(payload):
    """İstemciden gelen veriyi doğrular ve normalleştirir."""
    if not isinstance(payload, dict):
        raise ValueError("nesne bekleniyordu")
    out = {}
    for h in HABITS:
        days = payload.get(h) or []
        if not isinstance(days, list) or len(days) > MAX_DAYS:
            raise ValueError(h)
        out[h] = sorted({d for d in days
                         if isinstance(d, str) and DAY_RE.match(d)})
    start = payload.get("start")
    out["start"] = start if isinstance(start, str) and DAY_RE.match(start) \
        else None
    return out


def _hash(token):
    return hashlib.sha256(token.encode()).hexdigest()


class Store:
    def __init__(self, path):
        self.path = path
        with self._db() as db:
            db.execute("PRAGMA journal_mode=WAL")
            db.executescript("""
                CREATE TABLE IF NOT EXISTS users (
                    sub TEXT PRIMARY KEY,
                    email TEXT, name TEXT, picture TEXT,
                    data TEXT NOT NULL DEFAULT '{}',
                    created INTEGER NOT NULL, updated INTEGER NOT NULL);
                CREATE TABLE IF NOT EXISTS sessions (
                    token_hash TEXT PRIMARY KEY,
                    sub TEXT NOT NULL REFERENCES users(sub),
                    expires INTEGER NOT NULL);
            """)

    @contextlib.contextmanager
    def _db(self):
        """Kaydedip bağlantıyı kapatır (sqlite3'ün kendi `with`i kapatmaz)."""
        con = sqlite3.connect(self.path, timeout=10)
        con.row_factory = sqlite3.Row
        try:
            with con:
                yield con
        finally:
            con.close()

    def login(self, claims):
        now = int(time.time())
        token = secrets.token_urlsafe(32)
        with self._db() as db:
            db.execute("""
                INSERT INTO users (sub, email, name, picture, created, updated)
                VALUES (?, ?, ?, ?, ?, ?)
                ON CONFLICT(sub) DO UPDATE SET email=excluded.email,
                    name=excluded.name, picture=excluded.picture
            """, (claims["sub"], claims.get("email"), claims.get("name"),
                  claims.get("picture"), now, now))
            db.execute("DELETE FROM sessions WHERE expires < ?", (now,))
            db.execute("INSERT INTO sessions VALUES (?, ?, ?)",
                       (_hash(token), claims["sub"], now + SESSION_SECONDS))
        return token

    def session_user(self, token):
        with self._db() as db:
            row = db.execute(
                "SELECT sub FROM sessions WHERE token_hash=? AND expires>?",
                (_hash(token), int(time.time()))).fetchone()
        return row["sub"] if row else None

    def logout(self, token):
        with self._db() as db:
            db.execute("DELETE FROM sessions WHERE token_hash=?",
                       (_hash(token),))

    def get_data(self, sub):
        with self._db() as db:
            row = db.execute("SELECT data FROM users WHERE sub=?",
                             (sub,)).fetchone()
        return json.loads(row["data"]) if row else {}

    def put_data(self, sub, data):
        with self._db() as db:
            db.execute("UPDATE users SET data=?, updated=? WHERE sub=?",
                       (json.dumps(data), int(time.time()), sub))


class Handler(BaseHTTPRequestHandler):
    server_version = "SeriTakip/1"
    sys_version = ""
    timeout = 20  # yavaş istemciler bağlantıyı tutamasın

    def setup(self):
        # TLS el sıkışması kabul eden ana iş parçacığında değil burada yapılır.
        if isinstance(self.request, ssl.SSLSocket):
            self.request.settimeout(self.timeout)
            self.request.do_handshake()
        super().setup()

    def log_message(self, fmt, *args):  # token'lar loglanmaz
        sys.stderr.write("%s %s\n" % (self.address_string(), fmt % args))

    # ---- yardımcılar
    def _send(self, code, body=None):
        raw = json.dumps(body if body is not None else {}).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        if n <= 0 or n > MAX_BODY:
            raise ValueError("gövde boyutu")
        return json.loads(self.rfile.read(n))

    def _token(self):
        h = self.headers.get("Authorization", "")
        return h[7:].strip() if h.startswith("Bearer ") else ""

    def _user(self):
        t = self._token()
        sub = self.server.store.session_user(t) if t else None
        if not sub:
            self._send(401, {"error": "oturum yok"})
        return sub

    def _login_allowed(self):
        ip = self.client_address[0]
        now = time.time()
        with self.server.lock:
            hits = [t for t in self.server.logins.get(ip, []) if now - t < 60]
            hits.append(now)
            self.server.logins[ip] = hits
        return len(hits) <= LOGIN_LIMIT_PER_MIN

    # ---- uç noktalar
    def do_GET(self):
        if self.path == "/health":
            return self._send(200, {"ok": True})
        if self.path == "/v1/data":
            sub = self._user()
            if sub:
                self._send(200, self.server.store.get_data(sub))
            return
        self._send(404, {"error": "yok"})

    def do_PUT(self):
        if self.path != "/v1/data":
            return self._send(404, {"error": "yok"})
        sub = self._user()
        if not sub:
            return
        try:
            data = clean_data(self._body())
        except (ValueError, json.JSONDecodeError):
            return self._send(400, {"error": "geçersiz veri"})
        self.server.store.put_data(sub, data)
        self._send(200, {"ok": True})

    def do_POST(self):
        if self.path == "/v1/auth/google":
            if not self._login_allowed():
                return self._send(429, {"error": "çok fazla deneme"})
            try:
                id_token = self._body().get("idToken")
                if not isinstance(id_token, str) or not id_token:
                    raise ValueError("idToken")
                claims = self.server.verify(id_token)
            except (ValueError, json.JSONDecodeError, AttributeError):
                return self._send(400, {"error": "geçersiz istek"})
            except AuthError as e:
                return self._send(401, {"error": str(e)})
            except Exception:  # Google'a ulaşılamadı vb.
                return self._send(502, {"error": "doğrulanamadı"})
            token = self.server.store.login(claims)
            return self._send(200, {"token": token, "user": {
                "uid": claims["sub"],
                "email": claims.get("email"),
                "name": claims.get("name"),
                "picture": claims.get("picture"),
            }})
        if self.path == "/v1/auth/logout":
            t = self._token()
            if t:
                self.server.store.logout(t)
            return self._send(200, {"ok": True})
        self._send(404, {"error": "yok"})


class SeriServer(ThreadingHTTPServer):
    daemon_threads = True

    def __init__(self, addr, store, verify, tls_context=None):
        super().__init__(addr, Handler)
        self.store = store
        self.verify = verify
        self.lock = threading.Lock()
        self.logins = {}
        self.tls = tls_context

    def get_request(self):
        sock, addr = self.socket.accept()
        if self.tls:
            sock = self.tls.wrap_socket(sock, server_side=True,
                                        do_handshake_on_connect=False)
        return sock, addr

    def handle_error(self, request, client_address):
        pass  # bozuk TLS / kopan bağlantılar için gürültü yapma


def main():
    client_ids = {c.strip() for c in
                  os.environ.get("GOOGLE_CLIENT_IDS", "").split(",")
                  if c.strip()}
    store = Store(os.environ.get("SERI_DB", "seri.db"))
    tls = None
    cert, key = os.environ.get("SERI_CERT"), os.environ.get("SERI_KEY")
    if cert and key:
        tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        tls.minimum_version = ssl.TLSVersion.TLSv1_2
        tls.load_cert_chain(cert, key)
    port = int(os.environ.get("SERI_PORT", "8443"))
    srv = SeriServer(("0.0.0.0", port), store,
                     lambda t: verify_google_token(t, client_ids), tls)
    print(f"Seri Takip API :{port} tls={'evet' if tls else 'hayır'} "
          f"istemci={len(client_ids)}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
