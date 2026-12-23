extends Node
const BUILD=515
const BUILTIN_DATA="d603dd53b67bf5315907f93346532bec1aa29ab531676fca224198fc5b662c80"
const ABI=1
const HOST="https://dl4171503-ll12.github.io/mini-AirPort/"
const RELEASE="https://github.com/dl4171503-ll12/mini-AirPort/releases/latest"
const KEY="""-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAtZ5CPcrWo7uxtyV734RY
HFLlO5EtHBI+h7gKx0b9EopsXFUKUbiz4uvFNSq0MxdVhD00fK47jvhEc7xc/Qe3
VdW+yJjkqr4GdNYKUH6KtLNxs2fP8USfiWDVsmxPD7y5JpKvWJNduSgRp7BB68Fd
fDm06KXjLYBcgyXcXxEF2Rsjo3g1qHrK2lD9URLP4zj3OKsSisVTxtysG0KybMEg
EAxvnMAtnT3XbYDtx0Qx7a1TcGu5fik8+wnYtnRObSEdGShefbxSMsMp8XlAmxaG
3iTcUjqKb0QW+jzGmSWGx7tjMTxIm9dLuMa+8mr61YOgm/FsS/30JYhPE7iQmQVm
RnAw3/IiefC3vPxqTIXJFY+aiyaYYTs1QxUGpTrG7rwlEnU5jaus7yTEwjD1TTXl
eWc/cWVhgjmeeMX4c9olXZVpdhPdufrob0l1Jby9pX43C3f56Od2Ow1/S6b9umFn
CCr9xLPSNcDuLSJK5hGgPBZ7dUoOjf/PHxa8J2aN8pknAgMBAAE=
-----END PUBLIC KEY-----"""
const DIR="user://mini-updates/"
var active=BUILD
var archive=null
var status=""
var latest=0
var data_build=BUILD
var busy=false
var desktop=false
var storage=DIR
var feed=HOST+"updates/"
var game=null

func _ready():
    desktop=OS.get_name() in ["Windows","macOS","Linux"]
    var verify="--validate" in OS.get_cmdline_user_args() and not OS.get_environment("MINI_AIRPORT_VERIFY_DIR").is_empty()
    if not verify:
        restore()
    game=load("res://game.tscn").instantiate()
    add_child(game)
    if not verify:sync_now.call_deferred()

func signed_record(raw):
    var doc=JSON.parse_string(raw)
    if not doc is Dictionary or not doc.get("body") is String or not doc.get("signature") is String:return {}
    var key=CryptoKey.new()
    if key.load_from_string(KEY,true)!=OK:return {}
    if not Crypto.new().verify(HashingContext.HASH_SHA256,doc.body.sha256_buffer(),Marshalls.base64_to_raw(doc.signature),key):return {}
    var v=JSON.parse_string(doc.body)
    if not v is Dictionary or not v.has_all(["build","code","abi","data","desktop"]):return {}
    if not v.data is String or not v.desktop is String or v.data.length()!=64 or v.desktop.length()!=64:return {}
    return v

func path(v,kind):
    return storage+str(int(v.build))+("-maps.zip" if kind=="data" else "-desktop.pck")

func valid(v,kind):
    var dest=path(v,kind)
    return FileAccess.file_exists(dest) and FileAccess.get_sha256(dest)==v[kind]

func open_data(v):
    if not valid(v,"data"):return null
    var z=ZIPReader.new()
    if z.open(path(v,"data"))!=OK:return null
    var files=z.get_files()
    for name in ["locations.json","coasts.json","bay0.png","bay5.png","bay10.png"]:
        if not name in files:return null
    for i in 15:
        if not "field%d.png"%i in files:return null
    for i in 3:
        if not "map%d.png"%i in files:return null
    return z

func restore():
    if not DirAccess.dir_exists_absolute(storage):return
    var entries=DirAccess.get_files_at(storage)
    entries.sort()
    entries.reverse()
    for name in entries:
        if not name.ends_with(".signed"):continue
        var v=signed_record(FileAccess.get_file_as_string(storage+name))
        if v.is_empty() or v.build<=BUILD or v.build<=latest:continue
        latest=int(v.build)
        if v.abi!=ABI:
            status="update"
            continue
        var maps=null if v.data==BUILTIN_DATA else open_data(v)
        if maps==null and v.data!=BUILTIN_DATA:
            status="update"
            continue
        archive=maps
        data_build=latest
        if v.code<=active:
            status=""
            break
        if desktop and valid(v,"desktop") and ProjectSettings.load_resource_pack(path(v,"desktop"),true):
            active=int(v.code)
            status=""
        else:status="update"
        break

