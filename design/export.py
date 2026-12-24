#!/usr/bin/python3
"""Serves this folder on this computer only, and saves the pictures export.html makes into screen/assets.
Run it, then open http://127.0.0.1:8931/export.html. It stops once all four are saved."""
import http.server, pathlib, sys
here = pathlib.Path(__file__).resolve().parent
out, want = here.parent / 'screen/assets', {'bowl.png', 'gold.png', 'shine.png', 'when.png'}
done = set()
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a): super().__init__(*a, directory=str(here))
    def do_POST(self):
        n = self.path.strip('/')
        if n not in want: return self.send_error(404)
        (out / n).write_bytes(self.rfile.read(int(self.headers['Content-Length'])))
        done.add(n); self.send_response(204); self.end_headers()
s = http.server.HTTPServer(('127.0.0.1', 8931), H); s.timeout = 120
while done != want:
    n = len(done); s.handle_request()
print('saved', *sorted(done))
