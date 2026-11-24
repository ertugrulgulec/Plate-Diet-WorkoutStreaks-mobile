"""Çalıştırma:  python -m unittest server/test_seri_api.py"""
import json
import os
import ssl
import subprocess
import sys
import tempfile
import threading
import unittest
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(__file__))
import seri_api  # noqa: E402


def fake_verify(token):
    if token == "iyi":
        return {"sub": "g-123", "email": "a@example.com", "name": "Ali",
                "picture": None}
    raise seri_api.AuthError("geçersiz token")


class ApiTest(unittest.TestCase):
    tls = None

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        store = seri_api.Store(os.path.join(self.tmp.name, "t.db"))
        self.srv = seri_api.SeriServer(("127.0.0.1", 0), store, fake_verify,
                                       self.tls)
        threading.Thread(target=self.srv.serve_forever, daemon=True).start()
        scheme = "https" if self.tls else "http"
        self.base = f"{scheme}://127.0.0.1:{self.srv.server_address[1]}"

    def tearDown(self):
        self.srv.shutdown()
        self.srv.server_close()
        self.tmp.cleanup()

    def call(self, method, path, body=None, token=None, ctx=None):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(self.base + path, data=data,
                                     method=method)
        if data:
            req.add_header("Content-Type", "application/json")
        if token:
            req.add_header("Authorization", "Bearer " + token)
        try:
            with urllib.request.urlopen(req, timeout=5, context=ctx) as r:
                return r.status, json.load(r)
        except urllib.error.HTTPError as e:
            return e.code, json.load(e)

    def login(self):
        code, body = self.call("POST", "/v1/auth/google", {"idToken": "iyi"})
        self.assertEqual(code, 200)
        return body["token"]

    def test_health(self):
        self.assertEqual(self.call("GET", "/health"), (200, {"ok": True}))

    def test_bad_token_rejected(self):
        code, _ = self.call("POST", "/v1/auth/google", {"idToken": "kotu"})
        self.assertEqual(code, 401)
        self.assertEqual(self.call("POST", "/v1/auth/google", {})[0], 400)

    def test_data_requires_session(self):
        self.assertEqual(self.call("GET", "/v1/data")[0], 401)
        self.assertEqual(self.call("GET", "/v1/data", token="uydurma")[0],
                         401)

    def test_roundtrip_and_validation(self):
        token = self.login()
        self.assertEqual(self.call("GET", "/v1/data", token=token),
                         (200, {}))
        code, _ = self.call("PUT", "/v1/data", {
            "diet": ["2026-11-24", "2026-11-23", "2026-11-24", "kötü", 5],
            "workout": ["2026-11-20"],
            "start": "2026-11-20",
            "fazla": "alan",
        }, token=token)
        self.assertEqual(code, 200)
        self.assertEqual(self.call("GET", "/v1/data", token=token)[1], {
            "diet": ["2026-11-23", "2026-11-24"],
            "workout": ["2026-11-20"],
            "start": "2026-11-20",
        })
        self.assertEqual(
            self.call("PUT", "/v1/data", {"diet": "yanlış"}, token=token)[0],
            400)

        # İkinci girişte veri korunur; çıkış oturumu kapatır.
        token2 = self.login()
        self.assertEqual(
            self.call("GET", "/v1/data", token=token2)[1]["diet"],
            ["2026-11-23", "2026-11-24"])
        self.call("POST", "/v1/auth/logout", {}, token=token2)
        self.assertEqual(self.call("GET", "/v1/data", token=token2)[0], 401)
        self.assertEqual(self.call("GET", "/v1/data", token=token)[0], 200)

    def test_login_rate_limit(self):
        codes = [self.call("POST", "/v1/auth/google", {"idToken": "kotu"})[0]
                 for _ in range(seri_api.LOGIN_LIMIT_PER_MIN + 1)]
        self.assertEqual(codes[-1], 429)

    def test_clean_data_limits(self):
        with self.assertRaises(ValueError):
            seri_api.clean_data({"diet": ["2026-01-01"] *
                                 (seri_api.MAX_DAYS + 1)})
        with self.assertRaises(ValueError):
            seri_api.clean_data([])

    def test_verify_without_client_ids(self):
        with self.assertRaises(seri_api.AuthError):
            seri_api.verify_google_token("x", set())


class TlsApiTest(ApiTest):
    """Aynı testler kendi imzaladığımız sertifikayla TLS üzerinden."""

    @classmethod
    def setUpClass(cls):
        cls.certdir = tempfile.TemporaryDirectory()
        cls.cert = os.path.join(cls.certdir.name, "cert.pem")
        key = os.path.join(cls.certdir.name, "key.pem")
        subprocess.run(
            ["openssl", "req", "-x509", "-newkey", "ec", "-pkeyopt",
             "ec_paramgen_curve:prime256v1", "-nodes", "-days", "1",
             "-subj", "/CN=127.0.0.1", "-addext",
             "subjectAltName=IP:127.0.0.1", "-keyout", key, "-out", cls.cert],
            check=True, capture_output=True)
        cls.tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        cls.tls.load_cert_chain(cls.cert, key)

    @classmethod
    def tearDownClass(cls):
        cls.certdir.cleanup()

    def call(self, method, path, body=None, token=None, ctx=None):
        ctx = ssl.create_default_context(cafile=self.cert)
        return super().call(method, path, body, token, ctx)

    def test_untrusted_client_rejected(self):
        with self.assertRaises(urllib.error.URLError):
            urllib.request.urlopen(self.base + "/health", timeout=5,
                                   context=ssl.create_default_context())


if __name__ == "__main__":
    unittest.main()
