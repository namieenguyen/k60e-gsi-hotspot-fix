"""Build a reproducible, manager-installable ZIP with standard Python 3."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "module"
FILES = ("module.prop", "customize.sh", "service.sh", "hotspot.sh", "action.sh", "uninstall.sh")


def build():
    data = {name: (SRC / name).read_bytes() for name in FILES}
    for name, raw in data.items():
        raw.decode("utf-8")
        if b"\r" in raw or raw.startswith(b"\xef\xbb\xbf") or not raw.endswith(b"\n"):
            raise ValueError(f"{name} must be LF-terminated UTF-8 without BOM")
        if name.endswith(".sh") and not raw.startswith(b"#!/system/bin/sh\n"):
            raise ValueError(f"Invalid interpreter in {name}")
    props = dict(line.split("=", 1) for line in data["module.prop"].decode().splitlines())
    assert props["id"] == "k60e_hotspot_dns" and props["versionCode"].isdigit()
    out = ROOT / "dist" / f"{props['id']}-{props['version']}.zip"
    out.parent.mkdir(exist_ok=True)
    with ZipFile(out, "w") as archive:
        for name, raw in data.items():
            entry = ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            entry.create_system = 3
            entry.external_attr = (0o100755 if name.endswith(".sh") else 0o100644) << 16
            archive.writestr(entry, raw, compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(out) as archive:
        assert archive.testzip() is None and archive.namelist() == list(FILES)
        for name, raw in data.items():
            assert archive.read(name) == raw
    digest = sha256(out.read_bytes()).hexdigest()
    out.with_suffix(".zip.sha256").write_bytes(f"{digest}  {out.name}\n".encode())
    print(out)
    print(digest)


if __name__ == "__main__":
    build()
