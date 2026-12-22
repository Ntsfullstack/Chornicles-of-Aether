#!/usr/bin/env python3
"""Kiểm kê asset đang dùng / thừa dưới assets/.

py -I tools/audit_used_assets.py [--out <dir>] [--write-exclude]

Bảo thủ (thà giữ nhầm còn hơn loại nhầm):
- Mọi chuỗi "res://assets/..." trong *.gd, *.tscn, *.tres, *.json, *.gdshader, *.cfg, project.godot đều được
  xét: khớp đúng một file -> dùng; không khớp -> coi là TIỀN TỐ (ghép chuỗi động DIR + name) -> mọi file có
  đường dẫn bắt đầu bằng nó đều "dùng". Chuỗi có %s/%d/{…} -> đổi thành ký tự đại diện.
- Chuỗi "assets/..." không có res:// (công cụ, JSON) cũng xét như trên.
- Phụ thuộc bắc cầu: .gltf -> buffers/images (uri), .tscn/.tres -> ext_resource path, .gdshader -> #include /
  preload, .import -> _subresources save_to_file path, .mtl/.obj -> map_Kd / mtllib.
- Tên file trần (không thư mục) xuất hiện trong dữ liệu (ví dụ "Characters_Henry.gltf" ghép với hằng thư mục)
  đều được giữ ở MỌI thư mục có file trùng tên.
Kết quả: <out>/asset_audit.json + asset_audit.md (bảng theo thư mục), và với --write-exclude:
<out>/export_exclude.txt (mẫu loại khỏi export theo thư mục con thừa hoàn toàn + file lẻ).
"""
import bisect, json, os, re, sys, fnmatch
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = "assets"
SCAN_EXT = {".gd", ".tscn", ".tres", ".json", ".gdshader", ".gdshaderinc", ".cfg", ".godot"}
SKIP_DIRS = {".godot", ".git", "build", "output", ".plans", "docs", "node_modules"}
# Thư mục chỉ là công cụ/nguồn (không vào game) — chuỗi trong đó không tính là tham chiếu runtime.
TOOL_DIRS = ("tools/",)
STR = re.compile(r'"((?:res://)?assets/[^"\n]*)"|\'((?:res://)?assets/[^\'\n]*)\'')
# Gốc thư mục chỉ dùng để nối với mảnh đường dẫn tương đối ("Bread/Loaf/Loaf_01", "Coins/%s/%s_%02d.glb"):
# đã kiểm tay (prototype/world/item_models.gd, prototype/rpg/food_treasure.gd) — chỉ giữ file khớp mảnh.
WEAK_PREFIXES = ("assets/food/", "assets/treasure/")
FRAG = re.compile(r'"([A-Za-z][\w%]*(?:/[\w%.-]+)+)"')
BARE = re.compile(r'"([^"/\\\n]{2,120}\.(?:gltf|glb|png|jpg|jpeg|webp|ogg|wav|mp3|tscn|tres|obj|fbx|ttf|otf))"', re.I)


def rel(p):
    return p.replace("\\", "/")


def walk(base, skip=SKIP_DIRS):
    for d, dirs, files in os.walk(os.path.join(ROOT, base)):
        dirs[:] = [x for x in dirs if x not in skip]
        for f in files:
            yield rel(os.path.relpath(os.path.join(d, f), ROOT))


def is_payload(path):
    return not path.endswith((".import", ".uid")) and not os.path.basename(path).startswith(".")


def read(path):
    try:
        with open(os.path.join(ROOT, path), encoding="utf-8", errors="ignore") as fh:
            return fh.read()
    except OSError:
        return ""


