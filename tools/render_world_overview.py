#!/usr/bin/env python3
"""Vẽ bản đồ tổng thể thế giới từ data/world/regions.json: khung vùng (màu theo cấp), bãi quái kèm cấp,
boss/tinh anh, lối đi bộ và cổng dịch chuyển. Xuất SVG (+ PNG qua qlmanage nếu có).
python3 tools/render_world_overview.py <out_dir>"""
import json
import os
import subprocess
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "."
data = json.load(open("data/world/regions.json", encoding="utf-8"))
regions = [r for r in data["regions"] if not r["id"].startswith("dungeon")]
# Vùng dự kiến (chưa có dữ liệu): --plan vẽ thêm khung nét đứt và lối đi mới.
PLANNED = [
    {"id": "rA_mushroom", "name": "Rừng Nấm Phát Quang (dự kiến)", "bounds": [-230, -325, 150, 180], "level_range": [32, 42], "pois": []},
    {"id": "rB_snow", "name": "Đồng Tuyết Gió Bấc (dự kiến)", "bounds": [80, -335, 180, 150], "level_range": [50, 60], "pois": []},
]
PLAN = "--plan" in sys.argv
if PLAN:
    regions = regions + PLANNED

# Lối đi giữa vùng: (từ, tới, poi_đầu, poi_cuối, kiểu)
LINKS_PLAN = [
    ("r0_village", "r1_forest", "village_gate", None, "walk"),
    ("r0_village", "r2_coast", None, None, "walk"),
    ("r2_coast", "r3_swamp", "coast_docks", None, "ferry"),
    ("r3_swamp", "rA_mushroom", None, None, "walk"),
    ("rA_mushroom", "r4_peak", None, None, "walk"),
    ("r4_peak", "rB_snow", None, None, "walk"),
    ("rB_snow", "r5_isles", None, "isles_dock", "ferry"),
    ("r5_isles", "r6_temple", "isles_star_gate", "temple_gate", "portal"),
    ("r6_temple", "r7_highland", "temple_dawn_gate", "highland_gate", "portal"),
]
LINKS = [
    ("r0_village", "r1_forest", "village_gate", None, "walk"),
    ("r0_village", "r2_coast", None, None, "walk"),
    ("r1_forest", "r3_swamp", "swamp_gate", None, "walk"),
    ("r1_forest", "r4_peak", "peak_gate", None, "walk"),
    ("r2_coast", "r5_isles", "coast_ferry", "isles_dock", "ferry"),
    ("r5_isles", "r6_temple", "isles_star_gate", "temple_gate", "portal"),
    ("r6_temple", "r7_highland", "temple_dawn_gate", "highland_gate", "portal"),
]

pois = {}
for r in regions:
    for p in r.get("pois", []):
        pois[p["id"]] = (r["id"], p)

min_x = min(r["bounds"][0] for r in regions) - 30
min_z = min(r["bounds"][1] for r in regions) - 30
max_x = max(r["bounds"][0] + r["bounds"][2] for r in regions) + 30
max_z = max(r["bounds"][1] + r["bounds"][3] for r in regions) + 30
# Khung vuông (qlmanage xuất ảnh vuông, cắt mất phần thừa): nới cạnh ngắn hơn.
span = max(max_x - min_x, max_z - min_z + 60)
cx, cz = (min_x + max_x) / 2, (min_z + max_z) / 2
min_x, max_x = cx - span / 2, cx + span / 2
min_z, max_z = cz - (span - 60) / 2, cz + (span - 60) / 2
S = 2.0  # px / m
W, H = (max_x - min_x) * S, (max_z - min_z) * S


def px(x, z):
    return (x - min_x) * S, (z - min_z) * S


def level_color(level):
    t = max(0.0, min(1.0, level / 100.0))
    stops = [(0.0, (110, 190, 110)), (0.35, (235, 205, 90)), (0.7, (235, 120, 60)), (1.0, (170, 40, 60))]
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return "rgb(%d,%d,%d)" % tuple(int(ca[i] + (cb[i] - ca[i]) * k) for i in range(3))
    return "rgb(170,40,60)"


