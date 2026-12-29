#!/usr/bin/env python3
"""tools/stub-relay.py: a throwaway relay for tools/bar-rig.sh, 127.0.0.1 only.

  POST /verify   -> 200 {"ok": true}            every sealed bid is valid
  POST /collect  -> 400 {"reason": "..."}       the winner never pays
  GET  /health   -> 200 {"match": true}
It holds no key and moves nothing; it exits by itself after the given seconds.
usage: stub-relay.py PORT SECONDS
"""
import json, sys, threading, os
from http.server import BaseHTTPRequestHandler, HTTPServer

class H(BaseHTTPRequestHandler):
    def _send(self, code, obj):
        b = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(b)))
        self.end_headers()
        self.wfile.write(b)
    def do_POST(self):
        n = int(self.headers.get('Content-Length') or 0)
        self.rfile.read(n)
        if self.path == '/verify':
            self._send(200, {"ok": True})
        elif self.path == '/collect':
            self._send(400, {"reason": "stub relay: the winner did not pay"})
        else:
            self._send(404, {"reason": "no such path"})
    def do_GET(self):
        if self.path == '/health':
            self._send(200, {"match": True})
        else:
            self._send(404, {"reason": "no such path"})
    def log_message(self, fmt, *a):
        sys.stdout.write("stub-relay: %s %s\n" % (self.command, self.path)); sys.stdout.flush()

port, secs = int(sys.argv[1]), int(sys.argv[2])
srv = HTTPServer(('127.0.0.1', port), H)
threading.Timer(secs, lambda: os._exit(0)).start()
print("stub-relay on 127.0.0.1:%d for %d s" % (port, secs)); sys.stdout.flush()
srv.serve_forever()
