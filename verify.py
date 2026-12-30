"""SHA-256 verification. Python 3.11+, offline, no installation needed."""
from pathlib import Path, PurePosixPath
import argparse, hashlib, re, sys

def verify(manifest):
    root = manifest.parent.resolve()
    seen = set()
    invalid = []
    total = 0
    for line in manifest.read_text(encoding='utf-8-sig').splitlines():
        if not line.strip():
            continue
        match = re.fullmatch(r'([A-Fa-f0-9]{64})  ([^\x00\r\n]+)', line)
        if not match:
            raise ValueError('Malformed checksum file')
        expected, name = match.groups()
        rel = PurePosixPath(name)
        if rel.is_absolute() or '..' in rel.parts or '\\' in name or ':' in name or name in seen:
            raise ValueError('Unsafe or duplicated path')
        seen.add(name)
        file = root / name
        if not file.resolve().is_relative_to(root) or file.is_symlink() or not file.is_file():
            invalid.append(name)
            continue
        with file.open('rb') as handle:
            actual = hashlib.file_digest(handle, 'sha256').hexdigest()
        total += file.stat().st_size
        if expected.lower() != actual:
            invalid.append(name)
    if not seen:
        raise ValueError('The checksum file is empty')
    if invalid:
        for name in invalid:
            print('MISSING OR CHANGED:', name)
        return 1
    print(f'PASS | SHA256 | {len(seen)} files | {total:,} bytes')
    return 0

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('manifest', nargs='?', type=Path, default=Path(__file__).resolve().with_name('SHA256SUMS'))
    sys.exit(verify(parser.parse_args().manifest))

