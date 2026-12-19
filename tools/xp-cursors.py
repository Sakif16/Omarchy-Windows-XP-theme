#!/usr/bin/env python3
"""Builds a Linux (Xcursor) cursor theme from Windows .cur files.

    python3 -I tools/xp-cursors.py SOURCE THEME_DIR

SOURCE is a folder of .cur files or a .zip of them, named as in the
"Windows XP Classic Complete Edition" set from rw-designer.com
(default_arrow.cur, default_beam.cur, ...). THEME_DIR is the theme to write,
such as ~/.local/share/icons/WindowsXP. Each cursor is stored at its own size
and at twice that, so it stays sharp on scaled displays.

Only uncompressed (BMP) .cur images are supported; XP's are all BMP.
Python standard library only.
"""
import io
import os
import shutil
import struct
import sys
import zipfile

# .cur name (without default_ and .cur) -> Xcursor names. The first name is
# the file; the rest are symlinks to it. Covers the CSS names, the X11 core
# names and the hashes Qt and GTK look up.
MAP = {
    "arrow": "left_ptr default arrow top_left_arrow left_arrow right_ptr context-menu copy alias "
    "dnd-move dnd-copy dnd-link dnd-none dnd-ask move-arrow 1081e37283d90000800003c07f3ef6bf "
    "6407b0e94181790501fd1e167b474872 3085a0e285430894940527032f8b26df "
    "640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8 "
    "b66166c04f8c3109214a4fbd64a50fc8",
    "helpsel": "help question_arrow whats_this left_ptr_help 5c6cd98b3f3ebcb1f9c7f1c204630408 "
    "d9ce0ab605698f320427677b458ad60b",
    "wait": "progress left_ptr_watch half-busy 3ecb610c1bf2410f44200f48c40d3599 "
    "00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd",
    "busy": "wait watch",
    "cross": "crosshair cross tcross cross_reverse diamond_cross cell plus zoom-in zoom-out",
    "beam": "text xterm ibeam vertical-text",
    "pen": "pencil draft",
    "no": "not-allowed no-drop circle crossed_circle forbidden 03b6e0fcb3499374a867c041f52298f0",
    "size1": "nesw-resize ne-resize sw-resize top_right_corner bottom_left_corner size_bdiag "
    "fcf1c3c7cd4491d801f1e1c78f100000",
    "size2": "nwse-resize nw-resize se-resize top_left_corner bottom_right_corner size_fdiag "
    "c7088f0f3e6c8088236ef8e1e3e70000",
    "size3": "ew-resize e-resize w-resize col-resize left_side right_side sb_h_double_arrow "
    "h_double_arrow size_hor split_h 028006030e0e7ebffc7f7070c0600140 "
    "14fef782d02440884392942c11205230",
    "size4": "ns-resize n-resize s-resize row-resize top_side bottom_side sb_v_double_arrow "
    "v_double_arrow size_ver split_v double_arrow 00008160000006810000408080010102 "
    "2870a09082c103050810ffdffffe0204",
    "move": "move all-scroll fleur size_all grabbing closedhand dnd_no_drop "
    "4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f",
    "up": "up-arrow center_ptr up_arrow sb_up_arrow",
    "pin": "pin location",
    "person": "person",
    "link": "pointer hand hand1 hand2 pointing_hand grab openhand 9d800788f1b08800ae810202380a0822 "
    "e29285e634086352946a0e7090d73106 5aca4d189052212118709018842178c0",
}


