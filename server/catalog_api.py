"""Repeatable HTTP API for the Kinolenta pagination demo."""

import argparse
import json
import math
import threading
import time
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

PAGE_SIZE = 8


def make_handler(movies, delay, fail_page_once):
    page_count = math.ceil(len(movies) / PAGE_SIZE)
    failed = False
    lock = threading.Lock()

    class CatalogHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            nonlocal failed
            route = urlsplit(self.path)
            if route.path != "/movies":
                self.send_json(HTTPStatus.NOT_FOUND, {"error": "Unknown route"})
                return

            values = parse_qs(route.query, keep_blank_values=True).get("page", [])
            try:
                if len(values) != 1:
                    raise ValueError
                page = int(values[0])
                if page < 1:
                    raise ValueError
            except ValueError:
                self.send_json(HTTPStatus.BAD_REQUEST, {"error": "Expected a positive page number"})
                return

            if page > page_count:
                self.send_json(HTTPStatus.NOT_FOUND, {"error": "Page does not exist"})
                return

            time.sleep(delay)
            with lock:
                demo_failure = page == fail_page_once and not failed
                if demo_failure:
                    failed = True

            if demo_failure:
                self.send_json(HTTPStatus.SERVICE_UNAVAILABLE, {"error": "Temporary demo failure"})
                return

            start = (page - 1) * PAGE_SIZE
            self.send_json(HTTPStatus.OK, {
                "page": page,
                "nextPage": page + 1 if page < page_count else None,
                "movies": movies[start:start + PAGE_SIZE],
            })

        def send_json(self, status, payload):
            body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            try:
                self.wfile.write(body)
            except (BrokenPipeError, ConnectionResetError):
                # The client may leave the screen or time out during the demo.
                pass

    return CatalogHandler


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8000)
    parser.add_argument("--delay-ms", type=int, default=450)
    parser.add_argument("--fail-page-once", type=int)
    args = parser.parse_args()
    if args.delay_ms < 0:
        parser.error("--delay-ms must be zero or positive")

    movies = json.loads(Path(__file__).with_name("movies.json").read_text(encoding="utf-8"))
    handler = make_handler(movies, args.delay_ms / 1000, args.fail_page_once)
    with ThreadingHTTPServer((args.host, args.port), handler) as server:
        print(f"Кинолента API: http://{args.host}:{server.server_port}/movies?page=1", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
