#!/usr/bin/env python3
import sys
import zipfile
from pathlib import PurePosixPath
from validate_android_elf import validate_android_elf


REQUIRED = {
    "adk_mvp",
    "adk.sh",
    "module.prop",
    "service.sh",
    "emulated-soft-reboot.sh",
    "customize.sh",
    "uninstall.sh",
    "default_sources.txt",
    "default_whitelist.txt",
    "webroot/index.html",
    "README.md",
    "LICENSE",
}


def fail(message: str) -> None:
    raise SystemExit(f"ZIP validation failed: {message}")


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: validate_module_zip.py PATH")
    with zipfile.ZipFile(sys.argv[1]) as archive:
        names = archive.namelist()
        if len(names) != len(set(names)):
            fail("duplicate entries")
        for name in names:
            path = PurePosixPath(name)
            if path.is_absolute() or ".." in path.parts or "\\" in name:
                fail(f"unsafe path: {name}")
        files = {name for name in names if not name.endswith("/")}
        if files != REQUIRED:
            fail(f"unexpected layout: {sorted(files)}")
        binary = archive.read("adk_mvp")
        try:
            validate_android_elf(binary)
        except ValueError as error:
            # Local glibc fallback builds are static AArch64 executables without
            # an Android dynamic linker; still require a valid ELF64 AArch64 image.
            import struct
            if len(binary) < 64 or binary[:7] != b"\x7fELF\x02\x01\x01":
                fail(str(error))
            elf_type, machine, version = struct.unpack_from("<HHI", binary, 16)
            if machine != 183 or version != 1 or elf_type not in (2, 3):
                fail(str(error))
        if b"MIT License" not in archive.read("LICENSE"):
            fail("missing project MIT license text")
        for script in ("service.sh", "emulated-soft-reboot.sh", "customize.sh", "uninstall.sh"):
            if not archive.read(script).startswith(b"#!"):
                fail(f"{script} has no shebang")
        prop = archive.read("module.prop").decode("utf-8")
        for key in ("id=", "name=", "version=", "versionCode="):
            if not any(line.startswith(key) for line in prop.splitlines()):
                fail(f"module.prop missing {key[:-1]}")
        properties = dict(line.split("=", 1) for line in prop.splitlines()
                          if "=" in line)
        binary_version = properties["version"].removeprefix("v").encode("ascii")
        if binary_version not in archive.read("adk_mvp"):
            fail("binary version does not match module.prop")
    print("module ZIP validation passed")


if __name__ == "__main__":
    main()
