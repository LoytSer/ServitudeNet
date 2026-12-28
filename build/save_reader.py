# Reads a Skyrim SE 1.6.1170 save (.ess) and reports the string table of its script block - read-only.
# Built 2026-12-20, when saves made after the panel had been opened stopped loading: a string of
# that table longer than 4096 bytes crashes the engine's loader (the crash report's rbx is its
# length). Run it on a save of his to see whether such a string is there.
# Usage: python -I -B -X utf8 build/save_reader.py <save.ess> [--find TEXT] [--long N]
#   --find TEXT   print every string that contains TEXT (index, length, the place)
#   --long N      the length to count from (default 400 - the piece our signature is kept in)
import struct
import sys
import zlib


def lz4_block(src):
    """One LZ4 block as the game writes it (it may end with a 2-byte end mark)."""
    out = bytearray()
    n = len(src)
    p = 0
    while p < n:
        tok = src[p]
        p += 1
        ll = tok >> 4
        if ll == 15:
            while True:
                b = src[p]
                p += 1
                ll += b
                if b != 255:
                    break
        out += src[p:p + ll]
        p += ll
        if p >= n or p + 2 > n:
            break
        off = src[p] | (src[p + 1] << 8)
        p += 2
        ml = (tok & 15) + 4
        if (tok & 15) == 15:
            while True:
                b = src[p]
                p += 1
                ml += b
                if b != 255:
                    break
        start = len(out) - off
        if off == 0 or start < 0:
            if p == n:
                break
            raise ValueError("LZ4: bad offset %d" % off)
        if off >= ml:
            out += out[start:start + ml]
        else:
            for _ in range(ml):
                out.append(out[start])
                start += 1
    return bytes(out)


def u16(b, p):
    return struct.unpack_from("<H", b, p)[0]


def read_save(path):
    """Returns (info, body, base): body = the data after the raw screenshot, base = where the
    location table's offsets are counted from (the place of the two length fields)."""
    raw = open(path, "rb").read()
    if raw[:13] != b"TESV_SAVEGAME":
        raise ValueError("not a Skyrim save")
    info = {"save number": struct.unpack_from("<I", raw, 21)[0]}
    q = 25
    n = u16(raw, q)
    info["name"] = raw[q + 2:q + 2 + n].decode("utf-8", "replace")
    q += 2 + n
    info["level"] = struct.unpack_from("<I", raw, q)[0]
    q += 4
    for name in ("location", "game date", "race"):
        n = u16(raw, q)
        info[name] = raw[q + 2:q + 2 + n].decode("utf-8", "replace")
        q += 2 + n
    q += 2 + 4 + 4 + 8                 # sex, two floats, filetime
    w, h = struct.unpack_from("<II", raw, q)
    q += 8
    comp = u16(raw, q)
    q += 2
    info["screenshot"] = "%dx%d" % (w, h)
    info["compression"] = comp
    if comp == 0:
        return info, raw[q:], q
    q += w * h * (4 if comp == 2 else 3)   # the newer format keeps the screenshot raw, 4 bytes a pixel
    ulen, clen = struct.unpack_from("<II", raw, q)
    base = q
    q += 8
    if comp == 1:
        body = zlib.decompress(raw[q:q + clen])
    elif comp == 2:
        body = lz4_block(raw[q:q + clen])
    else:
        raise ValueError("unknown compression %d" % comp)
    if len(body) != ulen:
        raise ValueError("decoded %d bytes, the header says %d" % (len(body), ulen))
    return info, body, base


def locate(body):
    """(location table, full plugins, light plugins) - the plugin list is found by its first name."""
    i = body.find(b"\x0a\x00Skyrim.esm")
    if i < 1:
        raise ValueError("the plugin list is not where the format says")
    full = body[i - 1]
    p = i
    for _ in range(full):
        p += 2 + u16(body, p)
    light = u16(body, p)
    p += 2
    for _ in range(light):
        p += 2 + u16(body, p)
    return struct.unpack_from("<10I", body, p), full, light


def script_block(body, fl, base):
    """The bytes of the script block: type 1001 in this version (1008 in the older ones)."""
    p = fl[5] - base
    found = None
    kinds = []
    for _ in range(fl[8] + 1):
        t, sz = struct.unpack_from("<II", body, p)
        kinds.append("%d:%d" % (t, sz))
        if t in (1001, 1008) and sz > 100000:
            found = body[p + 8:p + 8 + sz]
        p += 8 + sz
    return found, kinds


def strings_of(data):
    """[bytes] - the string table of the script block (u32 count after a u16 header)."""
    cnt = struct.unpack_from("<I", data, 2)[0]
    out = []
    p = 6
    for _ in range(cnt):
        n = u16(data, p)
        out.append(data[p + 2:p + 2 + n])
        p += 2 + n
    return out


def main(argv):
    if not argv or argv[0].startswith("-"):
        print(__doc__)
        return 2
    path = argv[0]
    find = argv[argv.index("--find") + 1].encode("utf-8") if "--find" in argv else None
    limit = int(argv[argv.index("--long") + 1]) if "--long" in argv else 400
    info, body, base = read_save(path)
    fl, full, light = locate(body)
    print("save %d, %s, level %d, at %s, game date %s, screenshot %s, compression %d" % (
        info["save number"], info["name"], info["level"], info["location"], info["game date"], info["screenshot"], info["compression"]))
    print("plugins %d full + %d light; change forms %d; blocks: %s" % (full, light, fl[9], " ".join(script_block(body, fl, base)[1])))
    blk, _ = script_block(body, fl, base)
    if blk is None:
        print("no script block found")
        return 1
    st = strings_of(blk)
    longest = max(range(len(st)), key=lambda k: len(st[k])) if st else -1
    print("script block %d bytes; strings %d; the longest %d signs (index %d)" % (
        len(blk), len(st), len(st[longest]) if st else 0, longest))
    big = [(k, len(s)) for k, s in enumerate(st) if len(s) >= limit]
    print("strings of %d signs or more: %d" % (limit, len(big)))
    for k, n in big[:12]:
        print("  index %d, %d signs: %r" % (k, n, st[k][:90].decode("utf-8", "replace")))
    if find:
        for k, s in enumerate(st):
            if find in s:
                at = s.find(find)
                print("  FOUND in index %d (%d signs) at %d: %r" % (
                    k, len(s), at, s[max(0, at - 60):at + 60].decode("utf-8", "replace")))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