def center(rid):
    r = next(x for x in regions if x["id"] == rid)
    b = r["bounds"]
    return b[0] + b[2] / 2, b[1] + b[3] / 2


svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W:.0f}" height="{H + 90:.0f}" font-family="Helvetica">',
       f'<rect width="100%" height="100%" fill="#1d1b22"/>']
for r in regions:
    b = r["bounds"]
    lr = r.get("level_range", [1, 3])
    x, y = px(b[0], b[1])
    col = level_color((lr[0] + lr[1]) / 2)
    planned = r["id"].startswith("rA") or r["id"].startswith("rB")
    extra = ' stroke-dasharray="16 10"' if planned else ""
    svg.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{b[2]*S:.0f}" height="{b[3]*S:.0f}" fill="{col}" fill-opacity="{0.12 if planned else 0.28}" stroke="{col}" stroke-width="3" rx="8"{extra}/>')
    svg.append(f'<text x="{x+10:.0f}" y="{y+26:.0f}" fill="#fff" font-size="22" font-weight="bold">{r.get("name", r["id"])}</text>')
    svg.append(f'<text x="{x+10:.0f}" y="{y+50:.0f}" fill="#ddd" font-size="18">{r["id"]} · Lv {lr[0]}–{lr[1]}</text>')
for a, b, pa, pb, kind in (LINKS_PLAN if PLAN else LINKS):
    p1 = pois[pa][1]["pos"] if pa in pois else None
    p2 = pois[pb][1]["pos"] if pb and pb in pois else None
    c1 = (p1[0], p1[2]) if p1 else center(a)
    c2 = (p2[0], p2[2]) if p2 else center(b)
    if kind == "walk" and not p2:
        c2 = center(b)
    x1, y1 = px(*c1)
    x2, y2 = px(*c2)
    dash = "" if kind == "walk" else ' stroke-dasharray="14 10"'
    color = "#ffffff" if kind == "walk" else "#7fe3ff"
    svg.append(f'<line x1="{x1:.0f}" y1="{y1:.0f}" x2="{x2:.0f}" y2="{y2:.0f}" stroke="{color}" stroke-width="4"{dash} opacity="0.85"/>')
for r in regions:
    for p in r.get("pois", []):
        if p.get("type") != "spawn_zone":
            continue
        lv = int(p.get("level", 1))
        x, y = px(p["pos"][0], p["pos"][2])
        rank = p.get("rank", "")
        rad = 11 if rank == "boss" else (8 if rank == "elite" else 6)
        stroke = "#fff" if rank in ("boss", "elite") else "#222"
        svg.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rad}" fill="{level_color(lv)}" stroke="{stroke}" stroke-width="2"/>')
        svg.append(f'<text x="{x+rad+3:.0f}" y="{y+5:.0f}" fill="#fff" font-size="14" font-weight="{"bold" if rank else "normal"}">{lv}{" B" if rank=="boss" else (" E" if rank=="elite" else "")}</text>')
    for p in r.get("pois", []):
        if p.get("type") == "dungeon_gate":
            x, y = px(p["pos"][0], p["pos"][2])
            svg.append(f'<rect x="{x-7:.0f}" y="{y-7:.0f}" width="14" height="14" fill="#b07cff" stroke="#fff" stroke-width="2"/>')
ly = H + 20
svg.append(f'<text x="20" y="{ly+20:.0f}" fill="#fff" font-size="18">● bãi quái (số = cấp, B = boss, E = tinh anh)   ■ cổng hầm   ── đi bộ   - - - thuyền/cổng dịch chuyển   màu: xanh Lv thấp → đỏ Lv cao   1 ô = 1 m × {S:.0f}px</text>')
svg.append("</svg>")
os.makedirs(OUT, exist_ok=True)
path = os.path.join(OUT, "world_overview_plan.svg" if PLAN else "world_overview.svg")
open(path, "w", encoding="utf-8").write("\n".join(svg))
print(path)
try:
    subprocess.run(["qlmanage", "-t", "-s", "2400", "-o", OUT, path], capture_output=True, timeout=60)
    print(path + ".png")
except Exception as e:  # noqa
    print("png skipped", e)
