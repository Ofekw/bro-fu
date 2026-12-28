"""Lets a film from ffmpeg play on PCs whose video chip decodes VP9.

    python tools\\fix_colour.py IN.webm OUT.webm

Windows' VP9 hardware path (Edge, and WebView2 in the Copilot app) gives up with "video decode error" after a
frame or two when a file says "full colour range" but not which transfer curve and primaries it uses. ffmpeg
leaves those two out. This writes them in and changes neither a pixel nor a sound. Clips from capture.py have
them already. plays.py checks the result.
"""
import sys

# WebM is a tree of blocks: an ID, the size of what's inside, then what's inside. These are the IDs that matter here.
SEGMENT, TRACKS, ENTRY, VIDEO, COLOUR = 0x18538067, 0x1654AE6B, 0xAE, 0xE0, 0x55B0
SEEKHEAD, SEEK, SEEKPOS = 0x114D9B74, 0x4DBB, 0x53AC
CUES, CUEPOINT, CUETRACK, CUECLUSTER = 0x1C53BB6B, 0xBB, 0xB7, 0xF1
RANGE, TRANSFER, PRIMARIES = 0x55B9, 0x55BA, 0x55BB
FULL, SRGB, BT709 = 2, 13, 1


def number(data, at, keep):
    """Reads a number whose first byte says how long it is. IDs keep that mark, sizes don't."""
    first, length, mark = data[at], 1, 0x80
    if not first:
        raise ValueError(f"no block starts at byte {at}")  # Without a mark, the loop below would never end.
    while not first & mark:
        mark >>= 1
        length += 1
    value = first if keep else first & (mark - 1)
    for i in range(1, length):
        value = (value << 8) | data[at + i]
    return value, at + length, length


def endless(size, wide):
    """All ones means the writer didn't know the size yet, so the block runs to the end."""
    return size == (1 << (7 * wide)) - 1


def children(data, at, end):
    """Each block's ID, start, where its size starts, bytes of that size, and where its content starts and stops."""
    while at < end:
        start = at
        ident, size_at, _ = number(data, at, True)
        size, body, wide = number(data, size_at, False)
        stop = end if endless(size, wide) else body + size
        yield ident, start, size_at, wide, body, stop  # A lazy sequence, like C#'s "yield return".
        at = stop


def find(data, at, end, ident):
    return next((block for block in children(data, at, end) if block[0] == ident), None)  # FirstOrDefault


def fix(data):
    """Returns the repaired file, or None and why it was left alone."""
    data = bytearray(data)  # bytes can't be changed in place, a bytearray can, like a List<byte>.
    at = segment = find(data, 0, len(data), SEGMENT)
    path = [segment]
    for ident in (TRACKS, ENTRY, VIDEO, COLOUR):
        at = find(data, at[4], at[5], ident)
        if at is None:
            return None, "no colour block in the picture track"
        path.append(at)
    colour = path[-1]
    has = {block[0]: block for block in children(data, colour[4], colour[5])}
    if TRANSFER in has and PRIMARIES in has:
        return None, "already says both"
    if RANGE not in has or data[has[RANGE][5] - 1] != FULL:
        return None, "not full range, plays as it is"
    extra = b"".join(ident.to_bytes(2, "big") + bytes([0x81, value])
                     for ident, value in ((TRANSFER, SRGB), (PRIMARIES, BT709)) if ident not in has)
    grow, cut = len(extra), colour[5]
    # Read before any size changes: with the new sizes but without the new bytes, the blocks behind the tracks aren't where
    # their parents say. list() runs the lazy sequence right here, like C#'s ToList().
    blocks = list(children(data, segment[4], segment[5]))
    # Everything behind the cut moves: the parents' sizes and every saved position have to follow.
    for _, _, size_at, wide, _, _ in path:
        size = number(data, size_at, False)[0]
        if endless(size, wide):
            continue
        size += grow
        if size >= (1 << (7 * wide)) - 1:
            return None, "a size field is too small to grow"
        # Assigning to a slice writes over those bytes in place.
        data[size_at:size_at + wide] = ((1 << (7 * wide)) | size).to_bytes(wide, "big")
    base = segment[4]

    def move(block):
        body, stop = block[4:]
        value = int.from_bytes(data[body:stop], "big")
        if base + value >= cut:
            data[body:stop] = (value + grow).to_bytes(stop - body, "big")

    for ident, _, _, _, body, stop in blocks:
        if ident == SEEKHEAD:
            for seek in children(data, body, stop):
                if seek[0] == SEEK:
                    move(find(data, seek[4], seek[5], SEEKPOS))
        elif ident == CUES:
            for point in children(data, body, stop):
                if point[0] == CUEPOINT:
                    for track in children(data, point[4], point[5]):
                        if track[0] == CUETRACK:
                            move(find(data, track[4], track[5], CUECLUSTER))
    data[cut:cut] = extra  # Assigning to an empty slice inserts there.
    return bytes(data), f"{grow} bytes added"


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)  # A text instead of a number prints it and ends with code 1.
    with open(sys.argv[1], "rb") as file:
        fixed, note = fix(file.read())
    if fixed is None:
        sys.exit(f"left alone: {note}")
    with open(sys.argv[2], "wb") as file:
        file.write(fixed)
    print(f"{sys.argv[2]}: {note}")