func data_text(name):
    if archive!=null:return archive.read_file(name).get_string_from_utf8()
    return FileAccess.get_file_as_string("res://"+name)

func texture(name):
    if archive!=null:
        var img=Image.new()
        if img.load_png_from_buffer(archive.read_file(name))==OK:return ImageTexture.create_from_image(img)
    return load("res://"+name)

func fetch(name,limit):
    var http=HTTPRequest.new()
    # Browser fetch already decodes the HTTP response body.
    http.accept_gzip=not OS.has_feature("web")
    http.use_threads=not OS.has_feature("web")
    http.download_chunk_size=131072
    http.timeout=60 if limit>65536 else 15
    http.body_size_limit=limit
    add_child(http)
    var bytes=PackedByteArray()
    if http.request(feed+name)==OK:
        var result=await http.request_completed
        if result[0]==HTTPRequest.RESULT_SUCCESS and result[1]==200:bytes=result[3]
    http.queue_free()
    return bytes

func store_file(dest,bytes):
    var temp=dest+".part"
    var f=FileAccess.open(temp,FileAccess.WRITE)
    if not f:return false
    var ok=f.store_buffer(bytes)
    f.close()
    if not ok or FileAccess.get_sha256(temp)!=digest(bytes):return false
    return DirAccess.rename_absolute(temp,dest)==OK

func digest(bytes):
    var hash=HashingContext.new()
    hash.start(HashingContext.HASH_SHA256)
    hash.update(bytes)
    return hash.finish().hex_encode()

func download(v,kind):
    if valid(v,kind):return true
    if kind=="desktop" and active>BUILD and v.code==active:
        for name in DirAccess.get_files_at(storage):
            if not name.ends_with("-desktop.pck"):continue
            if FileAccess.get_sha256(storage+name)==v.desktop:
                return store_file(path(v,kind),FileAccess.get_file_as_bytes(storage+name))
    var parts=v.get("parts",{}).get(kind,[])
    if parts.is_empty():
        var full=await fetch(v[kind]+".bin",16777216)
        return not full.is_empty() and digest(full)==v[kind] and store_file(path(v,kind),full)
    var packed=PackedByteArray()
    for hash in parts:
        var cache=storage+hash+".block"
        if not FileAccess.file_exists(cache) or FileAccess.get_sha256(cache)!=hash:
            for attempt in 3:
                var bytes=await fetch(hash+".block",262144)
                if not bytes.is_empty() and digest(bytes)==hash and store_file(cache,bytes):break
                if attempt==2:return false
        packed.append_array(FileAccess.get_file_as_bytes(cache))
        if packed.size()>16777216:return false
    if digest(packed)!=v[kind] or not store_file(path(v,kind),packed):return false
    for hash in parts:DirAccess.remove_absolute(storage+hash+".block")
    return true

func sync_now():
    if busy or status=="restart":return
    busy=true
    var raw=await fetch("latest.json?t="+str(int(Time.get_unix_time_from_system())),65536)
    var v=signed_record(raw.get_string_from_utf8()) if not raw.is_empty() else {}
    if not raw.is_empty() and v.is_empty():push_warning("Unverified update ignored")
    if not v.is_empty() and (v.code>active or v.build>data_build) and v.build>=latest:
        latest=int(v.build)
        status="update"
        if DirAccess.make_dir_recursive_absolute(storage)==OK:
            if v.abi==ABI and (v.data==BUILTIN_DATA or await download(v,"data")):
                var maps=null if v.data==BUILTIN_DATA else open_data(v)
                if maps!=null or v.data==BUILTIN_DATA:
                    if desktop and v.code>BUILD:
                        if await download(v,"desktop"):status="restart" if v.code>active else ""
                    elif v.code<=active:status=""
                    if game!=null and game.screen=="home":
                        archive=maps
                        game.reload_maps()
                    data_build=latest
            if not store_file(storage+("%010d.signed"%latest),raw):status="update"
    busy=false
    if game!=null:game.queue_redraw()

func update_link():
    OS.shell_open(HOST+"?build="+str(latest) if OS.has_feature("web") else RELEASE)
