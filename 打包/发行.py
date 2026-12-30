"""将本地签名的应用打成带 UTF-8 文件名、执行权限和校验值的离线包。"""
from hashlib import sha256
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "江湖无禁-J.app"
OUT = ROOT / "发行"
NAME = "江湖无禁-J-macOS-arm64.zip"


def check(app):
    run(["/usr/bin/codesign", "--verify", "--deep", "--strict", str(app)], check=True)
    for binary in ["GameRuntime", "Jianghu"]:
        path = app / "Contents/MacOS" / binary
        if not path.stat().st_mode & 0o111:
            raise ValueError(f"缺少执行权限 {path}")


def main():
    check(APP)
    OUT.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=OUT) as directory:
        target = Path(directory) / NAME
        with ZipFile(target, "w", compression=ZIP_DEFLATED, compresslevel=6) as archive:
            archive.write(APP, APP.name)
            for path in sorted(APP.rglob("*")):
                if path.name == ".DS_Store" or path.name.startswith("._"):
                    continue
                if path.is_symlink():
                    raise ValueError(f"不应包含符号链接 {path}")
                archive.write(path, path.relative_to(ROOT).as_posix())
        with ZipFile(target) as archive:
            if archive.testzip() is not None:
                raise ValueError("压缩包数据不完整")
            for info in archive.infolist():
                if not info.filename.startswith(APP.name + "/") or not (info.flag_bits & 0x800):
                    raise ValueError("中文路径未按 UTF-8 写入")
        unpacked = Path(directory) / "核验"
        run(["/usr/bin/ditto", "-x", "-k", str(target), str(unpacked)], check=True)
        check(unpacked / APP.name)
        checksum = sha256(target.read_bytes()).hexdigest()
        (Path(directory) / "SHA256SUMS.txt").write_text(f"{checksum}  {NAME}\n", encoding="utf-8")
        target.replace(OUT / NAME)
        (Path(directory) / "SHA256SUMS.txt").replace(OUT / "SHA256SUMS-J.txt")
        print(NAME, checksum)


if __name__ == "__main__":
    main()
