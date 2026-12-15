"""Prepare a Pages artifact. The regular Godot export stays usable offline via localhost."""
from pathlib import Path
import gzip

web = Path('web')
loader = Path('tools/stream.js').read_text(encoding='utf8')
raw = (web/'game.wasm').read_bytes()
size = 4 * 1024 * 1024
parts = []
for start in range(0, len(raw), size):
    part = raw[start:start+size]
    file = 'engine-%02d.bin' % len(parts)
    (web/file).write_bytes(gzip.compress(part, compresslevel=6, mtime=0))
    parts.append(file)
html = web/'game.html'
text = html.read_text(encoding='utf8')
assert '<script src="game.js"' in text
snippet = '<script>\n'+loader.replace('/*PARTS*/', repr(parts))+'\n</script>\n'
html.write_text(text.replace('<script src="game.js"',snippet+'<script src="game.js"',1),encoding='utf8')

