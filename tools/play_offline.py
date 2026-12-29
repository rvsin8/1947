#!/usr/bin/env python3
"""Run the private browser edition locally. Put this file next to Crossing.html."""
import argparse
import shutil
import threading
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

GAME = Path(__file__).with_name("Crossing.html")


class Screening(BaseHTTPRequestHandler):
    """Serve one specific file on loopback. Never expose a directory listing or other files."""

    def log_message(self, *args):
        pass

    def do_HEAD(self):
        self.page(False)

    def do_GET(self):
        self.page(True)

    def page(self, body):
        if self.headers.get("Host") != "127.0.0.1:%d" % self.server.server_port:
            self.send_error(403)
            return
        if self.path not in ("/", "/Crossing.html"):
            self.send_error(404)
            return
        with GAME.open("rb") as stream:
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(GAME.stat().st_size))
            self.send_header("Cache-Control", "private, no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Cross-Origin-Resource-Policy", "same-origin")
            self.send_header("X-Frame-Options", "DENY")
            self.send_header("Referrer-Policy", "no-referrer")
            self.end_headers()
            if body:
                try:
                    shutil.copyfileobj(stream, self.wfile, 256 * 1024)
                except (ConnectionResetError, ConnectionAbortedError, BrokenPipeError):
                    pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--no-browser", action="store_true", help="Print the game address without opening it")
    options = parser.parse_args()
    if not GAME.is_file() or GAME.is_symlink():
        parser.error("Extract the whole folder first. Keep this file next to Crossing.html.")
    # Browser saves belong to the origin. Keep the address the same between sittings.
    address = ("127.0.0.1", 19470)
    url = "http://%s:%d/" % address
    try:
        server = ThreadingHTTPServer(address, Screening)
    except OSError as error:
        parser.error("Could not start the game. Close any other copy of this launcher and try again. " + str(error))
    with server:
        print("Punjab, 1947   The Crossing\n\n" + url, flush=True)
        print("Keep this window open while playing. Press Ctrl+C here to stop.", flush=True)
        if not options.no_browser:
            threading.Thread(target=webbrowser.open, args=(url,), daemon=True).start()
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
