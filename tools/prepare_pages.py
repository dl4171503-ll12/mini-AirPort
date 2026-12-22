"""Pack the Godot export for Pages and for a standalone HTML launch."""
from pathlib import Path
import hashlib, gzip, base64, json, sys
web=Path('web')
out=Path('public')
out.mkdir(exist_ok=True)
def encode(data):
    return base64.b64encode(data).decode('ascii')
def pack(local=False):
    data={}
    files={}
    for filename in ('game.js','game.wasm','game.pck','game.audio.worklet.js','game.audio.position.worklet.js'):
        raw=(web/filename).read_bytes()
        compressed=gzip.compress(raw,compresslevel=8,mtime=0)
        parts=[]
        size=160*1024
        for start in range(0,len(compressed),size):
            block=compressed[start:start+size]
            key=hashlib.sha256(block).hexdigest()
            if local:data[key]=encode(block)
            else:(out/(key+'.bin')).write_bytes(block)
            parts.append([key,len(block)])
        files[filename]=parts
    loader_hashes={name:hashlib.sha256((web/name).read_bytes()).hexdigest() for name in files}
    html=(web/'game.html').read_text(encoding='utf8')
    html=html.replace('src="game.png"','src="data:image/png;base64,'+encode((web/'game.apple-touch-icon.png').read_bytes())+'"')
    html=html.replace('href="game.icon.png"', 'href="data:image/png;base64,'+encode((web/'game.apple-touch-icon.png').read_bytes())+'"').replace('href="game.apple-touch-icon.png"','href="data:image/png;base64,'+encode((web/'game.apple-touch-icon.png').read_bytes())+'"')
    loader=Path('database/vault.js').read_text(encoding='utf8')+'\n'+Path('tools/stream.js').read_text(encoding='utf8')
    loader=loader.replace('/*HASHES*/',json.dumps(loader_hashes)).replace('/*MANIFEST*/',json.dumps(files)).replace('/*BUNDLE*/',json.dumps(data))
    html=html.replace('<script src="game.js"></script>', '<script>'+loader+'</script>').replace('const GODOT_CONFIG =','async function launchGame(){\nconst GODOT_CONFIG =')
    html=html.replace('}());','}());\n}\nPromise.all([prepareGame(),MiniAirportVault.ready]).then(launchGame).catch(showProblem);')
    html=html.replace('console.error(err);','console.error(err);showProblem(err);')
    html=html.replace('statusOverlay.remove();','document.querySelector("#boot")?.remove();statusOverlay.remove();window.miniAirportBootDone?.();')
    html=html.replace("const engine = new Engine(GODOT_CONFIG);","configureTouchCanvas(GODOT_CONFIG);\nconst engine = new Engine(GODOT_CONFIG);")
    return html

if __name__=='__main__':
    import shutil
    shutil.copytree("updates",out/"updates",dirs_exist_ok=True)
    version=json.loads(json.loads((out/'updates/latest.json').read_text())['body'])
    for kind,parts in version.get('parts',{}).items():
        content=(out/'updates'/(version[kind]+'.bin')).read_bytes()
        for i,sha in enumerate(parts):
            block=content[i*163840:(i+1)*163840]
            assert hashlib.sha256(block).hexdigest()==sha
            (out/'updates'/(sha+'.block')).write_bytes(block)
    for f in web.iterdir():
        if f.is_file():shutil.copy2(f,out/f.name)
    (out/'game.html').write_text(pack(),encoding='utf8')
    import zipfile
    html=pack(True)
    html=html.replace('<title>迷你机场</title>','<title>迷你机场 · 本地版</title>')
    with zipfile.ZipFile(out/'MiniAirport-Offline.zip','w',zipfile.ZIP_DEFLATED) as bundle:
        bundle.writestr('MiniAirport-Offline.html',html)
        for notice in web.glob('*.txt'):
            bundle.write(notice,'Notices/'+notice.name)
    if len(sys.argv)>1:
        Path(sys.argv[1]).write_text(html,encoding='utf8')

