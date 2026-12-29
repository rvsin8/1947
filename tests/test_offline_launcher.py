#!/usr/bin/env python3
"""Smoke-test the private offline launcher's actual HTTP entry point.

Run: python3 tests/test_offline_launcher.py
The disposable HTML is a byte-identity fixture, not the exported game. This
does not check Godot, rendering, saves or browser/device performance. Port
19470 must be free; never run against an existing player's launch.
"""
import http.client
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import unittest

LAUNCHER = Path(__file__).resolve().parents[1] / "tools/play_offline.py"
HOST = "127.0.0.1:19470"
BODY = b"<!doctype html><title>Private screening smoke fixture</title>"


class OfflineLauncher(unittest.TestCase):
    def test_private_http_entrypoint(self):
        with tempfile.TemporaryDirectory(prefix="crossing-launcher-smoke-") as d:
            folder = Path(d)
            launcher = folder / "play_offline.py"
            shutil.copyfile(LAUNCHER, launcher)
            cmd = [sys.executable, str(launcher), "--no-browser"]
            missing = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
            self.assertEqual(missing.returncode, 2)
            self.assertIn("Extract the whole folder first", missing.stderr)

            game = folder / "Crossing.html"
            other = folder / "other.txt"
            other.write_bytes(b"must not be served")
            game.symlink_to(other)
            linked = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
            self.assertEqual(linked.returncode, 2)
            self.assertIn("Extract the whole folder first", linked.stderr)
            game.unlink()
            game.write_bytes(BODY)

            with subprocess.Popen(cmd, stdout=subprocess.DEVNULL,
                                  stderr=subprocess.PIPE, text=True) as launch:
                try:
                    deadline = time.monotonic() + 5
                    while True:
                        if launch.poll() is not None:
                            self.fail("launcher exited: " + launch.stderr.read())
                        try:
                            status, _, _ = self.request("HEAD", "/", HOST)
                            if status == 200 and launch.poll() is None:
                                break
                        except OSError:
                            pass
                        if time.monotonic() >= deadline:
                            self.fail("launcher did not start")
                        time.sleep(.05)

                    for path in ("/", "/Crossing.html"):
                        with self.subTest(path=path):
                            status, payload, headers = self.request("GET", path, HOST)
                            self.assertEqual((status, payload), (200, BODY))
                            self.assertEqual(headers["Content-Length"], str(len(BODY)))
                            self.assertEqual(headers["Cache-Control"], "private, no-store")
                            self.assertEqual(headers["X-Frame-Options"], "DENY")
                            self.assertEqual(headers["Cross-Origin-Resource-Policy"], "same-origin")
                            self.assertEqual(headers["Referrer-Policy"], "no-referrer")
                            status, payload, headers = self.request("HEAD", path, HOST)
                            self.assertEqual((status, payload), (200, b""))
                            self.assertEqual(headers["Content-Length"], str(len(BODY)))

                    for path in ("/other.txt", "/../other.txt", "/Crossing.html?unexpected"):
                        with self.subTest(path=path):
                            self.assertEqual(self.request("GET", path, HOST)[0], 404)
                    for host in ("evil.invalid", "localhost:19470", "127.0.0.1:9999"):
                        with self.subTest(host=host):
                            self.assertEqual(self.request("GET", "/", host)[0], 403)
                finally:
                    if launch.poll() is None:
                        launch.terminate()
                        launch.wait(timeout=5)

    @staticmethod
    def request(method, path, host):
        conn = http.client.HTTPConnection("127.0.0.1", 19470, timeout=2)
        try:
            conn.putrequest(method, path, skip_host=True)
            conn.putheader("Host", host)
            conn.endheaders()
            response = conn.getresponse()
            return response.status, response.read(), dict(response.getheaders())
        finally:
            conn.close()


if __name__ == "__main__":
    unittest.main(verbosity=2)
