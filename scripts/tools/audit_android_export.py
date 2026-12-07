"""Android export pre-flight audit.

Checks: main scene, renderer settings, texture compression, case-sensitive
res:// paths in every scene/script/shader, untracked assets, oversized files.

Usage: python scripts/tools/audit_android_export.py
Exit code 0 = clean, 1 = problems.
"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
problems = []
notes = []
RES_RE = re.compile(r"res://([^\"'\s\)\],:]+)")


def exact_case_exists(rel):
    cur = ROOT
    for part in rel.replace("/", os.sep).split(os.sep):
        if part == "":
            continue
        if not os.path.isdir(cur):
            return False
        entries = os.listdir(cur)
        if part not in entries:
            return False
        cur = os.path.join(cur, part)
    return True


def main():
    # 1. Project settings
    pg = open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()
    if 'run/main_scene="res://scenes/world/open_world_main.tscn"' not in pg:
        problems.append("main_scene is not open_world_main.tscn")
    for key in ["rendering_method", "rendering_method.mobile"]:
        m = re.search(r'%s="([^"]+)"' % re.escape(key), pg)
        val = m.group(1) if m else "(unset)"
        notes.append("%s = %s" % (key, val))
        if val not in ("gl_compatibility",):
            problems.append("%s is %s (expected gl_compatibility for Android)" % (key, val))
    if 'import_etc2_astc=true' not in pg:
        problems.append("import_etc2_astc is not enabled")
    if 'emulate_touch_from_mouse=false' not in pg:
        problems.append("emulate_touch_from_mouse must be false")
    if 'emulate_mouse_from_touch=false' not in pg:
        problems.append("emulate_mouse_from_touch must be false")

    # 2. Case-sensitive res:// path audit
    scanned = 0
    missing = []
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in (".git", ".godot", "tools")]
        for fn in files:
            if not fn.endswith((".tscn", ".tres", ".gd", ".gdshader", ".godot", ".cfg")):
                continue
            path = os.path.join(base, fn)
            try:
                text = open(path, encoding="utf-8", errors="ignore").read()
            except OSError:
                continue
            scanned += 1
            for m in RES_RE.finditer(text):
                rel = m.group(1)
                if rel.startswith("user://") or rel.endswith("/"):
                    continue
                if not exact_case_exists(rel):
                    missing.append((os.path.relpath(path, ROOT), rel))
    for src, rel in missing:
        problems.append("case/missing path %s referenced by %s" % (rel, src))
    notes.append("scanned %d text resources, %d missing/case-mismatched paths" % (scanned, len(missing)))

    # 3. Tracked assets (git)
    try:
        tracked = subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True, errors="ignore").splitlines()
        ignored = subprocess.check_output(["git", "status", "--ignored", "--porcelain"], cwd=ROOT, text=True, errors="ignore").splitlines()
        for folder in ("assets/models", "assets/textures", "scenes", "scripts", "shaders"):
            count = sum(1 for t in tracked if t.replace("\\", "/").startswith(folder + "/"))
            notes.append("tracked %s files: %d" % (folder, count))
            if count == 0:
                problems.append("no tracked files under %s" % folder)
        for line in ignored:
            if line.startswith("!!") and any(k in line for k in ("assets/", "scenes/", "shaders/", "export_presets")):
                problems.append("unexpected ignored path: %s" % line.strip())
    except Exception as exc:  # noqa: BLE001
        notes.append("git check skipped: %s" % exc)

    # 4. Oversized files
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in (".git", ".godot")]
        for fn in files:
            p = os.path.join(base, fn)
            size = os.path.getsize(p)
            if size > 50 * 1024 * 1024:
                problems.append("file > 50MB: %s (%.1f MB)" % (os.path.relpath(p, ROOT), size / 1048576.0))

    # 5. Export preset
    ep = os.path.join(ROOT, "export_presets.cfg")
    if not os.path.exists(ep):
        problems.append("export_presets.cfg missing")
    else:
        cfg = open(ep, encoding="utf-8").read()
        for needle in ['platform="Android"', 'export_filter="all_resources"', "architectures/arm64-v8a=true"]:
            if needle not in cfg:
                problems.append("export_presets.cfg missing: " + needle)

    print("=== ANDROID EXPORT AUDIT ===")
    for n in notes:
        print("NOTE", n)
    for p in problems:
        print("FAIL", p)
    print("AUDIT_RESULT=", "PASS" if not problems else "FAIL", "problems=", len(problems))
    return 0 if not problems else 1


if __name__ == "__main__":
    sys.exit(main())
