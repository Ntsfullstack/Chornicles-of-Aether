#!/usr/bin/env python3
"""Thống kê dung lượng một file .pck Godot 4 theo thư mục nguồn / loại file.
py -I tools/pck_report.py <file.pck> [top_n]"""
import struct, sys, os, re
from collections import defaultdict


def read_entries(path):
    with open(path, "rb") as f:
        data = f.read(1 << 20)
        assert data[:4] == b"GDPC", "không phải PCK"
        version, major, minor, patch, flags, file_base = struct.unpack_from("<IIIIIQ", data, 4)
        pos = 4 + 4 * 5 + 8
        dir_offset = None
        if version >= 3:
            dir_offset, = struct.unpack_from("<Q", data, pos)
            pos += 8
        pos += 16 * 4
        if dir_offset is not None:
            f.seek(dir_offset)
            data = f.read()
            pos = 0
        count, = struct.unpack_from("<I", data, pos)
        pos += 4
        out = []
        for _ in range(count):
            n, = struct.unpack_from("<I", data, pos)
            pos += 4
            name = data[pos:pos + n].rstrip(b"\0").decode("utf-8", "replace")
            pos += n
            off, size = struct.unpack_from("<QQ", data, pos)
            pos += 16 + 16 + 4
            out.append((name, size))
        return out


def source_of(name, remap):
    """.godot/imported/<file>-<md5>.<ext> -> nguồn (qua bảng .import trong pck nếu có)."""
    return remap.get(name, name)


def main():
    pck = sys.argv[1]
    top = int(sys.argv[2]) if len(sys.argv) > 2 else 25
    entries = read_entries(pck)
    total = sum(s for _, s in entries)
    # Gán file imported về thư mục nguồn bằng tên file gốc (phần trước -<md5>).
    imported = defaultdict(int)
    by_src_name = defaultdict(list)
    for name, _ in entries:
        if name.endswith(".import") or name.endswith(".remap"):
            by_src_name[os.path.basename(name[:-7] if name.endswith(".import") else name[:-6])].append(os.path.dirname(name))
    by_dir = defaultdict(int)
    by_ext = defaultdict(int)
    for name, size in entries:
        p = name.replace("res://", "")
        m = re.match(r"\.godot/imported/(.+)-[0-9a-f]{32}\.([\w.]+)$", p)
        if m:
            base = m.group(1)
            by_ext["imported ." + m.group(2)] += size
            dirs = by_src_name.get(base, [])
            d = dirs[0].replace("res://", "") if dirs else "(?)"
        else:
            by_ext[os.path.splitext(p)[1] or p] += size
            d = os.path.dirname(p)
        parts = d.split("/")
        by_dir["/".join(parts[:3])] += size
    mb = lambda n: n / 1048576
    print("files %d total %.1f MB" % (len(entries), mb(total)))
    print("\n-- theo loại --")
    for k, v in sorted(by_ext.items(), key=lambda kv: -kv[1])[:12]:
        print("%8.1f MB  %s" % (mb(v), k))
    print("\n-- theo thư mục --")
    for k, v in sorted(by_dir.items(), key=lambda kv: -kv[1])[:top]:
        print("%8.1f MB  %s" % (mb(v), k))


if __name__ == "__main__":
    main()
