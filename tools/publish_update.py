"""Publish a signed, immutable data revision and compatible desktop resource pack."""
import argparse,base64,hashlib,io,json,zipfile,re
from pathlib import Path
from cryptography.hazmat.primitives import hashes,serialization
from cryptography.hazmat.primitives.asymmetric import padding
parser=argparse.ArgumentParser()
parser.add_argument("pack",type=Path)
parser.add_argument("private_key",type=Path)
parser.add_argument("--revision",type=int)
args=parser.parse_args()
root=Path(__file__).resolve().parents[1]
game=root/"Airfield"
out=root/"updates"
out.mkdir(exist_ok=True)
key=serialization.load_pem_private_key(args.private_key.read_bytes(),None)
pub=key.public_key().public_bytes(serialization.Encoding.PEM,serialization.PublicFormat.SubjectPublicKeyInfo).decode().strip()
source=(game/"sync.gd").read_text(encoding="utf8")
if pub not in source:raise ValueError("Incorrect release signing key")
code=int(re.search(r'^const BUILD=(\d+)',source,re.M)[1])
abi=int(re.search(r'^const ABI=(\d+)',source,re.M)[1])
revision=args.revision or code
if revision<code:raise ValueError("Revision precedes code")
def put(raw):
    if not 0<len(raw)<=16777216:raise ValueError("Update size")
    sha=hashlib.sha256(raw).hexdigest()
    (out/(sha+'.bin')).write_bytes(raw)
    return sha
buf=io.BytesIO()
with zipfile.ZipFile(buf,'w') as z:
    for name in ['locations.json','coasts.json']+[f'field{i}.png' for i in range(15)]+[f'map{i}.png' for i in range(3)]+[f'bay{i}.png' for i in (0,5,10)]:
        raw=(game/name).read_bytes()
        if name.endswith('.json'):
            raw=json.dumps(json.loads(raw),ensure_ascii=False,separators=(',',':')).encode()
        z.writestr(zipfile.ZipInfo(name),raw)
doc=dict(build=revision,code=code,abi=abi,data=put(buf.getvalue()),desktop=put(args.pack.read_bytes()))
doc["parts"]={}
for kind in ("desktop","data"):
    content=(out/(doc[kind]+".bin")).read_bytes()
    doc["parts"][kind]=[hashlib.sha256(content[i:i+163840]).hexdigest() for i in range(0,len(content),163840)]
body=json.dumps(doc,sort_keys=True,separators=(',',':'))
sig=key.sign(body.encode(),padding.PKCS1v15(),hashes.SHA256())
(out/'latest.json').write_text(json.dumps(dict(body=body,signature=base64.b64encode(sig).decode())),encoding='utf8')
print(doc)
