"""Local development server with a narrowly scoped OPTCG API proxy."""
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from urllib.request import urlopen, Request
from urllib.parse import urlsplit
from pathlib import Path
import os, json
os.chdir(Path(__file__).resolve().parent)
ALLOWED={'allSetCards','allSTCards','allPromoCards','allDonCards'}
class Handler(SimpleHTTPRequestHandler):
    extensions_map={**SimpleHTTPRequestHandler.extensions_map,'.mjs':'text/javascript','.webmanifest':'application/manifest+json'}
    def do_GET(self):
        path=urlsplit(self.path).path
        if not path.startswith('/api/'): return super().do_GET()
        name=path.strip('/').split('/')[-1]
        if name not in ALLOWED: return self.send_error(404)
        try:
            with urlopen(Request('https://www.optcgapi.com/api/'+name+'/',headers={'User-Agent':'GrandLineVault/0.1'}),timeout=45) as r:
                data=r.read(30_000_001)
            if len(data)>30_000_000: raise ValueError('response too large')
            json.loads(data)
            self.send_response(200);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(data)
        except Exception as e: self.send_error(502,'Upstream unavailable')
if __name__=='__main__':
    print('Open http://localhost:8765 in your browser. Ctrl+C to stop.')
    ThreadingHTTPServer(('127.0.0.1',8765),Handler).serve_forever()
