#!/usr/bin/env python3
"""Chuyển game sang một bản phát hành khác bằng MỘT lệnh.

    py -I -X utf8 tools/set_release.py                 xem đang ở bản nào
    py -I -X utf8 tools/set_release.py 1.1             chuyển sang bản 1.1
    py -I -X utf8 tools/set_release.py 1.0 --patch 1   bản vá 1.0.1 (cùng nội dung, chỉ sửa lỗi)
    ... --season-start 2027-03-01                      ngày mở bán của bản có Mùa đầu tiên → mùa chứa ngày đó là "Mùa 1"
    ... --dry-run                                      chỉ in ra, không ghi file

Sửa đúng 3 file: data/release.json ("active", "season_one"), export_presets.cfg (gói loại vùng chưa ra, số phiên bản,
số build tự tăng 1) và dòng config/version trong project.godot. Chạy xong thì chạy tools/release_gate_test.gd rồi mới xuất gói."""
import argparse, datetime, json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RELEASE = ROOT / "data/release.json"
PRESETS = ROOT / "export_presets.cfg"
PROJECT = ROOT / "project.godot"
EPOCH = 1767225600          # 2026-01-01 UTC, khớp season_pass.gd và backend/src/season.js
SEASON_SECONDS = 30 * 86400


def read(path):
    return path.read_bytes().decode("utf-8")


def region_patterns(region):
    name = region.split("_", 1)[1]
    return [f"world/regions/{region}/*", f"prototype/world/regions/{region}_builder.gd", f"assets/custom/environment/{name}/*"]


def opened(config, target):
    """Cộng dồn từ bản đầu tới bản target."""
    out = {"regions": [], "features": []}
    for v in config["versions"]:
        for key in out:
            out[key] += v.get(key, [])
        if v["id"] == target:
            return out
    return None


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("version", nargs="?")
    ap.add_argument("--patch", type=int, default=0)
    ap.add_argument("--season-start")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    raw, presets = read(RELEASE), read(PRESETS)
    config = json.loads(raw)
    names = [v["id"] for v in config["versions"]]
    if not a.version:
        print("Đang ở bản", config["active"], "| các bản:", ", ".join(names))
        return 0
    now_open = opened(config, a.version)
    if now_open is None:
        print("Không có bản", a.version, "| các bản:", ", ".join(names))
        return 1

    raw = re.sub(r'("active":\s*")[^"]*', lambda m: m[1] + a.version, raw, count=1)
    if "season" in now_open["features"] and (a.season_start or not config.get("season_one")):
        day = datetime.date.fromisoformat(a.season_start) if a.season_start else datetime.datetime.now(datetime.timezone.utc).date()
        unix = int(datetime.datetime(day.year, day.month, day.day, tzinfo=datetime.timezone.utc).timestamp())
        index = (unix - EPOCH) // SEASON_SECONDS
        raw = re.sub(r'"season_one":\s*\d+', f'"season_one": {index}', raw, count=1)
        first = datetime.datetime.fromtimestamp(EPOCH + index * SEASON_SECONDS, datetime.timezone.utc).date()
        print(f"Mùa 1 = mùa chứa ngày {day} (bắt đầu {first}, dài 30 ngày)")

    every = [r for v in config["versions"] for r in v.get("regions", []) if r != "r0_village"]
    closed = [r for r in sorted(every) if r not in now_open["regions"]]
    ours = {p for r in every for p in region_patterns(r)}

    def fix_filter(m):
        kept = [p.strip() for p in m[2].split(",") if p.strip() and p.strip() not in ours]
        return m[1] + ", ".join(kept + [p for r in closed for p in region_patterns(r)]) + '"'

    presets = re.sub(r'(exclude_filter=")([^"]*)"', fix_filter, presets)
    full = f"{a.version}.{a.patch}"
    presets = re.sub(r'((?:application/short_version|version/name)=")[^"]*', lambda m: m[1] + full, presets)
    builds = [int(b) for b in re.findall(r'(?:application/version="|version/code=)(\d+)', presets)]
    build = max(builds) + 1
    presets = re.sub(r'(application/version="|version/code=)\d+', lambda m: m[1] + str(build), presets)

    json.loads(raw)
    print(f"Bản {config['active']} → {a.version} | số phiên bản {full} | build {build}")
    print("Vùng loại khỏi gói:", ", ".join(closed) or "không có")
    if a.dry_run:
        print("(chạy thử, chưa ghi file)")
        return 0
    RELEASE.write_bytes(raw.encode("utf-8"))
    PRESETS.write_bytes(presets.encode("utf-8"))
    project = re.sub(r'(config/version=")[^"]*', lambda m: m[1] + full, read(PROJECT), count=1)
    PROJECT.write_bytes(project.encode("utf-8"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
