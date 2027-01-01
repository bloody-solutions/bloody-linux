"""Check the actual newc bytes and package store independently from the packer."""
import gzip
import hashlib
from pathlib import Path
import sys


def parse(data):
    names = {}
    i = 0
    assert len(data) % 512 == 0
    while True:
        assert data[i:i+6] == b"070701"
        fields = [int(data[i+6+n*8:i+14+n*8], 16) for n in range(13)]
        inode, mode, owner, group, _, stamp, size, _, _, major, minor, count, checksum = fields
        assert owner == group == stamp == checksum == 0
        start = i + 110
        end = start + count
        assert count and data[end-1] == 0
        name = data[start:end-1].decode()
        assert name and name not in names and not name.startswith("/") and ".." not in name.split("/")
        start = (end + 3) & ~3
        assert not any(data[end:start])
        body = data[start:start+size]
        assert len(body) == size
        i = (start + size + 3) & ~3
        assert not any(data[start+size:i])
        if name == "TRAILER!!!":
            assert not size and not any(data[i:])
            return names
        assert inode == len(names) + 1
        names[name] = (mode, body, major, minor)


def check(image):
    tree = parse(gzip.decompress(Path(image).read_bytes()))
    assert list(tree) == sorted(tree)
    assert tree["init"][0] == 0o100755 and tree["init"][1].startswith(b"\x7fELF")
    assert tree["dev/console"] == (0o020600, b"", 5, 1)
    assert tree["dev/null"] == (0o020666, b"", 1, 3)
    assert tree["state"][0] == 0o040700 and tree["tmp"][0] == 0o041777
    for app in ("notes", "calc", "monitor"):
        digest = tree[f"etc/apps/{app}"][1].decode().strip()
        mode, code, _, _ = tree[f"store/{digest}-{app}"]
        assert mode == 0o100555 and code.startswith(b"\x7fELF")
        assert hashlib.sha256(code).hexdigest() == digest
    print(f"PASS  {len(tree)} newc entries, devices, permissions and three SHA-256 app IDs")


if __name__ == "__main__":
    check(sys.argv[1])