def parse_cur(d, name):
    """Returns (width, height, hotspot x, hotspot y, rows of RGBA tuples)."""
    _, kind, _ = struct.unpack_from("<HHH", d, 0)
    if kind != 2:
        raise SystemExit(f"{name}: not a .cur file")
    w, h, _, _, hx, hy, _, off = struct.unpack_from("<BBBBHHII", d, 6)
    w, h = w or 256, h or 256
    if d[off : off + 8] == b"\x89PNG\r\n\x1a\n":
        raise SystemExit(f"{name}: PNG cursors are not supported")
    hsize, _, _, _, bpp = struct.unpack_from("<IiiHH", d, off)
    ncol = struct.unpack_from("<I", d, off + 32)[0] or (1 << bpp if bpp <= 8 else 0)
    p = off + hsize
    pal = [d[p + 4 * i : p + 4 * i + 4] for i in range(ncol)]
    p += 4 * ncol
    xstride = ((w * bpp + 31) // 32) * 4
    astride = ((w + 31) // 32) * 4
    xor = d[p : p + xstride * h]
    andm = d[p + xstride * h : p + xstride * h + astride * h]
    rows = []
    for y in range(h):
        ry = h - 1 - y  # bottom-up
        row = []
        for x in range(w):
            transparent = (andm[ry * astride + x // 8] >> (7 - x % 8)) & 1
            if bpp == 32:
                b, g, r, a = xor[ry * xstride + 4 * x : ry * xstride + 4 * x + 4]
                if a == 0 and not transparent and (r | g | b):
                    a = 255
                row.append((r, g, b, 0 if transparent and a == 0 else a))
                continue
            if bpp == 24:
                b, g, r = xor[ry * xstride + 3 * x : ry * xstride + 3 * x + 3]
                row.append((0, 0, 0, 0) if transparent else (r, g, b, 255))
                continue
            if bpp == 1:
                i = (xor[ry * xstride + x // 8] >> (7 - x % 8)) & 1
            elif bpp == 4:
                i = (xor[ry * xstride + x // 2] >> (4 * (1 - x % 2))) & 15
            elif bpp == 8:
                i = xor[ry * xstride + x]
            else:
                raise SystemExit(f"{name}: {bpp}-bit images are not supported")
            b, g, r, _ = pal[i]
            if transparent:
                # Windows "invert screen" pixels have no Xcursor equivalent: draw them black.
                row.append((0, 0, 0, 0) if (r | g | b) == 0 else (0, 0, 0, 255))
            else:
                row.append((r, g, b, 255))
        rows.append(row)
    return w, h, hx, hy, rows


def scale(img, k):
    w, h, hx, hy, rows = img
    return w * k, h * k, hx * k, hy * k, [[p for p in row for _ in range(k)] for row in rows for _ in range(k)]


def xcursor(images):
    n = len(images)
    pos = 16 + 12 * n
    toc = b""
    chunks = b""
    for w, h, hx, hy, rows in images:
        toc += struct.pack("<III", 0xFFFD0002, w, pos + len(chunks))
        pixels = b"".join(
            struct.pack("<I", (a << 24) | ((r * a // 255) << 16) | ((g * a // 255) << 8) | (b * a // 255))
            for row in rows
            for r, g, b, a in row
        )
        chunks += struct.pack("<IIIIIIIII", 36, 0xFFFD0002, w, 1, w, h, hx, hy, 0) + pixels
    return b"Xcur" + struct.pack("<III", 16, 0x10000, n) + toc + chunks


def read_sources(src):
    """Returns {"arrow": bytes, ...} from a folder or a zip, plus the readme text."""
    files = {}
    if zipfile.is_zipfile(src):
        with zipfile.ZipFile(src) as z:
            for info in z.infolist():
                files[os.path.basename(info.filename).lower()] = z.read(info)
    elif os.path.isdir(src):
        for entry in os.listdir(src):
            path = os.path.join(src, entry)
            if os.path.isfile(path):
                with open(path, "rb") as f:
                    files[entry.lower()] = f.read()
    else:
        raise SystemExit(f"{src}: not a folder or a .zip")
    curs = {}
    for key in MAP:
        data = files.get(f"default_{key}.cur") or files.get(f"{key}.cur")
        if data:
            curs[key] = data
    return curs, files.get("readme.txt")


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    src, theme = sys.argv[1], sys.argv[2]
    curs, readme = read_sources(src)
    if "arrow" not in curs:
        raise SystemExit(f"{src}: no default_arrow.cur found")
    missing = sorted(set(MAP) - set(curs))
    if missing:
        print("xp-cursors: missing, left to the fallback theme: " + ", ".join(missing), file=sys.stderr)

    out = os.path.join(theme, "cursors")
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    for key, data in curs.items():
        first, *aliases = MAP[key].split()
        img = parse_cur(data, f"default_{key}.cur")
        with open(os.path.join(out, first), "wb") as f:
            f.write(xcursor([img, scale(img, 2)]))
        for alias in aliases:
            os.symlink(first, os.path.join(out, alias))
    with open(os.path.join(theme, "index.theme"), "w") as f:
        f.write("[Icon Theme]\nName=WindowsXP\nComment=Windows XP cursors, built by Luna XP for Omarchy\n"
                "Inherits=Adwaita\n")
    if readme:
        with open(os.path.join(theme, "README-license.txt"), "wb") as f:
            f.write(readme)
    print(f"xp-cursors: {len(curs)} cursors written to {theme}")


if __name__ == "__main__":
    main()
