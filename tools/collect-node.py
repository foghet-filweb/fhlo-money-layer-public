#!/usr/bin/env python3
"""tools/collect-node.py PORT WORD SECONDS -- a throwaway fake JSON-RPC node.

Answers every POST with one 32-byte word (WORD, decimal) as an eth_call
result, on 127.0.0.1:PORT, and EXITS BY ITSELF after SECONDS -- so nothing
ever has to be killed.  Used by ted/lot-collect-proof (red-team finding 10):
one node that says collected() is true (1), one that says false (0).
"""
import http.server, socket, sys, time

port, word, secs = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3])
body = ('{"jsonrpc":"2.0","id":1,"result":"0x%064x"}' % word).encode()


class N(http.server.BaseHTTPRequestHandler):
    def do_POST(s):
        n = int(s.headers.get('content-length') or 0)
        s.rfile.read(n)
        s.send_response(200)
        s.send_header('content-type', 'application/json')
        s.send_header('content-length', str(len(body)))
        s.end_headers()
        s.wfile.write(body)

    def log_message(s, *a):
        pass


srv = http.server.HTTPServer(('127.0.0.1', port), N)
srv.timeout = 1
end = time.time() + secs
while time.time() < end:
    srv.handle_request()
srv.server_close()
