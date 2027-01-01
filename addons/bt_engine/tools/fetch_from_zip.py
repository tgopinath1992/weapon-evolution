#!/usr/bin/env python3
"""Read a few files out of a large zip on a web server without downloading it all.

  fetch_from_zip.py <url> <output folder> <path in zip>...
Asks for exact byte ranges, because GitHub's server rejects "last N bytes" requests."""
import io, pathlib, sys, urllib.request, zipfile

class WebFile(io.RawIOBase):
    def __init__(self, url):
        with urllib.request.urlopen(urllib.request.Request(url, headers={"Range": "bytes=0-0"}), timeout=60) as r:
            self.url, self.size = r.url, int(r.headers["Content-Range"].split("/")[1])
        self.pos = 0
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.pos
    def seek(self, n, whence=0):
        self.pos = (0, self.pos, self.size)[whence] + n; return self.pos
    def readinto(self, buf):
        if self.pos >= self.size or not len(buf): return 0
        end = min(self.pos + len(buf), self.size) - 1
        with urllib.request.urlopen(urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{end}"}), timeout=300) as r:
            data = r.read()
        buf[:len(data)] = data; self.pos += len(data); return len(data)

url, out = sys.argv[1], pathlib.Path(sys.argv[2])
with zipfile.ZipFile(io.BufferedReader(WebFile(url), 8 << 20)) as z:
    for name in sys.argv[3:]:
        data = z.read(name)   # checks the CRC
        (out / pathlib.PurePosixPath(name).name).write_bytes(data); print(f"{name}: {len(data):,} bytes")
