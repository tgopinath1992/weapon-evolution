#!/usr/bin/env python3
"""Checks a game repository: structure, config, assets, licences, engine pin.

  check_project.py [project folder]
  check_project.py --write-lock v0.1.0 [project folder]
Uses only the standard library, so it runs anywhere."""
import hashlib, json, pathlib, re, struct, subprocess, sys

DIRS = ["scenes", "scripts", "assets", "animations", "audio", "shaders", "resources", "configurations",
        "localization", "tests", "tools", "documentation", "asset-prompts", ".github/workflows"]
FILES = ["project.godot", "README.md", "CHANGELOG.md", "LICENSE", "ASSET_LICENSES.md", "IMPLEMENTATION_STATUS.md",
         "configurations/game_info.json", "engine.lock"]
ALLOWED = {".png", ".webp", ".jpg", ".svg", ".ttf", ".otf", ".wav", ".ogg", ".glb", ".txt", ".json", ".res", ".tres"}
SECRET = re.compile(r"AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_\-]{35}|gh[pousr]_[A-Za-z0-9]{36}|-----BEGIN [A-Z ]*PRIVATE KEY-----")
SECRET_FILES = {".keystore", ".jks", ".p12", ".mobileprovision", ".p8", ".pem"}
MAX_FILE, MAX_SIDE = 5_000_000, 2048

def engine_hash(root):
    h = hashlib.sha256(); base = root / "addons/bt_engine"
    for p in sorted(base.rglob("*")):
        if p.is_file() and p.suffix != ".uid" and "__pycache__" not in p.parts:
            h.update(str(p.relative_to(base)).encode()); h.update(p.read_bytes())
    return h.hexdigest()

def models_ok(p):
    """Our own 3D models: packed, with a list of names and sizes that adds up to the whole file."""
    import gzip, struct
    try:
        d = p.read_bytes(); raw = gzip.decompress(d[4:]); h = struct.unpack("<I", raw[:4])[0]; head = json.loads(raw[4:4 + h])
        return len(raw) == struct.unpack("<I", d[:4])[0] == 4 + h + sum(n * 56 + i * 4 for n, i, _ in head.values()) and len(head) > 0
    except Exception: return False

def png_or_webp_size(p):
    b = p.read_bytes()[:40]
    if b[:8] == b"\x89PNG\r\n\x1a\n": return struct.unpack(">II", b[16:24]) + (b[25] in (4, 6),)
    if b[8:12] == b"WEBP":
        if b[12:16] == b"VP8X": return (1+int.from_bytes(b[24:27], "little"), 1+int.from_bytes(b[27:30], "little"), bool(b[20] & 16))
        if b[12:16] == b"VP8 ": return (struct.unpack("<H", b[26:28])[0] & 0x3fff, struct.unpack("<H", b[28:30])[0] & 0x3fff, False)
        if b[12:16] == b"VP8L":
            n = int.from_bytes(b[21:25], "little"); return ((n & 0x3fff)+1, ((n >> 14) & 0x3fff)+1, bool(n >> 28 & 1))
    return None

def main():
    args = sys.argv[1:]; tag = None
    if args[:1] == ["--write-lock"]: tag, args = args[1], args[2:]
    root = pathlib.Path(args[0] if args else ".").resolve()
    if tag:
        (root / "engine.lock").write_text(json.dumps({"engine": "baniantree-game-engine", "version": tag, "sha256": engine_hash(root)}, indent=1) + "\n")
        print("engine pinned to", tag); return 0
    bad, n = [], 0
    def need(ok, msg):
        nonlocal n; n += 1
        if not ok: bad.append(msg)
    for d in DIRS: need((root / d).is_dir(), f"missing folder {d}/")
    for f in FILES: need((root / f).is_file(), f"missing file {f}")
    tracked = subprocess.run(["git", "-C", str(root), "ls-files", "-z"], capture_output=True, text=True).stdout.split("\0")
    files = [root / f for f in tracked if f and (root / f).is_file()] or [p for p in root.rglob("*") if p.is_file() and not {".git", ".godot", "build"} & set(p.parts)]
    for p in files:
        rel = p.relative_to(root); need(p.stat().st_size <= MAX_FILE, f"{rel} is over {MAX_FILE//1_000_000} MB")
        need(p.suffix not in SECRET_FILES, f"{rel}: signing files must never be committed")
        need(".godot" not in rel.parts, f"{rel}: engine cache must not be committed")
        if p.suffix == ".json":
            try: json.loads(p.read_text())
            except Exception as e: need(False, f"{rel}: {e}")
        if p.suffix in {".gd", ".json", ".cfg", ".yml", ".md", ".tscn", ".godot", ".py", ".sh"}:
            text = p.read_text(errors="replace"); need(not SECRET.search(text), f"{rel}: looks like it holds a secret")
            if p.suffix in {".gd", ".tscn", ".godot"} and "addons" not in rel.parts:
                for r in re.findall(r'"res://([^"%]+\.\w+)"', text): need((root / r).exists(), f"{rel}: points to missing {r}")
    seen = {}; lic = (root / "ASSET_LICENSES.md").read_text() if (root / "ASSET_LICENSES.md").exists() else ""
    for p in files:
        rel = p.relative_to(root)
        if rel.parts[0] not in ("assets", "audio", "animations") or p.suffix == ".import" or p.name == ".gitkeep": continue
        if str(rel) == "assets/models.bin": need(models_ok(p), f"{rel}: not a model file made by tools/build_models.py")
        else: need(p.suffix in ALLOWED, f"{rel}: unsupported format")
        h = hashlib.sha256(p.read_bytes()).hexdigest(); need(h not in seen, f"{rel}: same file as {seen.get(h)}"); seen[h] = rel
        folder = "/".join(rel.parts[:-1]) + "/"
        need(folder in lic or str(rel) in lic, f"{rel}: no licence entry for {folder} in ASSET_LICENSES.md")
        if p.suffix in (".png", ".webp"):
            s = png_or_webp_size(p); need(s is not None, f"{rel}: unreadable picture")
            if s: need(max(s[:2]) <= MAX_SIDE, f"{rel}: {s[0]}x{s[1]} is larger than {MAX_SIDE}")
            rules = root / "configurations/asset_rules.json"
            if s and rules.exists():
                for prefix, r in json.loads(rules.read_text()).items():
                    if str(rel).startswith(prefix):
                        if "size" in r: need(list(s[:2]) == r["size"], f"{rel}: should be {r['size']}, is {list(s[:2])}")
                        if r.get("transparent"): need(s[2], f"{rel}: needs transparency")
    lock = root / "engine.lock"
    if lock.exists(): need(json.loads(lock.read_text()).get("sha256") == engine_hash(root), "addons/bt_engine differs from engine.lock: change the engine in its own repository, then run tools/sync_engine.sh")
    for b in bad: print("FAIL", b)
    print(f"PROJECT {n} checks, {len(bad)} failed"); return 1 if bad else 0
sys.exit(main())
