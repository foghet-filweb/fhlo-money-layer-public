#!/usr/bin/env python3
"""tools/top-up-node.py PORT DEPTH TOKENS SECONDS -- a throwaway fake JSON-RPC node.

On 127.0.0.1:PORT it answers balanceOf(address) with TOKENS whole tokens and every other eth_call with
DEPTH, and EXITS BY ITSELF after SECONDS, so nothing ever has to be killed.  Used by
ted/deposit-credit-proof: a re-deposit or a top-up DEPTH blocks deep, then what W1 holds.
"""
import http.server, sys, time

port, depth, tokens, secs = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4])


class N(http.server.BaseHTTPRequestHandler):
    def do_POST(s):
        ask = s.rfile.read(int(s.headers.get('content-length') or 0)).lower()
        word = tokens * 10**18 if b'0x70a08231' in ask else depth
        body = ('{"jsonrpc":"2.0","id":1,"result":"0x%064x"}' % word).encode()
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
