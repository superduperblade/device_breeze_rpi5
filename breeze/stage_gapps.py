#!/usr/bin/env python3
"""Stage MindTheGapps 16.0.0 arm64 ATV minimal into the Breeze device tree.

- Keeps system/product/**, system/system_ext/** and system/system/** (remapped to
  product/**, system_ext/** and ** respectively so PRODUCT_COPY_FILES with prefix
  system installs them into system/product, system/system_ext and system/).
- Drops SetupWraithPrebuilt (Google TV setup wizard) so Breeze's first-boot wizard
  owns setup, and strips its references from default-permissions / privapp-permissions /
  sysconfig XML files. Drops META-INF, toybox, build.prop and addon.d.
- Verifies the known sha256 of the official minimal zip.
"""
import hashlib
import os
import re
import shutil
import sys
import zipfile
from pathlib import Path

EXPECTED_SHA256 = "fb5f1420127f7bfa21db6840414c24d93b9f52a97a2893cbe23a7fe9ea8e5ec1"
SETUP_PKG = "com.google.android.tungsten.setupwraith"


def verify_sha256(path: Path) -> None:
    h = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            h.update(chunk)
    actual = h.hexdigest()
    if actual != EXPECTED_SHA256:
        raise SystemExit(f"sha256 mismatch for {path}: {actual} != {EXPECTED_SHA256}")


def strip_setupwraith(xml_text: str) -> str:
    text = re.sub(
        r"\s*<privapp-permissions package=\"" + re.escape(SETUP_PKG) + r"\">.*?</privapp-permissions>",
        "",
        xml_text,
        flags=re.S,
    )
    text = re.sub(
        r"\s*<exception package=\"" + re.escape(SETUP_PKG) + r"\">.*?</exception>",
        "",
        text,
        flags=re.S,
    )
    lines = []
    for line in text.splitlines():
        if f'package="{SETUP_PKG}"' in line:
            continue
        lines.append(line)
    return "\n".join(lines) + ("\n" if text.endswith("\n") else "")


def main() -> int:
    if len(sys.argv) != 3:
        print(f"usage: {sys.argv[0]} <MindTheGapps.zip> <out_dir>", file=sys.stderr)
        return 2
    zip_path = Path(sys.argv[1])
    out_dir = Path(sys.argv[2])
    verify_sha256(zip_path)
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True)
    count = 0
    skipped = []
    with zipfile.ZipFile(zip_path) as zf:
        for info in zf.infolist():
            name = info.filename
            if info.is_dir():
                continue
            if name.startswith("META-INF/") or name in ("toybox", "build.prop"):
                continue
            if name.startswith("system/addon.d/"):
                skipped.append(name)
                continue
            if name.startswith("system/product/priv-app/SetupWraithPrebuilt/"):
                skipped.append(name)
                continue
            if name.startswith("system/product/"):
                rel = "product/" + name[len("system/product/"):]
            elif name.startswith("system/system_ext/"):
                rel = "system_ext/" + name[len("system/system_ext/"):]
            elif name.startswith("system/system/"):
                rel = name[len("system/system/"):]
            elif name.startswith("system/"):
                rel = name[len("system/"):]
            else:
                skipped.append(name)
                continue
            dest = out_dir / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            data = zf.read(info)
            if dest.suffix == ".xml":
                text = data.decode("utf-8", errors="replace")
                if SETUP_PKG in text:
                    data = strip_setupwraith(text).encode("utf-8")
            dest.write_bytes(data)
            count += 1
    print(f"Staged {count} files into {out_dir}; skipped {len(skipped)} entries (SetupWraith/META-INF/addon.d/toybox)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
