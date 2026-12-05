#!/usr/bin/env python3
"""Gộp các file dịch {vi: en} vào data/i18n/<lang>.json (giữ bản cũ, file sau ghi đè file trước).
python3 tools/i18n_merge.py <lang> file1.json [file2.json ...]
Kiểm tra: số/thứ tự định dạng %s %d … và số dòng phải khớp với câu gốc."""
import json, os, re, sys

SPEC = re.compile(r"%(?:%|[-+0#]*\d*(?:\.\d+)?[sdif])")
lang, files = sys.argv[1], sys.argv[2:]
path = f"data/i18n/{lang}.json"
merged = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
bad = []
for f in files:
    for src, dst in json.load(open(f, encoding="utf-8")).items():
        if not isinstance(dst, str) or not dst:
            continue
        if SPEC.findall(src) != SPEC.findall(dst) or src.count("\n") != dst.count("\n"):
            bad.append((src, dst))
            continue
        merged[src] = dst
os.makedirs(os.path.dirname(path), exist_ok=True)
json.dump(dict(sorted(merged.items())), open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
print(f"{path}: {len(merged)} entries, rejected {len(bad)}")
for s, d in bad[:20]:
    print("  REJECT", repr(s), "→", repr(d))
