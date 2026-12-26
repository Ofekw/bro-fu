"""Saves pictures as JPEGs of under 1 MB, for people and agents to open.

    python tools\\jpeg.py C:\\shots\\menu.png C:\\shots\\tour\\*.png

Each lands beside its original, under the same name. The app keeps every picture an agent opens in memory,
and a JPEG is a fraction of the size of a PNG. Windows does the drawing (GDI+), so there's nothing to install.
"""
import argparse
import contextlib
import ctypes
import functools
import glob
import shutil
import uuid
from pathlib import Path

MOST = 1_000_000  # Bytes. The underscores only make it easier to read.
QUALITIES = (85, 75, 65, 50)
# bytes_le puts a GUID in memory the way Windows does.
ENCODER = uuid.UUID("557cf401-1a04-11d3-9a73-0000f81ef32e").bytes_le
QUALITY = uuid.UUID("1d5be4b5-fa4a-452d-9cdd-5db35105e7eb").bytes_le


# ctypes calls a DLL without a wrapper, like P/Invoke. These classes are its structs, with _fields_ for the layout.
class Start(ctypes.Structure):
    _fields_ = [("version", ctypes.c_uint32), ("log", ctypes.c_void_p), ("quiet", ctypes.c_int), ("bare", ctypes.c_int)]


class Setting(ctypes.Structure):
    _fields_ = [("name", ctypes.c_char * 16), ("count", ctypes.c_uint32), ("type", ctypes.c_uint32),
                ("value", ctypes.c_void_p)]


class Settings(ctypes.Structure):
    _fields_ = [("count", ctypes.c_uint32), ("first", Setting)]


@functools.cache  # The body runs once and later calls get the same answer, like Lazy<T>.
def windows():
    library = ctypes.WinDLL("gdiplus")
    token = ctypes.c_size_t()
    check(library.GdiplusStartup(ctypes.byref(token), ctypes.byref(Start(version=1)), None))
    return library


def check(status):
    if status:
        raise OSError(f"Windows couldn't do that with the picture (GDI+ status {status}).")


@contextlib.contextmanager  # Makes a generator usable in `with`: what follows `yield` runs at the end, like Dispose.
def opened(path):
    picture = ctypes.c_void_p()
    try:
        check(windows().GdipLoadImageFromFile(str(path), ctypes.byref(picture)))
    except OSError as problem:
        raise OSError(f"{path} isn't a picture that Windows can read.") from problem
    try:
        yield picture
    finally:
        windows().GdipDisposeImage(picture)


def size(path):
    """A picture's width and height, such as "1280x720"."""
    width, height = ctypes.c_uint(), ctypes.c_uint()
    with opened(path) as picture:
        check(windows().GdipGetImageWidth(picture, ctypes.byref(width)))
        check(windows().GdipGetImageHeight(picture, ctypes.byref(height)))
    return f"{width.value}x{height.value}"


def step(source):
    """How rough a JPEG is: the first number in its table of step sizes, which starts five bytes after FF DB.
    Quality 85 has 5 there, 75 has 8 and 50 has 16."""
    data = Path(source).read_bytes()
    return data[data.index(b"\xff\xdb") + 5]


def save(pairs):
    """Writes pictures as JPEGs, given as (source, target) paths. If one of them would be over the limit or is rougher
    than the others already, all get as rough, so that none of them looks worse than another."""
    given = [step(source) for source, _ in pairs if source.suffix.lower() == ".jpg"]
    # A set drops what's in it twice, so this asks whether all of them are JPEGs and equally rough.
    alike = len(given) == len(pairs) and len(set(given)) == 1
    if alike and all(source.stat().st_size <= MOST for source, _ in pairs):
        for source, target in pairs:
            shutil.copyfile(source, target)
        return
    roughest = max(given, default=0)
    # `or` gives the right side if the list on the left is empty, like ?? does for null. [-1:] is a list of the last one.
    for quality in [q for q in QUALITIES if round((100 - q) * 0.32) >= roughest] or QUALITIES[-1:]:
        for source, target in pairs:
            write(source, target, quality)
        if all(target.stat().st_size <= MOST for _, target in pairs):
            break


def write(source, target, quality):
    value = ctypes.c_uint32(quality)
    # Type 4 is a 32-bit number. Windows gets the address of the value, not the value.
    wish = Settings(1, Setting(QUALITY, 1, 4, ctypes.addressof(value)))
    with opened(source) as picture:
        check(windows().GdipSaveImageToFile(picture, str(target), ENCODER, ctypes.byref(wish)))


def main():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    parser.add_argument("pictures", nargs="+", help="PNG files; * and ? work")
    for pattern in parser.parse_args().pictures:
        # PowerShell doesn't fill in wildcards for programs, so Python does.
        paths = [Path(name) for name in sorted(glob.glob(pattern))]
        if not paths:
            print(f"warning: there is no {pattern}")
        for path in paths:
            target = path.with_suffix(".jpg")
            if target != path:
                save([(path, target)])
                print(f"{target} ({target.stat().st_size // 1000} kB)")  # // divides and rounds down.


if __name__ == "__main__":
    main()
