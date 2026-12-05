#!/usr/bin/env python3
"""Trích mọi chuỗi tiếng Việt cần dịch (msgid = câu tiếng Việt gốc).

python3 tools/i18n_extract.py <out_dir>
  <out_dir>/glossary_src.json  tên riêng (vùng, NPC, quái, lớp, cảnh giới, nguyên tố, hầm, phe)
  <out_dir>/strings_src.json   [{"s": chuỗi, "ctx": nguồn}] — mọi chuỗi còn lại
So với data/i18n/en.json để chỉ in chuỗi còn thiếu: thêm cờ --missing.
"""
import glob
import json
import os
import re
import sys

VI = re.compile(r"[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ"
                r"ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỴỶỸĐ]")
LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
CODE_DIRS = ["prototype", "ui", "autoload", "core", "scenes", "world", "assets"]
NAME_KEYS = {"name", "name_vi", "title", "faction", "title_suffix", "region_name"}


def code_strings():
    found = {}
    for root in CODE_DIRS:
        for path in glob.glob(root + "/**/*.gd", recursive=True):
            for line in open(path, encoding="utf-8"):
                if line.lstrip().startswith("#"):
                    continue
                for m in LITERAL.finditer(line):
                    text = m.group(1).encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8") \
                        if "\\" in m.group(1) else m.group(1)
                    if VI.search(text):
                        found.setdefault(text, path)
    return found


def data_strings():
    found, names = {}, {}

    def walk(obj, path, key=""):
        if isinstance(obj, str):
            if VI.search(obj):
                found.setdefault(obj, path)
                if key in NAME_KEYS or key in ("giver_npc", "npc", "boss_name"):
                    names.setdefault(obj, path)
        elif isinstance(obj, dict):
            for k, v in obj.items():
                walk(v, path, k)
        elif isinstance(obj, list):
            for v in obj:
                walk(v, path, key)

    for path in sorted(glob.glob("data/**/*.json", recursive=True)):
        if "/i18n/" in path:
            continue
        walk(json.load(open(path, encoding="utf-8")), path)
    return found, names


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    code = code_strings()
    data, names = data_strings()
    # Tên riêng: chỉ chuỗi ngắn (≤ 6 từ) ở khoá tên.
    glossary = {s: p for s, p in names.items() if len(s.split()) <= 6 and "%" not in s}
    rest = {}
    for s, p in list(code.items()) + list(data.items()):
        if s not in glossary:
            rest.setdefault(s, p)
    done = {}
    if "--missing" in sys.argv and os.path.exists("data/i18n/en.json"):
        done = json.load(open("data/i18n/en.json", encoding="utf-8"))
    json.dump([{"s": s, "ctx": p} for s, p in sorted(glossary.items()) if s not in done],
              open(out + "/glossary_src.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    json.dump([{"s": s, "ctx": p} for s, p in sorted(rest.items(), key=lambda kv: (kv[1], kv[0])) if s not in done],
              open(out + "/strings_src.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("glossary", len([s for s in glossary if s not in done]), "strings", len([s for s in rest if s not in done]))


if __name__ == "__main__":
    main()
