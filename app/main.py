"""API de notes : POST /notes ajoute une note, GET /notes?q=mot cherche, GET /healthz répond ok."""

import json
import signal
import sqlite3
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

MAX_BODY = 4096

db = sqlite3.connect(":memory:", check_same_thread=False)
db.execute("CREATE TABLE notes (id INTEGER PRIMARY KEY, text TEXT NOT NULL)")


def search(query: str) -> list[dict]:
    rows = db.execute("SELECT id, text FROM notes WHERE text LIKE ? ORDER BY id", (f"%{query}%",))
    return [{"id": id_, "text": text} for id_, text in rows]


def add(text: str) -> dict:
    with db:
        cursor = db.execute("INSERT INTO notes (text) VALUES (?)", (text,))
    return {"id": cursor.lastrowid, "text": text}


class Handler(BaseHTTPRequestHandler):
    def reply(self, status: int, body: dict | list) -> None:
        payload = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_GET(self) -> None:
        url = urlparse(self.path)
        if url.path == "/healthz":
            return self.reply(200, {"status": "ok"})
        if url.path == "/notes":
            return self.reply(200, search(parse_qs(url.query).get("q", [""])[0]))
        self.reply(404, {"error": "not found"})

    def do_POST(self) -> None:
        if self.path != "/notes":
            return self.reply(404, {"error": "not found"})
        try:
            length = int(self.headers.get("Content-Length", 0))
            if not 0 < length <= MAX_BODY:
                raise ValueError("invalid length")
            text = json.loads(self.rfile.read(length))["text"]
            if not isinstance(text, str) or not text.strip():
                raise ValueError("empty text")
        except (ValueError, KeyError, TypeError):
            return self.reply(400, {"error": f'expected {{"text": "..."}} of at most {MAX_BODY} bytes'})
        self.reply(201, add(text))


if __name__ == "__main__":
    # Le PID 1 d'un conteneur ignore SIGTERM par défaut : sans ce gestionnaire, chaque arrêt dure 30 s.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
