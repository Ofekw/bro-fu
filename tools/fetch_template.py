"""Pull single files out of the 1 GB Godot template archive with HTTP range requests."""
import io, os, sys, urllib.request, zipfile

URL = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
OUT = os.path.join(os.environ["APPDATA"], "Godot", "export_templates", "4.8.stable")

# zipfile only needs an object with read/seek/tell, so this class is a "duck-typed"
# Stream: no interface to declare, just the methods zipfile happens to call.
class Remote(io.RawIOBase):
    def __init__(self, url):
        head = urllib.request.urlopen(urllib.request.Request(url, method="HEAD"))
        self.url, self.size, self.at = head.url, int(head.headers["Content-Length"]), 0
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.at
    def seek(self, offset, whence=0):
        self.at = offset if whence == 0 else (self.at if whence == 1 else self.size) + offset
        return self.at
    def readinto(self, buffer):
        if self.at >= self.size: return 0
        end = min(self.at + len(buffer), self.size) - 1
        request = urllib.request.Request(self.url, headers={"Range": f"bytes={self.at}-{end}"})
        data = urllib.request.urlopen(request).read()
        buffer[:len(data)] = data   # slice assignment copies into the caller's buffer in place
        self.at += len(data)
        return len(data)

# BufferedReader batches zipfile's many tiny reads into 1 MB requests.
archive = zipfile.ZipFile(io.BufferedReader(Remote(URL), 1 << 20))
os.makedirs(OUT, exist_ok=True)
for name in sys.argv[1:]:
    data = archive.read("templates/" + name)
    # "with" is C#'s using block: the file closes when the block ends.
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(data)
    print(name, len(data))
