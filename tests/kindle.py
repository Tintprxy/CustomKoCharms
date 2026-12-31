"""Run with python tests/kindle.py /path/to/extracted/koreader on a QEMU host."""
import hashlib
import json
import pathlib
import ssl
import subprocess
import sys
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer

root = pathlib.Path(__file__).resolve().parents[1]
koreader = pathlib.Path(sys.argv[1]).resolve()
payload = b'test package'
requests = []


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        requests.append(self.path)
        if self.path.endswith('/latest'):
            data = json.dumps(dict(tag_name='v1.1.2', body='Bookshelf: 6.0.2',
                assets=[dict(name='CustomKoCharms.zip', size=len(payload), id=42,
                    digest='sha256:'+hashlib.sha256(payload).hexdigest())])).encode()
        elif self.path.endswith('/assets/42'):
            self.send_response(302)
            self.send_header('Location', 'https://release-assets.githubusercontent.com/package')
            self.end_headers()
            return
        else:
            data = payload
        self.send_response(200)
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)


for case in ['wrong','untrusted','valid']:
    with tempfile.TemporaryDirectory() as tmp, HTTPServer(('127.0.0.1',0), Handler) as server:
        requests.clear()
        cert = tmp+'/cert.pem'
        key = tmp+'/key.pem'
        san = 'DNS:invalid.example' if case=='wrong' else 'DNS:api.github.com,DNS:*.githubusercontent.com'
        subprocess.run(['openssl','req','-newkey','rsa:2048','-nodes','-x509','-days','1',
            '-subj','/CN=invalid.example','-addext','subjectAltName='+san,
            '-keyout',key,'-out',cert],check=True,stderr=subprocess.DEVNULL)
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(cert,key)
        server.socket = ctx.wrap_socket(server.socket,server_side=True)
        threading.Thread(target=server.serve_forever,daemon=True).start()
        subprocess.run(['qemu-arm','-L',sys.argv[2] if len(sys.argv)>2 else '/usr/arm-linux-gnueabihf','-E','LD_LIBRARY_PATH=./libs',
            './luajit',root/'tests/kindle.lua',root,str(server.server_port),cert,case],
            cwd=koreader,check=True,timeout=30)
        server.shutdown()
        assert len(requests)==(3 if case=='valid' else 0),requests