def main():
    args = sys.argv[1:]
    out = args[args.index("--out") + 1] if "--out" in args else os.path.join(ROOT, "output", "asset_audit")
    os.makedirs(out, exist_ok=True)
    files = sorted(p for p in walk(ASSETS) if is_payload(p))
    fileset = set(files)
    by_name = defaultdict(list)
    for p in files:
        by_name[os.path.basename(p).lower()].append(p)
    size = {p: os.path.getsize(os.path.join(ROOT, p)) for p in files}

    used, why, queue = set(), {}, []

    def mark(p, reason):
        if p in fileset and p not in used:
            used.add(p)
            queue.append(p)  # mọi file mới đánh dấu đều được duyệt phụ thuộc
            why[p] = reason
            return True
        return False

    def mark_literal(lit, src):
        lit = lit.replace("res://", "")
        lit = lit.split("::")[0]
        if lit in fileset:
            mark(lit, src)
            return
        # Chuỗi định dạng -> ký tự đại diện; phần còn lại là tiền tố.
        if re.search(r"%[-0-9.]*[sdif]|\{[^}]*\}", lit):
            pat = re.sub(r"%[-0-9.]*[sdif]|\{[^}]*\}", "*", lit)
            for p in files:
                if fnmatch.fnmatchcase(p, pat) or fnmatch.fnmatchcase(p, pat + "*"):
                    mark(p, src + " (mẫu)")
            return
        if lit in WEAK_PREFIXES:
            return
        if len(lit) > len("assets/x"):
            i = bisect.bisect_left(files, lit)
            while i < len(files) and files[i].startswith(lit):
                mark(files[i], src + " (tiền tố)")
                i += 1

    # 1) Tham chiếu gốc từ code/scene/data ngoài assets/ và trong assets/ (scene/tres/shader của pack).
    sources = [p for p in walk(".") if os.path.splitext(p)[1] in SCAN_EXT or p == "project.godot"]
    bare_names = set()
    for src in sources:
        if src.startswith(TOOL_DIRS) or src.startswith(ASSETS + "/"):
            continue  # file trong assets/ chỉ tính khi chính nó được dùng (bước 2)
        text = read(src)
        for m in STR.finditer(text):
            mark_literal(m.group(1) or m.group(2), src)
        for m in BARE.finditer(text):
            bare_names.add(m.group(1).lower())
    frags = set()
    for src in sources:
        if src.startswith(TOOL_DIRS) or src.startswith(ASSETS + "/"):
            continue
        frags.update(m.group(1) for m in FRAG.finditer(read(src)) if not m.group(1).startswith(("res:", "user:", "assets/")))
    stems = {}
    for p in files:
        stems.setdefault(os.path.splitext(p)[0], []).append(p)
    for fr in frags:
        has_fmt = re.search(r"%[-0-9.]*[sdif]", fr) is not None
        pat = re.sub(r"%[-0-9.]*[sdif]", "*", fr)
        pat_stem = os.path.splitext(pat)[0] if "." in os.path.basename(pat) else pat
        for stem, ps in stems.items():
            if (has_fmt and fnmatch.fnmatchcase(stem, "*/" + pat_stem)) or (not has_fmt and stem.endswith("/" + pat_stem)):
                for q in ps:
                    mark(q, "mảnh đường dẫn " + fr)
    # Tên file trần trong dữ liệu (ghép với hằng thư mục trong code).
    for n in bare_names:
        for p in by_name.get(n, []):
            mark(p, "tên file trong dữ liệu")

    # 2) Phụ thuộc bắc cầu.
    seen = set()
    uri = re.compile(r'"uri"\s*:\s*"([^"]+)"')
    ext = re.compile(r'path="res://([^"]+)"')
    sub = re.compile(r'"save_to_file/path"\s*:\s*"res://([^"]+)"|save_to_file/path":\s*"res://([^"]+)"')
    mtl = re.compile(r'^(?:map_\w+|mtllib)\s+(.+)$', re.M)
    inc = re.compile(r'#include\s+"([^"]+)"')
    while queue:
        p = queue.pop()
        if p in seen:
            continue
        seen.add(p)
        d = os.path.dirname(p)
        deps = []
        ext_ = os.path.splitext(p)[1].lower()
        if ext_ == ".glb":
            try:
                with open(os.path.join(ROOT, p), "rb") as fh:
                    head = fh.read(20)
                    n = int.from_bytes(head[12:16], "little")
                    js = fh.read(n).decode("utf-8", "ignore")
                deps += [os.path.normpath(os.path.join(d, u)).replace("\\", "/") for u in uri.findall(js) if not u.startswith("data:")]
            except OSError:
                pass
        elif ext_ == ".gltf":
            deps += [os.path.normpath(os.path.join(d, u)).replace("\\", "/") for u in uri.findall(read(p)) if not u.startswith("data:")]
        elif ext_ in (".tscn", ".tres", ".gdshader", ".gdshaderinc", ".material", ".gd", ".json", ".cfg", ".txt"):
            t = read(p)
            deps += ext.findall(t)
            for i_ in inc.findall(t):  # #include tuyệt đối (res://) hoặc tương đối theo thư mục shader
                deps.append(i_[6:] if i_.startswith("res://") else os.path.normpath(os.path.join(d, i_)).replace("\\", "/"))
            for m in STR.finditer(t):
                mark_literal(m.group(1) or m.group(2), p)
            for m in BARE.finditer(t):
                for q in by_name.get(m.group(1).lower(), []):
                    mark(q, "tên file trong " + p)
        elif ext_ in (".obj", ".mtl"):
            deps += [os.path.normpath(os.path.join(d, x.strip())).replace("\\", "/") for x in mtl.findall(read(p))]
            if ext_ == ".obj":
                deps.append(p[:-4] + ".mtl")
        imp = read(p + ".import")
        if imp:
            for a, b in sub.findall(imp):
                deps.append(a or b)
            deps += [x for x in re.findall(r'"res://(assets/[^"]+)"', imp)]
        for dep in deps:
            dep = dep.replace("res://", "")
            if dep in fileset and dep not in used:
                mark(dep, "phụ thuộc của " + p)

    unused = [p for p in files if p not in used]
    # Gom theo thư mục: thư mục mà mọi file con đều thừa -> loại cả thư mục.
    dirs_all = defaultdict(list)
    for p in files:
        parts = p.split("/")
        for i in range(2, len(parts)):
            dirs_all["/".join(parts[:i])].append(p)
    fully_unused = sorted(dd for dd, ps in dirs_all.items() if all(x not in used for x in ps))
    # chỉ giữ thư mục cao nhất
    top = []
    for dd in fully_unused:
        if not any(dd.startswith(t + "/") for t in top):
            top.append(dd)
    covered = set()
    for t in top:
        covered.update(dirs_all[t])
    loose = [p for p in unused if p not in covered]

    def mb(n):
        return round(n / 1048576.0, 1)

    report = {
        "assets_files": len(files), "assets_mb": mb(sum(size.values())),
        "used_files": len(used), "used_mb": mb(sum(size[p] for p in used)),
        "unused_files": len(unused), "unused_mb": mb(sum(size[p] for p in unused)),
        "unused_dirs": [{"dir": t, "files": len(dirs_all[t]), "mb": mb(sum(size[p] for p in dirs_all[t]))} for t in top],
        "unused_loose_files": len(loose), "unused_loose_mb": mb(sum(size[p] for p in loose)),
        "unused": unused,
    }
    json.dump(report, open(os.path.join(out, "asset_audit.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    # Bảng theo pack (assets/<a>/<b>)
    pack = defaultdict(lambda: [0, 0, 0, 0])
    for p in files:
        k = "/".join(p.split("/")[:3]) if p.count("/") >= 3 else "/".join(p.split("/")[:2])
        i = 0 if p in used else 2
        pack[k][i] += 1
        pack[k][i + 1] += size[p]
    with open(os.path.join(out, "asset_audit.md"), "w", encoding="utf-8") as fh:
        fh.write("| Thư mục | Dùng (file) | Dùng (MB) | Thừa (file) | Thừa (MB) |\n|---|---:|---:|---:|---:|\n")
        for k, v in sorted(pack.items(), key=lambda kv: -(kv[1][1] + kv[1][3])):
            fh.write(f"| {k} | {v[0]} | {mb(v[1])} | {v[2]} | {mb(v[3])} |\n")
    if "--write-exclude" in args:
        with open(os.path.join(out, "export_exclude.txt"), "w", encoding="utf-8") as fh:
            for t in top:
                fh.write(t + "/*\n")
            for p in loose:
                fh.write(p + "\n")
    print(json.dumps({k: v for k, v in report.items() if k not in ("unused", "unused_dirs")}, ensure_ascii=False))
    print("top unused dirs:")
    for d in sorted(report["unused_dirs"], key=lambda x: -x["mb"])[:25]:
        print("  %-70s %5d files %7.1f MB" % (d["dir"], d["files"], d["mb"]))


if __name__ == "__main__":
    main()
