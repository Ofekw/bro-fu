"""Lets a WebM play on PCs whose video chip decodes VP9.

Windows' VP9 hardware path (Edge, and WebView2 in the Copilot app) gives up with "video decode error" after
a frame or two when a file says "full colour range" but not which transfer curve and primaries it uses.
ffmpeg leaves those two out. This adds them, and changes neither a pixel nor a sound.

    python fix_colour.py IN.webm OUT.webm [transfer=13] [primaries=1]
"""
import sys

SEGMENT, TRACKS, ENTRY, VIDEO, COLOUR = 0x18538067, 0x1654AE6B, 0xAE, 0xE0, 0x55B0
SEEKHEAD, SEEK, SEEKPOS = 0x114D9B74, 0x4DBB, 0x53AC
CUES, CUEPOINT, CUETRACK, CUECLUSTER = 0x1C53BB6B, 0xBB, 0xB7, 0xF1
RANGE, TRANSFER, PRIMARIES = 0x55B9, 0x55BA, 0x55BB


def number(data, at, keep):
    first, length, mark = data[at], 1, 0x80
    while not first & mark:
        mark >>= 1
        length += 1
    value = first if keep else first & (mark - 1)
    for i in range(1, length):
        value = (value << 8) | data[at + i]
    return value, at + length, length


def children(data, at, end):
    """(id, where it starts, where its size starts, bytes of the size, where its content starts and ends)"""
    while at < end:
        start = at
        ident, size_at, _ = number(data, at, True)
        size, body, wide = number(data, size_at, False)
        stop = end if size == (1 << (7 * wide)) - 1 else body + size
        yield ident, start, size_at, wide, body, stop
        at = stop


def find(data, at, end, ident):
    return next((c for c in children(data, at, end) if c[0] == ident), None)


def fix(data, transfer=13, primaries=1):
    data = bytearray(data)
    segment = find(data, 0, len(data), SEGMENT)
    path, at = [segment], segment
    for ident in (TRACKS, ENTRY, VIDEO, COLOUR):
        at = find(data, at[4], at[5], ident)
        if at is None:
            return None, "no colour block in the picture track"
        path.append(at)
    colour = path[-1]
    has = {c[0]: c for c in children(data, colour[4], colour[5])}
    if TRANSFER in has and PRIMARIES in has:
        return None, "already says both"
    if RANGE not in has or data[has[RANGE][5] - 1] != 2:
        return None, "not full range, plays as it is"
    extra = b"".join(bytes([0x55, low, 0x81, value]) for low, ident, value in
                     ((0xBA, TRANSFER, transfer), (0xBB, PRIMARIES, primaries)) if ident not in has)
    grow, cut = len(extra), colour[5]
    # Everything behind the cut moves: the parents' sizes and every saved position have to follow.
    for _, _, size_at, wide, body, stop in path:
        size = number(data, size_at, False)[0]
        if size == (1 << (7 * wide)) - 1:
            continue
        size += grow
        if size >= (1 << (7 * wide)) - 1:
            return None, "a size field is too small to grow"
        data[size_at:size_at + wide] = ((1 << (7 * wide)) | size).to_bytes(wide, "big")
    base = segment[4]

    def move(body, stop):
        value = int.from_bytes(data[body:stop], "big")
        if base + value >= cut:
            data[body:stop] = (value + grow).to_bytes(stop - body, "big")

    for ident, _, _, _, body, stop in list(children(data, segment[4], segment[5])):
        if ident == SEEKHEAD:
            for seek in children(data, body, stop):
                if seek[0] == SEEK:
                    pos = find(data, seek[4], seek[5], SEEKPOS)
                    move(pos[4], pos[5])
        elif ident == CUES:
            for point in children(data, body, stop):
                if point[0] == CUEPOINT:
                    for track in children(data, point[4], point[5]):
                        if track[0] == CUETRACK:
                            pos = find(data, track[4], track[5], CUECLUSTER)
                            move(pos[4], pos[5])
    data[cut:cut] = extra
    return bytes(data), f"{grow} bytes added"


if __name__ == "__main__":
    source, target = sys.argv[1:3]
    out, note = fix(open(source, "rb").read(), *map(int, sys.argv[3:5]))
    if out is None:
        sys.exit(f"left alone: {note}")
    open(target, "wb").write(out)
    print(f"{target}: {note}")
