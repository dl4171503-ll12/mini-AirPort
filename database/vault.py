"""Offline SQLite backup. Only explicit Mini Airport saves are imported."""
import argparse
import base64
import json
import hashlib
from pathlib import Path
import re
import sqlite3

NAME = re.compile(r"airport_(?:v3|[0-9]+)\.save")
SCHEMA = Path(__file__).with_name("schema.sql")


def valid(data):
    return (16 <= len(data) <= 32 * 1024 * 1024
            and int.from_bytes(data[:4], 'little') == len(data)-4
            and data[4:8] == bytes([27, 0, 0, 0])
            and all(k in data for k in [b'site', b'mode', b'segments', b'gates', b'planes', b'history']))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('db', type=Path)
    parser.add_argument('--json', type=Path, action='append', default=[], help='Import a browser backup')
    parser.add_argument('--add', nargs=2, metavar=('SOURCE', 'DIRECTORY'), action='append', default=[])
    parser.add_argument('--restore', type=Path, help='Extract into a separate recovery directory')
    args = parser.parse_args()
    if args.db.resolve().parent == SCHEMA.resolve().parent:
        parser.error('Store personal data outside the source directory')
    with sqlite3.connect(args.db) as db:
        db.executescript(SCHEMA.read_text(encoding='utf8'))
        for backup in args.json:
            bundle = json.loads(backup.read_text(encoding='utf8'))
            if bundle.get('version') != 1:
                raise ValueError('Unknown browser backup version')
            for row in bundle['revisions']:
                name, at = row['slot'], row['at']
                data = base64.b64decode(row['data'], validate=True)
                if not NAME.fullmatch(name) or not valid(data) or type(at) is not int:
                    raise ValueError('Invalid browser backup')
                digest = hashlib.sha256(data).hexdigest()
                db.execute('INSERT OR IGNORE INTO snapshots(sha256,payload) VALUES(?,?)', (digest, data))
                db.execute('INSERT OR IGNORE INTO revisions VALUES(?,?,?,?)',
                           ('Web', name, digest, at * 1000000))
        for source, directory in args.add:
            if not re.fullmatch(r'[a-zA-Z0-9_-]+', source):
                parser.error('Invalid source')
            for file in Path(directory).glob('airport_*.save'):
                if not NAME.fullmatch(file.name) or not file.is_file() or file.is_symlink():
                    continue
                data = file.read_bytes()
                if not valid(data):
                    print('Skipped invalid file', file.name)
                    continue
                digest = hashlib.sha256(data).hexdigest()
                db.execute('INSERT OR IGNORE INTO snapshots(sha256,payload) VALUES(?,?)', (digest, data))
                db.execute('INSERT OR IGNORE INTO revisions VALUES(?,?,?,?)',
                           (source, file.name, digest, file.stat().st_mtime_ns))
        if db.execute('PRAGMA integrity_check').fetchone() != ('ok',) or db.execute('PRAGMA foreign_key_check').fetchone():
            raise ValueError('SQLite integrity check failed')
        count = 0
        for source, name, sha, data in db.execute('SELECT source, slot, sha256, payload FROM revisions JOIN snapshots USING(sha256)'):
            if not NAME.fullmatch(name) or not re.fullmatch(r'[a-zA-Z0-9_-]+', source):
                raise ValueError('Invalid path in archive')
            if not valid(data) or hashlib.sha256(data).hexdigest() != sha:
                raise ValueError('Corrupt snapshot')
            if args.restore:
                folder = args.restore / source / sha
                folder.mkdir(parents=True, exist_ok=True)
                target = folder / name
                if not target.exists():
                    with target.open('xb') as out:
                        out.write(data)
                if target.read_bytes() != data:
                    raise ValueError('Restore conflict')
            count += 1
        print('Verified', count, 'revisions')
    db.close()


if __name__ == '__main__':
    main()
