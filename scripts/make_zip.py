#!/usr/bin/env python3
"""打包可刷入的 KernelSU/Magisk 模块 zip。用法：python3 scripts/make_zip.py [输出路径]"""
import sys, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODULE = ROOT / "module"
# (相对路径, 文件模式)  模式与 KSU/Magisk 安装器对脚本的要求一致
ENTRIES = [
    ("AD_Killer_By_NFQUEUE", 0o100755),
    ("module.prop",          0o100644),
    ("customize.sh",         0o100755),
    ("service.sh",          0o100755),
    ("post-fs-data.sh",     0o100755),
    ("emulated-soft-reboot.sh", 0o100755),
    ("uninstall.sh",         0o100755),
    ("adk.sh",               0o100755),
    ("webroot/index.html",   0o100644),
    ("LICENSE",              0o100644),
]

def main() -> int:
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "dist" / "AD_Killer_by_dp.zip"
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for name, mode in ENTRIES:
            path = MODULE / name
            if not path.is_file():
                print(f"缺失文件: {path}", file=sys.stderr); return 1
            info = zipfile.ZipInfo(name)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = mode << 16
            info.create_system = 0
            z.writestr(info, path.read_bytes())
    print(f"打包完成: {out} ({out.stat().st_size} 字节)")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
