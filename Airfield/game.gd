extends Node2D

const INK=Color("23374b")
const ROAD=Color("7e8b93")
const LIGHT=Color("fffef7")
const SAND=Color("e6dfce")
const SKY=Color("3284c7")
const CORAL=Color("df6144")
const HONEY=Color("f9b444")
const GRAY=Color("78838c")
const SHADE=Color(0.10,0.15,0.20,0.13)
const WALL=Color("b74f3a")
const MILES=[300,500,1000,3000,6000,10000,15000,50000,100000]
const CAPS=[50,150,200,300,450]
const TIMES=[30,35,40,50,65]
const SPEED=[1,2,4,12]
const POS=Vector2(720,450)
const WIDTH=1440
const STEP=24
const BOTTOM=830
var screen="home"
var city=0
var site=0
var mode=0
var t=0.0
var clock=0.0
var day=0.0
var days=0
var history=0
var daily=0
var pax=0
var primary=false
var runway=0
var second=false
var shift=0.0
var shift_y=0.0
var dragging_hall=false
var airport_orientation=0
var terminal=0
var facade=0
var styled=0
const SERVICES=["rail","ferry","cargo","metro"]
const LEVELS=[500,1000,1000,3000]
const PERIOD=[48,60,72,24]
const LOAD=[160,85,24,95]
var transit=[false,false,false,false]
var waiting=[0,0,0,0]
var carried=[0,0,0,0]
var hangar=false
var stored=0
var parked=0
var fleet=[]
var idle_bays={}
var outbound=0
var dispatch_at=0.0
var flown=0
var stand_count=0
var bridges=10
var stock=50
var permits=0
var gifts=[]
var hall_tokens=1
var depot_tokens=0
var pad_tokens=3
var length_tokens=0
var extension={}
var selected_strip=-1
var legacy_tokens=0
var resume_award=false
var piers=0
var extras=[]
var wings=[]
var custom={}
var next_id=1
var pier=false
var renew=0
var speed=0
var paused=false
var sound=true
var graph={}
var reach_cache={}
var exits_cache={}
var dock_cache={}

func invalidate_taxi():
    base_dirty=true
    taxi_lines.clear()
    reach_cache.clear()
    exits_cache.clear()
    dock_cache.clear()

var segments=[]
var undo=[]
var draw_path=[]
var tool=""
var drag=false
var hover=Vector2.ZERO
var planes=[]
var gates={}
var cooldown=[0.0,0.0]
var demand=0.0
var pending=0
var spawn_id=0
var block_count=0
var lose=false
var manual_start=false
var lesson=0
var pts={}
var locale_font:Font
var maptex
var fieldtex
var hits=[]
var flash=""
var flash_timer=0.0
var sounds={}
var voices=[]
var hum
var check=false
var savefile="user://airport_v3.save"
var return_to="home"
var saved=false
var files=[]
var previews={}
var page=0
var lang=0
var res=1
var areas=[]
const SIZES=[Vector2i(960,600),Vector2i(1200,750),Vector2i(1440,900),Vector2i(1920,1080)]
const MODES=["normal","extreme","open","creative"]
var plan=-1
var sitepos=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var levels=[0,0,0,0]
var freq=[1,1,1,1]
var pick=Vector2.ZERO
var tier=0
var rate=1
var coasts
var bay
var land
var cfg=ConfigFile.new()
var touch_default=false
var alternate_input=false
var mouse_contact=false
var gate_reach=0
var old_gate_reach=0

func drag_controls():
    return touch_default!=alternate_input

var theme=0
var clock_badge=0.0
var drag_from=Vector2.ZERO
var taxi_samples=[]
var straight_taxi=false
var saving_now=false
var save_feedback=0.0
var lane_cells={}
var taxi_target=[]
var home_plane=0.0
var last_save=0.0

var glass_ui=false
var classic_ui=false
var glass_faces={}

func apple_glass(platform,version):
    if platform not in ["macOS","iOS","iPadOS"]:return false
    var major=version.get_slice(".",0)
    return major.is_valid_int() and major.to_int()>=26

func _ready():
    glass_ui=apple_glass(OS.get_name(),OS.get_version())
    classic_ui=OS.get_name() in ["iOS","iPadOS"] and not glass_ui
    if OS.has_feature("web") and DisplayServer.is_touchscreen_available():Engine.max_fps=30
    touch_default=DisplayServer.is_touchscreen_available()
    if OS.has_feature("web"):touch_default=JavaScriptBridge.get_interface("navigator").maxTouchPoints>0
    locale_font=load("res://Chinese.ttf")
    pts=JSON.parse_string(get_parent().data_text("locations.json"))
    check="--validate" in OS.get_cmdline_user_args() and not OS.get_environment("MINI_AIRPORT_VERIFY_DIR").is_empty()
    if check and "--glass" in OS.get_cmdline_user_args():glass_ui=true
    if check: savefile="user://verify-only.save"
    saved=FileAccess.file_exists(savefile) and not check
    coasts=JSON.parse_string(get_parent().data_text("coasts.json"))
    if not check and cfg.load("user://options.cfg")==OK:
        lang=cfg.get_value("ui","lang",0)
        alternate_input=cfg.get_value("ui","alternate_input",false)
        sound=cfg.get_value("ui","sound",true)
        res=cfg.get_value("ui","size",1)
        window(cfg.get_value("ui","full",false))
    setup_audio()
    if not check:
        if OS.has_feature("web"):vault=JavaScriptBridge.get_interface("MiniAirportVault")
        restore_database()
    if OS.has_feature("web"):
        cancel_callback=JavaScriptBridge.create_callback(cancel_pointer)
        JavaScriptBridge.get_interface("window").miniAirportCancel=cancel_callback
    get_viewport().size_changed.connect(fit_window)
    fit_window()
    home()
    if check: test_run.call_deferred()

func _exit_tree():
    for v in voices:
        v.stop()
        v.stream=null
    if hum:
        hum.stop()
        hum.stream=null
    sounds.clear()

func setup_audio():
    var rng=RandomNumberGenerator.new()
    rng.seed=44
    var notes={"tap":[540,760,0.11],"link":[390,650,0.18],"ramp":[210,370,0.32],"bridge":[680,840,0.22],"wheel":[141,108,0.28],"ping":[770,1100,0.45],"reward":[523,1046,0.78],"unload":[330,495,0.31],"warn":[228,171,0.54],"jet":[75,195,1.5],"fly":[168,61,1.15],"day":[440,660,0.65],"undo":[400,215,0.17],"air":[69,69,2.0]}
    for k in notes:
        var v=notes[k]
        var wav=AudioStreamWAV.new()
        wav.format=AudioStreamWAV.FORMAT_16_BITS
        wav.mix_rate=22050
        var buf=PackedByteArray()
        var n=int(v[2]*22050)
        buf.resize(n*2)
        var noise=0.0
        var ph=0.0
        for i in range(n):
            var u=float(i)/n
            var f=lerpf(v[0],v[1],smoothstep(0.18,0.62,u))
            ph+=TAU*f/22050.0
            noise=lerpf(noise,rng.randf_range(-1,1),0.13)
            var s=sin(ph)+0.27*sin(ph*2.002)+0.14*sin(ph*3)
            if k in ["jet","fly","air"]:
                s=0.33*sin(ph)+0.18*sin(ph*1.04)+2.2*noise
            if k=="reward":s+=sin(ph*1.5)*0.32
            var gain=sin(PI*u) if k in ["jet","fly"] else minf(1.0,u*16)*pow(1-u,2)
            if k=="air":gain=0.28+0.12*cos(u*TAU)
            buf.encode_s16(i*2,int(clampf(gain*s*7600,-32000,32000)))
        wav.data=buf
        if k=="air":
            wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
            wav.loop_end=n
        sounds[k]=wav
    for i in 13:
        var player=AudioStreamPlayer.new()
        add_child(player)
        voices.append(player)
    hum=voices.pop_back()
    hum.stream=sounds.air
    hum.volume_db=-34
    if not check:hum.play()

func cue(key="tap",pitch=1.0):
    if check or not sound:return
    for v in voices:
        if not v.playing:
            v.stream=sounds[key]
            v.volume_db=-11 if key not in ["fly","jet"] else -15
            v.pitch_scale=pitch
            v.play()
            break

func notice(key,noise="ping"):
    flash=key
    flash_timer=1.8
    cue(noise)

func reset():
    strip_start=Vector2.INF
    relocating=false
    move_backup={}
    picked=[]
    straight_taxi=false
    saving_now=false
    save_feedback=0.0
    use_base=false
    economy=false
    base_dirty=true
    slow_seconds=0.0
    manual_start=false
    eye=MID
    zoom_level=1.0
    mirror_id=-1
    mirror_pick=false
    pan_drag=0
    view_angle=0.0
    hubs={}
    hub_offsets={}
    hub_kind=0
    rail_nodes=[]
    tracks=[]
    station_seq=1
    rail_backup=[]
    transferred=0
    rail_src=-1
    roads={}
    default_lanes.clear()
    road_paths.clear()
    end_road()
    angles={}
    lengths={}
    stages={}
    branches={}
    reach_lengths={}
    editing=-1
    gesture=-1
    saved_editor=[]
    plan=-1
    sitepos=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
    levels=[0,0,0,0]
    freq=[1,1,1,1]
    clock=0.0
    day=0.0
    daily=0
    days=0
    history=0
    pax=0
    axes=[[],[]]
    sketch=[]
    edit_strip=-1
    flanked=false
    previous_grid={}
    primary=false
    runway=0
    terminal=0
    shift=0.0
    shift_y=0.0
    dragging_hall=false
    facade=0
    styled=0
    transit=[false,false,false,false]
    waiting=[0,0,0,0]
    carried=[0,0,0,0]
    hangar=false
    parked=0
    fleet=[]
    idle_bays={}
    outbound=0
    dispatch_at=0.0
    flown=0
    stored=0
    stand_count=0
    gates={}
    bridges=10
    stock=50
    renew=0
    permits=0
    gifts=[]
    hall_tokens=1
    depot_tokens=0
    pad_tokens=3
    length_tokens=0
    extension={}
    selected_strip=-1
    legacy_tokens=0
    resume_award=false
    piers=0
    designs={}
    roots={}
    mouths={}
    radial={}
    chosen=-1
    spacing=0
    bay_angles={}
    accessory_angles={}
    pads=[]
    retiring={}
    depot=Vector2(1203,664)
    more_depots={}
    link_stock=0.0
    halls_linked=[]
    corridor=false
    extras=[]
    wings=[]
    roof_paths=[]
    sat_group={}
    manual={}
    manual_seq=1000000
    selected_sat=-1
    pier_origin=Vector2.INF
    custom={}
    next_id=1
    pier=false
    second=false
    segments=[]
    invalidate_taxi()
    graph={}
    taxi_samples.clear()
    lane_cells.clear()
    undo=[]
    planes=[]
    pending=0
    spawn_id=0
    block_count=0
    demand=0.1
    cooldown=[0.0,0.0]
    lose=false
    tool=""
    lesson=0
    speed=0
    paused=false
    drag=false
    draw_path=[]
    flash_timer=0.0
    hits.clear()

func reload_maps():
    pts=JSON.parse_string(get_parent().data_text("locations.json"))
    coasts=JSON.parse_string(get_parent().data_text("coasts.json"))
    set_site(site)
    base_dirty=true

func set_site(n):
    site=n
    city=int(n/5)
    fieldtex=get_parent().texture("field%d.png"%n)
    land=fieldtex.get_image()
    if coastal():bay=get_parent().texture("bay%d.png"%site)
    maptex=get_parent().texture("map%d.png"%city)

func home():
    delete_path=""
    reset()
    revision_page=false
    versions.clear()
    screen="home"
    files.clear()
    previews.clear()
    var stamps={}
    page=0
    if not check or OS.get_environment("MINI_AIRPORT_READ_TEST")=="1":
        for name in DirAccess.get_files_at("user://"):
            if not name.begins_with("airport_") or not name.ends_with(".save"):continue
            if vault!=null and vault.isDeleted(name):continue
            var path="user://"+name
            var file=FileAccess.open(path,FileAccess.READ)
            if not file or file.get_length()<16:continue
            var d=file.get_var()
            if d is Dictionary and d.has_all(["site","mode","segments","planes","gates","history"]) and d.site in range(15) and d.mode in range(4) and not d.get("lose",false):
                files.append(path)
                stamps[path]=int(d.get("saved_at",FileAccess.get_modified_time(path)*1000))
                previews[path]=[d.mode,int(d.site/5),Time.get_datetime_string_from_unix_time(int(stamps[path]/1000)+Time.get_time_zone_from_system().bias*60,true).left(16)]
        files.sort_custom(func(a,b):return stamps[a]>stamps[b] or (stamps[a]==stamps[b] and a>b))
    saved=not files.is_empty()
    if saved:savefile=files[0]
    set_site(0)

func fresh():
    if not check:
        var stamp=int(Time.get_unix_time_from_system()*1000000)
        savefile="user://airport_%d.save"%stamp
        while FileAccess.file_exists(savefile):
            stamp+=1
            savefile="user://airport_%d.save"%stamp
    else:savefile="user://verify-only.save"

func map_page(n):
    if screen!="map": reset()
    set_site(n*5)
    screen="map"

func empty_field():
    reset()
    manual_start=true
    paused=true

func begin():
    fresh()
    empty_field()
    screen="play"
    update_camera()
    save_run()
    cue("day")

func power():
    if mode==3:return 4
    var k=0
    for n in [300,1000,6000,15000]:
        if history>=n:k+=1
    return k

func form_count():
    if mode==3:return 9
    var k=0
    for n in MILES:
        if history>=n:k+=1
    return k

func stand_pos(i):
    if i>=stand_count-pads.size():return pads[i-stand_count+pads.size()]
    if compact_field():return Vector2(840+(i%3)*52,710+int(i/3)*58)
    if pier:return Vector2(1351+46*(i%2),490+int(i/2)*61)
    return Vector2((1032 if flanked else 1150)+(i%3)*52,493+int(i/3)*63)

const PLANS=[
    [[-1,0,1,0]],
    [[-1,-1,-1,1,1,1]],
    [[-1,-1,1,-1],[0,-1,0,1]],
    [[-1,-1,-1,1,1,1,1,-1]],
    [[-1,-1,1,1],[-1,1,1,-1]],
    [[-1,-1,0,0,1,-1],[0,0,0,1]],
    [[-1,-1,-1,1],[1,-1,1,1],[-1,0,1,0]],
    [[-1,1,1,1],[-.9,1,-.9,-1],[0,1,0,-1],[.9,1,.9,-1]],
    [[-1,1,0,.48,1,1],[0,.48,0,-.48],[-.78,-1,0,-.48,.78,-1]],
    [[-1,-.45,0,0,1,-.45],[-.8,.92,0,0,.8,.92],[0,-1.18,0,1.06]]
]
var designs={}
var roots={}
var chosen=-1
var spacing=0
var bay_angles={}
var pads=[]
var retiring={}
var depot=Vector2(1203,664)
var more_depots={}
var link_stock=0.0
var halls_linked=[]
var corridor=false

func depots():
    var d=more_depots.duplicate()
    if hangar:d[-1]=depot
    return d
func depot_pos(id):
    return depot if id==-1 else more_depots.get(id,depot)


func design(b):
    return designs.get(b.id,[0,0])

func skeleton(p,k,w,h):
    var lines=[]
    for row in PLANS[k]:
        var points=[]
        for j in range(0,row.size(),2):
            points.append(p+Vector2(row[j]*w,row[j+1]*h))
        lines.append(points)
    return lines

func roof_lines(b):
    var k=design(b)[0]
    return skeleton(b.p-Vector2(0,12),k,(b.n*72-18)*span(b),40*span(b) if k!=0 else 0)

func paint_roof(b):
    if design(b)[0] in [4,9]:
        radial_art(b)
        return
    var k=design(b)[0]
    var paths=roof_lines(b)
    var hub=b.p-Vector2(0,12)
    var light=Color("fafbfa")
    var beam=Color("a7bbc7")
    var glass=Color("7794a8")
    if k in [4,5,8,9]:
        disk(hub+Vector2(2,5),35,SHADE)
    for z in 5:
        for row in paths:
            var pts2=[]
            for j in row:pts2.append(j+(Vector2(3,5) if z==0 else Vector2.ZERO))
            var width=[36,34,30,22,16][z]
            var tint=[SHADE,INK,light,beam,light][z]
            stroke(pts2,tint,width)
            for q in pts2:disk(q,width*.5,tint)
    for row in paths:
        for i in range(1,row.size()):
            var a=row[i-1]
            var v=row[i]-a
            var normal=v.normalized().orthogonal()
            for j in range(6,int(v.length()),12):
                var c=a+v.normalized()*j
                line(c-normal*13,c+normal*13,Color("cfdae1"),1.4)
            dashed(a,row[i],glass,4,8)
    if k in [4,5,8,9]:
        disk(hub,31,light)
        for radius in [13,19,25]:ring(hub,radius,beam,2)
        disk(hub,10,glass)


var radial={}
func radial_hub(b):
    return b.p if b.id!=0 else Vector2(b.p.x,shift_y+(496 if flanked and design(b)[0]==9 else (640 if design(b)[0]==9 else 606)))

func rays(b):
    return branches.get(b.id,[-135,-45,45,135] if design(b)[0]==4 else [-204,-147,-90,-33,24])

func radial_slots(b):
    var center=radial_hub(b)
    var code=design(b)[0]
    var d=design(b)[1]
    var j=0
    for angle in rays(b):
        var v=Vector2.from_angle(deg_to_rad(angle))
        var spread=21 if code==4 else 14
        var offsets=([0] if d==0 else ([-11,11] if d==1 else [-spread,0,spread]))
        for offset in offsets:
            var dir=v.rotated(deg_to_rad(offset))
            var idx=b.id*100+j
            if b.id==0 and j>=10:idx+=4
            var dist=arm_length(b,rays(b).find(angle))+(46 if offset==0 else 35)
            var target=center+dir*dist
            var source=center+v*(arm_length(b,rays(b).find(angle))-(0 if offset==0 else 17))+v.rotated(PI/2)*sign(offset)*12
            var outer=center+dir*(arm_length(b,rays(b).find(angle))+82)
            var sign_x=1 if dir.x>0 else -1
            var path=[]
            if dir.y<-.63:
                path.append(Vector2(outer.x,spine_y() if code==9 else 416))
            else:
                path.append(Vector2(center.x+sign_x*(arm_length(b,rays(b).find(angle))+84),spine_y() if code==9 else 416))
                path.append(Vector2(center.x+sign_x*(arm_length(b,rays(b).find(angle))+84),outer.y))
            path.append(outer)
            radial[idx]=path
            roots[idx]=source
            custom[idx]=target
            j+=1
        if span(b)>=1.28 or (code==9 and d==2):
            for sign_side in [-1,1]:
                if code==9 and ((angle==rays(b)[0] and sign_side==1) or (angle==rays(b)[-1] and sign_side==-1)):continue
                if code==9 and span(b)<1.5 and sign_side==1:continue
                var count=2 if span(b)>=1.7 else 1
                for m in count:
                    var idx=b.id*100+j
                    if b.id==0 and j>=10:idx+=4
                    var n=v.orthogonal()*sign_side
                    var along=arm_length(b,rays(b).find(angle))-42-m*35
                    if code==9 and m==1 and sign_side==1:continue
                    roots[idx]=center+v*along+n*14
                    custom[idx]=center+v*along+n*(clampf(along*0.54,32,42) if code==9 else 49)
                    radial[idx]=[center+v*(arm_length(b,rays(b).find(angle))+76)+n*68,custom[idx]+n*24]
                    j+=1

func gate_path(k,reverse=false):
    var result=[] if k>=REMOTE else (radial[k].duplicate() if radial.has(k) else [Vector2(720+shift,474),approach(k)])
    if reverse:result.reverse()
    return result

func radial_road(b):
    var center=radial_hub(b)
    var y=center.y+86
    var wide=design(b)[0]==9
    var loop=racetrack(center.x-25,y,50,50,24) if wide else racetrack(center.x-36,y,72,38,18)
    for width in [11,7]:
        var col=LIGHT if width==11 else GRAY
        stroke([Vector2(center.x,y+(50 if wide else 38)),Vector2(center.x,930)],col,width)
        stroke(loop,col,width)
    disk(Vector2(center.x,y+(25 if wide else 19)),12 if wide else 8,Color("acc5a3"))

func radial_art(b):
    var center=radial_hub(b)
    var star=design(b)[0]==9
    var glass=Color("7191a6")
    var steel=Color("b6c8d3")
    var snow=Color("fcfcf8")
    for angle in rays(b):
        var v=Vector2.from_angle(deg_to_rad(angle))
        var n=v.orthogonal()
        var tip=center+v*arm_length(b,rays(b).find(angle))
        for z in 4:
            var radius=[19,17,15,11][z]
            var col=[SHADE,INK,snow,steel][z]
            var a=center+(Vector2(3,4) if z==0 else Vector2.ZERO)
            var t0=tip+a-center
            var widen=12 if star else 2
            poly([a+n*(radius+widen),t0+n*radius,t0-n*radius,a-n*(radius+widen)],col)
            disk(t0,radius,col)
        line(center,tip,snow,16)
        for j in range(36,int(arm_length(b,rays(b).find(angle))),11):
            var r=center+v*j
            line(r-n*11,r+n*11,Color("cddce2"),1.5)
        dashed(center+v*34,tip,glass,4,7)
        disk(tip,6,snow)
        disk(tip,3,glass)
    disk(center,43 if star else 33,snow)
    for j in (10 if star else 8):
        var u=Vector2.from_angle(j*TAU/(10 if star else 8))
        line(center+u*16,center+u*(40 if star else 31),steel,2.5)
    disk(center,23,steel)
    disk(center,19,snow)
    disk(center,14,glass)
    ring(center,9,Color("bedae5"),2)

func roof_slots(b):
    if design(b)[0] in [4,9]:
        radial_slots(b)
        return
    var k=design(b)[0]
    var lines=roof_lines(b)
    var width=(b.n*72-18)*span(b)
    var count=maxi(5 if mode==3 and k==0 else 2,floori(width*2/[68,50,39][design(b)[1]])+1)
    for j in count:
        var x=b.p.x-width+2.0*width*j/(count-1)
        var best=INF
        var anchor=b.p
        for row in lines:
            for i in range(1,row.size()):
                var a=row[i-1]
                var c=row[i]
                if is_equal_approx(a.x,c.x):a=Vector2(a.x,minf(a.y,c.y))
                var near=Geometry2D.get_closest_point_to_segment(Vector2(x,b.p.y-100),a,c)
                if absf(c.x-a.x)>0.1:near=a.lerp(c,clampf((x-a.x)/(c.x-a.x),0,1))
                var cost=absf(near.x-x)*2+near.y
                if cost<best:
                    best=cost
                    anchor=near
        var idx=b.id*100+j
        if b.id==0 and j>=10:idx+=4
        roots[idx]=anchor
        custom[idx]=Vector2(x,anchor.y-53)

func bridge_art(p,q):
    var mid=p.lerp(q,.55)+(q-p).normalized().orthogonal()*5
    var end=q.move_toward(mid,6)
    var path=[p,mid,end]
    stroke(path,INK,4)
    stroke(path,LIGHT,2)
    disk(mid,3,INK)
    disk(mid,1.8,Color('b9c9d0'))
    disk(end,3,HONEY)

func picker():
    box(306,108,828,86,35,LIGHT)
    for k in 10:
        var p=Vector2(360+k*80,151)
        var locked=mode!=3 and history<300
        if chosen==k:icon_face(p,34,INK)
        for line_pts in skeleton(p,k,18 if k==4 else 23,18 if k==4 else 16):
            stroke(line_pts,LIGHT if chosen==k else (GRAY if locked else INK),6)
        if locked:icon("locked",p+Vector2(20,19),GRAY,.55)
        hits.append([p,35,"shape"+str(k)])
    for i in 3:
        var p=Vector2(638+i*82,232)
        icon_face(p,29,SKY if i==spacing else LIGHT)
        for j in i+2:disk(p+Vector2((j-(i+1)*.5)*11,0),3,LIGHT if i==spacing else INK)
        hits.append([p,30,"space"+str(i)])

func support_ok(p):
    for i in axes.size():
        if strip_on(i) and Geometry2D.get_closest_point_to_segment(p,axis(i)[0],axis(i)[1]).distance_to(p)<55:return false
    var size=Vector2(110,60) if tool=="depot" else Vector2(50,54)
    var r=Rect2(p-size/2,size)
    if not WORLD.grow(-18).encloses(r):return false
    if not ground(p):return false
    for b in buildings():
        if r.intersects(hull(b).grow(8)):return false
    for k in slot_list():
        if r.grow(22).has_point(slot_pos(k)):return false
    for i in stand_count:
        if r.grow_individual(25,27,25,27).has_point(stand_pos(i)):return false
    for pos in depots().values():
        if r.intersects(Rect2(pos-Vector2(54,28),Vector2(108,56))):return false
    return true

func support_click(p):
    if not support_ok(p) or (mode!=3 and ((tool=="pad" and pad_tokens<=0) or (tool=="depot" and depot_tokens<=0))):
        cue("warn")
        return
    if tool=="pad":
        invalidate_taxi()
        pads.append(p)
        stand_count+=1
        if mode!=3:pad_tokens-=1
    else:
        if hangar:
            var key=-2
            while more_depots.has(key):key-=1
            more_depots[key]=p
        else:
            depot=p
            hangar=true
        if mode!=3:depot_tokens-=1
        tool=""
    cue("ramp")

var angles={}
var lengths={}
var branches={}
var reach_lengths={}
var stages={}
var editing=-1
var gesture_start=Vector2.ZERO
var move_anchor=Vector2.ZERO
var moved_ids={}
var last_slots={}
var gesture=-1
var saved_editor=[]
var blocked=false

func pivot(b):
    return radial_hub(b) if design(b)[0] in [4,9] else b.p
func pose(b):
    var c=pivot(b)
    var spin=angles.get(b.id,0.0)
    return Transform2D(spin,c-c.rotated(spin))
func hull(b):
    return pose(b)*footprint(b)
func span(b):
    return lengths.get(b.id,1.0)
func arm_length(b,index=-1):
    var lengths1=reach_lengths.get(b.id,{})
    if index>=0:return lengths1.get(index,101.0)*span(b)
    var longest=101.0
    for v in lengths1.values():longest=maxf(longest,v)
    return longest*span(b)
func focus():
    for b in buildings():
        if b.id==editing:return b
    return {}
var relocating=false
var move_backup={}
var picked=[]
var lane_selection=[]
var lane_angle=0.0

func lane_center(group):
    var lo=segments[group[0]][0]
    var hi=lo
    for i in range(group[0],group[0]+group[1]):
        for v in segments[i]:
            lo=lo.min(v)
            hi=hi.max(v)
    return (lo+hi)*.5

func lane_handle():
    return lane_selection[1]+Vector2.from_angle(lane_angle)*86/zoom_level

func lane_ui():
    var c=lane_selection[1]
    var handle=lane_handle()
    var group=lane_selection[0]
    for j in range(group[0],group[0]+group[1]):
        line(segments[j][0],segments[j][1],SKY,5/zoom_level)
    ring(c,86/zoom_level,Color(SKY,.55),2/zoom_level)
    disk(c,6/zoom_level,SKY)
    disk(handle,21/zoom_level,CORAL if blocked else SKY)
    icon("reset",handle,LIGHT,.75/zoom_level)
    edit_actions()

func start_edit(position_only=false):
    active_arm=-1
    if not position_only and (buildings().is_empty() or (mode!=3 and renew<=0)):
        cue("warn")
        return
    paused=true
    tool="geometry"
    gesture=-1
    lane_selection=[]
    relocating=position_only
    picked=[]
    move_backup={}
    if relocating:
        chosen=-1
        areas.clear()
        hits.clear()
        for field in ["bay_angles","accessory_angles","pads","depot","more_depots","segments","axes","sitepos","rail_nodes","manual","gates","hubs","transit","hub_offsets"]:
            var value=get(field)
            move_backup[field]=value.duplicate(true) if value is Array or value is Dictionary else value
    editing=-1 if buildings().is_empty() else buildings()[0].id
    moved_ids.clear()
    last_slots.clear()
    for k in gates:last_slots[k]=slot_pos(k)
    for j in stand_count:last_slots[REMOTE+j]=stand_pos(j)
    saved_editor=[angles.duplicate(true),lengths.duplicate(true),branches.duplicate(true),terminal,extras.duplicate(true),wings.duplicate(true),designs.duplicate(true),shift,shift_y,roads.duplicate(true),reach_lengths.duplicate(true)]
    blocked=false

func cancel_edit():
    for field in move_backup:set(field,move_backup[field])
    move_backup={}
    picked=[]
    relocating=false
    rebuild_junctions()
    if not saved_editor.is_empty():
        angles=saved_editor[0]
        lengths=saved_editor[1]
        branches=saved_editor[2]
        terminal=saved_editor[3]
        extras=saved_editor[4]
        wings=saved_editor[5]
        designs=saved_editor[6]
        shift=saved_editor[7]
        shift_y=saved_editor[8]
        roads=saved_editor[9]
        reach_lengths=saved_editor[10]
        moved_ids.clear()
    refresh_slots()
    saved_editor=[]
    tool=""
    gesture=-1

func international():
    return history>=100000 and runway==2 and 4 in gates.values() and not stages.is_empty() and stages.values().max()>=6

func finish_edit():
    var b=focus()
    if b.is_empty() and not relocating:return
    if relocating:
        base_dirty=true
        rebuild_junctions()
        rail_sync()
    if not relocating and mode==3:
        if red_roof(editing):
            designs[editing]=[0,1]
            stages[editing]=1
            if editing==0:facade=1
    elif not relocating:
        roads.erase(str(editing)+"r")
        roads.erase(str(editing)+"o")
    if mode!=3 and not relocating:
        if renew<=0:return
        renew-=1
        var stage=stages.get(editing,0)+1
        stages[editing]=stage
        if not designs.has(editing):designs[editing]=[0,1]
        if editing==0:facade=1
        if stage>1:
            lengths[editing]=minf(1.85,maxf(span(b),1+.17*(stage-1)))
            designs[editing][1]=2
        if stage>=6 and history>=100000:
            runway=2
            for k in gates:gates[k]=4
    saved_editor=[]
    refresh_slots()
    for k in gates.keys():
        if k not in slot_list():
            gates.erase(k)
            if mode!=3:bridges+=1
        elif not relocating and mode!=3 and gate_owner(k)==editing:gates[k]=maxi(gates[k],power())
    for a in planes.duplicate():
        if relocating and a.phase=="park" and not a.path.is_empty():
            a.path[-1]=depot_pos(a.bay) if a.bay<0 else stand_pos(a.bay)
        if a.g<0:continue
        if a.g<REMOTE and not gates.has(a.g):
            planes.erase(a)
            continue
        if last_slots.has(a.g) and last_slots[a.g]!=slot_pos(a.g):
            if a.phase in ["unload","shuttle","wait","load","hold_exit"]:a.p=slot_pos(a.g)
            elif a.phase=="in":
                var fresh_route=taxi_final(a.g)+[slot_pos(a.g)]
                while not a.path.is_empty() and not graph.has(a.path.back()):a.path.pop_back()
                a.path.append_array(fresh_route)
    relocating=false
    move_backup={}
    picked=[]
    moved_ids.clear()
    last_slots.clear()
    tool=""
    gesture=-1
    cue("reward")

func resize_hall(b,f):
    if not designs.has(b.id):
        var size=clampi(roundi(1.0+(f-.75)*3.6),1,5)
        if b.id==0:terminal=size
        else:b.n=size
    else:lengths[b.id]=f

func arm_pos(b,i):
    return pivot(b)+Vector2.from_angle(deg_to_rad(rays(b)[i])+angles.get(b.id,0.0))*arm_length(b,i)

func twist(p):
    if not relocating:return
    if gesture==21:
        var c=object_center()
        if c!=Vector2.INF and p.distance_to(c)*zoom_level>10:
            var angle=(p-c).angle()
            transform_object(wrapf(angle-turn_offset,-PI,PI),Vector2.ZERO)
            turn_offset=angle
        return
    if gesture==20:
        reposition(p)
        return
    var b=focus()
    if b.is_empty():return
    if gesture==12:
        move_hall(b,p)
        return
    var c=pivot(b)
    var a=(p-c).angle()-turn_offset
    var before=angles.get(b.id,0.0)
    var radius_before=[]
    for j in rays(b).size():radius_before.append(arm_length(b,j))
    var previous_rays=rays(b).duplicate()
    blocked=false
    if gesture==10:
        angles[b.id]=a
        if relocating:
            for suffix in ["r","o"]:
                var path=roads.get(str(b.id)+suffix,[])
                for i in path.size():
                    var weight=1.0 if suffix=="o" else 1.0-float(i)/maxi(1,path.size()-1)
                    path[i]=c+(path[i]-c).rotated(wrapf(a-before,-PI,PI)*weight)
    elif gesture==11:
        var f=snappedf(lerpf(.75,1.85,clampf((p.x-512)/416,0,1)),.05)
        if mode!=3:return
        resize_hall(b,f)
    elif gesture>=0 and gesture<5:
        var f=rad_to_deg(a-angles.get(b.id,0.0))
        var directions=rays(b).duplicate()
        directions[gesture]=f
        branches[b.id]=directions
        if not reach_lengths.has(b.id):reach_lengths[b.id]={}
        reach_lengths[b.id][gesture]=clampf(p.distance_to(c)/span(b),62,320)
    for w in wings:
        if w.owner!=b.id:continue
        var delta=angles.get(b.id,0.0)-before
        if w.has("link_from"):
            w.link_from=c+(w.link_from-c).rotated(delta)
            continue
        var root=w.root
        if w.has("ray") and design(b)[0] in [4,9] and w.ray<rays(b).size() and w.ray<previous_rays.size():
            delta+=deg_to_rad(rays(b)[w.ray]-previous_rays[w.ray])
            w.root=c+(root-c).rotated(delta)*arm_length(b,w.ray)/radius_before[w.ray]
        else:w.root=c+(root-c).rotated(delta)
        w.step=w.step.rotated(delta)
        if w.has("nodes"):
            for i in w.nodes.size():w.nodes[i]=w.root+(w.nodes[i]-root).rotated(delta)
        if delta!=0:w.offset=w.get("offset",Vector2(w.side*42,-8)).rotated(delta)
    refresh_slots()

func arm_at(b,p,tip_only=false):
    var best=24.0
    var index=-1
    for i in rays(b).size():
        var end=arm_pos(b,i)
        var start=end if tip_only else pivot(b).lerp(end,.42)
        var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,start,end)) if not tip_only else p.distance_to(end)
        if d<best:
            best=d
            index=i
    return index

func edit_press(p):
    if relocating:
        pick_object(p)
        return
    for hall1 in buildings():
        for part in panels(hall1):
            if Geometry2D.is_point_in_polygon(p,part):
                editing=hall1.id
                cue("ping")
                return

func hits_rect(rectangle,a,b):
    if rectangle.has_point(a) or rectangle.has_point(b):return true
    var corners=[rectangle.position,Vector2(rectangle.end.x,rectangle.position.y),rectangle.end,Vector2(rectangle.position.x,rectangle.end.y)]
    for j in 4:
        if Geometry2D.segment_intersects_segment(a,b,corners[j],corners[(j+1)%4])!=null:return true
    return false

func move_hall(b,p):
    var delta=(p-move_anchor-b.p).snapped(Vector2(2,2))
    if delta==Vector2.ZERO:return
    blocked=false
    if not WORLD.has_point(b.p+delta):return
    if b.id==0:
        shift+=delta.x
        shift_y+=delta.y
    else:b.p+=delta
    for w in wings:
        if w.owner!=b.id:continue
        if w.has("link_from"):
            w.link_from+=delta
            continue
        w.root+=delta
        if w.has("nodes"):
            for i in w.nodes.size():w.nodes[i]+=delta
    for suffix in ["o","r"]:
        var key=str(b.id)+suffix
        if not roads.has(key):continue
        var path=roads[key]
        for j in path.size():path[j]+=delta*(1.0 if suffix=="o" else 1.0-float(j)/maxi(1,path.size()-1))
    moved_ids[b.id]=true
    refresh_slots()

func radius_of(b):
    return arm_length(b)+38 if design(b)[0] in [4,9] else clampf(72*b.n*span(b)+38,105,210)

func edit_actions():
    painting=false
    view_pose(Vector2.ZERO)
    button(Vector2(62,60),"back",30,false,"discard")
    button(Vector2(1360,60),"confirm",36,true,"apply_edit")

func edit_ui():
    if relocating and object_center()!=Vector2.INF:
        var pivot1=object_center()
        var handle1=object_handle()
        ring(pivot1,82/zoom_level,Color(SKY,.65),2/zoom_level)
        disk(handle1,21/zoom_level,SKY)
        icon("reset",handle1,LIGHT,.75/zoom_level)
        edit_actions()
        return
    if relocating and not lane_selection.is_empty():
        lane_ui()
        return
    var b=focus()
    if relocating:
        for w in wings:
            var tip=wing_node(w,w.n)
            disk(tip,14/zoom_level,HONEY)
            disk(tip,6/zoom_level,LIGHT)
        if gesture==20:disk(hover,10/zoom_level,CORAL if blocked else SKY)
    if b.is_empty():
        edit_actions()
        return
    var c=pivot(b)
    var radius=maxf(radius_of(b),78/zoom_level)
    if not relocating:
        for hall1 in buildings():
            var pin=pivot(hall1)
            icon_face(pin,23,CORAL if hall1.id==editing else LIGHT)
            icon("renew",pin,LIGHT if hall1.id==editing else INK)
        edit_actions()
        return
    else:
        ring(c,radius,Color(.1,.35,.6,.52),3)
        disk(c,19,CORAL if blocked and gesture==12 else SKY)
        for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
            var tip=c+direction*13
            line(c,tip,LIGHT,2)
            for side in [-1,1]:line(tip,tip-direction*4+direction.orthogonal()*side*4,LIGHT,2)
        var handle=c+Vector2.from_angle(angles.get(b.id,0.0))*radius
        disk(handle,21/zoom_level,SKY)
        icon("reset",handle,LIGHT,.75/zoom_level)
        for other in buildings():
            if other.id!=editing:plus_icon(pivot(other),19)
        if design(b)[0] in [4,9]:
            for i in rays(b).size():
                var q=arm_pos(b,i)
                disk(q,15,CORAL if gesture==i and blocked else HONEY)
                disk(q,6,LIGHT)
        if mode!=3:
            edit_actions()
            return
    painting=false
    view_pose(Vector2.ZERO)
    box(448,795,544,66,33,LIGHT)
    line(Vector2(512,828),Vector2(928,828),SAND,6)
    var ratio=(span(b)-.75)/1.1 if designs.has(b.id) else (b.n-1)/4.0
    var node=Vector2(512+416*ratio,828)
    line(Vector2(512,828),node,SKY,6)
    disk(node,14,SKY)
    for n in [-1,1]:line(Vector2(711+238*n,828),Vector2(729+238*n,828),INK,3)
    line(Vector2(958,819),Vector2(958,837),INK,3)
    button(Vector2(62,60),"back",30,false,"discard")
    button(Vector2(1360,60),"confirm",36,true,"apply_edit")

func buildings():
    var list=[]
    if terminal>0:list.append({"id":0,"p":Vector2(720+shift,570+shift_y),"n":terminal})
    list.append_array(extras)
    return list

func footprint(b):
    if design(b)[0] in [4,9]:return Rect2(radial_hub(b)-Vector2(105,105),Vector2(210,180))
    if design(b)[0]>0:return Rect2(b.p-Vector2(72*b.n,78),Vector2(144*b.n,126))
    return Rect2(b.p-Vector2(72*b.n,23),Vector2(144*b.n,46))

var mouths={}

var manual={}
var manual_seq=1000000
var pier_origin=Vector2.INF
var selected_sat=-1

func roof_edges():
    var edges=[]
    for b in buildings():
        if design(b)[0] in [4,9]:
            var c=pivot(b)
            for i in rays(b).size():
                var end=arm_pos(b,i)
                edges.append([b.id,i,c.lerp(end,.32),end])
        else:
            var rows=roof_lines(b) if designs.has(b.id) else [[b.p-Vector2(b.n*72-8,0),b.p+Vector2(b.n*72-8,0)]]
            var j=0
            for row in rows:
                for i in range(1,row.size()):
                    edges.append([b.id,j,pose(b)*row[i-1],pose(b)*row[i]])
                    j+=1
    for w in wings:
        for i in w.n:edges.append([w.id,i,wing_node(w,i),wing_node(w,i+1)])
    return edges

func edge_near(p,limit):
    var best=[]
    for e in roof_edges():
        var q=Geometry2D.get_closest_point_to_segment(p,e[2],e[3])
        if p.distance_to(q)<limit:
            limit=p.distance_to(q)
            best=e
    return best

func gate_owner(k):
    return manual[k].id if manual.has(k) else floori(k/100.0)

func manual_points(info,e):
    var base=e[2].lerp(e[3],info.u)
    var normal=(e[3]-e[2]).normalized().rotated(info.a)
    return [base,base+normal*info.len]

func bridge_proposal(p):
    var e=edge_near(p,78 if tool=="bridge" else 62)
    if e.is_empty():return {}
    var base=Geometry2D.get_closest_point_to_segment(p,e[2],e[3])
    var v=e[3]-e[2]
    if v.length()<1:return {}
    var dir=p-base
    if dir.length()<3:dir=v.orthogonal().normalized()
    var reach=clampf(dir.length(),37,54)
    if tool=="bridge" and gate_reach>0:reach=37.0 if gate_reach==1 else 54.0
    var info={"id":e[0],"segment":e[1],"u":base.distance_to(e[2])/v.length(),"a":v.angle_to(dir),"len":reach}
    var q=manual_points(info,e)[1]
    if relocating:return {"ok":true,"data":info,"base":base,"q":q}
    var ok=WORLD.grow(-26).has_point(q)
    for k in gates:
        if q.distance_to(slot_pos(k))<22:ok=false
    for other in roof_edges():
        if q.distance_to(Geometry2D.get_closest_point_to_segment(q,other[2],other[3]))<26:ok=false
    for b in buildings():
        if design(b)[0] in [4,9] and q.distance_to(pivot(b))<51:ok=false
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        if q.distance_to(Geometry2D.get_closest_point_to_segment(q,ab[0],ab[1]))<39:ok=false
    for i in stand_count:
        if q.distance_to(stand_pos(i))<32:ok=false
    return {"ok":ok,"data":info,"base":base,"q":q}

func bridge_click(p):
    for k in (slot_list() if gate_reach==0 or tool!="bridge" else []):
        if not gates.has(k) and slot_pos(k).distance_to(p)<14:
            for taken in gates:
                if slot_pos(taken).distance_to(slot_pos(k))<22:
                    cue("warn")
                    return
            place_gate(k)
            return
    var prop=bridge_proposal(p)
    if prop.is_empty() or not prop.ok or (mode!=3 and bridges<1):
        cue("warn")
        return
    var k=manual_seq
    manual_seq+=1
    manual[k]=prop.data
    refresh_slots()
    place_gate(k)

func sync_manual():
    if manual.is_empty():return
    var edges=roof_edges()
    for k in manual:
        var info=manual[k]
        for e in edges:
            if info.id!=e[0] or info.segment!=e[1]:continue
            var points=manual_points(info,e)
            roots[k]=points[0]
            custom[k]=points[1]
            break

func sat_at(p):
    for w in wings:
        if w.owner!=-1:continue
        for j in w.n:
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p,wing_node(w,j),wing_node(w,j+1)))<19:return w
    return {}

func satellite(id):
    for w in wings:
        if w.id==id and w.owner==-1:return w
    return {}

func nearest_hall(q):
    var near={}
    for b in buildings():
        if near.is_empty() or pivot(b).distance_to(q)<pivot(near).distance_to(q):near=b
    return near

func join_pier(p,q):
    var e=edge_near(p,48)
    var room=sat_at(q)
    if not e.is_empty() and not sat_at(p).is_empty() and room.is_empty() and not edge_near(q,32).is_empty() and edge_near(q,32)[0]!=e[0]:
        if not edge_near(q,32).is_empty():join_pier(q,p)
        else:cue("warn")
        return
    if e.is_empty() or (mode!=3 and piers==0):
        cue("warn")
        return
    var origin=Geometry2D.get_closest_point_to_segment(p,e[2],e[3])
    var owner=e[0]
    for w in wings:
        if owner==w.id:owner=w.owner
    if owner<0:
        if not room.is_empty():
            var dest=edge_near(q,20)
            if dest.is_empty() or (dest[0]==e[0] and dest[1]==e[1]):return
            q=Geometry2D.get_closest_point_to_segment(q,dest[2],dest[3])
            for tip in [dest[2],dest[3]]:
                if q.distance_to(tip)<9:q=tip
        for w in wings:
            if w.id==e[0]:
                var from=wing_node(w,w.n)
                if origin.distance_to(from)>22:
                    if not pier_clear(origin,q,-1) or origin.distance_to(q)<24:return
                    wings.append({"root":origin,"step":q-origin,"n":1,"id":next_id,"owner":-1,"side":1,"offset":(q-origin).normalized().orthogonal()*42,"parent_sat":w.id})
                    next_id+=1
                    if mode!=3:piers-=1
                    refresh_slots()
                    cue("link")
                    return
                if not pier_clear(from,q,-1) or from.distance_to(q)<24:return
                if not w.has("nodes"):w.nodes=wing_path(w).slice(1)
                w.nodes.append(q)
                w.step=q-from
                w.n+=1
                refresh_slots()
                cue("link")
                return
    if owner<0:return
    if not room.is_empty():q=room.root
    if origin.distance_to(q)<24 or not pier_clear(origin,q,owner):return
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        if Geometry2D.segment_intersects_segment(origin,q,ab[0],ab[1])!=null or q.distance_to(Geometry2D.get_closest_point_to_segment(q,ab[0],ab[1]))<36:
            cue("warn")
            return
    if room.is_empty():
        if not WORLD.grow(-26).has_point(q):return
        var step=q-origin
        wings.append({"free":true,"id":next_id,"owner":owner,"root":origin,"step":step,"n":1,"offset":step.normalized()*39,"side":1})
        next_id+=1
    else:
        room.owner=owner
        room.erase("mono")
        room.link_from=origin
        room.anchor=[e[0],e[1],origin.distance_to(e[2])/maxf(1,e[2].distance_to(e[3]))]
        selected_sat=-1
    if mode!=3:piers-=1
    refresh_slots()
    cue("link")

func endpoint(anchor):
    for edge in roof_edges():
        if edge[0]==anchor[0] and edge[1]==anchor[1]:return edge[2].lerp(edge[3],anchor[2])
    return null

func build_corridor(p,q):
    var anchors=[]
    for at in [p,q]:
        var edge=edge_near(at,45)
        if edge.is_empty():return false
        var point=Geometry2D.get_closest_point_to_segment(at,edge[2],edge[3])
        anchors.append([edge[0],edge[1],point.distance_to(edge[2])/maxf(.01,edge[2].distance_to(edge[3]))])
    if anchors[0][0]==anchors[1][0] and (satellite(anchors[0][0]).is_empty() or anchors[0][1]==anchors[1][1]):return false
    var a=endpoint(anchors[0])
    var b=endpoint(anchors[1])
    var distance=a.distance_to(b)
    if distance<1 or (mode!=3 and distance>link_stock+.001):return false
    for existing in halls_linked:
        var x=endpoint(existing[0])
        var y=endpoint(existing[1])
        if x==null or y==null:continue
        if (x.distance_to(a)<2 and y.distance_to(b)<2) or (x.distance_to(b)<2 and y.distance_to(a)<2):return false
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        var pair=Geometry2D.get_closest_points_between_segments(a,b,ab[0],ab[1])
        if pair[0].distance_to(pair[1])<31:return false
    if mode!=3:link_stock=maxf(0,link_stock-distance)
    halls_linked.append(anchors)
    refresh_slots()
    base_dirty=true
    return true

func sat_controls():
    if mode==3 or link_stock>0:button(Vector2(555,145),"corridor",29,corridor)
    var w=satellite(selected_sat)
    if w.is_empty() or buildings().is_empty():return
    var mono=w.get("mono",false)
    button(Vector2(900,145),"shuttle",29,not mono,"bus_service")
    button(Vector2(976,145),"metro",29,mono,"mono_service")
    ring(camera()*(w.root.lerp(wing_node(w,1),.5)),31,SKY,2)

func sat_links():
    for w in wings:
        if w.has("link_from"):
            stroke([w.link_from,w.root],INK,17)
            stroke([w.link_from,w.root],LIGHT,14)
            dashed(w.link_from,w.root,GRAY,2,6)
        if w.owner!=-1 or buildings().is_empty() or sat_group.get(w.id,w.id)!=w.id:continue
        var a=w.root.lerp(wing_node(w,1),.5)
        var end=pivot(nearest_hall(a))
        if w.get("mono",false):
            line(a,end,INK,6)
            line(a,end,LIGHT,2)
            if drawing_base:continue
            var pos=a.lerp(end,.5-.5*cos(clock*PI/8))
            box(pos.x-12,pos.y-6,24,12,5,SKY)
            rect(pos.x-7,pos.y-3,14,6,LIGHT)
        elif tool=="pier":dashed(a,end,HONEY,2,7)

func transfer_delay(k):
    if k>=REMOTE:return 20.0
    var owner=gate_owner(k)
    var w=satellite(sat_group.get(owner,owner))
    if w.is_empty():return 0.0
    return 8.0 if w.get("mono",false) else 20.0

var roof_paths=[]
var sat_group={}

func rebuild_roofs():
    roof_paths=[]
    sat_group={}
    var edges=[]
    var silver=[INK,LIGHT,Color("acc3d0")]
    var tile=[INK,Color("c96148"),Color("e58b67")]
    for w in wings:
        var path=wing_path(w)
        roof_paths.append([path,tile if red_roof(w.owner) else silver,[23,19,6]])
        if w.owner==-1:
            sat_group[w.id]=w.id
            for j in w.n:edges.append([w.id,path[j],path[j+1]])
    for anchors in halls_linked:
        var a=endpoint(anchors[0])
        var b=endpoint(anchors[1])
        if a==null or b==null:continue
        roof_paths.append([[a,b],silver,[17,13,4]])
        for anchor in anchors:
            if sat_group.has(anchor[0]):edges.append([anchor[0],a,b])
    if sat_group.size()<2:return
    for i in edges.size():
        var a=edges[i]
        for j in i:
            var b=edges[j]
            var root_a=sat_group[a[0]]
            var root_b=sat_group[b[0]]
            if root_a==root_b:continue
            var pair=Geometry2D.get_closest_points_between_segments(a[1],a[2],b[1],b[2])
            if pair[0].distance_squared_to(pair[1])>4:continue
            for id in sat_group:
                if sat_group[id]==maxi(root_a,root_b):sat_group[id]=mini(root_a,root_b)

func refresh_slots():
    rebuild_roofs()
    rebuild_concourses()
    invalidate_taxi()
    mouths.clear()
    custom.clear()
    roots.clear()
    radial.clear()
    for b in buildings():
        if designs.has(b.id):roof_slots(b)
    for b in extras:
        if designs.has(b.id):continue
        for i in 2*b.n:
            var d=(1 if i%2 else -1)*(36+72*floori(i/2.0))
            custom[b.id*100+i]=b.p+Vector2(d,-66)
        if mode==3 and b.n==1:
            for i in [0,1,90,91,92]:custom[b.id*100+i]=b.p+Vector2({0:-28,1:28,90:-56,91:0,92:56}[i],-66)
    for b in buildings():
        if angles.get(b.id,0.0)==0:continue
        var xf=pose(b)
        for k in custom.keys():
            if floori(k/100.0)!=b.id:continue
            if not roots.has(k):roots[k]=custom[k]+Vector2(0,46)
            custom[k]=xf*custom[k]
            roots[k]=xf*roots[k]
            if radial.has(k):
                for j in radial[k].size():radial[k][j]=xf*radial[k][j]
    for w in wings:
        for i in w.n:
            custom[w.id*100+i]=wing_node(w,i+1)+w.get("offset",Vector2(w.side*42,-8))

    for w in wings:
        if w.has("link_from") and w.has("anchor"):
            for e in roof_edges():
                if w.anchor[0]==e[0] and w.anchor[1]==e[1]:
                    w.link_from=e[2].lerp(e[3],w.anchor[2])
                    break
    sync_manual()
    for k in custom:
        var owner=gate_owner(k)
        for wing in wings:
            if wing.id==owner:owner=-1 if wing.has("link_from") else wing.owner
        if owner==-1:
            mouths[k]=custom[k]+Vector2(0,-26)
            radial[k]=[mouths[k]]
            continue
        for b in buildings():
            if b.id!=owner:continue
            var xf=pose(b)
            var c=pivot(b)
            var q=xf.affine_inverse()*custom[k]
            if design(b)[0] in [4,9]:
                var radius=arm_length(b)+61
                mouths[k]=xf*(c+Vector2(0,-radius))
                var target=(q-c).angle()
                var sweep=wrapf(target+PI/2,-PI,PI)
                var pts2=[]
                for step in range(0,11):
                    pts2.append(xf*(c+Vector2.from_angle(-PI/2+sweep*step/10.0)*radius))
                if roots.has(k):pts2.append(custom[k]+(custom[k]-roots[k]).normalized()*15)
                radial[k]=pts2
            else:
                mouths[k]=xf*(c+Vector2(0,-96))
                radial[k]=[mouths[k],xf*Vector2(q.x,minf(q.y-20,c.y-90))]
            break

# Convex roof panels only. Roads, apron markings and gates share ground beneath.

func capsule(a,b,r,widen=0.0):
    var points=PackedVector2Array()
    for j in 24:
        var n=Vector2.from_angle(TAU*j/24)
        points.append(a+n*(r+widen))
        points.append(b+n*r)
    return Geometry2D.convex_hull(points).slice(0,-1)

func panels(b,preview=-1):
    var parts=[]
    var xf=pose(b)
    var k=preview if preview>=0 else design(b)[0]
    if preview<0 and not designs.has(b.id):
        var v=Vector2(72*b.n,23)
        var u=Vector2(v.x,-v.y)
        return [xf*PackedVector2Array([b.p-v,b.p+u,b.p+v,b.p-u])]
    if k in [4,9]:
        var c=radial_hub(b)
        var directions=branches.get(b.id,[-135,-45,45,135] if k==4 else [-204,-147,-90,-33,24])
        parts.append(capsule(c,c,43 if k==9 else 33))
        for angle in directions:
            var v=Vector2.from_angle(deg_to_rad(angle)+angles.get(b.id,0.0))
            var end=c+v*arm_length(b,directions.find(angle))
            var side=v.orthogonal()
            var base=29 if k==9 else 19
            parts.append(PackedVector2Array([c+side*base,end+side*17,end-side*17,c-side*base]))
            parts.append(capsule(end,end,17))
    else:
        var p=b.p-Vector2(0,12)
        for row in skeleton(p,k,(b.n*72-18)*span(b),40*span(b)):
            for j in range(1,row.size()):parts.append(capsule(xf*row[j-1],xf*row[j],17))
        if k in [5,8]:parts.append(capsule(p,p,31))
    return parts

func overlaps(left,right):
    for a in left:
        for b in right:
            for poly1 in Geometry2D.intersect_polygons(a,b):
                if absf(polygon_area(poly1))>.05:return true
    return false

func polygon_area(points):
    var area=0.0
    for j in points.size():area+=points[j].cross(points[j-1])
    return area*.5

func available(b):
    var parts=panels(b,chosen)
    for part in parts:
        for p in part:
            if not WORLD.has_point(p):return false
    for other in buildings():
        if other.id!=b.id and overlaps(parts,panels(other)):return false
    for wing in wings:
        if wing.owner==b.id:continue
        for k in wing.n:
            if overlaps(parts,[capsule(wing_node(wing,k),wing_node(wing,k+1),11)]):return false
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        var n=(ab[1]-ab[0]).normalized().orthogonal()*22
        if overlaps(parts,[PackedVector2Array([ab[0]+n,ab[1]+n,ab[1]-n,ab[0]-n])]):return false
    return true

var concourses=[]

func rebuild_concourses():
    concourses=[]
    var halls=buildings()
    var groups=[]
    for b in halls:groups.append(panels(b))
    for i in halls.size():
        for j in i:
            var best=3.1
            var pair=[]
            for a in groups[i]:
                for b in groups[j]:
                    for p in a:
                        for k in b.size():
                            var near=Geometry2D.get_closest_point_to_segment(p,b[k],b[k-1])
                            var dist=p.distance_to(near)
                            if dist<best:
                                best=dist
                                var mid=(p+near)*.5
                                var dir=(halls[i].p-halls[j].p).normalized()
                                pair=[mid-dir*14,mid+dir*14]
            if not pair.is_empty():concourses.append(pair)

func pier_clear(a,b,owner):
    var parts=[capsule(a,b,11)]
    for other in buildings():
        if other.id!=owner and overlaps(parts,panels(other)):return false
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        var pair=Geometry2D.get_closest_points_between_segments(a,b,ab[0],ab[1])
        if pair[0].distance_to(pair[1])<33:return false
    return WORLD.has_point(b)

func proposal(p):
    for b in (buildings() if mode==3 else []):
        if hull(b).grow(10).has_point(p):
            return {"id":b.id,"p":b.p,"n":b.n+1 if chosen<0 else maxi(b.n,2 if chosen>0 else 1)}
    return {"id":next_id,"p":p.snapped(Vector2(2,2)),"n":2 if chosen>0 else 1}

func proposal_copy(p):
    for b in buildings():
        if b.id!=mirror_id:continue
        var target=p.snapped(Vector2(12,12))
        if absf(target.x-pivot(b).x)<42:target.x=pivot(b).x
        return {"p":target,"n":b.n,"id":next_id}
    return {}

func copy_hall(p):
    if mode!=3:return
    if mirror_id<0:
        for b in buildings():
            if hull(b).grow(16).has_point(p):
                mirror_id=b.id
                cue("tap")
                return
        cue("warn")
        return
    var other=proposal_copy(p)
    if other.is_empty():return
    if designs.has(mirror_id):designs[next_id]=designs[mirror_id].duplicate()
    angles[next_id]=angles.get(mirror_id,0.0)+PI
    lengths[next_id]=lengths.get(mirror_id,1.0)
    if reach_lengths.has(mirror_id):reach_lengths[next_id]=reach_lengths[mirror_id].duplicate()
    if branches.has(mirror_id):branches[next_id]=branches[mirror_id].duplicate()
    if not available(other):
        designs.erase(next_id)
        angles.erase(next_id)
        lengths.erase(next_id)
        branches.erase(next_id)
        cue("warn")
        return
    extras.append(other)
    for w in wings.duplicate():
        if w.owner!=mirror_id or w.has("link_from"):continue
        var copy=w.duplicate(true)
        copy.owner=other.id
        copy.id=next_id+1
        next_id+=1
        var center=Vector2.ZERO
        for b in buildings():
            if b.id==mirror_id:center=pivot(b)
        copy.root=other.p+center-w.root
        copy.step=-w.step
        copy.offset=-w.get("offset",Vector2(w.side*42,-8))
        if w.has("nodes"):
            for j in w.nodes.size():copy.nodes[j]=other.p+center-w.nodes[j]
        wings.append(copy)
    next_id+=1
    mirror_pick=false
    mirror_id=-1
    refresh_slots()
    cue("ramp")

func hall_credit():
    return mode==3 or hall_tokens>0

func layout_click(p):
    var b=proposal(p)
    if mode!=3 and (not hall_credit() or b.id!=next_id or (history<300 and chosen>=0)):
        notice("grow","warn")
        return
    if b.n>5 or not available(b) or (mode!=3 and b.n>3 and history<[0,0,0,0,1000,6000][b.n]):
        cue("warn")
        return
    if chosen>=0:
        if mode==1 and b.id!=next_id and designs.has(b.id):return
        if chosen!=design(b)[0]:purge_manual(b.id)
        roads.erase(str(b.id)+"r")
        roads.erase(str(b.id)+"o")
        designs[b.id]=[chosen,spacing]
    for w in wings:
        if w.owner==b.id and not w.has("link_from") and not w.has("ray") and not w.has("free"):
            var delta=b.p+Vector2(w.side*72*b.n,-14)-w.root
            w.root+=delta
            if w.has("nodes"):
                for j in w.n:w.nodes[j]+=delta
    if b.id==0:terminal=b.n
    elif b.id==next_id:
        extras.append(b)
        if mode!=3:hall_tokens-=1
        next_id+=1
    else:
        for e in extras:
            if e.id==b.id:e.n=b.n
    refresh_slots()
    if chosen>=0:chosen=-1
    if mode!=3 and not hall_credit():tool=""
    for k in gates.keys():
        if k not in slot_list():gates.erase(k)
    for a in planes.duplicate():
        if a.g>=0 and a.g<REMOTE and (not gates.has(a.g) or gate_owner(a.g)==b.id):planes.erase(a)
    cue("ramp")

func wing_node(w,i):
    if i==0:return w.root
    return w.nodes[i-1] if w.has("nodes") else w.root+w.step*i

func wing_path(w):
    var path=[w.root]
    for i in w.n:path.append(wing_node(w,i+1))
    return path

func advance(w,bend=false):
    var step=w.step
    if w.has("offset") and bend:return wing_node(w,w.n)+step.rotated(0.52*w.side)
    if bend:step=Vector2(0 if w.step.x!=0 else 46*w.side,w.step.y)
    return wing_node(w,w.n)+step

func root_points():
    var list=[]
    for b in buildings():
        if design(b)[0] in [4,9]:
            for angle in rays(b):
                var u=Vector2.from_angle(deg_to_rad(angle)+angles.get(b.id,0.0))
                var w={"ray":rays(b).find(angle),"root":radial_hub(b)+u*arm_length(b,rays(b).find(angle)),"step":u*88,"side":1 if u.x>=0 else -1,"owner":b.id,"id":next_id,"n":0,"offset":u*44}
                if can_extend(w):list.append(w)
            continue
        for s in [-1,1]:
            var start=pose(b)*(b.p+Vector2(72*b.n*span(b)*s,-14))
            for dx in [0,s]:
                var w={"root":start,"step":Vector2(dx*40,-[52,46,39][spacing]).rotated(angles.get(b.id,0.0)),"side":s,"owner":b.id,"id":next_id,"n":0}
                if can_extend(w):list.append(w)
    return list

func can_extend(w,bend=false):
    return pier_clear(wing_node(w,w.n),advance(w,bend),w.owner)

func pier_click(p):
    var room=sat_at(p)
    if not room.is_empty() and p.distance_to(wing_node(room,room.n))>14:
        selected_sat=room.id
        return
    for w in wings:
        var bend=p.distance_to(advance(w,true))<17
        if p.distance_to(wing_node(w,w.n))<19 or bend:
            if can_extend(w,bend):
                if not w.has("nodes"):w.nodes=wing_path(w).slice(1)
                w.nodes.append(advance(w,bend))
                w.n+=1
                refresh_slots()
                cue("bridge")
            else:cue("warn")
            return
    if mode!=3 and piers<1:
        cue("warn")
        return
    for w in root_points():
        if p.distance_to(w.root+w.step)<20 and pier_clear(w.root,w.root+w.step,w.owner):
            w.n=1
            wings.append(w)
            next_id+=1
            if mode!=3:piers-=1
            refresh_slots()
            cue("ramp")
            return
    if satellite_ok(p):
        var id=next_id
        selected_sat=id
        next_id+=1
        wings.append({"root":p-Vector2(24,0),"step":Vector2(48,0),"side":1,"owner":-1,"id":id,"n":1,"offset":Vector2(0,-42)})
        if mode!=3:piers-=1
        refresh_slots()
        cue("ramp")
        return
    cue("warn")

func satellite_ok(p):
    return pier_clear(p-Vector2(24,0),p+Vector2(24,0),-1)


func purge_manual(id):
    for k in manual.keys():
        if manual[k].id==id:
            gates.erase(k)
            manual.erase(k)

func clear_building(id):
    var old_gates=gates.size()
    var old_wings=wings.size()
    if mode!=3:
        for b in buildings():
            if b.id==id:hall_tokens+=1
        for w in wings:
            if w.has("link_from") and w.owner==id:piers+=1
    reach_lengths.erase(id)
    hub_offsets.erase(id)
    purge_manual(id)
    hubs.erase(id)
    roads.erase(str(id)+"r")
    roads.erase(str(id)+"o")
    designs.erase(id)
    angles.erase(id)
    lengths.erase(id)
    branches.erase(id)
    stages.erase(id)
    if id==0:
        terminal=0
        pier=false
        facade=0
        styled=0
    else:
        for b in extras.duplicate():
            if b.id==id:extras.erase(b)
    for w in wings.duplicate():
        if w.has("link_from") and (w.owner==id or (w.has("anchor") and w.anchor[0]==id)):
            w.owner=-1
            w.erase("link_from")
        elif w.owner==id or w.id==id:
            purge_manual(w.id)
            wings.erase(w)
    for anchors in halls_linked.duplicate():
        if endpoint(anchors[0])==null or endpoint(anchors[1])==null:halls_linked.erase(anchors)
    refresh_slots()
    for k in gates.keys():
        if k not in slot_list():gates.erase(k)
    if mode!=3:
        bridges+=old_gates-gates.size()
        piers+=old_wings-wings.size()
    for a in planes.duplicate():
        if a.g>=0 and a.g<REMOTE and not gates.has(a.g):
            if a.phase in ["out","lineup","fly","park"]:continue
            a.g=-1
            if a.phase!="land":
                a.phase="queue"
                a.path=[]
                a.retry_at=clock
    pending=0
    demand=.1
    paused=true
    cue("undo")

func red_roof(owner):
    return owner>=0 and not designs.has(owner) and stages.get(owner,0)==0 and (owner!=0 or facade==0)

func draw_buildings():
    for b in extras:
        if designs.has(b.id):continue
        var p=b.p
        view_matrix(pose(b))
        var x=p.x-72*b.n
        box(x,p.y-23,b.n*144,46,4,INK)
        box(x+3,p.y-20,b.n*144-6,40,3,Color("c96148") if red_roof(b.id) else Color("f5f6f4"))
        for i in b.n*2:
            rect(x+6+i*72,p.y-13,60,8,GRAY)
            rect(x+6+i*72,p.y+5,60,6,Color("d7ddda"))
        rect(p.x-19,p.y+14,38,5,LIGHT)
    view_pose(Vector2.ZERO)
    # Paint each layer across the full network so intersections share a continuous roof.
    for layer in 3:
        for path in roof_paths:
            var color=path[1][layer]
            var width=path[2][layer]
            var points=path[0]
            for i in range(1,points.size()):
                if points[i-1].distance_squared_to(points[i])>.01:line(points[i-1],points[i],color,width)
            for node in points:disk(node,width*.5,color)
    for b in buildings():
        if designs.has(b.id):
            view_matrix(pose(b))
            paint_roof(b)
            view_pose(Vector2.ZERO)
    for pair in concourses:
        stroke(pair,INK,16)
        stroke(pair,LIGHT,12)
        dashed(pair[0],pair[1],SKY,3,5)
    if not drawing_base:construction_overlay()

func construction_overlay():
    for k in custom:
        var p=custom[k]
        if not gates.has(k) and tool=="bridge":plus_icon(p,10)
    if tool=="layout" and mirror_pick:
        for source in buildings():
            if mirror_id<0:plus_icon(pivot(source),20)
            elif source.id==mirror_id:
                var m=proposal_copy(hover)
                ring(pivot(source),25,SKY,3)
                dashed(pivot(source),m.p,SKY,2,9)
                for e in roof_edges():
                    if e[0]==mirror_id:line(m.p+pivot(source)-e[2],m.p+pivot(source)-e[3],Color(SKY,.65),25)
    elif tool=="layout":
        var b=proposal(hover)
        if preview_active() and pointer.y>182:
            var tint=SKY if available(b) and b.n<=5 and (mode==3 or (hall_credit() and b.id==next_id)) else CORAL
            if chosen in [4,9]:
                var c=b.p if b.id!=0 else Vector2(b.p.x,496 if flanked and chosen==9 else (640 if chosen==9 else 606))
                for angle in ([-135,-45,45,135] if chosen==4 else [-204,-147,-90,-33,24]):line(c,c+Vector2.from_angle(deg_to_rad(angle))*101,Color(tint,.7),24)
                disk(c,33,tint)
            elif chosen>=0:
                for row in skeleton(b.p-Vector2(0,12),chosen,b.n*72-18,40):
                    stroke(row,Color(tint,.64),18)
            else:brush.draw_rect(footprint(b),tint,false,4)
        for existing in (buildings() if mode==3 else []):plus_icon(radial_hub(existing) if design(existing)[0] in [4,9] else existing.p,18)
    if tool=="bridge" and preview_active():
        var prop=bridge_proposal(hover)
        if gate_reach==0:
            for k in slot_list():
                if not gates.has(k) and slot_pos(k).distance_to(hover)<14:
                    var dest=slot_pos(k)
                    var clear=true
                    for taken in gates:
                        if slot_pos(taken).distance_to(dest)<22:clear=false
                    prop={"base":roots.get(k,dest+Vector2(0,46).rotated(angles.get(0,0.0))),"q":dest,"ok":clear}
                    break
        if not prop.is_empty():
            line(prop.base,prop.q,SKY if prop.ok else CORAL,4)
            ring(prop.q,10,SKY if prop.ok else CORAL,2)
        elif pointer.y>200 and pointer.y<BOTTOM-50:
            icon("bridge",hover,Color(CORAL,.65),.8)
    if tool=="pier" and preview_active():
        var edge=edge_near(hover,48)
        if pier_origin!=Vector2.INF and hover.distance_to(pier_origin)>26:
            var anchor=edge_near(pier_origin,48)
            var origin=Geometry2D.get_closest_point_to_segment(pier_origin,anchor[2],anchor[3]) if not anchor.is_empty() else pier_origin
            line(origin,hover,Color(SKY,.55),20)
            dashed(origin,hover,LIGHT,3,9)
        elif mode==3 and not edge.is_empty():
            disk(Geometry2D.get_closest_point_to_segment(hover,edge[2],edge[3]),8,SKY)
        elif satellite_ok(hover) and (mode==3 or piers>0):
            line(hover-Vector2(24,0),hover+Vector2(24,0),Color(SKY,.55),18)
            plus_icon(hover+Vector2(24,-42),12)
        for w in ([] if mode==3 else root_points()):
            dashed(w.root,w.root+w.step,SKY,3,6)
            plus_icon(w.root+w.step,16)
        for w in wings:
            if can_extend(w):plus_icon(wing_node(w,w.n),16)
            if can_extend(w,true):
                dashed(wing_node(w,w.n),advance(w,true),SKY,3,6)
                plus_icon(advance(w,true),14)

func plus_icon(p,r):
    disk(p,r,LIGHT)
    ring(p,r,SKY,2)
    line(p-Vector2(7,0),p+Vector2(7,0),SKY,3)
    line(p-Vector2(0,7),p+Vector2(0,7),SKY,3)

func approach(i):
    var q=slot_pos(i)
    return Vector2(q.x,minf(462,q.y-20))

const REMOTE=100000000

func slot_pos(i):
    if i>=REMOTE:return stand_pos(i-REMOTE)
    if custom.has(i):return custom[i]
    if mode==3 and terminal==1 and i in [0,1,90,91,92]:
        var dx={0:-28,1:28,90:-56,91:0,92:56}[i]
        return Vector2(720+shift,570+shift_y)+Vector2(dx,-66).rotated(angles.get(0,0.0))
    var offset=(1 if i%2 else -1)*(36+72*floori(i/2.0))
    if i>=10:
        return Vector2(720+shift+(-1 if i%2==0 else 1)*(401+68*floori((i-10)/2.0)),504+shift_y)
    return Vector2(720+shift,570+shift_y)+Vector2(offset,-66).rotated(angles.get(0,0.0))

func slot_count():
    return mini(10,2*terminal)+(4 if pier else 0)
func slot_list():
    var result=[] if designs.has(0) else range(2*terminal)
    if mode==3 and terminal==1 and not designs.has(0):result.append_array([90,91,92])
    if pier:result.append_array([10,11,12,13])
    result.append_array(custom.keys())
    return result

func place_gate(i):
    if (mode!=3 and bridges<=0) or gates.has(i) or not i in slot_list():return
    var n=terminal
    for b in extras:
        if b.id==floori(i/100.0):n=b.n
    gates[i]=4 if mode==3 else mini(power(),maxi(n-1,0))
    if mode!=3:bridges-=1
    cue("bridge",1+(i%10)*0.045)

func snap(p):
    if mode==3 or manual_start or tool=="taxi":return (p-Vector2(0,8)).snapped(Vector2(24,24)).clamp(WORLD.position+Vector2(24,24),WORLD.end-Vector2(24,24))+Vector2(0,8)
    if flanked:return Vector2(clampf(round(p.x/24)*24,strip_x(0),strip_x(1)),clampf(176+round((p.y-176)/24)*24,176,464))
    return Vector2(clampf(round(p.x/STEP)*STEP,168,1272),clampf(320+round((p.y-320)/STEP)*STEP,320,464))
func link(a,b):
    base_dirty=true
    if not reach_cache.is_empty() or not dock_cache.is_empty():invalidate_taxi()
    if not graph.has(a):graph[a]=[]
    if not graph.has(b):graph[b]=[]
    if not b in graph[a]:
        graph[a].append(b)
        graph[b].append(a)
        segments.append([a,b])

func taxi_snap(p):
    return p.clamp(WORLD.position,WORLD.end)

func taxi_stroke(p,final=false):
    var q=taxi_snap(p)
    if taxi_samples.is_empty():taxi_samples=[drag_from]
    if not straight_taxi and not final and taxi_samples[-1].distance_to(q)>=14:
        if taxi_samples.size()>1 and Geometry2D.get_closest_point_to_segment(taxi_samples[-1],taxi_samples[-2],q).distance_to(taxi_samples[-1])<2.5:
            taxi_samples.pop_back()
        taxi_samples.append(q)
    var points=[drag_from] if straight_taxi else taxi_samples.duplicate()
    if points.size()>1 and points[-1].distance_to(q)<12:points.pop_back()
    if points[-1].distance_to(q)<.001:return points
    points.append(q)
    var path=[points[0]]
    for j in range(1,points.size()):
        var target=points[j]
        var corner=j<points.size()-1
        var radius=minf(24.0,minf(points[j-1].distance_to(target),points[j+1].distance_to(target))*.4) if corner else 0.0
        var start=target.move_toward(points[j-1],radius)
        var a=path[-1]
        var steps=maxi(1,ceili(a.distance_to(start)/24.0))
        for k in range(1,steps+1):
            var v=a.lerp(start,float(k)/steps) if k<steps else start
            if v.distance_to(path[-1])>.1:path.append(v)
        if corner:
            var finish=target.move_toward(points[j+1],radius)
            path.append(start.lerp(target,.5).lerp(target.lerp(finish,.5),.5))
            path.append(finish)
    return path

func connect_nodes(a,b):
    if a==b:return
    if not graph.has(a):graph[a]=[]
    if not graph.has(b):graph[b]=[]
    if not graph[a].has(b):graph[a].append(b)
    if not graph[b].has(a):graph[b].append(a)

# Keep the player's strokes unchanged for saving and undo. Only split the routing graph.
func rebuild_junctions():
    if not manual_start:return
    invalidate_taxi()
    graph={}
    lane_cells.clear()
    var buckets={}
    var ends={}
    for pair in segments:
        for v in pair:ends[v]=ends.get(v,0)+1
    var splits=[]
    for i in segments.size():
        var edge=segments[i]
        var a=edge[0]
        var b=edge[1]
        splits.append([a,b])
        var lo=Vector2i(((a.min(b)-Vector2(6,6))/48).floor())
        var hi=Vector2i(((a.max(b)+Vector2(6,6))/48).floor())
        var seen={}
        for x in range(lo.x,hi.x+1):
            for y in range(lo.y,hi.y+1):
                var cell=Vector2i(x,y)
                if not buckets.has(cell):buckets[cell]=[]
                for j in buckets[cell]:
                    if seen.has(j):continue
                    seen[j]=true
                    var other=segments[j]
                    if other.has(a) or other.has(b):continue
                    var cross=Geometry2D.segment_intersects_segment(a,b,other[0],other[1])
                    if cross==null:
                        for q in [a,b]:
                            if q.distance_to(Geometry2D.get_closest_point_to_segment(q,other[0],other[1]))<.1:cross=q
                        for q in other:
                            if q.distance_to(Geometry2D.get_closest_point_to_segment(q,a,b))<.1:cross=q
                    if cross==null:
                        for index in [j,i]:
                            var base=segments[index]
                            for p in segments[i if index==j else j]:
                                if ends[p]!=1:continue
                                var contact=Geometry2D.get_closest_point_to_segment(p,base[0],base[1])
                                if contact.distance_to(p)<=6:
                                    if contact not in splits[index]:splits[index].append(contact)
                                    connect_nodes(p,contact)
                        continue
                    for q in [a,b,other[0],other[1]]:
                        if cross.distance_to(q)<.1:
                            cross=q
                            break
                    for index in [i,j]:
                        if cross not in splits[index]:splits[index].append(cross)
                buckets[cell].append(i)
    for line_points in splits:
        var origin=line_points[0]
        if line_points.size()>2:line_points.sort_custom(func(a,b):return origin.distance_squared_to(a)<origin.distance_squared_to(b))
        for j in range(1,line_points.size()):connect_nodes(line_points[j-1],line_points[j])
    for v in graph:
        var cell=Vector2i((v/48).floor())
        if not lane_cells.has(cell):lane_cells[cell]=[]
        lane_cells[cell].append(v)

func subdivide(a,b):
    var path=[a]
    var cur=a
    while cur!=b and path.size()<256:
        var r=b-cur
        cur+=Vector2(sign(r.x)*minf(24,absf(r.x)),sign(r.y)*minf(24,absf(r.y)))
        path.append(cur)
    return path

func valid_pt(p):
    if p.y==320:return absf(p.x-720)<=336+runway*84
    return p.y>=368 and p.y<=464
func valid_edge(a,b):
    if flanked or custom_air():return true
    if mode==3:return true
    if a.y==320 and b.y==320:return false
    if minf(a.y,b.y)==320:
        return valid_pt(a if a.y==320 else b)
    return true

func commit(path):
    if path.size()<2:return false
    var fresh=[]
    for k in range(1,path.size()):
        var a=path[k-1]
        var b=path[k]
        if not valid_edge(a,b):return false
        if graph.has(a) and b in graph[a]:continue
        if [a,b] in fresh or [b,a] in fresh:continue
        fresh.append([a,b])
    if (mode in [1,2] and stock<fresh.size()) or fresh.is_empty():return false
    undo.append([segments.size(),fresh.size()])
    for ab in fresh:link(ab[0],ab[1])
    rebuild_junctions()
    if mode in [1,2]:stock-=fresh.size()
    cue("link")
    return true

var axes=[[],[]]
var strip_start=Vector2.INF
var sketch=[]
var edit_strip=-1
func any_strip():
    if primary or second:return true
    for r in range(2,axes.size()):
        if not axes[r].is_empty():return true
    return false

func strip_on(r):
    if r<0 or r>=axes.size():return false
    return primary if r==0 else (second if r==1 else not axes[r].is_empty())
func axis(r):
    if not axes[r].is_empty():return axes[r]
    if flanked:return [Vector2(strip_x(r),138-30*runway),Vector2(strip_x(r),762+30*runway)]
    return [Vector2(360-84*runway,320-120*r),Vector2(1080+84*runway,320-120*r)]
func strip_balance(r):
    var ab=axis(r)
    var account=extension.get(r,[0.0,0.0,ab[0].distance_to(ab[1])*.25])
    var extra=(length_tokens+legacy_tokens)*account[2]
    return [account[0]+extra,account[1]+extra,account[2]]

func runway_drag(p):
    paused=true
    if tool=="stretch":
        var picked=-1
        var end_id=0
        var best_gap=INF
        for r in axes.size():
            if not strip_on(r):continue
            var ab=axis(r)
            var remaining=strip_balance(r)
            for side in 2:
                var end=ab[side]
                var outward=(end-ab[1-side]).normalized()
                var tip=end+outward*remaining[side]
                var closest=Geometry2D.get_closest_point_to_segment(p,ab[1-side].lerp(end,.5),tip)
                var gap=closest.distance_to(p)
                if gap<best_gap and gap<=maxf(25,16/zoom_level):
                    best_gap=gap
                    picked=r
                    end_id=side
        if picked<0:
            notice("extend","warn")
            return
        var ab=axis(picked)
        edit_strip=picked
        selected_strip=picked
        sketch=[ab[1-end_id],ab[end_id],end_id==0]
        sketch[1]=extension_tip(p)
        base_dirty=true
        return
    var best=32 if mode==3 else 0
    edit_strip=-1
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        for i in 2:
            var d=p.distance_to(ab[i])
            if d<best:
                best=d
                edit_strip=r
                sketch=[ab[1-i],p,i==0]
    if edit_strip<0:
        edit_strip=axes.size()
        for r in axes.size():
            if not strip_on(r):
                edit_strip=r
                break
        sketch=[p,p,false]

func extension_tip(p):
    var ab=axis(edit_strip)
    var side=0 if sketch[2] else 1
    var old=ab[side]
    var direction=(old-ab[1-side]).normalized()
    var amount=(p-old).dot(direction)
    var budget=strip_balance(edit_strip)
    return old+direction*clampf(amount,0,budget[side])

func strip_tip(p):
    if tool=="stretch":return extension_tip(p)
    if mode==3 or sketch.is_empty():return p
    var a=sketch[0]
    return a+(p-a).limit_length(720.0)

func runway_ok():
    if tool=="stretch":
        if edit_strip<0 or sketch.is_empty():return false
        if not extension.has(edit_strip) and length_tokens+legacy_tokens<=0:return false
        if sketch[1].distance_to(axis(edit_strip)[0 if sketch[2] else 1])<1:return false
    elif mode!=3 and any_strip() and tool!="runway" and (strip_on(edit_strip) or permits<=0):return false
    if sketch.size()!=3 or sketch[0].distance_to(sketch[1])<144:return false
    if mode!=3 and tool!="stretch" and sketch[0].distance_to(sketch[1])>720.001:return false
    for p in [sketch[0],sketch[1]]:
        if not WORLD.grow(-26).has_point(p):return false
    for r in axes.size():
        if not strip_on(r) or r==edit_strip:continue
        var existing=axis(r)
        var pair=Geometry2D.get_closest_points_between_segments(sketch[0],sketch[1],existing[0],existing[1])
        if pair[0].distance_to(pair[1])<45:return false
    for j in stand_count:
        var pad=stand_pos(j)
        if Geometry2D.get_closest_point_to_segment(pad,sketch[0],sketch[1]).distance_to(pad)<55:return false
    for b in buildings():
        var box1=footprint(b).grow(24)
        if box1.has_point(sketch[0]) or box1.has_point(sketch[1]):return false
        var corners=[box1.position,Vector2(box1.end.x,box1.position.y),box1.end,Vector2(box1.position.x,box1.end.y)]
        for k in 4:
            if Geometry2D.segment_intersects_segment(sketch[0],sketch[1],corners[k],corners[(k+1)%4])!=null:return false
    return true

func finish_strip(p):
    sketch[1]=strip_tip(p)
    if tool=="stretch" and sketch[1].distance_to(axis(edit_strip)[0 if sketch[2] else 1])<1:
        sketch=[]
        edit_strip=-1
        cue("ping")
        return
    if runway_ok():
        if tool=="stretch":
            var old=axis(edit_strip)
            var side=0 if sketch[2] else 1
            var quota=strip_balance(edit_strip)[2]
            if not extension.has(edit_strip):extension[edit_strip]=[0.0,0.0,quota]
            var used=old[side].distance_to(sketch[1])
            var charges=maxi(0,ceili((used-extension[edit_strip][side]-.001)/quota))
            var shared=maxi(0,charges-length_tokens)
            length_tokens-=charges-shared
            legacy_tokens-=shared
            permits-=shared
            runway=mini(2,runway+charges)
            for j in 2:extension[edit_strip][j]+=charges*quota
            extension[edit_strip][side]=maxf(0,extension[edit_strip][side]-used)
            axes[edit_strip]=[old[0],old[1]]
            axes[edit_strip][side]=sketch[1]
            if maxf(extension[edit_strip][0],extension[edit_strip][1])<1:
                extension.erase(edit_strip)
                if length_tokens+legacy_tokens==0:tool=""
            invalidate_taxi()
            base_dirty=true
            sketch=[]
            edit_strip=-1
            cue("ramp")
            return
        if mode!=3:
            if any_strip():
                permits-=1
                legacy_tokens=mini(legacy_tokens,permits)
            tool=""
        if not manual_start:
            for r in axes.size():
                if strip_on(r):axes[r]=axis(r)
            manual_start=true
            flanked=false
        extension.erase(edit_strip)
        if edit_strip==axes.size():
            axes.append([])
            cooldown.append(0.0)
        invalidate_taxi()
        axes[edit_strip]=[sketch[1],sketch[0]] if sketch[2] else [sketch[0],sketch[1]]
        if edit_strip==0:primary=true
        elif edit_strip==1:second=true
        for a in planes.duplicate():
            if a.r==edit_strip:planes.erase(a)
        cooldown[edit_strip]=0.0
        cue("ramp")
    else:cue("warn")
    sketch=[]
    edit_strip=-1

func entry(r,leaving):
    var ab=axis(r)
    return ab[0].lerp(ab[1],.08 if leaving else .78)
func closest_lane(p):
    var best=null
    for v in graph:
        if best==null or v.distance_squared_to(p)<best.distance_squared_to(p):best=v
    return best
# Find every physical contact between the pavement and the drawn graph.
func runway_links(r,leaving):
    var key=2*r+int(leaving)
    if not exits_cache.has(key):
        var ab=axis(r)
        var aim=entry(r,leaving)
        var contacts={}
        for v in graph:
            var runway_point=Geometry2D.get_closest_point_to_segment(v,ab[0],ab[1])
            if v.distance_squared_to(runway_point)<=900:
                contacts[v]=runway_point.distance_to(aim)*.35+v.distance_to(runway_point)
        exits_cache[key]=contacts
    return exits_cache[key]

func reachable_stand(g,r):
    if not reach_cache.has(r):
        var todo=runway_links(r,false).keys()
        var seen={}
        for v in todo:seen[v]=true
        while not todo.is_empty():
            var v=todo.pop_back()
            for u in graph[v]:
                if not seen.has(u):
                    seen[u]=true
                    todo.append(u)
        reach_cache[r]=seen
    if reach_cache[r].is_empty():return false
    for v in apron_docks(g):
        if reach_cache[r].has(v):return true
    return false

func apron_docks(g):
    if not dock_cache.has(g):dock_cache[g]=find_docks(g)
    return dock_cache[g]
func find_docks(g):
    var docks={}
    if g>=REMOTE:
        var pos=stand_pos(g-REMOTE)
        for v in graph:
            if v.distance_to(pos)<=40:docks[v]=v.distance_to(pos)
        return docks
    var owner=gate_owner(g)
    var stop=slot_pos(g)
    for b in buildings():
        if b.id!=owner:continue
        var inv=pose(b).affine_inverse()
        var radial_shape=design(b)[0] in [4,9]
        var hw=72*b.n*span(b)+13
        var top=147 if design(b)[0]>0 else 103
        var slab=Rect2(b.p-Vector2(hw,top),Vector2(hw*2,top))
        for v in graph:
            var q=inv*v
            if radial_shape:
                var d=q-pivot(b)
                if d.length()>arm_length(b)+91 or d.y>absf(d.x)*1.2:continue
            elif q.y>b.p.y-28 or not slab.grow(20).has_point(q):continue
            docks[v]=v.distance_to(stop)
        break
    if docks.is_empty() and mouths.has(g):
        var near=closest_lane(mouths[g])
        if near!=null and near.distance_to(mouths[g])<=60:docks[near]=near.distance_to(stop)
    return docks

# Multi-source shortest paths. Occupied segments are costly but remain usable.
func taxi_route(g,r,leaving,origin=null,ignore=-1):
    var costs={}
    var prev={}
    var pending_nodes=[]
    var exits=runway_links(r,leaving)
    var docks=apron_docks(g)
    if docks.is_empty() or exits.is_empty():return []
    var ab=axis(r)
    var traffic={}
    for plane in planes:
        if plane.id==ignore or plane.phase not in ["in","out","park","queue"]:continue
        var near=Vector2i((plane.p/48).floor())
        for ix in range(-1,2):
            for iy in range(-1,2):
                for v in lane_cells.get(near+Vector2i(ix,iy),[]):
                    if v.distance_squared_to(plane.p)<46*46:traffic[v]=600.0
    var starts=docks if leaving else exits
    var goals=exits if leaving else docks
    if origin!=null:starts={origin:0.0}
    for v in starts:
        costs[v]=starts[v]+traffic.get(v,0.0)
        pending_nodes.append(v)
    var best=null
    var score=INF
    var head=0
    while head<pending_nodes.size():
        var v=pending_nodes[head]
        head+=1
        if costs[v]>=score:continue
        if goals.has(v) and costs[v]+goals[v]<score:
            best=v
            score=costs[v]+goals[v]
        for u in graph[v]:
            var price=costs[v]+v.distance_to(u)+traffic.get(u,0.0)
            if price>=costs.get(u,INF) or price>=score:continue
            costs[u]=price
            prev[u]=v
            pending_nodes.append(u)
    if best==null:return []
    var path=[best]
    while prev.has(path[-1]):path.append(prev[path[-1]])
    if not leaving:path.reverse()
    if leaving or origin==null:
        var runway_point=Geometry2D.get_closest_point_to_segment(path[0],ab[0],ab[1])
        path.push_front(runway_point)
    return path

func taxi_final(g,reverse=false):
    var path=gate_path(g,reverse)
    if manual_start and path.size()==2 and g<REMOTE:
        path.remove_at(1 if reverse else 0)
    return path

func divert(a):
    if a.g<0 or not manual_start or a.phase not in ["in","out"] or a.path.is_empty():return
    var start=closest_lane(a.p)
    if start==null or start.distance_to(a.p)>24 or not graph.has(a.path[0]):return
    var leaving=a.phase=="out"
    var path=taxi_route(a.g,a.r,leaving,start,a.id)
    if path.is_empty():return
    if leaving:
        path.reverse()
        a.lineup=path.pop_back()
    else:path+=taxi_final(a.g)+[slot_pos(a.g)]
    if path.size()>1 and path[1]!=a.path[0] and path[1].distance_to(a.p)>1:
        if path[0].distance_to(a.p)<1:path.pop_front()
        a.path=path

func custom_route(g,r,leaving):
    if manual_start:return taxi_route(g,r,leaving)
    var end=entry(r,leaving)
    var first=closest_lane(end)
    if first==null:return []
    var dock=access_pt(g)
    if dock==null:return []
    var rail=path_to(first,dock)
    if rail.is_empty():return []
    rail.push_front(end)
    return rail

func draw_axes():
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        var v=ab[1]-ab[0]
        var scale1=v.length()/(720+168*runway)
        view_pose(ab[0]-v.normalized()*scale1*(360-84*runway),v.angle(),Vector2(scale1,1))
        runway_draw(0)
        view_pose(Vector2.ZERO)
        if tool in ["strip","stretch"]:
            if tool=="stretch":
                var left=strip_balance(r)
                if r==selected_strip:line(ab[0],ab[1],Color(SKY,.45),38)
                for side in 2:
                    var tip=ab[side]+(ab[side]-ab[1-side]).normalized()*left[side]
                    if left[side]>0:
                        dashed(ab[side],tip,SKY,4,9)
                        ring(tip,10,SKY,3)
                        var dir=(tip-ab[side]).normalized()
                        for j in range(1,ceili(left[side]/left[2])):
                            disk(tip-dir*j*left[2],7,SKY)
            for pt1 in ab:
                disk(pt1,14,LIGHT)
                ring(pt1,11,SKY,3)
            var u=v.normalized()
            var m=ab[0]+v*.5
            poly([m+u*20,m-u*12+u.orthogonal()*11,m-u*12-u.orthogonal()*11],HONEY)
    if not sketch.is_empty() and not drawing_base:
        strip_preview()

func strip_preview():
        var col=SKY if runway_ok() else CORAL
        line(sketch[0],sketch[1],Color(col,.55),44)
        dashed(sketch[0],sketch[1],LIGHT,3,14)
        disk(sketch[1],12,col)

func custom_air():return any_strip() and (manual_start or not axes[0].is_empty() or not axes[1].is_empty())
var flanked=false
var previous_grid={}
func compact_field():
    return flanked and previous_grid.get("compact",false)
func strip_x(r):return (384+672*r) if compact_field() else (168+1104*r)

func restore_grid(lines):
    invalidate_taxi()
    graph={}
    segments=[]
    for pair in lines:link(pair[0],pair[1])

func standard_taxi():
    var y=368 if designs.has(0) and designs[0][0]==9 else 416
    return [[384,320,384,y],[384,y,1056,y],[1056,320,1056,y],[792,320,792+y-320,y]]

func spine_y():
    return 296 if graph.has(Vector2(168,296)) and not graph.has(Vector2(168,224)) else 224
func side_route(g,r,leaving):
    var origin=Vector2(strip_x(r),176 if leaving else spine_y())
    if g<0:return [origin,Vector2(strip_x(r)+(120 if r==0 else -120),spine_y())]
    return path_to(origin,access_pt(g))

func draw_flanks():
    for r in 2:
        if not (primary if r==0 else second):continue
        var factor=(312.0+30*runway)/(360+84*runway)
        view_pose(Vector2(strip_x(r),450-720*factor),PI/2,Vector2(factor,1))
        runway_draw(0)
        view_pose(Vector2.ZERO)

func plan_roads():
    assert(check)
    if custom_air() and not flanked:
        if site==5 and axis(0)[0]==Vector2(222,130):
            commit(subdivide(Vector2(312,200),Vector2(312,608)))
            commit(subdivide(Vector2(312,416),Vector2(864,416)))
        else:
            commit(subdivide(Vector2(336,416),Vector2(1056,416)))
        return
    if flanked:
        var l=strip_x(0)
        var r=strip_x(1)
        for e in [[l,224,r,224],[l,176,l+120,176],[l+120,176,l+120,224],[r,176,r-120,176],[r-120,176,r-120,224]]:
            var path=subdivide(Vector2(e[0],e[1]),Vector2(e[2],e[3]))
            for k in range(1,path.size()):link(path[k-1],path[k])
        return
    for e in standard_taxi():
        commit(subdivide(Vector2(e[0],e[1]),Vector2(e[2],e[3])))

func path_to(a,b):
    if not graph.has(a) or not graph.has(b):return []
    var queue=[a]
    var prev={a:a}
    while not queue.is_empty():
        var v=queue.pop_front()
        if v==b:break
        for u in graph[v]:
            if not prev.has(u):
                prev[u]=v
                queue.append(u)
    if not prev.has(b):return []
    var out=[b]
    while out[0]!=a:out.push_front(prev[out[0]])
    return out

func ports():
    var d=[]
    for v in graph:
        if (flanked and (v.x==strip_x(0) or v.x==strip_x(1))) or (not flanked and v.y==320):d.append(v)
    d.sort_custom(func(a,b):return a.x<b.x)
    return d

func access_pt(g):
    if g>=REMOTE:return stand_contact(g-REMOTE)
    var q=mouths.get(g,Vector2(720+shift,474))
    var best=null
    var md=1e6
    for v in graph:
        if not manual_start and v.y<(spine_y() if flanked else 368):continue
        var ds=v.distance_to(q)
        if ds<md:
            md=ds
            best=v
    return best

func route(g,start):
    var pp=ports()
    var dock=access_pt(g)
    if pp.size()<2 or dock==null:return []
    if start:
        for exit in pp:
            if exit.x<=552:
                var line=path_to(exit,dock)
                if not line.is_empty():return line
    else:
        for exit in pp:
            if exit.x>=768:
                var line=path_to(exit,dock)
                if not line.is_empty():return line
    return []

func linked():
    if not any_strip():return false
    if buildings().is_empty() or slot_list().is_empty():return false
    var k=slot_list()[0]
    if manual_start:
        var candidates=gates.keys()
        for j in stand_count:candidates.append(REMOTE+j)
        if candidates.is_empty():candidates=slot_list()
        for g in candidates:
            for r in axes.size():
                if strip_on(r) and reachable_stand(g,r):return true
        return false
    if custom_air():
        for r in axes.size():
            if strip_on(r) and (custom_route(k,r,false).is_empty() or custom_route(k,r,true).is_empty()):return false
        return true
    if flanked:
        for r in 2:
            if not (primary if r==0 else second):continue
            if side_route(k,r,true).is_empty() or side_route(k,r,false).is_empty():return false
        return true
    return not route(k,true).is_empty() and not route(k,false).is_empty()

func gate_busy(i):
    for a in planes:
        if a.g==i and a.phase not in ["out","fly"]:return true
    return false
func supplemental(k):
    for w in wings:
        if w.id==gate_owner(k):return true
    return false

func stand_contact(index):
    var pos=depot_pos(index) if index<0 else stand_pos(index)
    var v=closest_lane(pos)
    if v==null or pos.distance_to(v)>(48 if index<0 else 40):return null
    return v

func remote_free(r=-1):
    for n in stand_count:
        var i=(n+int(spawn_id/4.0))%stand_count
        if retiring.has(i) or idle_bays.has(i) or gate_busy(REMOTE+i) or apron_docks(REMOTE+i).is_empty():continue
        var reserved=fleet.any(func(u):return u.bay==i and u.away and u.due<=clock+12)
        for a in planes:
            if a.phase=="park" and a.bay==i:reserved=true
            if a.g==REMOTE+i and a.phase=="out" and a.p.distance_to(stand_pos(i))<42:reserved=true
        if reserved:continue
        if manual_start and r>=0 and not reachable_stand(REMOTE+i,r):continue
        return REMOTE+i
    return -1

func slot_free(size,r=-1):
    var pick=-1
    var clearance=-1.0
    for g in gates:
        if gates[g]<size or gate_busy(g):continue
        if manual_start and r>=0 and not reachable_stand(g,r):continue
        if pick>=0 and not supplemental(pick) and supplemental(g):continue
        if pick>=0 and supplemental(pick) and not supplemental(g):pick=-1
        var dist=1e7
        for a in planes:
            if a.g>=0 and a.phase not in ["out","fly"]:
                dist=minf(dist,slot_pos(g).distance_to(slot_pos(a.g)))
        if pick<0 or gates[g]<gates[pick] or (gates[g]==gates[pick] and dist>clearance):
            pick=g
            clearance=dist
    if pick<0:
        var remote=remote_free(r)
        if remote>=0:return remote
    return pick

func reward():
    daily+=1
    history+=1
    if mode==3:return
    var supply=daily>=10 and daily%5==0
    var hall_level=history in MILES
    var runway_level=daily==100
    if not supply and not hall_level and not runway_level:return
    if gifts.is_empty():
        resume_award=not paused
        pan_drag=0
        fingers.clear()
        pinching=false
    paused=true
    if hall_level:
        grant_bundle(major_items(history,0))
        for n in 5:gifts.append({"type":"major","step":n,"score":history})
        cue("reward")
        return
    var pad=daily>=25 and daily%25==0
    bridges+=1
    stock+=12
    if pad:pad_tokens+=1
    if daily==100:piers+=1
    gifts.append({"type":"supply","pad":pad,"pier":daily==100,"score":history})
    if runway_level:gifts.append({"type":"runway"})
    cue("reward")

func accept_gift(key):
    if gifts.is_empty():return
    match gifts[0].type:
        "major":
            var step=gifts[0].step
            if (step==0 and key!="claim") or (step>0 and key not in ["left","right"]):return
            if step>0:grant_bundle(major_items(gifts[0].score,step)[int(key=="right")])
        "supply":
            if key!="claim":return
        "runway":
            if key=="long":length_tokens+=1
            elif key=="more":permits+=1
            else:return
        "terminal":
            if key=="hall":hall_tokens+=2
            elif key=="store":depot_tokens+=1
            elif key=="modern":
                renew+=1
                piers+=2
            else:return
    gifts.pop_front()
    if gifts.is_empty():
        paused=not resume_award
        resume_award=false
    hits.clear()
    areas.clear()
    if not check:save_run()
    cue("reward")
    queue_redraw()

const MAJOR=[
    [["apron",50],["bridge",100],["pier",100],["taxi",1000]],
    [[["extend",1],["parallel",2]],[["extend",3],["parallel",1]]],
    [[["grow",1],["renew",1]],[["renew",3]]],
    [[["hangar",2]],[["corridor",1]]],
    [[["hangar",1],["corridor",5]],[["hangar",2],["apron",5]]]
]

func major_items(score,step):
    var items=MAJOR[step].duplicate(true)
    var tier=maxi(0,MILES.find(score))
    if step==0:
        items[0][1]+=10*tier
        items[2][1]+=20*tier
    elif step==3:items[0][0][1]+=tier
    elif step==4:
        items[0][0][1]+=tier
        items[1][0][1]+=tier
        items[1][1][1]+=5*tier
    return items

func grant_bundle(items):
    for item in items:
        var qty=item[1]
        match item[0]:
            "taxi":stock+=qty
            "bridge":bridges+=qty
            "pier":piers+=qty
            "apron":pad_tokens+=qty
            "extend":length_tokens+=qty
            "parallel":permits+=qty
            "grow":hall_tokens+=qty
            "renew":renew+=qty
            "hangar":depot_tokens+=qty
            "corridor":link_stock+=120*qty

func major_ui(step):
    var score=gifts[0].score
    var bundles=major_items(score,step)
    var titles=[["基础补给","跑道","航站楼","机库或连廊","配套设施"],["Supplies","Runways","Terminals","Hangars or links","Facilities"]]
    label(Vector2(720,331),str(score)+"    "+titles[lang][step]+"    "+str(step+1)+" / 5",28)
    var count=1 if step==0 else 2
    for i in count:
        var x=720 if count==1 else 550+340*i
        var items=bundles if step==0 else bundles[i]
        var y=428 if step==0 else 445
        if step>0:
            box(x-152,380,304,192,28,Color("e5eced"))
            areas.append([Rect2(x-152,380,304,192),"left" if i==0 else "right"])
        for j in items.size():
            var at=Vector2(x+(j-(items.size()-1)*.5)*138,y)
            disk(at,35,INK)
            icon(items[j][0],at,LIGHT,1.38)
            label(at+Vector2(0,65),"+"+str(items[j][1]),25)
        if step>0:button(Vector2(x,568),"confirm",27,true,"left" if i==0 else "right")
    if step==0:button(Vector2(720,562),"confirm",31,true,"claim")

func gift_ui():
    hits.clear()
    areas.clear()
    rect(-position.x,-position.y,visible_half.x*2,visible_half.y*2,Color(.09,.16,.22,.28))
    box(364,274,712,352,40,LIGHT)
    var item=gifts[0]
    if item.type=="major":
        major_ui(item.step)
        return
    var supply=item.type=="supply"
    var title=["选择一项","Choose one"][lang]
    var list=[]
    if supply:
        title=["获得补给","Supplies"][lang]+"   "+str(item.score)
        list=[["bridge","+1"],["taxi","+12" if mode!=0 else ["不限","Unlimited"][lang]]]
        if item.pad:list.append(["apron","+1"])
        if item.pier:list.append(["pier","+1"])
        button(Vector2(720,568),"confirm",32,true,"claim")
    elif item.type=="runway":
        list=[["extend",["延长跑道","Extend runway"][lang],"long"],["parallel",["新增跑道","New runway"][lang],"more"]]
    else:
        list=[["grow",["新航站楼 +2","Terminals +2"][lang],"hall"]]
        list.append(["hangar",["机库","Hangar"][lang],"store"])
        list.append(["renew",["升级 + 2 指廊","Upgrade + 2 piers"][lang],"modern"])
    label(Vector2(720,332),title,30)
    for j in list.size():
        var pos=Vector2(720+(j-(list.size()-1)*.5)*minf(224,620.0/list.size()),426 if supply else 447)
        if supply:
            disk(pos,38,INK)
            icon(list[j][0],pos,LIGHT,1.32)
        else:
            button(pos,list[j][0],46,true,list[j][2])
            areas.append([Rect2(pos-Vector2(90,55),Vector2(180,156)),list[j][2]])
        label(pos+Vector2(0,70 if supply else 81),list[j][1],22)


func coastal():
    return site in [0,5,10]

func service_ok(i):
    return (mode==3 or history>=LEVELS[i]) and (coastal() or i not in [1,2])

func distribute(count):
    for i in 4:
        if transit[i]:
            waiting[i]+=floori(count*[0.32,0.14,0.05,0.39][i])

func transfer_tick(dt):
    rail_flow(dt)
    for i in [1,2]:
        if transit[i] and floori((clock-dt)/period(i))!=floori(clock/period(i)):
            var n=mini(waiting[i],capacity(i))
            carried[i]+=n
            waiting[i]-=n
            if n>0:cue("ping",0.68+i*0.21)

func feeder():
    if slot_list().is_empty():return null
    var anchor=access_pt(slot_list()[0])
    if anchor==null:return null
    var todo=[anchor]
    var seen={}
    var reaches_runway=custom_air()
    var best=null
    var target=Vector2(strip_x(1)-72 if flanked else 1296,spine_y() if flanked else 416)
    while not todo.is_empty():
        var v=todo.pop_back()
        if seen.has(v):continue
        seen[v]=true
        if (flanked and (v.x==strip_x(0) or v.x==strip_x(1))) or (not flanked and v.y==320):reaches_runway=true
        if (manual_start or v.y>=(spine_y() if flanked else 368)) and (best==null or v.distance_squared_to(target)<best.distance_squared_to(target)):best=v
        for u in graph[v]:
            if not seen.has(u):todo.append(u)
    return best if reaches_runway else null

func spur(index):
    var start=stand_contact(index)
    if start==null:return []
    return [start,depot_pos(index) if index<0 else stand_pos(index)]

# Aircraft keep their home bay and tail number across outbound and inbound legs.

func refresh_fleet():
    stored=0
    parked=0
    idle_bays={}
    for unit in fleet:
        if unit.away:continue
        if unit.bay<0:stored+=1
        else:
            idle_bays[unit.bay]=unit.size
            parked+=1
    base_dirty=true

func restore_fleet(data):
    if not data.has("fleet"):
        for n in mini(stand_count,parked):
            fleet.append({"tail":-1-n,"bay":n,"size":0,"away":false,"due":clock+6})
        if hangar:
            for n in mini(3,stored):
                fleet.append({"tail":-1-stand_count-n,"bay":-1,"size":0,"away":false,"due":clock+6})
    refresh_fleet()

func bay_reserved(index,ignore=null):
    var count=0
    for unit in fleet:
        if unit.bay==index:count+=1
    for a in planes:
        if a==ignore:continue
        if a.get("home_bay",a.get("bay",-999999))==index:count+=1
        elif index>=0 and a.g==REMOTE+index and a.phase not in ["out","fly"]:return true
    return count>=(3 if index<0 else 1)

func ground_leg(g,bay):
    var start=stand_contact(bay)
    if start==null:return []
    var ends=apron_docks(g) if manual_start else {access_pt(g):0}
    if ends.is_empty():return []
    var queue=[start]
    var prev={start:start}
    var k=0
    while k<queue.size():
        var v=queue[k]
        k+=1
        if ends.has(v):
            var result=[v]
            while v!=start:
                v=prev[v]
                result.append(v)
            result.append(depot_pos(bay) if bay<0 else stand_pos(bay))
            return result
        for u in graph[v]:
            if not prev.has(u):
                prev[u]=v
                queue.append(u)
    return []

func park_route(a):
    var choices=[]
    if a.has("home_bay"):choices.append(a.home_bay)
    if a.g>=REMOTE:choices.append(a.g-REMOTE)
    choices.append_array(depots().keys())
    for i in stand_count:choices.append(i)
    for dest in choices:
        if retiring.has(dest) or dest>=stand_count or (dest<0 and not depots().has(dest)) or bay_reserved(dest,a):continue
        var path=[]
        if dest<0 or a.g!=REMOTE+dest:
            path=ground_leg(a.g,dest)
            if path.is_empty():continue
            path=taxi_final(a.g,true)+path
        a.phase="park"
        a.bay=dest
        a.home_bay=dest
        a.path=path
        return true
    return false

func send_fleet():
    for unit in fleet:
        if unit.away or unit.due>clock:continue
        var bay=unit.bay
        if bay<0 and not depots().has(bay):continue
        var candidates=[]
        for g in gates:
            if gates[g]>=unit.size and not gate_busy(g):candidates.append(g)
        if bay>=0:candidates.append(REMOTE+bay)
        else:
            var remote=remote_free()
            if remote>=0:candidates.append(remote)
        for g in candidates:
            if gate_busy(g):continue
            var path=[]
            if bay<0 or g!=REMOTE+bay:
                path=ground_leg(g,bay)
                if path.is_empty():continue
                path.reverse()
                path+=taxi_final(g)+[slot_pos(g)]
            for r in axes.size():
                if not strip_on(r):continue
                if manual_start and not reachable_stand(g,r):continue
                if not manual_start and not custom_air() and not flanked and route(g,true).is_empty():continue
                var seats=mini(outbound,CAPS[unit.size])
                outbound-=seats
                spawn_id+=1
                planes.append({"id":spawn_id,"tail":unit.tail,"home_bay":bay,"service":true,
                    "p":depot_pos(bay) if bay<0 else stand_pos(bay),"phase":"collect","g":g,"r":r,"dir":-PI/2,
                    "size":unit.size,"passengers":seats,"path":path,"rt":[],"remain":0.0,"block":0.0,"done":true})
                fleet.erase(unit)
                refresh_fleet()
                cue("wheel")
                return true
    return false

func returning_flight(r):
    for unit in fleet:
        if not unit.away or unit.due>clock:continue
        if new_plane(r,unit):
            pending=maxi(0,pending-1)
            fleet.erase(unit)
            return true
    return false

func backlog():
    var total=0
    for a in planes:
        if a.g<0 and a.phase in ["land","queue"]:total+=1
    return total

func new_plane(r,unit=null):
    for b in planes:
        if b.r==r and b.phase in ["land","lineup","fly"]:return false
    var mx=0
    for g in gates:
        if not gate_busy(g) and (not manual_start or reachable_stand(g,r)):mx=maxi(mx,gates[g])
    var size=mini(mx,[0,2,4][runway])
    if spawn_id%4==3:size=0
    if mode==3:size=spawn_id%5
    var i=slot_free(size,r)
    if unit!=null:
        size=unit.size
        i=slot_free(size,r)
        if unit.bay>=0 and (i<0 or i>=REMOTE):
            var home_gate=REMOTE+unit.bay
            if not retiring.has(unit.bay) and not gate_busy(home_gate) and (not manual_start or reachable_stand(home_gate,r)):i=home_gate
        if i<0:return false
    if i<0 and gates.is_empty() and manual_start:return false
    if i<0:size=0
    var rt=[]
    if manual_start:
        if i>=0:rt=taxi_route(i,r,false)
        else:
            var candidates=gates.keys()
            for j in stand_count:candidates.append(REMOTE+j)
            for g in candidates:
                if reachable_stand(g,r):
                    rt=taxi_route(g,r,false)
                    break
    elif custom_air():rt=custom_route(i if i>=0 else slot_list()[0],r,false)
    elif flanked:rt=side_route(i,r,false)
    else:rt=route(i,false) if i>=0 else ([ports()[-1]] if not ports().is_empty() else [])
    if rt.is_empty():return false
    if manual_start:
        var approach_count=0
        for other in planes:
            if other.phase not in ["queue","in","park","collect","out"]:continue
            if other.p.distance_to(rt[0])<36:return false
            if other.phase=="queue" and not other.rt.is_empty() and other.rt[0].distance_to(rt[0])<50:approach_count+=1
        if i<0 and (approach_count>=7 or backlog()>=7*axes.size()):return false
    elif i<0 and backlog()>=5:return false
    spawn_id+=1
    var y=320.0-r*120
    var target=[Vector2(rt[0].x,y)]
    if r:target.append(rt[0])
    if flanked or custom_air():target=[rt[0]]
    planes.append({"id":spawn_id,"p":Vector2(strip_x(r),-35) if flanked else Vector2(-35,y),"phase":"land","g":i,"r":r,"dir":PI/2 if flanked else 0.0,"size":size,"passengers":int(CAPS[size]*(0.73+(spawn_id*17%27)*0.01)),"path":target,"rt":rt,"remain":0.0,"block":0.0,"done":false})
    if custom_air():
        var ab=axis(r)
        var dir1=(ab[1]-ab[0]).normalized()
        planes[-1].p=ab[0]-dir1*96
        planes[-1].dir=dir1.angle()
    if unit!=null:
        planes[-1].tail=unit.tail
        planes[-1].home_bay=unit.bay
    cooldown[r]=6.0
    cue("jet",1.0-0.04*size)
    return true

func move_to(a,delta,velocity):
    if a.path.is_empty():return true
    var target=a.path.front()
    var p=a.p
    var next=p.move_toward(target,velocity*delta)
    if a.phase in ["in","out","park","collect","queue"]:
        for b in planes:
            if b.id==a.id or b.phase in ["load","wait","unload","shuttle","hold_exit","fly","land","lineup"]:continue
            # A waiting arrival yields to traffic clearing its occupied gate.
            if a.phase=="out" and b.phase!="out":continue
            if a.phase!="queue" and b.phase=="queue" and b.path.is_empty():continue
            if (b.p-p).normalized().dot((target-p).normalized())>.55 and next.distance_to(b.p)<32+2*(a.size+b.size) and next.distance_to(b.p)<p.distance_to(b.p) and a.id>b.id:
                a.leader=b.id
                a.obstructed=true
                a.block+=delta
                if a.block>=.5 and int(a.block*2)!=int((a.block-delta)*2):divert(a)
                return false
    a.block=0.0
    if p!=target:a.dir=lerp_angle(a.dir,(target-p).angle(),minf(delta*9,1.0))
    a.p=next
    if a.p==target:a.path.pop_front()
    return a.path.is_empty()

func depart(a):
    var runway_id=1 if second and (not primary or cooldown[1]<cooldown[0]) else 0
    if manual_start:
        runway_id=a.r
        if not strip_on(runway_id) or runway_occupied(runway_id) or not reachable_stand(a.g,runway_id):
            for r in axes.size():
                if strip_on(r) and not runway_occupied(r) and reachable_stand(a.g,r):
                    runway_id=r
                    break
    if flanked and primary and second:runway_id=int(a.p.x>720)
    if not strip_on(runway_id):
        a.phase="hold_exit"
        a.remain=1.0
        return
    var rt=custom_route(a.g,runway_id,true) if custom_air() else (side_route(a.g,runway_id,true) if flanked else route(a.g,true))
    if rt.is_empty() and manual_start:
        for r in axes.size():
            if not strip_on(r) or r==runway_id:continue
            rt=taxi_route(a.g,r,true)
            if not rt.is_empty():
                runway_id=r
                break
    if rt.is_empty():
        a.phase="hold_exit"
        a.remain=1.0
        return
    rt.reverse()
    rt=taxi_final(a.g,true)+rt
    a.path=rt
    a.phase="out"
    a.dir=PI*1.5
    a.r=runway_id
    a.lineup=a.path.pop_back()
    if not custom_air() and not flanked and not a.path.is_empty() and a.path[-1].y<364:a.path.pop_back()
    cue("wheel")

func tick(a,delta):
    match a.phase:
        "land":
            if not a.done and (a.p.distance_to(axis(a.r)[0])<80 if custom_air() else (a.p.y>=192 if flanked else a.p.x>=420)):
                reward()
                a.done=true
                cue("wheel")
            if move_to(a,delta,174):
                if manual_start and (a.g<0 or a.g>=REMOTE):
                    var candidate=slot_free(a.size,a.r)
                    if candidate>=0 and candidate<REMOTE:a.g=candidate
                if a.g<0:
                    a.phase="queue"
                    a.path=a.rt.slice(1) if manual_start else [Vector2(a.rt[0].x,spine_y() if flanked else 416)]
                else:
                    a.path=a.rt.duplicate()
                    if manual_start:
                        var updated=taxi_route(a.g,a.r,false,null,a.id)
                        if not updated.is_empty():a.path=updated
                    a.path.append_array(taxi_final(a.g))
                    a.path.append(slot_pos(a.g))
                    a.phase="in"
        "queue":
            if a.get("retry_at",0.0)<=clock:
                a.retry_at=clock+.35
                var free=slot_free(a.size,a.r)
                if free>=0:
                    var origin=closest_lane(a.p) if manual_start else null
                    var path=taxi_route(free,a.r,false,origin,a.id) if manual_start else [access_pt(free)]
                    if not path.is_empty():
                        a.g=free
                        a.path=path+taxi_final(free)+[slot_pos(free)]
                        a.phase="in"
                        a.block=0.0
                        return
            if not a.path.is_empty():move_to(a,delta,65)
        "in":
            if move_to(a,delta,66):
                a.phase="unload"
                a.dir=(roots[a.g]-slot_pos(a.g)).angle() if roots.has(a.g) else PI*0.5
                a.remain=TIMES[a.size]
                cue("unload")
        "hold_exit":
            a.remain-=delta
            if a.remain<=0:depart(a)
        "collect":
            if move_to(a,delta,55):
                a.phase="wait"
                a.remain=10+transfer_delay(a.g)
                a.travel=a.remain
        "unload","shuttle","wait","load":
            a.remain=maxf(0,a.remain-delta)
            if a.remain>0:return
            if a.phase=="unload" and transfer_delay(a.g)>0:
                a.phase="shuttle"
                a.travel=transfer_delay(a.g)
                a.remain=a.travel
                cue("wheel")
                return
            if a.phase in ["unload","shuttle"]:
                pax+=a.passengers
                cue("ping",0.85)
                distribute(a.passengers)
                if (a.has("tail") or a.id%7==0 or (manual_start and a.g>=REMOTE)) and park_route(a):return
                if a.id%3==0:
                    depart(a)
                else:
                    a.phase="wait"
                    a.remain=10
            elif a.phase=="wait":
                a.phase="load"
                a.remain=[5,7,9,12,15][a.size]
                cue("bridge",0.72)
            else:depart(a)
        "park":
            if move_to(a,delta,55):
                var bay=a.get("bay",-1)
                if (bay<0 and not depots().has(bay)) or bay>=stand_count:
                    depart(a)
                    return
                fleet.append({"tail":a.get("tail",a.id),"bay":bay,"size":a.size,"away":false,"due":clock+8})
                planes.erase(a)
                refresh_fleet()
        "out":
            if move_to(a,delta,70):
                if runway_occupied(a.r) or (not manual_start and cooldown[a.r]>0):
                    a.block=0.0
                    return
                a.block=0.0
                cooldown[a.r]=8
                if a.r and not flanked and not custom_air():cooldown[0]=3.5
                a.phase="lineup"
                if custom_air():a.path=[a.get("lineup",entry(a.r,true))]
                else:a.path=[Vector2(strip_x(a.r),176)] if flanked else [Vector2(ports()[0].x,320-120*a.r)]
        "lineup":
            if move_to(a,delta,82):
                a.phase="fly"
                a.dir=PI/2 if flanked else 0
                a.path=[Vector2(a.p.x,945)] if flanked else [Vector2(1510,a.p.y)]
                if custom_air():
                    var ab=axis(a.r)
                    var v=(ab[1]-ab[0]).normalized()
                    a.dir=v.angle()
                    a.path=[ab[1]+v*110]
                cue("fly")
        "fly":
            if move_to(a,delta,203):
                reward()
                if a.get("service",false) and a.has("home_bay"):
                    flown+=a.passengers
                    fleet.append({"tail":a.tail,"bay":a.home_bay,"size":a.size,"away":true,"due":clock+60})
                planes.erase(a)

func runway_occupied(r):
    for a in planes:
        if a.r==r and a.phase in ["land","lineup","fly"]:return true
    return false

func all_bridges_full():
    if gates.is_empty():return false
    for g in gates:
        var occupied=false
        for a in planes:
            if a.g==g and a.phase in ["unload","shuttle","wait","load","hold_exit"]:
                occupied=true
                break
        if not occupied:return false
    return true

func assign_queue():
    if not manual_start:return
    for a in planes:
        if a.phase!="queue" or a.get("claim_at",0.0)>clock:continue
        a.claim_at=clock+.25
        var free=slot_free(a.size,a.r)
        if free<0:
            # Repair inversions in older saves. A reservation behind the queue
            # can pass to the first compatible aircraft on the same approach.
            for b in planes:
                if b.phase!="in" or b.r!=a.r or b.id<=a.id or b.g<0 or b.g>=REMOTE or b.get("tail",0)!=0:continue
                if gates.get(b.g,-1)<a.size or a.p.distance_to(b.p)>220:continue
                var near=closest_lane(a.p)
                var route1=taxi_route(b.g,a.r,false,near,a.id)
                if route1.is_empty():continue
                free=b.g
                b.phase="queue"
                b.g=-1
                while not b.path.is_empty() and not graph.has(b.path[-1]):b.path.pop_back()
                break
        if free<0:continue
        var path=taxi_route(free,a.r,false,closest_lane(a.p),a.id)
        if path.is_empty():continue
        a.g=free
        a.path=path+taxi_final(free)+[slot_pos(free)]
        a.phase="in"
        a.block=0.0

func traffic_tick(delta):
    block_count=0
    var links={}
    var groups={}
    for a in planes.duplicate():
        a.obstructed=false
        tick(a,delta)
        if not a.obstructed:a.block=0.0
        if a.obstructed:links[a.id]=a.leader
    for a in planes:
        if a.block<5.0-0.00001:continue
        var head=a.id
        while links.has(head):head=links[head]
        groups[head]=groups.get(head,0)+1
        block_count=maxi(block_count,groups[head])
    for j in retiring.keys():
        if not planes.any(func(a):return (a.g==REMOTE+j and a.phase not in ["out","lineup","fly"]) or (a.phase=="park" and a.get("bay",-1)==j)):
            remove_pad(j)
            break
    if block_count>1 and speed>1 and mode<2:speed=1
    if block_count>5 and mode<2:
        lose=true
        paused=true
        save_run()
        cue("warn")

func simulate(delta):
    if paused or lose:return
    day+=delta
    clock+=delta
    transfer_tick(delta)
    if day>=720:
        day-=720
        days+=1
        daily=0
        if mode in [1,2]:stock+=12
        notice("sun","day")
    demand-=delta
    if demand<=0:
        pending=mini(80,pending+1)
        outbound=mini(1800,outbound+int(CAPS[mini(4,runway*2)]*(.65+.01*(spawn_id*13%31))))
        var gap=maxf(4.8,46.0-pow(days+1,0.9)*6.0-clock/160.0)
        if mode==1:gap*=0.61+0.42*sin(spawn_id*1.7)
        if mode==2:gap*=2.5
        if mode==0 and spawn_id%4==0:gap*=0.64
        demand=gap
    if backlog()>0:assign_queue()
    if outbound>0 and not fleet.is_empty() and clock>=dispatch_at:
        dispatch_at=clock+1.0
        send_fleet()
    var start_r=spawn_id%axes.size()
    var ready_strips=[]
    var overflow_strips=[]
    for offset in axes.size():
        var r=(start_r+offset)%axes.size()
        if not strip_on(r):continue
        cooldown[r]=maxf(0,cooldown[r]-delta)
        var departure=false
        for a in planes:
            if a.phase=="out" and a.path.is_empty() and a.r==r:departure=true
        if departure or (not manual_start and cooldown[r]>0) or runway_occupied(r):continue
        if pending==0 and not fleet.any(func(unit):return unit.away and unit.due<=clock):continue
        var gate=slot_free(0,r) if manual_start and axes.size()>1 else 0
        if gate>=0 and gate<REMOTE:ready_strips.append(r)
        else:overflow_strips.append(r)
    for r in ready_strips+overflow_strips:
        if returning_flight(r):continue
        if pending>0 and new_plane(r):pending-=1
    var old_gifts=gifts.size()
    traffic_tick(delta)
    if gifts.size()>old_gifts and not lose and not check:save_run()

const SAVE_KEYS="site mode manual_start straight_taxi manual manual_seq hubs hub_offsets rail_nodes tracks transferred station_seq roads angles lengths branches reach_lengths stages axes lose flanked previous_grid designs pads bay_angles accessory_angles retiring depot more_depots link_stock halls_linked extras wings next_id sitepos levels freq transit waiting carried clock day days daily history pax primary runway second shift shift_y terminal facade styled hangar stored parked fleet outbound dispatch_at flown stand_count bridges stock permits gifts hall_tokens depot_tokens pad_tokens length_tokens legacy_tokens extension piers pier renew segments gates planes cooldown demand pending spawn_id undo speed"
var vault=null
var cancel_callback
var versions=[]
var revision_page=false
var delete_path=""
var last_blob=PackedByteArray()
var last_file=""
var last_stamp=0

func decode_save(raw):
    if raw.size()<16 or raw.size()>33554432 or raw.decode_u32(0)!=raw.size()-4:return {}
    var data=bytes_to_var(raw.slice(4))
    if not data is Dictionary or not data.has_all(["site","mode","segments","history","planes","gates"]):return {}
    if not data.site in range(15) or not data.mode in range(4):return {}
    return data

func write_snapshot(path,raw):
    var staged=path+".tmp"
    var f=FileAccess.open(staged,FileAccess.WRITE)
    if not f:return false
    f.store_buffer(raw)
    f.flush()
    var ok=f.get_error()==OK
    f.close()
    if not ok or FileAccess.get_file_as_bytes(staged)!=raw:return false
    if FileAccess.file_exists(path):
        if DirAccess.rename_absolute(path,path+".prev")!=OK:return false
    if DirAccess.rename_absolute(staged,path)==OK:return true
    if FileAccess.file_exists(path+".prev"):DirAccess.rename_absolute(path+".prev",path)
    return false

func restore_database():
    var rows={}
    if vault!=null:
        var heads=JSON.parse_string(vault.heads())
        if heads is Array:
            for item in heads:
                if item.slot==item.slot.get_file() and item.slot.begins_with("airport_") and item.slot.ends_with(".save"):
                    rows[item.slot]=item
    for name in DirAccess.get_files_at("user://"):
        if not name.begins_with("airport_"):continue
        var slot=name.trim_suffix(".prev").trim_suffix(".tmp")
        if slot.ends_with(".save") and not rows.has(slot):rows[slot]={}
    for name in rows:
        if vault!=null and vault.isDeleted(name):continue
        var path="user://"+name
        var raw=PackedByteArray()
        if FileAccess.file_exists(path):raw=FileAccess.get_file_as_bytes(path)
        var original=decode_save(raw)
        var stamp=int(original.get("saved_at",0))
        var best=raw if not original.is_empty() else PackedByteArray()
        for suffix in [".tmp",".prev","db"]:
            var candidate=PackedByteArray()
            if suffix=="db":
                if rows[name].is_empty():continue
                candidate=Marshalls.base64_to_raw(rows[name].data)
            elif FileAccess.file_exists(path+suffix):candidate=FileAccess.get_file_as_bytes(path+suffix)
            else:continue
            var data=decode_save(candidate)
            if not data.is_empty() and (best.is_empty() or data.get("saved_at",0)>stamp):
                best=candidate
                stamp=int(data.get("saved_at",0))
        if best.is_empty():continue
        if best!=raw:
            if not original.is_empty():DirAccess.copy_absolute(path,path+".recovered")
            if not write_snapshot(path,best):notice("locked","warn")
        if vault!=null and (rows[name].is_empty() or stamp>rows[name].at):
            vault.putFile(name,maxi(stamp,FileAccess.get_modified_time(path)*1000),Marshalls.raw_to_base64(best))
        last_stamp=maxi(last_stamp,stamp)

func list_versions():
    versions.clear()
    if vault!=null:
        var items=JSON.parse_string(vault.versions())
        if items is Array:
            for item in items:
                var raw=Marshalls.base64_to_raw(item.data)
                var data=decode_save(raw)
                if not data.is_empty() and not data.get("lose",false):versions.append([int(item.at),raw,data.mode,int(data.site/5)])
    else:
        for path in files:
            if not FileAccess.file_exists(path+".prev"):continue
            var raw=FileAccess.get_file_as_bytes(path+".prev")
            var data=decode_save(raw)
            if not data.is_empty() and not data.get("lose",false):versions.append([int(data.get("saved_at",FileAccess.get_modified_time(path+".prev")*1000)),raw,data.mode,int(data.site/5)])
    versions.sort_custom(func(a,b):return a[0]>b[0])

func checkpoint():
    if screen=="play" and not lose and tool!="geometry" and plan<0 and not drag and not bending and sketch.is_empty() and pier_origin==Vector2.INF:
        save_run()

func save_result(ok):
    saving_now=false
    save_feedback=2.0 if ok else -2.0
    cue("reward" if ok else "warn")

func save_run(explicit=false):
    if (screen!="play" and not (screen=="prefs" and return_to=="play")) or lesson!=0:return
    if tool=="geometry" or plan in [0,3]:return
    if check:savefile="user://verify-only.save"
    var data={}
    for key in SAVE_KEYS.split(" "):data[key]=get(key)
    var payload=var_to_bytes(data)
    if not explicit and last_file==savefile and payload==last_blob and FileAccess.file_exists(savefile):return
    last_stamp=maxi(last_stamp+1,int(Time.get_unix_time_from_system()*1000))
    data.saved_at=last_stamp
    var raw=var_to_bytes(data)
    var header=PackedByteArray()
    header.resize(4)
    header.encode_u32(0,raw.size())
    header.append_array(raw)
    if vault!=null:vault.putFile(savefile.get_file(),last_stamp,Marshalls.raw_to_base64(header),explicit)
    if not write_snapshot(savefile,header):
        if explicit:save_result(false)
        notice("locked","warn")
        return
    if explicit:
        saving_now=vault!=null
        save_feedback=0.0
        if not saving_now:save_result(not OS.has_feature("web"))
    last_file=savefile
    last_blob=payload
    saved=true
    last_save=0.0

func load_run(recovered={}):
    reset()
    var data=recovered if not recovered.is_empty() else decode_save(FileAccess.get_file_as_bytes(savefile))
    if data.is_empty():
        home()
        return
    last_file=""
    for key in SAVE_KEYS.split(" "):
        if data.has(key):set(key,data[key])
    while cooldown.size()<axes.size():cooldown.append(0.0)
    if not data.has("length_tokens"):
        legacy_tokens=permits
    if not data.has("hall_tokens"):
        hall_tokens=maxi(0,1+form_count()-buildings().size())
        depot_tokens=int(history>=300 and not hangar)
    restore_fleet(data)
    if savefile.ends_with("airport_v3.save"):fresh()
    set_site(site)
    refresh_slots()
    for i in 4:
        if transit[i] and sitepos[i]==Vector2.ZERO:
            if i in [0,3]:sitepos[i]=Vector2(260,650+30*i)
            elif coastal():sitepos[i]=pt(coasts[str(site)][i-1])
            else:transit[i]=false
    if not data.has("rail_nodes"):
        for i in [0,3]:
            if transit[i]:
                rail_nodes.append({"i":i,"h":levels[i],"p":sitepos[i],"id":station_seq,"local":false,"rate":freq[i]})
                tracks.append({"i":i,"h":levels[i],"src":3 if sitepos[i].x<720 else 7,"to":-1,"station":station_seq,"local":false})
                station_seq+=1
    for e in tracks.duplicate():
        if e.station<0:tracks.erase(e)
    rail_sync()
    var old=segments.duplicate()
    segments=[]
    for ab in old:link(ab[0],ab[1])
    rebuild_junctions()
    for a in planes:
        if a.phase=="park" and not a.has("bay"):
            a.phase="unload"
            a.p=slot_pos(a.g)
            if not park_route(a):depart(a)
    screen="play"
    paused=true
    update_camera()

func cancel_pointer(_args=null):
    strip_start=Vector2.INF
    mouse_contact=false
    clear_touch_build()
    end_road()
    gesture=-1
    drag=false
    dragging_hall=false
    draw_path=[]
    pier_origin=Vector2.INF
    sketch=[]
    rail_src=-1
    pan_drag=0
    fingers.clear()
    touch_active=false
    touch_pan=false
    pinching=false

func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        cancel_pointer()
        checkpoint()
    if what==NOTIFICATION_WM_CLOSE_REQUEST:
        save_run()

func delete_slot():
    if screen!="archive" or delete_path not in files or revision_page or check:return
    var path=delete_path
    if vault!=null and not vault.erase(path.get_file()):
        cue("warn")
        return
    for suffix in [".tmp",".prev",".recovered",""]:
        if FileAccess.file_exists(path+suffix) and DirAccess.remove_absolute(path+suffix)!=OK:
            cue("warn")
            return
    var current=page
    home()
    screen="archive"
    page=mini(current,maxi(0,int((files.size()-1)/9.0)))
    hits.clear()
    areas.clear()

func activate(key):
    strip_start=Vector2.INF
    if key=="update_game":
        get_parent().update_link()
        return
    if key=="sync_now":
        get_parent().sync_now()
        return
    if key.begins_with("forget") and screen=="archive" and not revision_page:
        delete_path=files[int(key.substr(6))]
        hits.clear()
        areas.clear()
        return
    if key=="keep_save":
        delete_path=""
        hits.clear()
        areas.clear()
        return
    if key=="delete_save":
        delete_slot()
        return
    if key=="relocate":
        start_edit(true)
        return
    if key=="corridor":
        corridor=not corridor
        return
    if key=="save_game":
        if screen=="play" and not lose and plan<0 and tool!="geometry" and lesson==0:
            save_run(true)
        return
    if key in ["free_taxi","straight_taxi"]:
        straight_taxi=key=="straight_taxi"
        cue("ping")
        return
    base_dirty=true
    cue()
    if key in ["bus_service","mono_service"]:
        var room=satellite(selected_sat)
        if tool=="pier" and not room.is_empty() and not buildings().is_empty():
            for w in wings:
                if sat_group.get(w.id,w.id)==sat_group.get(room.id,room.id):w.mono=key=="mono_service"
            cue("link")
        return
    if key=="hub":
        if mode!=3 and history<500:
            cue("warn")
            return
        tool="hub"
        paused=true
        return
    if key.begins_with("reach"):
        gate_reach=int(key.right(1))
        return
    if key.begins_with("hut"):
        hub_kind=int(key.right(1))
        return
    if key=="mirror":
        mirror_pick=not mirror_pick
        mirror_id=-1
        chosen=-1
        return
    if key=="geometry":
        if mode!=3 and renew<=0:notice("locked","warn")
        else:start_edit()
        return
    if key=="discard":
        cancel_edit()
        return
    if key=="apply_edit":
        finish_edit()
        return
    if key.begins_with("shape"):
        mirror_pick=false
        var idx=int(key.right(1))
        if mode==3 or history>=300:chosen=-1 if chosen==idx else idx
        else:cue("warn")
        return
    if key.begins_with("space"):
        spacing=int(key.right(1))
        if chosen<0 and tool=="layout":chosen=0
        return
    if key.begins_with("slot"):
        var index=int(key.substr(4))
        if revision_page:
            var data=decode_save(versions[index][1])
            if data.is_empty():return
            fresh()
            load_run(data)
            save_run()
        else:
            savefile=files[index]
            load_run()
        return
    if key.begins_with("city"):
        map_page(int(key.right(1)))
        return
    if key.begins_with("site"):
        set_site(int(key.substr(4)))
        cue("ping",0.8)
        return
    if key in ["mode0","mode1","mode2","mode3"]:
        mode=int(key.right(1))
        return
    if key=="transit":
        tool="" if tool=="transit" else "transit"
        return
    if key in SERVICES:
        var i=SERVICES.find(key)
        if not service_ok(i):
            notice("locked","warn")
            return
        plan=i
        pick=sitepos[i]
        rate=freq[i]
        tier=levels[i]
        if i in [0,3]:rail_open()
        paused=true
        return
    if key.begins_with("tier"):
        tier=int(key.right(1))
        rail_selected=-1
        rail_remove=false
        return
    if key.begins_with("rate"):
        rate=int(key.right(1))
        if plan in [0,3] and rail_selected>=0:by_id(rail_selected).rate=rate
        return
    match key:
        "railtype":
            if plan==0:regional=not regional
        "railremove":rail_remove=not rail_remove
        "cancel":
            if plan in [0,3]:rail_close(false)
            else:plan=-1
        "remove":
            if mode!=1:
                transit[plan]=false
                sitepos[plan]=Vector2.ZERO
                waiting[plan]=0
                plan=-1
        "confirm":
            if plan in [0,3]:
                rail_close(true)
                return
            if valid_site(pick):
                sitepos[plan]=pick
                transit[plan]=true
                levels[plan]=tier
                freq[plan]=rate
                notice(SERVICES[plan],"ramp")
                plan=-1
            else:cue("warn")
        "leave":
            save_run()
            screen="leave"
        "return_game":screen="play"
        "return_map":
            var prior_city=city
            home()
            map_page(prior_city)
        "home":
            save_run()
            home()
        "new":
            mode=0
            map_page(city)
        "modes":screen="modes"
        "atlas":screen="map"
        "archive":
            page=0
            revision_page=false
            screen="archive"
        "history_page":
            page=0
            revision_page=not revision_page
            if revision_page:list_versions()
        "download_saves":
            checkpoint()
            if vault!=null:vault.download()
        "older":page+=1
        "newer":page-=1
        "language":
            lang=1-lang
            options()
        "resolution":
            res=(res+1)%SIZES.size()
            window(false)
            options()
        "lesson":
            empty_field()
            set_site(0)
            mode=0
            screen="guide"
            lesson=1
        "resume":load_run()
        "settings":
            return_to=screen
            screen="prefs"
        "back":screen=return_to
        "input_swap":
            cancel_pointer()
            alternate_input=not alternate_input
            touch_pointer=drag_controls()
            options()
        "audio":
            sound=not sound
            options()
            if sound:cue("link")
        "wide":
            window(not fullscreen())
            options()
        "exit":
            save_run()
            get_tree().quit()
        "random":map_page(randi_range(0,2))
        "dice":set_site(city*5+randi_range(0,4))
        "begin":
            begin()
        "reset":begin()
        "ready":
            if not any_strip():
                notice("runway","warn")
                return
            if slot_list().is_empty():
                notice("grow","warn")
                return
            if buildings().is_empty():
                notice("grow","warn")
                return
            if gates.is_empty() and stand_count==0:
                notice("bridge","warn")
                return
            if not linked():
                notice("taxi","warn")
                return
            paused=false
            tool=""
            cue("ramp")
        "pause":
            paused=not paused
            tool=""
        "fast":speed=(speed+1)%4
        "taxi","bridge","erase":
            if key=="erase" and mode==1:
                notice("locked","warn")
                return
            tool="" if tool==key else key
        "grow":activate("layout")
        "strip":
            if mode!=3 and any_strip() and permits<=0:
                notice("runway","warn")
                return
            paused=true
            tool="" if tool=="strip" else "strip"
        "pad","depot":
            if mode!=3 and ((key=="pad" and pad_tokens<=0) or (key=="depot" and depot_tokens<=0)):
                notice("locked","warn")
                return
            paused=true
            tool=key if tool!=key else ""
        "apron":activate("pad")
        "hangar":
            if (depot_tokens>0 or mode==3):activate("depot")
            else:notice("locked","warn")
        "layout","pier":
            if key=="layout" and not hall_credit():
                notice("grow","warn")
                return
            mirror_pick=false
            chosen=-1
            if key=="pier":corridor=mode!=3 and piers<1 and link_stock>0
            if key=="pier" and mode!=3 and piers<1 and link_stock<1 and wings.is_empty():
                notice("locked","warn")
                return
            tool="" if tool==key else key
            paused=true
        "runway":
            if mode==3 or not any_strip():
                activate("strip")
                return
            if permits>0 or length_tokens+legacy_tokens>0 or not extension.is_empty():
                paused=true
                tool="runway" if tool!="runway" else ""
            else:notice("locked","warn")
        "extend":
            if mode==3:
                runway=mini(2,runway+1)
            elif length_tokens>0 or not extension.is_empty():
                paused=true
                selected_strip=-1
                tool="stretch"
            else:notice("locked","warn")
        "parallel":
            if mode==3 or permits>0:activate("strip")
            else:notice("runway","warn")
        "renew":activate("geometry")

func remove_road():
    if undo.is_empty() or mode==1:
        notice("locked","warn")
        return
    var item=undo.pop_back()
    var original=segments.duplicate()
    var old_graph=graph
    var old=segments.slice(0,item[0])
    invalidate_taxi()
    graph={}
    segments=[]
    if mode in [1,2]:stock+=item[1]
    for ab in old:link(ab[0],ab[1])
    rebuild_junctions()
    if mode!=3 and depots().keys().any(func(id):return stand_contact(id)==null and old_graph.keys().any(func(v):return v.distance_to(depot_pos(id))<=48)):
        graph=old_graph
        segments=original
        rebuild_junctions()
        undo.append(item)
        if mode in [1,2]:stock-=item[1]
        notice("taxi","warn")
        return
    cue("undo")
    if not linked():paused=true

func unbuild(p):
    erase_at(p,false)

func remove_pad(index):
    for a in planes:
        if (a.g==REMOTE+index and a.phase not in ["out","lineup","fly"]) or (a.phase=="park" and a.get("bay",-1)==index):
            retiring[index]=true
            base_dirty=true
            cue("ping")
            return
    var left=[]
    var waiting_pads={}
    for j in stand_count:
        if j==index:continue
        if retiring.has(j):waiting_pads[left.size()]=true
        left.append(stand_pos(j))
    for a in planes:
        if a.g==REMOTE+index:a.g=-1
        elif a.g>REMOTE+index:a.g-=1
        for key in ["home_bay","bay"]:
            if a.get(key,-1)==index:a.erase(key)
            elif a.get(key,-1)>index:a[key]-=1
    for unit in fleet.duplicate():
        if unit.bay==index:
            var target=-999
            for j in depots():
                if not bay_reserved(j):target=j;break
            if target==-999:
                for j in stand_count:
                    if j!=index and not retiring.has(j) and not bay_reserved(j) and stand_contact(j)!=null:
                        target=j
                        break
            if target==-999:
                fleet.erase(unit)
                if unit.away:pending+=1
                continue
            unit.bay=target
        if unit.bay>index:unit.bay-=1
    var updated_angles={}
    for id in bay_angles:
        if id!=index:updated_angles[id-1 if id>index else id]=bay_angles[id]
    bay_angles=updated_angles
    pads=left
    retiring=waiting_pads
    stand_count-=1
    if mode!=3:pad_tokens+=1
    invalidate_taxi()
    refresh_fleet()
    cue("undo")

func erase_at(p,preview):
    if mode==1:return
    for index in stand_count:
        var bounds1=Rect2(stand_pos(index)-Vector2(25,27),Vector2(50,54))
        if bounds1.has_point(bay_pose(index).affine_inverse()*p):
            if preview:
                view_matrix(bay_pose(index))
                brush.draw_rect(bounds1,CORAL,false,3)
                view_pose(Vector2.ZERO)
            else:remove_pad(index)
            return
    for k in custom:
        if not gates.has(k):continue
        var q=slot_pos(k)
        var base=roots.get(k,q+Vector2(0,46))
        for w in wings:
            if w.id==floori(k/100.0):base=q-w.get("offset",Vector2(42*w.side,-8))
        var mid=base.lerp(q,.55)+(q-base).normalized().orthogonal()*5
        if p.distance_to(q)<17 or p.distance_to(Geometry2D.get_closest_point_to_segment(p,mid,q))<9:
            if preview:stroke([base,mid,q],CORAL,8)
            elif not gate_busy(k) and (mode==3 or gates.size()>1):
                gates.erase(k)
                if manual.erase(k):refresh_slots()
                if mode!=3:bridges+=1
                cue("undo")
            return
    for i in gates.keys():
        if custom.has(i):continue
        var q=slot_pos(i)
        var tip=q+Vector2(21 if i%2 else -21,35)
        if p.distance_to(q)<28 or p.distance_to(tip)<21:
            if preview:ring(tip,18,CORAL,3)
            elif not gate_busy(i) and (mode==3 or gates.size()>1):
                gates.erase(i)
                if mode!=3:bridges+=1
                cue("undo")
            else:cue("warn")
            return
    for w in wings:
        for j in w.n:
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p,wing_node(w,j),wing_node(w,j+1)))<13:
                if preview:stroke(wing_path(w),CORAL,12)
                else:clear_building(w.id)
                return
    for b in buildings():
        for part in panels(b):
            if Geometry2D.is_point_in_polygon(p,part):
                if preview:
                    for panel in panels(b):poly(panel,Color(CORAL,.65))
                else:clear_building(b.id)
                return
    for w in wings:
        if w.has("link_from") and p.distance_to(Geometry2D.get_closest_point_to_segment(p,w.link_from,w.root))<11:
            if preview:line(w.link_from,w.root,CORAL,13)
            else:
                w.erase("link_from")
                w.owner=-1
                if mode!=3:piers+=1
                selected_sat=w.id
                refresh_slots()
                cue("undo")
            return
    if mode!=1:
        for r in axes.size():
            if not strip_on(r):continue
            var ab=axis(r)
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p,ab[0],ab[1]))>22:continue
            if preview:
                line(ab[0],ab[1],Color(CORAL,.62),44)
                return
            invalidate_taxi()
            base_dirty=true
            extension.erase(r)
            if selected_strip==r:selected_strip=-1
            axes[r]=[]
            if r==0:primary=false
            elif r==1:second=false
            cooldown[r]=0.0
            # The initial strip is free whenever the map is empty.
            if mode!=3 and any_strip():permits+=1
            var fallback=-1
            for n in axes.size():
                if strip_on(n):
                    fallback=n
                    break
            for a in planes.duplicate():
                if a.r!=r:continue
                a.r=fallback if fallback>=0 else 0
                a.block=0.0
                if a.phase=="land" and not a.done:
                    pending+=1
                    planes.erase(a)
                elif a.phase in ["out","lineup","fly"]:
                    a.path=[]
                    a.phase="hold_exit"
                    a.remain=.1
                elif a.phase=="land":
                    a.phase="queue"
                    a.g=-1
                    a.path=[]
            if not any_strip():
                runway=0
                demand=.1
            paused=true
            cue("undo")
            return
    var best=11.0
    var target=null
    for e in segments:
        var dist=p.distance_to(Geometry2D.get_closest_point_to_segment(p,e[0],e[1]))
        if dist<best:
            best=dist
            target=e
    if target!=null:
        if preview:
            line(target[0],target[1],CORAL,15)
            return
        var idx=segments.find(target)
        var keep=segments.duplicate()
        keep.remove_at(idx)
        var groups=[]
        for entry in undo:
            var first=entry[0]
            var count=entry[1]
            if idx<first:groups.append([first-1,count])
            elif idx>=first+count:groups.append(entry)
            else:
                if idx>first:groups.append([first,idx-first])
                if idx+1<first+count:groups.append([idx,first+count-idx-1])
        segments=[]
        invalidate_taxi()
        graph={}
        undo=groups
        for e in keep:link(e[0],e[1])
        rebuild_junctions()
        if mode in [1,2]:stock+=1
        paused=true
        cue("undo")
        return
    if mode!=3:return
    for id in more_depots:
        var footprint1=Rect2(more_depots[id]-Vector2(53,28),Vector2(106,55))
        if not footprint1.has_point(bay_pose(id).affine_inverse()*p):continue
        if preview:brush.draw_rect(footprint1,CORAL,false,3)
        elif not planes.any(func(a):return a.get("home_bay",a.get("bay",0))==id):
            more_depots.erase(id)
            bay_angles.erase(id)
            fleet=fleet.filter(func(u):return u.bay!=id)
            refresh_fleet()
        return
    var bounds=[Rect2(depot-Vector2(53,28),Vector2(106,55))]
    var valid=[hangar]
    for i in bounds.size():
        if valid[i] and bounds[i].has_point(bay_pose(-1).affine_inverse()*p):
            if preview:
                brush.draw_rect(bounds[i],CORAL,false,3)
                return
            match i:
                0:
                    if planes.any(func(a):return a.get("home_bay",a.get("bay",-999999))==-1):return
                    fleet=fleet.filter(func(u):return u.bay!=-1)
                    refresh_fleet()
                    hangar=false
                    bay_angles.erase(-1)
                    stored=0
            paused=true
            for a in planes.duplicate():
                if (a.g>=0 and a.g<REMOTE and not gates.has(a.g)) or not strip_on(a.r):planes.erase(a)
            cue("undo")
            return

func press(p):
    if not tool.is_empty():base_dirty=true
    for a in areas:
        if a[0].has_point(p):
            activate(a[1])
            return
    for h in hits:
        if p.distance_to(h[0])<=h[1]:
            activate(h[2])
            return
    if screen!="play" or lose:return
    if plan in [0,3]:
        rail_press(p)
        return
    if plan>=0:
        if mode!=1 or not transit[plan]:
            var q=locate(p)
            if valid_site(q):pick=q
            else:cue("warn")
        return
    if relocating and mode==3 and tool=="geometry" and picked.is_empty() and lane_selection.is_empty() and not focus().is_empty() and absf(p.y-828)<35 and p.x>476 and p.x<964:
        gesture=11
        twist(p)
        return
    p=world_pos(p)
    if tool=="hub":
        hub_press(p)
        return
    if tool=="geometry":
        edit_press(p)
        return
    if mode==3 and lesson==0 and tool in ["","layout"] and (tool!="layout" or (chosen<0 and not mirror_pick)):
        for b in buildings():
            if design(b)[0] not in [4,9]:continue
            var n=arm_at(b,p)
            if n>=0:
                start_edit(true)
                editing=b.id
                gesture=n
                return
    if tool=="bridge" and lesson==0:
        bridge_click(p)
        return
    if tool=="pier":
        pier_origin=p
        return
    if tool=="" and road_press(p):return
    if tool in ["strip","stretch"]:
        runway_drag(strip_start if tool=="strip" and strip_start!=Vector2.INF else p)
        strip_start=Vector2.INF
        return
    if tool in ["pad","depot"]:
        support_click(p.snapped(Vector2(6,6)))
        return
    if tool=="layout":
        if mirror_pick:copy_hall(p)
        else:layout_click(p)
        return
    if tool=='erase':
        unbuild(p)
        return
    if tool=="":
        pan_drag=MOUSE_BUTTON_LEFT
        return
    if tool=="taxi":
        drag=true
        drag_from=taxi_snap(p)
        taxi_samples=[drag_from]
        draw_path=[drag_from]
        tool="taxi"

const WORLD=Rect2(-1200,-750,3840,2400)
const MID=Vector2(720,450)
var eye=MID
var zoom_level=1.0
var painting=false
var pan_drag=0
var view_angle=0.0
var grid_tile:ImageTexture
var idle_secs=0.0
var touch_pointer=false
func preview_active():
    return not touch_pointer or (touch_build and touch_left_panel) or touch_active

var pointer=Vector2.ZERO
var fingers={}
var pinching=false
var touch_start=Vector2.ZERO
var touch_active=false
var touch_pan=false
var touch_time=0
var mirror_id=-1
var mirror_pick=false

func editable():
    return screen=="play" and plan<0 and not lose and lesson==0

func camera():
    if not editable():return Transform2D.IDENTITY
    return Transform2D(view_angle,Vector2.ONE*zoom_level,0,MID-eye.rotated(view_angle)*zoom_level)

func world_pos(p):
    return camera().affine_inverse()*p

func view_matrix(xf):
    if drawing_base:
        brush.draw_set_transform_matrix(base_xform*xf)
    else:
        draw_set_transform_matrix(camera()*xf if painting else xf)

func view_pose(p,rot=0.0,scale1=Vector2.ONE):
    view_matrix(Transform2D(rot,scale1,0,p))

var visible_half=MID

func fit_window():
    if get_viewport_rect().size.x<1 or get_viewport_rect().size.y<1:return
    cancel_pointer()
    visible_half=get_viewport_rect().size*.5
    position=visible_half-MID
    if editable():update_camera()
    queue_redraw()

# Rotated view bounds in map units before zoom, including a texture sampling gutter.
func camera_extent():
    var cs=absf(cos(view_angle))
    var sn=absf(sin(view_angle))
    return visible_half*cs+Vector2(visible_half.y,visible_half.x)*sn+Vector2.ONE*3

func zoom_floor():
    var ratio=camera_extent()*2.0/WORLD.size
    return maxf(ratio.x,ratio.y)

func move_view(p,ratio=1.0,delta=Vector2.ZERO,turn=0.0):
    if not editable():return
    var anchor=world_pos(p-delta)
    view_angle=wrapf(view_angle+turn,-PI,PI)
    var minimum=zoom_floor()
    zoom_level=clampf(zoom_level*ratio,minimum,maxf(minimum,3.8))
    eye=anchor-(p-MID).rotated(-view_angle)/zoom_level
    update_camera()

func update_camera():
    zoom_level=maxf(zoom_level,zoom_floor())
    var margin=(camera_extent()/zoom_level).min(WORLD.size*.5)
    eye=eye.clamp(WORLD.position+margin,WORLD.end-margin)
    hover=world_pos(pointer)
    if not sketch.is_empty():sketch[1]=strip_tip(hover)
    if drag:draw_path=taxi_stroke(hover)
    queue_redraw()

func keyboard_view(delta):
    if not editable() or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_ALT):return
    var vector=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
    var turn=int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_UP))
    if vector==Vector2.ZERO and turn==0:return
    var dt=minf(delta,.08)
    view_angle=wrapf(view_angle+turn*dt*PI*.5,-PI,PI)
    eye+=vector.normalized().rotated(-view_angle)*dt*680/zoom_level
    update_camera()

func ground(p):
    if not WORLD.has_point(p):return false
    var px=Vector2i((p-WORLD.position)*Vector2(land.get_size())/WORLD.size).clamp(Vector2i.ZERO,land.get_size()-Vector2i.ONE)
    return land.get_pixel(px.x,px.y).r>=.7

func touch_mouse(pos,down):
    var ev=InputEventMouseButton.new()
    ev.position=pos
    ev.button_index=MOUSE_BUTTON_LEFT
    ev.pressed=down
    game_input(ev)

func touch_input(e):
    if drag_controls() and touch_construction(e):return
    if e is InputEventScreenTouch:
        if e.canceled:
            cancel_pointer()
            return
        if not e.pressed and not fingers.has(e.index):return
        if e.pressed:
            fingers[e.index]=e.position
            if fingers.size()==1:
                touch_start=e.position
                touch_time=Time.get_ticks_msec()
                touch_active=false
                touch_pan=false
            else:
                pinching=true
                if touch_active:
                    sketch=[]
                    drag=false
                    dragging_hall=false
                    pier_origin=Vector2.INF
                    gesture=-1
                    rail_src=-1
                    end_road()
                    draw_path=[]
                    touch_active=false
        else:
            fingers.erase(e.index)
            if not pinching and not touch_pan and not e.canceled:
                if not touch_active:touch_mouse(touch_start,true)
                touch_mouse(e.position,false)
            touch_active=false
            if fingers.is_empty():pinching=false
        return
    if not fingers.has(e.index):return
    var old=fingers.values()
    var prev=fingers[e.index]
    fingers[e.index]=e.position
    if pinching:
        if screen!="guide" and fingers.size()==2:
            var pair=fingers.values()
            var center=(pair[0]+pair[1])*.5
            var v0=old[1]-old[0]
            var v1=pair[1]-pair[0]
            if minf(v0.length(),v1.length())>12:
                move_view(center,v1.length()/v0.length(),center-(old[0]+old[1])*.5,v0.angle_to(v1))
        return
    if not touch_active and not touch_pan:
        if touch_start.distance_to(e.position)<9:return
        if touch_start.distance_to(e.position)<28:
            for h in hits:
                if touch_start.distance_to(h[0])<=h[1]:return
            for a in areas:
                if a[0].has_point(touch_start):return
        touch_pan=editable() and tool=="" and Time.get_ticks_msec()-touch_time<330
        if touch_map_drag_only(touch_start) and tool not in ["pier","strip","taxi"]:touch_pan=true
        if not touch_pan:
            touch_mouse(touch_start,true)
            touch_active=true
    if touch_pan:move_view(e.position,1,e.position-prev)
    else:
        var ev=InputEventMouseMotion.new()
        ev.position=e.position
        ev.relative=e.position-prev
        game_input(ev)

func handle_view(e):
    if e is InputEventScreenTouch or e is InputEventScreenDrag:
        touch_input(e)
        return true
    if e is InputEventMouseButton and not e.pressed and pan_drag==e.button_index:
        pan_drag=0
        return true
    if not editable():return false
    if e is InputEventMagnifyGesture:
        move_view(e.position,e.factor)
        return true
    if e is InputEventPanGesture:
        move_view(e.position,exp(-e.delta.y*.09) if e.ctrl_pressed else 1,Vector2.ZERO if e.ctrl_pressed else -e.delta*26)
        return true
    if e is InputEventMouseButton:
        if e.button_index==MOUSE_BUTTON_MIDDLE or (e.button_index==MOUSE_BUTTON_LEFT and e.shift_pressed and e.pressed):
            if e.pressed:pan_drag=e.button_index
            return true
        if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            move_view(e.position,pow(1.15,(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)*maxf(.15,e.factor)))
            return true
    if e is InputEventMouseMotion and hold_id!="" and not bending and (world_pos(e.position)-hold_start).length()*zoom_level>6:
        end_road()
        pan_drag=MOUSE_BUTTON_LEFT
    if e is InputEventMouseMotion and pan_drag!=0:
        move_view(e.position,1,e.relative)
        return true
    if e is InputEventKey and e.pressed and not e.echo and not e.ctrl_pressed and not e.alt_pressed and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
        view_angle=wrapf(view_angle+(.035 if e.keycode in [KEY_RIGHT,KEY_DOWN] else -.035),-PI,PI)
        update_camera()
        return true
    if e is InputEventKey and e.pressed and e.keycode==KEY_0:
        eye=MID
        zoom_level=1
        view_angle=0.0
        update_camera()
        return true
    return false

var save_due=0
func queue_checkpoint():
    if OS.has_feature("web"):save_due=Time.get_ticks_msec()+300
    else:checkpoint()

func _input(event):
    if event is InputEventScreenTouch or event is InputEventMouse:
        touch_pointer=drag_controls() and (event is InputEventScreenTouch or alternate_input)
    # Trackpads generally send mouse events. Convert only the primary build gesture.
    if alternate_input and drag_controls() and event is InputEventMouse:
        if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and (mouse_contact or (editable() and event.pressed and not event.shift_pressed and tool!="geometry")):
            mouse_contact=event.pressed
            var contact=InputEventScreenTouch.new()
            contact.index=10000
            contact.position=event.position
            contact.pressed=event.pressed
            event=contact
        elif mouse_contact and event is InputEventMouseMotion:
            var motion=InputEventScreenDrag.new()
            motion.index=10000
            motion.position=event.position
            motion.relative=event.relative
            event=motion
        elif mouse_contact and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
            cancel_pointer()
            return
    var camera_only=pinching or touch_pan
    game_input(event.xformed_by(Transform2D(0,-position)))
    if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:queue_checkpoint()
    elif event is InputEventScreenTouch and not event.pressed and not event.canceled and not camera_only and fingers.is_empty():queue_checkpoint()
    elif event is InputEventKey and event.pressed and event.ctrl_pressed and event.keycode==KEY_Z:queue_checkpoint()

func game_input(event):
    if screen=="play" and not gifts.is_empty() and not lose:
        if not fingers.is_empty() or mouse_contact or drag:cancel_pointer()
        if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
            for a in areas:
                if a[0].has_point(event.position):
                    accept_gift(a[1])
                    return
            for h in hits:
                if event.position.distance_to(h[0])<=h[1]:
                    accept_gift(h[2])
                    return
        return
    if event is InputEventMouse:pointer=event.position
    queue_redraw()
    if object_shortcut(event):return
    if handle_view(event):return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_ESCAPE:
            strip_start=Vector2.INF
            sketch=[]
            if tool=="geometry":
                cancel_edit()
                return
            if screen=="leave":activate("return_game")
            elif screen=="prefs":activate("back")
            elif screen=="modes":screen="map"
            elif plan>=0:activate("cancel")
            elif screen=="play" and tool!="":tool=""
            elif screen=="play" and not lose:activate("leave")
            elif screen!="home":activate("home")
        if screen=="play" and not lose and plan<0 and tool!="geometry":
            if event.keycode==KEY_SPACE:activate("ready" if paused else "pause")
            if event.keycode==KEY_Z and event.ctrl_pressed:remove_road()
            if event.keycode==KEY_F:activate("fast")
        if event.keycode==KEY_F11:activate("wide")
    if event is InputEventMouseMotion:
        hover=world_pos(event.position)
        if gesture>=0 and (gesture!=10 or pointer.distance_to(gesture_start)>3):twist(pointer if gesture==11 else hover)
        if bending:road_move(hover)
        if not sketch.is_empty():sketch[1]=strip_tip(hover)
        if dragging_hall:
            shift=clampf(snappedf(hover.x-720,24),-120,minf(120,368-terminal*72))
        if drag:draw_path=taxi_stroke(hover)
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
            strip_start=Vector2.INF
            end_road()
            pier_origin=Vector2.INF
            if tool=="geometry":cancel_edit()
            if plan>=0:activate("cancel")
            sketch=[]
            drag=false
            tool=""
            draw_path=[]
        if event.button_index!=MOUSE_BUTTON_LEFT:return
        if event.pressed:
            gesture_start=event.position
            hover=world_pos(event.position)
            press(event.position)
        elif screen=="guide":guide_release(gesture_start,event.position)
        elif rail_src>=0:rail_release(event.position)
        elif hold_id!="":
            if bending:road_move(world_pos(event.position))
            end_road()
        elif pier_origin!=Vector2.INF:
            hover=world_pos(event.position)
            var origin=pier_origin
            pier_origin=Vector2.INF
            if tool=="pier":
                if corridor:
                    cue("link" if build_corridor(origin,hover) else "warn")
                elif origin.distance_to(hover)>26:join_pier(origin,hover)
                else:pier_click(origin)
        elif gesture>=0:
            if gesture==11 or event.position.distance_to(gesture_start)>3:twist(event.position if gesture==11 else world_pos(event.position))
            gesture=-1
        elif not sketch.is_empty():
            var end=world_pos(event.position)
            if tool=="strip" and not strip_on(edit_strip) and end.distance_to(sketch[0])*zoom_level<9:
                strip_start=sketch[0]
                sketch=[]
                edit_strip=-1
                cue("ping")
            else:finish_strip(end)
        elif dragging_hall:
            dragging_hall=false
            cue("ramp")
        elif drag:
            drag=false
            var path=taxi_stroke(world_pos(event.position),true)
            if not commit(path):notice("taxi","warn")
            taxi_samples.clear()
            draw_path=[]

func _process(delta):
    t+=delta
    if save_due>0 and Time.get_ticks_msec()>=save_due:
        save_due=0
        checkpoint()
    check_touch_hold()
    save_feedback=move_toward(save_feedback,0.0,delta)
    if saving_now:
        var state=vault.saveState()
        if state!=0:save_result(state==1)
    if gifts.is_empty():keyboard_view(delta)
    if hold_id!="":
        hold_time+=delta
        if hold_time>=.37 and not bending:
            bending=true
            previous_pause=paused
            paused=true
            cue("link")
    var had_flash=flash_timer>0
    flash_timer-=delta
    if screen=="play" and not paused and gifts.is_empty():
        var left=minf(delta,0.12)*SPEED[speed]
        while left>0:
            var dt=minf(left,0.05)
            simulate(dt)
            left-=dt
    if screen=="play":
        last_save+=delta
        if last_save>10:
            checkpoint()
            last_save=0
    hum.volume_db=-80 if not sound or check else (-29 if screen=="play" and not paused else -42)
    manage_detail(delta)
    if screen=="play" and paused and not check and not had_flash and hold_id=="" and plan<0:
        idle_secs+=delta
        if idle_secs<.125:return
        idle_secs=0.0
    queue_redraw()

# Generate one transparent lens per tint, independent of map and camera.
func lens(tint):
    if glass_faces.has(tint):return glass_faces[tint]
    var img=Image.create(160,160,false,Image.FORMAT_RGBA8)
    var clear=tint==LIGHT
    var base=Color("eef6fd") if clear else Color(tint,1)
    for y in 160:
        for x in 160:
            var v=(Vector2(x,y)-Vector2(79.5,79.5))/68
            var d=v.length()
            if d>1.15:continue
            var shade=Color("142c47")
            shade.a=.20*(1-smoothstep(.91,1.15,(v-Vector2(.01,.065)).length()))
            if not glass_ui:
                var grain=(fposmod(sin(x*12.9898+y*78.233)*43758.5453,1.0)-.5)*.047
                var frost=Color("f9faf7") if clear else Color(tint,1)
                frost=frost.lightened(.055-.045*v.y+grain)
                frost.a=.77 if clear else .88
                frost=frost.lerp(Color(1,1,1,.88),smoothstep(.938,.99,d)*(.54-.25*v.y))
                img.set_pixel(x,y,frost.lerp(shade,smoothstep(.98,1.01,d)))
                continue
            var c=base.lerp(Color.WHITE,.08+.24*pow(maxf(0,-v.y),2))
            var edge=smoothstep(.72,1,d)
            var light=absf(v.dot(Vector2(.55,.835)))
            c=c.lerp(Color("88cffa") if clear else Color("97e4ff"),edge*.22)
            c=c.lerp(Color.WHITE,smoothstep(.91,.99,d)*(.19+.78*light))
            c.a=(.68 if clear else .91)+.08*edge
            img.set_pixel(x,y,c.lerp(shade,smoothstep(.985,1.015,d)))
    var face=ImageTexture.create_from_image(img)
    glass_faces[tint]=face
    return face

func icon_face(p,r,tint,depth=0):
    if classic_ui:
        if depth>0:disk(p+Vector2(0,depth),r+1,SHADE)
        disk(p,r,tint)
        return
    var extent=Vector2.ONE*r*(80.0/68)
    brush.draw_texture_rect(lens(tint),Rect2(p-extent,extent*2),false)
    if not glass_ui:return
    var shift=clampf((pointer.x-p.x)/320,-1,1)*.28
    brush.draw_arc(p,r*.955,-2.85+shift,-1.33+shift,32,Color(1,1,1,.94),1.6,true)
    brush.draw_arc(p,r*.91,.36+shift,1.47+shift,24,Color(.87,.97,1,.67),1.25,true)

func disk(p,r,c):brush.draw_circle(p,r,c,true,-1,true)
func line(a,b,c,w=2.0):brush.draw_line(a,b,c,w,true)
func stroke(v,c,w=2.0):
    brush.draw_polyline(PackedVector2Array(v),c,w,true)
func rect(x,y,w,h,c):brush.draw_rect(Rect2(x,y,w,h),c)
func poly(points,c):brush.draw_colored_polygon(PackedVector2Array(points),c)
func box(x,y,w,h,r,c):
    var pts2=PackedVector2Array()
    for j in 4:
        var center=[Vector2(x+w-r,y+r),Vector2(x+w-r,y+h-r),Vector2(x+r,y+h-r),Vector2(x+r,y+r)][j]
        for i in 7:pts2.append(center+Vector2.from_angle((j-1+i/6.0)*PI*0.5)*r)
    brush.draw_colored_polygon(pts2,c)
func dashed(a,b,c,width=2.0,space=12.0):
    brush.draw_dashed_line(a,b,c,width,space,true,true)
func ring(p,r,c,w=2.0,f=1.0):
    brush.draw_arc(p,r,-PI/2,TAU*f-PI/2,24 if economy and painting else 64,c,w,true)

func aircraft(p,ang,sc,c,detail=true):
    var shape=PackedVector2Array([Vector2(24,0),Vector2(21,-2.4),Vector2(16,-3.6),Vector2(6,-3.6),Vector2(-4,-21),Vector2(-7,-21),Vector2(-4,-3.5),Vector2(-15,-2.7),Vector2(-20,-8),Vector2(-22,-8),Vector2(-20,0),Vector2(-22,8),Vector2(-20,8),Vector2(-15,2.7),Vector2(-4,3.5),Vector2(-7,21),Vector2(-4,21),Vector2(6,3.6),Vector2(16,3.6),Vector2(21,2.4)])
    if detail:
        view_pose(p+Vector2(2.5,4)*sc,ang,Vector2.ONE*sc)
        poly(shape,Color(0.08,0.15,0.24,0.22))
    view_pose(p,ang,Vector2.ONE*sc)
    if detail:
        box(-1,-12,7,3,1,INK)
        box(-1,9,7,3,1,INK)
        var edge=shape.duplicate()
        edge.append(shape[0])
        stroke(edge,INK,2.1)
    poly(shape,c)
    if detail:
        rect(-19,-1.9,6,3.8,CORAL)
        line(Vector2(15,-2.6),Vector2(15,2.6),INK,1.8)
    view_pose(Vector2.ZERO)

func icon(tag,p,c,sz=1.0,spin=0.0):
    if tag=="plane":
        aircraft(p,-PI/4,sz*0.69,c,false)
        return
    view_pose(p,spin,Vector2.ONE*sz)
    match tag:
        "trash":
            stroke([Vector2(-11,-6),Vector2(-9,14),Vector2(9,14),Vector2(11,-6)],c,3)
            line(Vector2(-15,-10),Vector2(15,-10),c,3)
            line(Vector2(-5,-15),Vector2(5,-15),c,3)
            for x in [-3,3]:line(Vector2(x,-4),Vector2(x,9),c,2)
        "corridor":
            for x in [-15,10]:rect(x,-11,5,22,c)
            for y in [-4,4]:line(Vector2(-10,y),Vector2(10,y),c,3)
        "disk_save":
            stroke([Vector2(-13,-13),Vector2(7,-13),Vector2(13,-7),Vector2(13,13),Vector2(-13,13),Vector2(-13,-13)],c,3)
            rect(-7,-12,11,9,c)
            stroke([Vector2(-7,12),Vector2(-7,3),Vector2(7,3),Vector2(7,12)],c,3)
        "failed_save":
            line(Vector2(0,-13),Vector2(0,4),c,4)
            disk(Vector2(0,11),2.5,c)
        "free_taxi","straight_taxi":
            var pts=[]
            for i in 25:
                var u=i/24.0
                pts.append(Vector2(-15+30*u,9-18*u if tag=="straight_taxi" else -9*sin(TAU*u)))
            stroke(pts,c,3)
            disk(pts[0],3.5,c)
            disk(pts[-1],3.5,c)
        "mirror":
            for y in [-1,1]:poly([Vector2(-15,y*5),Vector2(15,y*5),Vector2(0,y*17)],c)
            dashed(Vector2(-19,0),Vector2(19,0),c,2,4)
        "shuttle":
            box(-14,-10,28,18,4,c)
            for x in [-10,-3,4]:rect(x,-7,5,7,LIGHT)
            for x in [-8,8]:disk(Vector2(x,9),3.5,c)
        "play","new","begin","ready":poly([Vector2(-9,-15),Vector2(16,0),Vector2(-9,15)],c)
        "pause":rect(-10,-13,7,26,c);rect(3,-13,7,26,c)
        "fast":
            for i in [0,12]:poly([Vector2(i-13,-10),Vector2(i,0),Vector2(i-13,10)],c)
        "home","back":stroke([Vector2(6,-12),Vector2(-7,0),Vector2(6,12)],c,4)
        "reset","resume":
            brush.draw_arc(Vector2.ZERO,12,PI*1.15,PI*2.93,32,c,3,true)
            poly([Vector2(-14,-14),Vector2(-14,0),Vector2(-2,-5)],c)
        "sun","normal":
            disk(Vector2.ZERO,7,c)
            for i in 8:line(Vector2.from_angle(i*PI/4)*11,Vector2.from_angle(i*PI/4)*16,c,2.5)
        "extreme":poly([Vector2(0,-16),Vector2(6,-5),Vector2(14,-5),Vector2(0,14),Vector2(-14,-5),Vector2(-6,-5)],c)
        "confirm":stroke([Vector2(-12,-1),Vector2(-4,8),Vector2(13,-10)],c,4)
        "underground":
            line(Vector2(-16,-9),Vector2(16,-9),c,3)
            ring(Vector2(0,4),9,c,3)
            line(Vector2(-4,5),Vector2(4,5),c,3)
        "regional":
            box(-13,-12,26,21,4,c)
            for x in [-9,1]:rect(x,-8,8,7,SKY if c==LIGHT else LIGHT)
            for x in [-8,8]:disk(Vector2(x,12),3,c)
        "high","ground":
            var y=-7 if tag=="high" else 6
            line(Vector2(-15,12),Vector2(15,12),c,2)
            line(Vector2(-15,y),Vector2(15,y),c,6)
            for x in [-9,9]:line(Vector2(x,y),Vector2(x,12),c,3)
        "one","two","three":
            for i in ["one","two","three"].find(tag)+1:rect(-11+i*9,10-(i+1)*7,6,(i+1)*7,c)
        "hub":
            box(-15,-11,30,23,3,c)
            for x in [-9,0,9]:rect(x-2,-6,4,10,LIGHT)
        "transit":
            for u in [Vector2(-12,9),Vector2(0,-12),Vector2(12,9)]:
                line(Vector2.ZERO,u,c,3)
                disk(u,4.5,c)
            disk(Vector2.ZERO,4,c)
        "metro":
            box(-11,-14,22,24,6,c)
            box(-8,-10,16,9,2,CORAL if c==LIGHT else LIGHT)
            for s in [-1,1]:
                disk(Vector2(6*s,5),2,LIGHT if c!=LIGHT else CORAL)
                line(Vector2(6*s,9),Vector2(10*s,15),c,3)
        "rail":
            poly([Vector2(-16,7),Vector2(-6,-6),Vector2(1,-10),Vector2(15,-10),Vector2(15,5),Vector2(-7,9)],c)
            stroke([Vector2(-6,0),Vector2(1,-6),Vector2(14,-6)],LIGHT if c!=LIGHT else CORAL,3)
            line(Vector2(-15,13),Vector2(14,10),c,2.5)
        "cargo","ferry":
            poly([Vector2(-17,-1),Vector2(17,-1),Vector2(11,8),Vector2(-10,8)],c)
            if tag=="cargo":
                for i in 3:rect(-12+i*9,-10,7,7,c)
                rect(-3,-16,7,5,c)
            else:
                box(-11,-8,22,5,2,c)
                rect(-6,-14,12,4,c)
            stroke([Vector2(-14,13),Vector2(-7,11),Vector2(0,13),Vector2(7,11),Vector2(14,13)],c,2)
        "mouse_input":
            box(-12,-17,24,34,12,c)
            line(Vector2(0,-11),Vector2(0,-3),LIGHT,3)
        "creative":
            line(Vector2(-11,11),Vector2(5,-5),c,6)
            for pt in [Vector2(9,-10),Vector2(-8,-8),Vector2(10,7)]:
                var r=5 if pt.x==9 else 3
                poly([pt+Vector2(0,-r*1.35),pt+Vector2(r*.38,-r*.38),pt+Vector2(r,0),pt+Vector2(r*.38,r*.38),pt+Vector2(0,r*1.35),pt+Vector2(-r*.38,r*.38),pt+Vector2(-r,0),pt+Vector2(-r*.38,-r*.38)],c)
        "open":
            for i in [-1,1]:ring(Vector2(i*8,0),8,c,3.3)
        "settings":
            for i in [-1,0,1]:
                line(Vector2(-14,i*10),Vector2(14,i*10),c,2.5)
                disk(Vector2(-6 if i==0 else 6,i*10),4.6,c)
        "audio","mute":
            poly([Vector2(-15,-5),Vector2(-9,-5),Vector2(-3,-12),Vector2(-3,12),Vector2(-9,5),Vector2(-15,5)],c)
            if tag=="audio":
                for r in [8,14]:brush.draw_arc(Vector2(-2,0),r,-0.9,0.9,16,c,2.5,true)
            else:
                line(Vector2(4,-5),Vector2(14,5),c,3)
                line(Vector2(4,5),Vector2(14,-5),c,3)
        "exit":
            brush.draw_arc(Vector2.ZERO,12,-1.05,PI+1.05,28,c,3,true)
            line(Vector2(0,-15),Vector2(0,2),c,3)
        "wide":
            for x in [-1,1]:
                for y in [-1,1]:stroke([Vector2(6*x,12*y),Vector2(14*x,12*y),Vector2(14*x,5*y)],c,3)
        "dice","random":
            brush.draw_rect(Rect2(-12,-12,24,24),c,false,2.5,true)
            for i in [-1,1]:
                for j in [-1,1]:disk(Vector2(i*6,j*6),2,c)
            disk(Vector2.ZERO,2,c)
        "taxi":
            stroke([Vector2(-14,10),Vector2(-5,10),Vector2(6,-10),Vector2(14,-10)],c,4)
            for s in [-1,1]:disk(Vector2(s*14,-s*10),3.5,c)
        "bridge":
            stroke([Vector2(-11,10),Vector2(-11,-2),Vector2(7,-10),Vector2(12,-5)],c,5)
            rect(-16,8,10,5,c)
            disk(Vector2(12,-5),4,c)
        "grow":
            rect(-15,-6,20,18,c)
            rect(-11,-2,4,5,LIGHT if c==INK else INK)
            rect(-4,-2,4,5,LIGHT if c==INK else INK)
            line(Vector2(11,-15),Vector2(11,-3),c,3)
            line(Vector2(5,-9),Vector2(17,-9),c,3)
        "pier":
            rect(-15,3,30,9,c)
            for i in [-1,1]:rect(i*10-3,-9,6,13,c)
        "hangar":
            stroke([Vector2(-13,11),Vector2(-13,-5),Vector2(0,-13),Vector2(13,-5),Vector2(13,11)],c,3)
            rect(-8,0,16,11,c)
        "extend":
            line(Vector2(-16,0),Vector2(16,0),c,3)
            for sign1 in [-1,1]:
                stroke([Vector2(sign1*8,-8),Vector2(sign1*16,0),Vector2(sign1*8,8)],c,3)
        "runway","parallel":
            for i in [-1,1]:rect(-15,i*7-2,30,4,c)
            if tag!="parallel":
                for i in [-1,0,1]:rect(i*10-3,-1,6,2,c)
        "apron":
            for i in [-1,0,1]:stroke([Vector2(i*10-4,-10),Vector2(i*10-4,10),Vector2(i*10+4,10),Vector2(i*10+4,-10)],c,2)
        "locked":
            ring(Vector2(0,-4),7,c,3)
            box(-11,-3,22,16,3,c)
        "erase":
            stroke([Vector2(-12,5),Vector2(2,-12),Vector2(14,-2),Vector2(3,11),Vector2(-5,11),Vector2(-12,5)],c,3)
            line(Vector2(-6,-2),Vector2(5,7),c,3)
        "lesson":
            ring(Vector2(-2,-3),10,c,2)
            line(Vector2(-2,-6),Vector2(-2,8),c,4)
            box(-5,3,17,12,4,c)
        "renew","star":
            for a in [0.0,PI/2,PI,PI*1.5]:poly([Vector2.from_angle(a)*17,Vector2.from_angle(a+PI/2)*6,Vector2.from_angle(a+PI)*5,Vector2.from_angle(a-PI/2)*6],c)
        "edit_pose":
            ring(Vector2.ZERO,13,c,3,.76)
            poly([Vector2(-6,-17),Vector2(4,-13),Vector2(-5,-7)],c)
            rect(-5,-4,10,8,c)
        "center":
            rect(-14,0,7,12,c);rect(-5,-12,10,24,c);rect(7,-5,7,17,c)
    view_pose(Vector2.ZERO)

func button(p,tag,r=29.0,active=false,action="",locked=false):
    var key=tag if action=="" else action
    hits.append([p,r+4,key])
    var rr=r+2 if pointer.distance_to(p)<r else r
    icon_face(p,rr,CORAL if active else LIGHT,3)
    icon(tag,p,LIGHT if active else (Color("9fa7a5") if locked else INK),rr/29.0)
    if locked:
        disk(p+Vector2(16,14),10,INK)
        icon("locked",p+Vector2(16,14),LIGHT,0.45)

func runway_draw(y):
    var hw=360+runway*84
    box(720-hw-6,y-28,hw*2+12,56,7,Color("cad0ca"))
    box(720-hw,y-22,hw*2,44,4,INK)
    for s in [-1,1]:
        var x=720+s*(hw-38)
        for i in [-3,-2,-1,1,2,3]:
            rect(x-13,y+i*4.8-1.4,26,2.8,LIGHT)
        for i in [-1,1]:rect(720+s*(hw-110)-12,y+i*12-2,24,4,LIGHT)
        line(Vector2(720-hw+4,y+s*19),Vector2(720+hw-4,y+s*19),Color("9eabb2"),1)
        for i in range(-hw+18,hw,36):disk(Vector2(720+i,y+s*25),1.65,LIGHT)
    dashed(Vector2(720-hw+78,y),Vector2(720+hw-78,y),LIGHT,2.5,17)

func racetrack(x,y,w,h,r):
    var path=PackedVector2Array()
    for j in 4:
        var ctr=[Vector2(x+w-r,y+r),Vector2(x+w-r,y+h-r),Vector2(x+r,y+h-r),Vector2(x+r,y+r)][j]
        for i in 13:path.append(ctr+Vector2.from_angle((j-1+i/12.0)*PI/2)*r)
    path.append(path[0])
    return path

var roads={}
var road_paths={}
var hold_id=""
var hold_i=0
var hold_start=Vector2.ZERO
var hold_time=0.0
var bending=false
var base_path=[]
var previous_pause=true

func frontage(b):
    var k=design(b)[0]
    var c=pivot(b)
    if k in [4,9]:return c+Vector2(0,34)
    if not designs.has(b.id):return b.p+Vector2(0,20)
    var best=-INF
    for row in roof_lines(b):
        for j in range(1,row.size()):
            var a=row[j-1]
            var d=row[j]
            if (a.x-c.x)*(d.x-c.x)>0:continue
            var y=maxf(a.y,d.y) if is_equal_approx(a.x,d.x) else lerpf(a.y,d.y,(c.x-a.x)/(d.x-a.x))
            best=maxf(y,best)
    return Vector2(c.x,best+10 if best>-INF else c.y)

func road_draw(key,path):
    var pts2=roads.get(key,path)
    road_paths[key]=pts2
    stroke(pts2,Color("d7d4c7"),10)
    stroke(pts2,Color("829099"),7)
    if drawing_base:return
    if hold_id==key:
        var pos=hover if bending else hold_start
        disk(pos,10,LIGHT)
        ring(pos,12,SKY,3,minf(1,hold_time/.37))
    for j in 2:
        var t1=fposmod(clock*.045+j*.5,1.0)*(pts2.size()-1)
        var i=mini(int(t1),pts2.size()-2)
        var u=pts2[i].lerp(pts2[i+1],t1-i)
        disk(u,2.8,CORAL if j==0 else LIGHT)

var default_lanes={}

func road_clear(a,b,strips):
    for ab in strips:
        var pair=Geometry2D.get_closest_points_between_segments(a,b,ab[0],ab[1])
        if pair[0].distance_squared_to(pair[1])<31*31:return false
    return true

func edge_exit(p,v):
    var t1=INF
    if absf(v.x)>.00001:t1=((WORLD.end.x if v.x>0 else WORLD.position.x)-p.x)/v.x
    if absf(v.y)>.00001:t1=minf(t1,((WORLD.end.y if v.y>0 else WORLD.position.y)-p.y)/v.y)
    return p+v*maxf(t1,0)

# Visibility graph around runway ends. A straight connection wins whenever it is clear.
func road_route(p,dir,strips):
    var end=edge_exit(p,dir)
    if road_clear(p,end,strips):return [p,end]
    var nodes=[p]
    for ab in strips:
        var along=(ab[1]-ab[0]).normalized()
        for j in 2:
            for side in [-1,1]:
                var corner=ab[j]+along*(42 if j else -42)+along.orthogonal()*side*42
                if WORLD.has_point(corner):nodes.append(corner)
    var costs={0:0.0}
    var paths={0:[p]}
    var best=INF
    var result=[p,end]
    var visited={}
    while not costs.is_empty():
        var index=costs.find_key(costs.values().min())
        var cost=costs[index]
        if cost>=best:break
        costs.erase(index)
        visited[index]=true
        var a=nodes[index]
        for v in [dir,dir.orthogonal(),-dir.orthogonal(),Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
            var target=edge_exit(a,v)
            var score=cost+a.distance_to(target)+180*(1-dir.dot(v))
            if index==0 and dir.dot(v)<-.02:score+=10000
            if score>=best:continue
            if road_clear(a,target,strips):
                best=score
                result=paths[index]+[target]
        for j in nodes.size():
            if visited.has(j):continue
            var b=nodes[j]
            var value=cost+a.distance_to(b)+70
            if index==0 and dir.dot((b-a).normalized())<-.02:value+=10000
            if value>=best or value>=costs.get(j,INF):continue
            if road_clear(a,b,strips):
                costs[j]=value
                paths[j]=paths[index]+[b]
    return result

func default_lane(key,p,dir,strips):
    var previous=default_lanes.get(key,[])
    if not previous.is_empty() and previous[0]==p and previous[1]==dir and previous[2]==strips:return previous[3]
    var path=road_route(p,dir,strips)
    var lane=[p]
    for j in range(1,path.size()):
        var steps=maxi(1,ceili(path[j-1].distance_to(path[j])/48.0))
        for i in range(1,steps+1):lane.append(path[j-1].lerp(path[j],float(i)/steps))
    default_lanes[key]=[p,dir,strips.duplicate(true),lane]
    return lane

func road_network():
    road_paths.clear()
    var strips=[]
    for i in axes.size():
        if strip_on(i):strips.append(axis(i))
    for b in buildings():
        var xf=pose(b)
        var entrance=frontage(b)
        var style=design(b)[0]
        var wide=clampf(45+b.n*11,52,99)
        var high=36
        if style in [4,9]:
            wide=22 if style==9 else 30
            high=44 if style==9 else 36
        var loop=Array(racetrack(entrance.x-wide,entrance.y+9,wide*2,high,high*.48))
        for i in loop.size():loop[i]=xf*loop[i]
        var id=str(b.id)
        loop=roads.get(id+"o",loop)
        var dir=Vector2.DOWN.rotated(angles.get(b.id,0.0))
        var center=xf*entrance
        var p=center+dir*(9+high)
        if roads.has(id+"o"):
            p=nearest_road_point(loop,p)
        var lane=roads.get(id+"r",[])
        if lane.is_empty():
            lane=default_lane(id,p,dir,strips)
        else:
            lane=lane.duplicate()
            lane[0]=nearest_road_point(loop,lane[0])
        road_draw(id+"r",lane)
        road_draw(id+"o",loop)
        line(center,nearest_road_point(loop,center),GRAY,9)
        disk(xf*(entrance+Vector2(0,9+high*.5)),9,Color("acbf98"))

func nearest_road_point(path,p):
    var best=path[0]
    for i in range(1,path.size()):
        var q=Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
        if q.distance_squared_to(p)<best.distance_squared_to(p):best=q
    return best

func road_press(p):
    var best=maxf(10,17/zoom_level)
    var nearest=Vector2.ZERO
    for key in road_paths:
        var pts2=road_paths[key]
        for i in range(1,pts2.size()):
            var q=Geometry2D.get_closest_point_to_segment(p,pts2[i-1],pts2[i])
            if p.distance_to(q)<best:
                best=p.distance_to(q)
                nearest=q
                hold_i=i
                hold_id=key
    if hold_id=="":return false
    hold_time=0
    hold_start=p
    base_path=road_paths[hold_id].duplicate()
    if nearest.distance_to(base_path[hold_i-1])<5:hold_i-=1
    elif nearest.distance_to(base_path[hold_i])>=5:base_path.insert(hold_i,nearest)
    return true

func road_move(p):
    if not bending:return
    var pts2=base_path.duplicate()
    var closed=hold_id.ends_with("o")
    var n=pts2.size()-1
    var center=clampi(hold_i,1,n-1) if not closed else hold_i
    for i in range(n):
        var dist=absi(i-center)
        if closed:dist=mini(dist,n-dist)
        if not closed and i==0:continue
        var weight=1.0-smoothstep(0,45 if closed else 140,base_path[i].distance_to(base_path[center]))
        pts2[i]+=(p-hold_start)*weight
    if closed:pts2[n]=pts2[0]
    roads[hold_id]=pts2
    base_dirty=true

func end_road():
    if bending:paused=previous_pause
    bending=false
    hold_id=""
    hold_time=0

func bridge_layer():
    for k in custom:
        if not gates.has(k):continue
        var p=custom[k]
        var base=roots.get(k,p+Vector2(0,46))
        for w in wings:
            if w.id==floori(k/100.0):base=p-w.get("offset",Vector2(42*w.side,-8))
        bridge_art(base,p)

func road():
    var path=racetrack(537,630,366,118,49)
    for w in [13,9]:
        var c=Color("d2cebf") if w==13 else Color("87939b")
        stroke(path,c,w)
        for s in [-1,1]:
            var q=Curve2D.new()
            q.add_point(Vector2(720+s*126,748),Vector2.ZERO,Vector2(-s*80,0))
            q.add_point(Vector2(720+s*13,847),Vector2(0,-67))
            q.add_point(Vector2(720+s*13,930))
            stroke(q.get_baked_points(),c,w)
    for x in [621,805]:
        for y in [675,701]:
            box(x-32,y-9,64,18,3,Color("c8c7bd"))
            for k in 7:
                rect(x-29+9*k,y-7,1.2,14,LIGHT)
                if (k+x+y)%3:box(x-27+9*k,y-5,5,11,1,[LIGHT,INK,ROAD,CORAL][(k+y)%4])
    for x in [575,662,778,863]:
        for y in [667,691,715]:
            disk(Vector2(x+2,y+3),6,SHADE)
            disk(Vector2(x,y),6,Color("a8b683"))
    box(690,661,60,55,14,Color("d7dec0"))
    for k in 4:disk(Vector2(705+k%2*29,677+floori(k/2.0)*23),8,Color("97aa73"))
    for x in [615,819]:
        poly([Vector2(x-4,626),Vector2(x+3,630),Vector2(x-4,634)],LIGHT)
    for i in 6:
        var u=fposmod(clock*0.05+t*0.022+i*0.168,1.0)
        var pts2=path
        var dist=u*(2*(366+118-196)+TAU*49)
        for n in range(1,pts2.size()):
            var seg=pts2[n-1].distance_to(pts2[n])
            if dist<=seg:
                view_pose(pts2[n-1].lerp(pts2[n],dist/seg),(pts2[n]-pts2[n-1]).angle())
                box(-7,-3.6,14,7.2,2,[LIGHT,CORAL,INK,HONEY,LIGHT,SKY][i])
                rect(-3,-3,6,6,Color("8098a3"))
                view_pose(Vector2.ZERO)
                break
            dist-=seg

func hall():
    var w=terminal*144.0
    var x=720-w/2
    var modern=facade>0
    var base=Color("eef2f3") if modern else Color("c96148")
    var ridge=Color("a4b3bf") if modern else WALL
    var trim=Color("b9c8d2") if modern else Color("82888b")
    if pier:
        box(192,546,1056,14,4,trim)
        for k in [-1,1]:box(720+449*k-78,535,156,33,5,base)
    for i in slot_list():
        if custom.has(i):continue
        var p=Vector2(720,570)+(slot_pos(i)-Vector2(720+shift,570+shift_y)).rotated(-angles.get(0,0.0))
        var x0=p.x
        if mode==3 and terminal==1:
            if gates.has(i):bridge_art(Vector2(x0,556),p)
            elif tool=="bridge":plus_icon(p,10)
            continue
        var g=gates.get(i,-1)
        var bw=3.0+g*.4
        var s=1 if i%2 else -1
        var lead=Vector2(x0+s*21,539)
        line(Vector2(x0,466),Vector2(x0,520),HONEY,1.6)
        for side in [-1,1]:
            var o=Vector2(x0+side*30,528)
            line(o,o+Vector2(0,-46),LIGHT,1.6)
            line(o,o+Vector2(-side*11,0),LIGHT,1.6)
        if g>=0:
            var arm=[Vector2(lead.x,559),lead,Vector2(x0+s*8,517)]
            stroke(arm,INK,bw+1.6)
            stroke(arm,LIGHT,bw)
            disk(lead,bw*0.85,INK)
            disk(lead,bw*0.53,trim)
            disk(arm[-1],bw*0.75,HONEY)
        elif screen=="play" and tool not in ["pier","layout","geometry"]:
            ring(p,16,CORAL,2.5)
            line(p+Vector2(-7,0),p+Vector2(7,0),CORAL,3)
            line(p+Vector2(0,-7),p+Vector2(0,7),CORAL,3)
    box(x+3,556,w,45,4,SHADE)
    box(x,547,w,45,4,INK)
    box(x+2,549,w-4,38,3,base)
    for k in range(0,int(w)-8,9):
        line(Vector2(x+5+k,550),Vector2(x+5+k,586),Color(0.32,0.2,0.2,0.12),1.0)
    for k in range(0,terminal*2):
        var xx=x+72*k
        rect(xx+5,553,62,9,Color("fffaf1") if modern else Color("df8161"))
        rect(xx+5,573,62,11,ridge)
        rect(xx+4,567,64,2,Color("e2e2dc"))
        rect(xx+8,588,56,3,Color("8ebacc"))
        box(xx+18,553,17,6,1,trim)
    rect(700,584,40,6,Color("a5bdca"))

var hubs={}
var hub_kind=0

var hub_offsets={}
func hub_point(b):
    return pose(b)*(frontage(b)+hub_offsets.get(b.id,Vector2(57,20)))
func hub_art(p,k,ghost=false):
    var edge=SKY if ghost else INK
    var fill=LIGHT if not ghost else Color("e5f5ff")
    if k==0:
        box(p.x-16,p.y-11,32,22,4,edge)
        box(p.x-14,p.y-9,28,18,3,fill)
    elif k==1:
        disk(p,15,edge)
        disk(p,13,fill)
    else:
        for d in [Vector2(-16,-8),Vector2(-8,-16)]:
            box(p.x+d.x,p.y+d.y,-2*d.x,-2*d.y,3,edge)
            box(p.x+d.x+2,p.y+d.y+2,-2*d.x-4,-2*d.y-4,2,fill)
    icon("transit",p,edge,.54)
func hub_press(p):
    for b in buildings():
        if p.distance_to(hub_point(b))<32 or hull(b).has_point(p):
            if not hubs.has(b.id) or mode!=1:hubs[b.id]=hub_kind
            cue("ramp")
            return
    cue("warn")
func hub_draw():
    for b in buildings():
        if hubs.has(b.id):
            var door=pose(b)*frontage(b)
            line(door,hub_point(b),LIGHT,8)
            line(door,hub_point(b),GRAY,4)
            view_pose(hub_point(b),accessory_angles.get("hub"+str(b.id),0.0))
            hub_art(Vector2.ZERO,hubs[b.id])
            view_pose(Vector2.ZERO)
        elif tool=="hub":
            hub_art(hub_point(b),hub_kind,true)
            ring(hub_point(b),23,SKY,2)
func station_allowed(p):
    if tier==2:return true
    for b in buildings():
        if hull(b).grow(12).has_point(p) and not hubs.has(b.id):return false
    return true

func apron_surface():
    var slab=Color("d3d6d0")
    var edge=Color("bec6c2")
    for b in buildings():
        var pts2=PackedVector2Array()
        var xf=pose(b)
        var center=pivot(b)
        var radial_shape=design(b)[0] in [4,9]
        if radial_shape:
            var limit=arm_length(b)+72
            var low=59 if design(b)[0]==4 else 46
            for a in range(-180-low,low+1,4):
                pts2.append(xf*(center+Vector2.from_angle(deg_to_rad(a))*limit))
            pts2.append(xf*(center+Vector2(53,27)))
            pts2.append(xf*(center+Vector2(-53,27)))
        else:
            var hw=72*b.n*span(b)+13
            var top=147 if design(b)[0]>0 else 103
            pts2=xf*racetrack(b.p.x-hw,b.p.y-top,hw*2,top+2,12)
        if pts2.size()>3:
            brush.draw_colored_polygon(pts2,slab)
            stroke(pts2,edge,1.4)
    for w in wings:
        for j in w.n:
            var k=w.id*100+j
            line(wing_node(w,j),wing_node(w,j+1),slab,66)
            disk(wing_node(w,j),33,slab)
            disk(wing_node(w,j+1),33,slab)
            if w.owner==-1 and not gates.has(k) and tool!="bridge":continue
            line(wing_node(w,j+1),slot_pos(k),slab,60)
            disk(slot_pos(k),30,slab)
    for k in slot_list():
        if not gates.has(k) and tool!="bridge":continue
        var q=slot_pos(k)
        var v=(roots.get(k,q+Vector2.DOWN*46)-q).normalized()
        var n=v.orthogonal()
        for side in [-1,1]:line(q+n*side*13-v*14,q+n*side*13+v*10,LIGHT,1.3)
        line(q-v*16,q+v*6,HONEY,1.5)

func bay_pose(id):
    var center=depot_pos(id) if id<0 else stand_pos(id)
    var angle=bay_angles.get(id,0.0)
    return Transform2D(angle,center-center.rotated(angle))

func apron_draw():
    var start=1002 if flanked else 1120
    if pier:start=1320
    var original_count=stand_count-pads.size()
    if compact_field():
        for i in original_count:
            var pt1=stand_pos(i)
            box(pt1.x-26,pt1.y-28,52,56,6,Color("c9ceca"))
    elif original_count>0:box(start,463,104 if pier else 164,62+(int((original_count-1)/2) if pier else int((original_count-1)/3))*63,9,Color("c9ceca"))
    for i in stand_count:
        var q=stand_pos(i)
        if tool in ["pad","taxi"] and apron_docks(REMOTE+i).is_empty():icon("taxi",q-Vector2(0,41),CORAL,.65)
        view_matrix(bay_pose(i))
        if i>=original_count:box(q.x-25,q.y-27,50,54,6,Color('c9ceca'))
        stroke([q+Vector2(-22,-20),q+Vector2(-22,22),q+Vector2(22,22),q+Vector2(22,-20)],LIGHT,2)
        view_pose(Vector2.ZERO)
        if retiring.has(i):icon("erase",q,CORAL,.7)
        if idle_bays.has(i):aircraft(q,PI/2+bay_angles.get(i,0.0),.74+.13*idle_bays[i],LIGHT)
        else:line(bay_pose(i)*(q+Vector2(0,-18)),bay_pose(i)*(q+Vector2(0,7)),HONEY,2)
    for depot_id in depots():
        view_matrix(bay_pose(depot_id)*Transform2D(0,depot_pos(depot_id)-Vector2(1203,664)))
        box(1155,642,106,55,5,SHADE)
        box(1150,636,106,55,4,GRAY)
        for i in 8:rect(1155+i*12,639,8,47,LIGHT)
        rect(1158,636,90,8,INK)
        for n in fleet.filter(func(u):return not u.away and u.bay==depot_id).size():disk(Vector2(1175+21*n,665),5,HONEY)
        view_pose(Vector2.ZERO)
        if stand_contact(depot_id)==null:icon("taxi",depot_pos(depot_id)+Vector2(0,-55).rotated(bay_angles.get(depot_id,0.0)),CORAL)

func period(i):return PERIOD[i]*[1.5,1.0,.65][freq[i]]
func capacity(i):return LOAD[i]*(levels[i]+1 if i in [1,2] else 1)
func pt(a):return Vector2(a[0],a[1])
func locate(p):
    if plan in [0,3]:return p.snapped(Vector2(12,12))
    var best=34
    var res_pos=Vector2.ZERO
    for item in coasts[str(site)]:
        var d=p.distance_to(pt(item))
        if d<best:
            best=d
            res_pos=pt(item)
    return res_pos

func valid_site(p):
    if p==Vector2.ZERO:return false
    if plan in [1,2]:
        if transit[3-plan] and sitepos[3-plan].distance_to(p)<62:return false
        return locate(p)==p
    if p.y<648 or p.y>780 or p.x<140 or p.x>1300 or absf(p.x-720-shift)<260:return false
    if p.x>1080 and p.y<732:return false
    if transit[3-plan] and sitepos[3-plan].distance_to(p)<105:return false
    for dx in [-55,0,55]:
        if not ground(p+Vector2(dx,0)):return false
    return true

func routes(i):
    var ys=[648,768] if i==0 else [685,792]
    return [Vector2(0,ys[0]),Vector2(0,ys[1]),Vector2(1440,ys[0]),Vector2(1440,ys[1])]

func train(i,p,h):
    var tint=SKY if i==0 else Color("ac5074")
    var side=-1 if p.x<720 else 1
    var road_end=Vector2(720+shift+side*183,clampf(p.y,676,700))
    stroke([p,Vector2(road_end.x+side*45,p.y),road_end],GRAY,9)
    var edge=0 if side<0 else 1440
    var y=0
    var best=INF
    for node in routes(i):
        if sign(node.x-p.x)!=side:continue
        var cost=node.distance_to(p)
        if cost<best:
            best=cost
            y=node.y
    var path=[p,p+Vector2(side*63,0),Vector2(edge-side*46,y),Vector2(edge,y)]
    if h:
        for n in 6:
            var q=path[1].lerp(path[2],n/6.0)
            line(q,q+Vector2(6,17),GRAY,6)
        box(p.x-55,p.y-9,121,45,6,SHADE)
    stroke(path,INK,10)
    stroke(path,LIGHT,5)
    stroke(path,tint,2)
    var u=sin(PI*fposmod(clock,period(i))/period(i))
    var car=path[1].lerp(path[2],u)
    box(car.x-14,car.y-6,28,12,4,tint)
    box(p.x-57,p.y-23,114,46,8,LIGHT)
    icon(SERVICES[i],p-Vector2(25,0),tint)
    icon("high" if h else "ground",p+Vector2(23,0),INK,.8)
    for j in mini(10,ceili(10.0*waiting[i]/capacity(i))):disk(p+Vector2(j*9-40,29),3,tint)

var rail_nodes=[]
var tracks=[]
var station_seq=1
var rail_src=-1
var rail_selected=-1
var rail_remove=false
var regional=false
var rail_backup=[]
var transferred=0

func rail_color(i,local=false):
    return Color("9d5594") if i==3 else (Color("398c7e") if local else SKY)

func border_port(j):
    return Vector2(39 if j<4 else 1401,[158,365,569,756][j%4])

func port_hit(p):
    for j in 8:
        if p.distance_to(border_port(j))<=30:return j
    return -1

func by_id(id):
    for s in rail_nodes:
        if s.id==id:return s
    return {}

func node_at(p,height):
    for s in rail_nodes:
        if s.i==plan and s.h==height and s.p.distance_to(p)<33:return s
    return {}

func port_taken(j):
    for line1 in tracks:
        if line1.i==plan and j in [line1.src,line1.to]:return true
    return false

func end_of(line1):
    if line1.to>=0:return border_port(line1.to)
    return by_id(line1.station).p

func rail_allowed(a,b,h):
    if h==2:return true
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        if Geometry2D.segment_intersects_segment(a,b,ab[0],ab[1])!=null:return false
        for p in [a,b]:
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p,ab[0],ab[1]))<30:return false
        for p in ab:
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<27:return false
    for hall1 in buildings():
        var xf=pose(hall1).affine_inverse()
        var x=xf*a
        var y=xf*b
        var box1=footprint(hall1).grow(12)
        if box1.has_point(x) or box1.has_point(y):return false
        var corners=[box1.position,Vector2(box1.end.x,box1.position.y),box1.end,Vector2(box1.position.x,box1.end.y)]
        for j in 4:
            if Geometry2D.segment_intersects_segment(x,y,corners[j],corners[(j+1)%4])!=null:return false
    for w in wings:
        for k in w.n:
            if Geometry2D.segment_intersects_segment(a,b,wing_node(w,k),wing_node(w,k+1))!=null:return false
    return true

func is_live(id):
    for e in tracks:
        if e.station==id:return true
    return false

func exchanges():
    var out=[]
    for up in rail_nodes:
        if up.i!=3 or up.h!=1 or not is_live(up.id):continue
        for low in rail_nodes:
            if low.i==3 and low.h==2 and low.p.distance_to(up.p)<32 and is_live(low.id):
                out.append(up.p)
                break
    return out

func rail_sync():
    for i in [0,3]:
        transit[i]=false
        sitepos[i]=Vector2.ZERO
        for s in rail_nodes:
            if s.i==i and is_live(s.id):
                transit[i]=true
                sitepos[i]=s.p
                break

func rail_open():
    rail_src=-1
    rail_selected=-1
    rail_remove=false
    regional=false
    rail_backup=[rail_nodes.duplicate(true),tracks.duplicate(true),station_seq]

func rail_close(commit):
    if not commit and not rail_backup.is_empty():
        rail_nodes=rail_backup[0]
        tracks=rail_backup[1]
        station_seq=rail_backup[2]
    if commit:
        freq[plan]=rate
        levels[plan]=tier
    rail_backup=[]
    rail_src=-1
    rail_sync()
    plan=-1

func rail_press(p):
    var j=port_hit(p)
    if j>=0:
        if port_taken(j):
            if rail_remove and mode!=1:
                for e in tracks.duplicate():
                    if e.i==plan and j in [e.src,e.to]:tracks.erase(e)
            else:cue("warn")
        else:rail_src=j
        return
    var found=node_at(p,tier)
    if rail_remove:
        if mode==1:return
        if not found.is_empty():
            for e in tracks.duplicate():
                if e.station==found.id:tracks.erase(e)
            rail_nodes.erase(found)
            rail_selected=-1
        else:
            for e in tracks:
                if e.i==plan and e.h==tier and p.distance_to(Geometry2D.get_closest_point_to_segment(p,border_port(e.src),end_of(e)))<12:
                    tracks.erase(e)
                    break
        return
    if not found.is_empty():
        rail_selected=found.id
        rate=found.rate
        return
    var q=p.snapped(Vector2(6,6))
    for s in rail_nodes:
        if s.i==plan and s.h!=tier and s.p.distance_to(p)<32:q=s.p
    if not station_allowed(q) or not WORLD.grow(-26).has_point(q) or not rail_allowed(q,q+Vector2(.1,.1),tier):
        cue("warn")
        return
    rail_nodes.append({"i":plan,"id":station_seq,"p":q,"h":tier,"rate":rate,"local":regional and plan==0})
    rail_selected=station_seq
    station_seq+=1
    cue("ramp")

func rail_release(p):
    var j=rail_src
    rail_src=-1
    if j<0 or plan not in [0,3]:return
    var dest=port_hit(p)
    var s=node_at(p,tier)
    var target=p
    var id=-1
    if dest>=0 or s.is_empty() or not station_allowed(s.p):
        cue("warn")
        return
    target=s.p
    id=s.id
    if not rail_allowed(border_port(j),target,tier):
        cue("warn")
        return
    tracks.append({"i":plan,"h":tier,"src":j,"to":dest,"station":id,"local":s.get("local",regional and plan==0)})
    cue("link")

func rail_flow(dt):
    for e in tracks:
        if e.station<0:continue
        var s=by_id(e.station)
        var gap=PERIOD[e.i]*[1.5,1.0,.65][s.rate]
        if floori(clock/gap)==floori((clock-dt)/gap):continue
        var n=mini(waiting[e.i],100 if e.local else LOAD[e.i])
        waiting[e.i]-=n
        carried[e.i]+=n
        if n>0 and e.i==3 and s.p in exchanges():transferred+=floori(n*.25)
        if n>0:cue("ping",.91)

func rail_layer():
    var editing_rail=plan in [0,3]
    if editing_rail:rect(-position.x,-position.y,visible_half.x*2,visible_half.y*2,Color(.96,.95,.92,.56))
    for e in tracks:
        if editing_rail and e.i!=plan:continue
        var a=border_port(e.src)
        var b=end_of(e)
        var col=rail_color(e.i,e.local)
        if editing_rail and tier!=e.h:col.a=.29
        if e.h==2:
            dashed(a,b,col,2,6)
        else:
            if e.h==1:
                line(a+Vector2(2,6),b+Vector2(2,6),SHADE,9)
                for k in range(25,int(a.distance_to(b)),52):
                    var p=a.move_toward(b,k)
                    line(p,p+Vector2(0,11),GRAY,4)
            line(a,b,LIGHT,8)
            line(a,b,col,4)
        var time=t if editing_rail else clock
        var u=fposmod(time/12+e.src*.11,1)
        if e.to<0:u=absf(1-2*u)
        var car=a.lerp(b,u)
        line(car,car.move_toward(b,15),col,8)
        disk(car,3,LIGHT)
    for order in [false,true]:
        for s in rail_nodes:
            if editing_rail and s.i!=plan:continue
            if (s.h==tier if editing_rail else s.h!=2)!=order:continue
            var q=s.p
            var col=rail_color(s.i,s.local)
            if editing_rail and not order:col.a=.52
            disk(q,21,LIGHT)
            ring(q,20,col,3 if s.h!=2 else 1.5)
            icon("metro" if s.i==3 else ("regional" if s.local else "rail"),q,col,.74,s.get("spin",0.0))
            if editing_rail and rail_selected==s.id:ring(q,28,CORAL,2)
            if not is_live(s.id):disk(q+Vector2(15,-15),5,HONEY)
    for q in exchanges():
        if editing_rail and plan!=3:continue
        var x=q.x+28
        var y=q.y
        box(x-10,y-19,20,38,4,INK)
        rect(x-7,y-16,14,32,LIGHT)
        box(x-6,y-6+sin(t*2.8)*10,12,12,2,HONEY)
    if not editing_rail:return
    for j in 8:
        var p=border_port(j)
        disk(p,18,LIGHT)
        ring(p,16,rail_color(plan),3)
        disk(p,7,GRAY if port_taken(j) else CORAL)
    if rail_src>=0:
        var a=border_port(rail_src)
        var s=node_at(hover,tier)
        var b=s.get("p",hover)
        dashed(a,b,rail_color(plan) if not s.is_empty() and rail_allowed(a,b,tier) and station_allowed(b) else CORAL,5,9)
    button(Vector2(61,60),"back",29,false,"cancel")
    button(Vector2(326,60),"regional" if regional else SERVICES[plan],27,regional,"railtype")
    for i in 3:
        button(Vector2(437+i*73,60),["ground","high","underground"][i],27,tier==i,"tier"+str(i))
    icon("fast",Vector2(748,60),INK)
    for i in 3:button(Vector2(824+i*68,60),["one","two","three"][i],26,rate==i,"rate"+str(i))
    if mode!=1:button(Vector2(1224,60),"erase",28,rail_remove,"railremove")
    button(Vector2(1360,60),"confirm",34,true)

func stations():
    if plan in [0,3]:return
    rail_layer()
    for i in [1,2]:
        if transit[i]:
            var p=Vector2(1120+i*76,822)
            button(p,SERVICES[i],26)
            ring(p,30,SKY,3,fposmod(clock,period(i))/period(i))

func dock(i,p,h):
    for item in coasts[str(site)]:
        if pt(item)!=p:continue
        var roadpath=[]
        for v in item[4]:roadpath.append(pt(v))
        roadpath.append(Vector2(720,515))
        stroke(roadpath,LIGHT,10)
        stroke(roadpath,GRAY,6)
        var d=Vector2(item[2],item[3]).rotated(accessory_angles.get("port"+str(i),0.0))
        for k in h+1:
            var start=p+d.orthogonal()*(k-h*.5)*14
            line(start,start+d*46,INK,9)
            line(start,start+d*44,LIGHT,5)
        disk(p,19,LIGHT)
        icon(SERVICES[i],p,INK,.8)
        var boat=p+d*(55+18*sin(t))
        disk(boat,12,SKY)
        icon(SERVICES[i],boat,LIGHT,.52)
        return

func marine():
    draw_texture(bay,Vector2.ZERO)
    ring(POS,410,Color(.2,.3,.4,.28),2)
    box(525,365,390,126,12,Color(.2,.25,.3,.11))
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        var left=POS+(ab[0]-MID)*.136
        var right=POS+(ab[1]-MID)*.136
        line(left,right,INK,6)
        dashed(left,right,LIGHT,1,5)
    for b in buildings():
        var q=POS+(b.p-MID)*.136
        box(q.x-10,q.y-4,20,8,3,CORAL)
    for item in coasts[str(site)]:
        if valid_site(pt(item)):
            disk(pt(item),11,LIGHT)
            disk(pt(item),5,SKY)
    for i in [1,2]:
        if transit[i] and i!=plan:dock(i,sitepos[i],levels[i])

func planner():
    if plan in [0,3]:
        rail_layer()
        return
    var sea=plan in [1,2]
    if not sea:
        for node in routes(plan):
            var join=node+Vector2(46 if node.x==0 else -46,0)
            line(node,join,INK,9)
            dashed(node,join,LIGHT,2,4)
            disk(join,6,SKY)
        for x in range(156,1301,36):
            for y in range(648,781,36):
                if valid_site(Vector2(x,y)):disk(Vector2(x,y),3,SKY)
    var q=pick if pick!=Vector2.ZERO else locate(hover)
    if valid_site(q):
        if sea:dock(plan,q,tier)
        else:train(plan,q,tier)
        ring(q,61,CORAL,3)
    button(Vector2(61,60),"back",29,false,"cancel")
    icon(SERVICES[plan],Vector2(416,60),INK)
    for i in (3 if sea else 2):
        button(Vector2(493+i*68,60),["one","two","three"][i] if sea else ["ground","high"][i],26,tier==i,"tier"+str(i))
    icon("fast",Vector2(758,60),INK)
    for i in 3:button(Vector2(824+i*68,60),["one","two","three"][i],26,rate==i,"rate"+str(i))
    if transit[plan] and mode!=1:button(Vector2(1240,60),"erase",27,false,"remove")
    button(Vector2(1360,60),"confirm",34,valid_site(pick),"confirm",not valid_site(pick))

# Bake stationary scenery once. Update the texture only after edits or when
# the visible area leaves the cached tile. Traffic and previews remain live.
var brush:Node2D=self
var base_view:SubViewport
var base_canvas:Node2D
var base_rect=Rect2()
var base_xform=Transform2D.IDENTITY
var base_dirty=true
var drawing_base=false
var use_base=false
var economy=false
var slow_seconds=0.0
var last_static=[]
var taxi_lines=PackedVector2Array()

func manage_detail(delta):
    use_base=false
    if screen!="play" or plan>=0:return
    var weight=segments.size()+gates.size()*6+extras.size()*32+wings.size()*8+stand_count*4+planes.size()*8
    for r in axes.size():
        if strip_on(r):weight+=24
    if not paused:
        slow_seconds=clampf(slow_seconds+(delta if delta>.045 else -delta*.35),0.0,2.0)
    elif weight<45:slow_seconds=0.0
    if not economy and (weight>=160 or (weight>=55 and slow_seconds>=.8)):
        economy=true
        base_dirty=true
    elif economy and weight<45 and slow_seconds<.2:
        economy=false
    if not economy or tool=="geometry" or bending or dragging_hall or lose:
        base_dirty=true
        return
    if base_view==null:
        base_view=SubViewport.new()
        base_view.disable_3d=true
        base_view.transparent_bg=true
        base_view.size=Vector2i(1152,720) if OS.has_feature("web") and DisplayServer.is_touchscreen_available() else Vector2i(2304,1440)
        base_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
        add_child(base_view)
        base_canvas=Node2D.new()
        base_view.add_child(base_canvas)
        base_canvas.draw.connect(bake_airport)
    use_base=true
    var state=[tool,stored,parked,hangar,more_depots.size(),stand_count,gates.size(),primary,second,runway,hub_kind]
    var margin=camera_extent()/zoom_level
    var visible_area=Rect2(eye-margin,margin*2)
    var required=maxf(visible_area.size.x/WORLD.size.x,visible_area.size.y/WORLD.size.y)
    if not base_rect.grow(1).encloses(visible_area) or required*2.2<base_rect.size.x/WORLD.size.x:
        var size=WORLD.size*minf(1.0,required*1.45)
        base_rect=Rect2((eye-size*.5).clamp(WORLD.position,WORLD.end-size),size)
        var scale2=Vector2(base_view.size)/size
        base_xform=Transform2D(0,scale2,0,-base_rect.position*scale2)
        base_dirty=true
    if base_dirty or last_static!=state:
        last_static=state
        base_dirty=false
        base_view.render_target_update_mode=SubViewport.UPDATE_ONCE
        base_canvas.queue_redraw()
        queue_redraw()

func bake_airport():
    drawing_base=true
    brush=base_canvas
    view_pose(Vector2.ZERO)
    airport_base()
    brush=self
    drawing_base=false

func airport_base():
    apron_surface()
    road_network()
    if second and not flanked and not custom_air() and tool!="strip":
        runway_draw(200)
    if not segments.is_empty():
        if taxi_lines.size()!=segments.size()*2:
            taxi_lines.clear()
            for e in segments:
                taxi_lines.append(e[0])
                taxi_lines.append(e[1])
        brush.draw_multiline(taxi_lines,GRAY,16,true)
        if relocating:
            for point in taxi_lines:disk(point,8,GRAY)
        else:
            for v in graph:
                if graph[v].size()==2 and graph[v][0]+graph[v][1]==v*2:continue
                disk(v,8,GRAY)
        brush.draw_multiline(taxi_lines,Color("ffe19a"),1.8,true)
    if not drawing_base and draw_path.size()>=2:stroke(draw_path,CORAL,6)
    if custom_air():draw_axes()
    elif tool in ["strip","stretch"]:draw_axes()
    elif flanked:draw_flanks()
    elif primary:runway_draw(320)
    apron_draw()
    sat_links()
    bridge_layer()
    view_pose(Vector2(shift,shift_y))
    if terminal>0 and not designs.has(0):
        view_matrix(pose(buildings()[0])*Transform2D(0,Vector2(shift,shift_y)))
        hall()
    view_pose(Vector2.ZERO)
    draw_buildings()
    hub_draw()

func field():
    painting=true
    view_pose(Vector2.ZERO)
    draw_texture_rect(fieldtex,WORLD,false)
    if tool=="taxi" and screen=="play":
        if grid_tile==null:
            var bitmap=Image.create(24,24,false,Image.FORMAT_RGBA8)
            bitmap.fill(Color.TRANSPARENT)
            for x in range(10,14):
                for y in range(10,14):
                    var alpha=clampf(1.9-Vector2(x-11.5,y-11.5).length(),0,1)
                    bitmap.set_pixel(x,y,Color(.27,.4,.48,.24*alpha))
            grid_tile=ImageTexture.create_from_image(bitmap)
            texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
        draw_texture_rect(grid_tile,Rect2(-1212,-772,3864,2448),true)
    if use_base and screen=="play" and plan<0 and not lose:
        draw_texture_rect(base_view.get_texture(),base_rect,false)
        if draw_path.size()>=2:stroke(draw_path,CORAL,6)
        if not sketch.is_empty():strip_preview()
        if tool in ["layout","pier","bridge"]:construction_overlay()
        if hold_id!="" and road_paths.has(hold_id):
            disk(hold_start,10,LIGHT)
            ring(hold_start,12,SKY,3,minf(1,hold_time/.37))
        for w in wings:
            if w.owner==-1 and sat_group.get(w.id,w.id)==w.id and w.get("mono",false) and not buildings().is_empty():
                var a=w.root.lerp(wing_node(w,1),.5)
                var q=a.lerp(pivot(nearest_hall(a)),.5-.5*cos(clock*PI/8))
                box(q.x-12,q.y-6,24,12,5,SKY)
    else:airport_base()
    if screen=='play':stations()
    if screen=="home":
        aircraft(slot_pos(0),PI/2,0.78,LIGHT)
        aircraft(stand_pos(0),PI/2,0.75,LIGHT)
        aircraft(Vector2(1056-fposmod(t*30+115,672),416),PI,0.80,LIGHT)
        var x=fposmod(t*123+480,1900)-190
        aircraft(Vector2(x,320),0,1.0,LIGHT)
    var view_bounds=Rect2(MID-visible_half,visible_half*2).grow(160)
    var pose_camera=camera()
    for a in planes:
        var q=a.p
        if economy and not view_bounds.has_point(pose_camera*q):continue
        var scale=0.74+a.size*0.13
        if mode==3 and terminal==1 and a.g in [0,1,90,91,92]:scale*=.56+.44*clampf((q.distance_to(slot_pos(a.g))-14)/90,0,1)
        if radial.has(a.g):scale*=.56+.44*clampf((q.distance_to(slot_pos(a.g))-14)/90,0,1)
        if a.phase=="fly":scale+=clampf((q.x-800)/1250,0,0.52)
        var bearing=PI*.5+bay_angles.get(a.g-REMOTE,0.0) if a.g>=REMOTE and a.phase in ["unload","wait","load","hold_exit","shuttle"] else a.dir
        aircraft(q,bearing,scale,LIGHT,not economy or zoom_level>=1.2)
        if a.phase=="wait" and a.get("service",false) and a.g>=REMOTE and a.remain>10:
            var hall=nearest_hall(q)
            if not hall.is_empty():icon("shuttle",pivot(hall).lerp(q,clampf(1-(a.remain-10)/20,0,1)),HONEY,.65)
        if a.phase=="hold_exit":icon("taxi",q-Vector2(0,36),CORAL,.75)
        if a.phase=="shuttle":
            var destination=nearest_hall(q)
            var ratio=clampf(1-a.remain/a.get("travel",20.0),0,1)
            if not destination.is_empty() and a.get("travel",20.0)>8:
                icon("shuttle",q.lerp(pivot(destination),ratio),HONEY,.65)
            ring(q,26,LIGHT,2.5)
            ring(q,26,HONEY,3.5,maxf(.005,ratio))
        if a.phase in ["unload","load","wait"]:
            var tt=TIMES[a.size] if a.phase=="unload" else (a.get("travel",10) if a.phase=="wait" and a.get("service",false) else (10 if a.phase=="wait" else [5,7,9,12,15][a.size]))
            ring(q,26+3*a.size,LIGHT,2.5)
            ring(q,26+3*a.size,SKY if a.phase=="unload" else HONEY,3.5,maxf(0.005,1.0-a.remain/tt))
            if a.phase!="wait" and (not economy or zoom_level>=1.0):
                var side=1 if a.g%2 else -1
                for k in 3:
                    var frac=fposmod(clock*0.48+k/3.0,1)
                    if a.phase=="load":frac=1-frac
                    disk(q+Vector2(minf(21,8+frac*24)*side,13+frac*33),2.5,CORAL)
        if a.block>=5.0-0.00001:ring(q,28,CORAL,3)
    if screen=="home":
        button(Vector2(720,807),"new",48,true)
        button(Vector2(614,807),"lesson",30)
        button(Vector2(826,807),"settings",30)
        if saved:button(Vector2(525,807),"resume",30)
    painting=false
    view_pose(Vector2.ZERO)
    if plan<0 and screen=="play":
        hud()
        if touch_key!="" and not touch_invalid:
            ring(touch_start,37,SKY,4,minf(1,(Time.get_ticks_msec()-touch_time)/500.0))
            if touch_build and touch_left_panel:
                ring(pointer,27,SKY,2)
                if touch_anchor!=Vector2.INF:disk(camera()*touch_anchor,7,SKY)
                elif tool in ["strip","taxi"] and touch_rest!=Vector2.INF:
                    ring(pointer,20,SKY,4,clampf((Time.get_ticks_msec()-rest_since)/260.0,.001,1))

func congestion_rules(y):
    label(Vector2(720,y),["滑行时被前机连续挡住 5 秒，记为 1 架拥堵","Blocked by traffic for 5s while taxiing counts as a jam."][lang],22)
    label(Vector2(720,y+37),["同一处同时堵住 6 架，机场关闭","6 aircraft blocked in one queue closes the airport."][lang],21,CORAL)
    label(Vector2(720,y+74),["等待起降、机位或上下客不计入拥堵","Waiting for a runway, stand or passengers does not count."][lang],19)

func hud():
    if tool=="geometry":
        painting=true
        view_pose(Vector2.ZERO)
        edit_ui()
        return
    if lose:
        rect(-position.x,-position.y,visible_half.x*2,visible_half.y*2,Color(0.1,0.15,0.2,0.32))
        box(370,220,700,320,32,LIGHT)
        label(Vector2(720,273),["机场关闭","Airport closed"][lang],32,CORAL)
        label(Vector2(720,323),(["同一处拥堵 %d 架","%d aircraft blocked in one queue"][lang])%block_count,23)
        label(Vector2(720,365),["增加廊桥或分流滑行道","Add gates or alternate taxiways"][lang],20)
        button(Vector2(657,451),"home",33)
        button(Vector2(752,451),"reset",43,true)
        return
    var save_icon="disk_save"
    if saving_now:save_icon="reset"
    elif save_feedback>0:save_icon="confirm"
    elif save_feedback<0:save_icon="failed_save"
    button(Vector2(189,60),save_icon,26,save_feedback<0,"save_game")
    if save_feedback>0:ring(Vector2(189,60),27,SKY,3)
    if tool=="taxi":
        button(Vector2(372,750),"free_taxi",29,not straight_taxi)
        button(Vector2(444,750),"straight_taxi",29,straight_taxi)
    button(Vector2(247,60),"edit_pose",26,false,"relocate")
    if international():icon("star",Vector2(365,59),HONEY,1.3)
    button(Vector2(61,60),"back",26,false,"leave")
    button(Vector2(125,60),"settings",26)
    var state="ready" if paused else "pause"
    button(Vector2(1375,60),state,32,paused)
    button(Vector2(1296,60),"fast",26,speed>0)
    for i in speed+1:disk(Vector2(1296+(i-speed*0.5)*8,95),2.6,INK)
    ring(Vector2(1375,60),38,LIGHT,3)
    ring(Vector2(1375,60),38,SKY,4,maxf(0.002,day/720))
    button(Vector2(324,BOTTOM),"transit",28,tool=="transit","",mode!=3 and history<500)
    if tool=="hub" and mode==3:
        for j in 3:
            var q=Vector2(640+80*j,130)
            icon_face(q,29,SKY if j==hub_kind else LIGHT)
            hub_art(q,j)
            hits.append([q,31,"hut"+str(j)])
    if tool=="transit":
        button(Vector2(72,363),"hub",28,false,"",mode!=3 and history<500)
        for i in 4:
            if i in [1,2] and not coastal():continue
            button(Vector2(72,435+i*72),SERVICES[i],28,transit[i],"",not service_ok(i))
    var tools=["taxi","bridge","grow","apron","pier","runway","hangar","renew","erase"]
    for i in tools.size():
        var key=tools[i]
        var q=Vector2(720+(i-4)*78,BOTTOM)
        var locked=(key=="pier" and (piers==0 and link_stock<1 and wings.is_empty())) or (key=="runway" and permits==0 and length_tokens==0 and extension.is_empty() and any_strip()) or (key=="hangar" and depot_tokens<=0) or (key=="renew" and renew<=0) or (key=="erase" and mode==1)
        var action="layout" if key=="grow" else key
        if (mode==3 or not any_strip()) and key=="runway":action="strip"
        if key=="apron":
            action="pad"
            locked=pad_tokens<=0
        if key=="hangar" and (mode==3 or depot_tokens>0):action="depot"
        if key=="renew":action="geometry"
        if key=="grow":locked=not hall_credit()
        if key=="bridge":locked=bridges<1
        if key=="taxi":locked=mode in [1,2] and stock<=0
        if key=="renew":locked=renew<=0 or buildings().is_empty()
        var available_now=mode==3 or not locked
        if tool==action:ring(q,34,SKY,5)
        icon_face(q,28,Color(INK,.92) if available_now else LIGHT,3)
        icon(key,q,LIGHT if available_now else INK)
        hits.append([q,32,action])
    if mode==3 and tool=="layout" and chosen<0:
        for b in buildings():
            if design(b)[0] in [4,9]:
                for i in rays(b).size():
                    disk(camera()*arm_pos(b,i),11,HONEY)
                    disk(camera()*arm_pos(b,i),5,LIGHT)
    if tool=="layout":
        if mode==3 or history>=300:picker()
        if mode==3:button(Vector2(1210,151),"mirror",31,mirror_pick,"mirror")

    if tool=="bridge":
        for i in 3:
            var q=Vector2(640+i*80,145)
            icon_face(q,30,INK if gate_reach==i else LIGHT)
            var col=LIGHT if gate_reach==i else INK
            if i==0:icon("bridge",q,col)
            else:
                var dist=9 if i==1 else 18
                line(q-Vector2(dist,0),q+Vector2(dist,0),col,5)
                disk(q-Vector2(dist,0),5,col)
                disk(q+Vector2(dist,0),5,HONEY)
            hits.append([q,32,"reach"+str(i)])
    if tool=="pier":
        sat_controls()
        for i in 3:
            var pos=Vector2(640+i*80,145)
            icon_face(pos,29,SKY if spacing==i else LIGHT)
            for j in i+2:disk(pos+Vector2((j-(i+1)*.5)*11,0),3,LIGHT if i==spacing else INK)
            hits.append([pos,30,"space"+str(i)])
    if tool in ["pad","depot"] and preview_active():
        var q=hover.snapped(Vector2(6,6))
        var size=Vector2(110,60) if tool=="depot" else Vector2(50,54)
        view_matrix(camera())
        brush.draw_rect(Rect2(q-size/2,size),SKY if support_ok(q) else CORAL,false,3/zoom_level)
        view_pose(Vector2.ZERO)
    if tool=="runway":
        button(Vector2(758,752),"extend",29,false,"",length_tokens+legacy_tokens<=0 and extension.is_empty())
        button(Vector2(836,752),"parallel",29,false,"",permits<=0)
    if tool=="strip" and strip_start!=Vector2.INF:
        var anchor=camera()*strip_start
        disk(anchor,8,SKY)
        ring(anchor,15,SKY,2)
        if not touch_pointer and pointer.distance_to(anchor)>12:
            var target=pointer if mode==3 else anchor+(pointer-anchor).limit_length(720*zoom_level)
            dashed(anchor,target,SKY,3,10)
    if manual_start and paused and tool=="":
        var next=798 if not any_strip() else (564 if buildings().is_empty() else (408 if segments.is_empty() else (486 if gates.is_empty() and stand_count==0 else 0)))
        if next:ring(Vector2(next,BOTTOM),34+2*sin(t*4),CORAL,3)
    elif mode==3 and tool=="":
        if buildings().is_empty():ring(Vector2(564,BOTTOM),32,CORAL,3)
        if not primary:ring(Vector2(798,BOTTOM),32,CORAL,3)
    box(655,14,130,84,28,LIGHT)
    icon("plane",Vector2(720,38),INK,1.05)
    label(Vector2(720,73),str(history),26)
    if block_count>0:
        box(20,121,285,76,19,LIGHT)
        label(Vector2(162,145),["单处拥堵  %d","Taxi jam  %d"][lang]%block_count,22,CORAL)
        label(Vector2(162,176),(["同处 6 架关闭","6 in one queue closes"][lang] if mode<2 else ["不会关闭","No closure"][lang]),18,INK)
    if flash_timer>0:
        disk(Vector2(720,125),24,LIGHT)
        icon(flash,Vector2(720,125),CORAL,0.9)

func atlas():
    draw_texture(maptex,Vector2.ZERO)
    var c=pts.centers[city]
    var core=Vector2(c[0],c[1])
    disk(core,46,Color(0.82,0.35,0.23,0.12))
    ring(core,37,CORAL,2.0)
    disk(core,24,CORAL)
    icon("center",core,LIGHT,0.95)
    for index in range(city*5,city*5+5):
        var item=pts.points[index]
        var q=Vector2(item.pos[0],item.pos[1])
        var real=item.airport
        hits.append([q,36.0,"site"+str(index)])
        if index==site:
            ring(q,39+sin(t*3)*3,INK,3)
            disk(q,34,LIGHT)
        icon_face(q,28,INK if real else LIGHT,2)
        if real:
            icon("plane",q,LIGHT,1.12)
            disk(q+Vector2(20,-20),12,HONEY)
            icon("star",q+Vector2(20,-20),LIGHT,0.57)
        else:
            ring(q,11,INK,3)
            disk(q,4,CORAL if site==index else INK)
    button(Vector2(58,58),"home",27)
    box(513,26,414,62,31,LIGHT)
    for i in 3:
        var q=Vector2(572+104*i,57)
        if city==i:box(q.x-46,33,92,48,24,INK)
        draw_string(locale_font,q+Vector2(-45,9),[["上海","深圳","东京"],["Shanghai","Shenzhen","Tokyo"]][lang][i],HORIZONTAL_ALIGNMENT_CENTER,90,18 if lang else 23,LIGHT if city==i else INK)
        hits.append([q,47.0,"city"+str(i)])
    button(Vector2(881,57),"random",23)
    button(Vector2(1257,819),"dice",29)
    button(Vector2(1350,817),"begin",42,true,"modes")

func fullscreen():
    return DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN

func window(full):
    if OS.has_feature("web"):return
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
    if not full:
        var bounds=DisplayServer.screen_get_usable_rect()
        var dims=SIZES[res].min(bounds.size-Vector2i(24,70))
        DisplayServer.window_set_size(dims)
        DisplayServer.window_set_position(bounds.position+(bounds.size-dims)/2)

func options():
    if check:return
    cfg.set_value("ui","lang",lang)
    cfg.set_value("ui","sound",sound)
    cfg.set_value("ui","alternate_input",alternate_input)
    cfg.set_value("ui","size",res)
    cfg.set_value("ui","full",fullscreen())
    cfg.save("user://options.cfg")

func label(p,txt,size,col=INK):
    draw_string(locale_font,p+Vector2(-350,size*.35),txt,HORIZONTAL_ALIGNMENT_CENTER,700,size,col)

func choice(y,txt,key,primary=false):
    var r=Rect2(540,y-34,360,68)
    areas.append([r,key])
    var hot=r.has_point(hover)
    if primary or hot:box(540,y-34,360,68,34,CORAL if primary else LIGHT)
    label(Vector2(720,y),txt,29,LIGHT if primary else INK)

func menu():
    var updater=get_parent()
    if updater.busy:
        ring(Vector2(1320,70),19,SKY,3,.7)
    elif updater.status=="update":
        box(1000,32,385,68,34,CORAL)
        label(Vector2(1192,66),["请更新游戏","Update required"][lang],26,LIGHT)
        areas.append([Rect2(1000,32,385,68),"update_game"])
        button(Vector2(945,65),"reset",26,false,"sync_now")
    elif updater.status=="restart":
        label(Vector2(1192,66),["重启游戏完成更新","Restart to update"][lang],24)
    else:
        button(Vector2(1360,60),"reset",26,false,"sync_now")
    var pos=Vector2(720,196+4*sin(t))
    for s in [-1,1]:
        var path=Curve2D.new()
        path.add_point(Vector2(-25,366+s*15),Vector2.ZERO,Vector2(350,0))
        path.add_point(Vector2(680,196+s*15),Vector2(-300,0))
        stroke(path.get_baked_points(),Color("c8dfda"),7)
    disk(pos,104,Color("dceae4"))
    aircraft(pos,0,3.2,INK,false)
    box(652,pos.y-4,19,8,3,CORAL)
    label(Vector2(720,379),["迷 你 机 场","Mini Airport"][lang],60)
    choice(520,["新建游戏","New game"][lang],"new",true)
    if saved:choice(599,["继续存档","Continue"][lang],"resume")
    choice(678 if saved else 600,["设置","Settings"][lang],"settings")
    button(Vector2(70,828),"lesson",30)
    if not OS.has_feature("web"):button(Vector2(1368,828),"exit",30)
    if saved:choice(757,["存档","Saves"][lang],"archive")

func preferences():
    button(Vector2(62,62),"back",30)
    label(Vector2(720,150),["设置","Settings"][lang],45)
    var dims=DisplayServer.window_get_size()
    var titles=[["显示模式","分辨率","语言","音效"],["Display","Resolution","Language","Audio"]][lang]
    var values=[(["全屏","Fullscreen"] if fullscreen() else ["窗口","Windowed"])[lang],"%d x %d"%[dims.x,dims.y],["简体中文","English"][lang],(["开启","On"] if sound else ["关闭","Off"])[lang]]
    for i in 4:
        var y=255+i*96
        label(Vector2(515,y),titles[i],26)
        box(715,y-33,350,66,33,LIGHT)
        label(Vector2(890,y),values[i],26)
        areas.append([Rect2(715,y-33,350,66),["wide","resolution","language","audio"][i]])
    label(Vector2(515,639),["模式","Controls"][lang],26)
    var controls=["lesson","mouse_input"] if touch_default else ["mouse_input","lesson"]
    for i in 2:
        icon(controls[i],Vector2(765+i*250,639),INK if int(alternate_input)==i else GRAY,1.2)
    box(829,610,122,58,29,SKY if alternate_input else GRAY)
    disk(Vector2(922 if alternate_input else 858,639),23,LIGHT)
    areas.append([Rect2(715,602,350,74),"input_swap"])
    if vault!=null:choice(755,["导出存档","Export saves"][lang],"download_saves")
    else:button(Vector2(720,790),"exit",28)

const GUIDE_TOOLS=["runway","grow","taxi","bridge","apron","taxi"]

func guide_target():
    match lesson:
        1:return [Vector2(360,320),Vector2(1080,320)]
        2:return [Vector2(720,570)]
        3:return [Vector2(720,320),Vector2(720,464)]
        4:return [slot_pos(slot_list()[0])]
        5:return [Vector2(948,492)]
        6:return [Vector2(720,464),Vector2(936,464)]
    return []

func guide_release(a,b):
    var pts=guide_target()
    if pts.is_empty():return
    if a.distance_to(pts[0])>55 or b.distance_to(pts[-1])>55:return
    match lesson:
        1:
            runway_drag(pts[0])
            finish_strip(pts[1])
            if not primary:return
        2:
            layout_click(pts[0])
            if buildings().is_empty():return
        3:
            if not commit(subdivide(pts[0],pts[1])):return
        4:
            bridge_click(pts[0])
            if gates.is_empty():return
        5:
            tool="pad"
            support_click(pts[0])
            tool=""
            if pads.is_empty():return
        6:
            if not commit(subdivide(pts[0],pts[1])):return
    lesson+=1
    cue("ping")

func guide_draw():
    field()
    button(Vector2(61,60),"back",28,false,"home")
    for i in GUIDE_TOOLS.size():
        var q=Vector2(500+88*i,812)
        icon_face(q,32,CORAL if lesson==i+1 else (INK if lesson>i else LIGHT))
        icon(GUIDE_TOOLS[i],q,LIGHT if lesson>=i+1 else GRAY)
    var pts=guide_target()
    if pts.is_empty():
        aircraft(slot_pos(slot_list()[0]),PI/2,.74,LIGHT)
        button(Vector2(1330,90),"confirm",44,true,"home")
        return
    var f=fposmod(t*.6,1.0)
    if pts.size()==2:
        dashed(pts[0],pts[1],SKY,4,12)
        disk(pts[1],10,SKY)
    ring(pts[0],22+9*f,CORAL,4)
    var hand=pts[0].lerp(pts[-1],smoothstep(.1,.85,f))
    disk(hand,8,CORAL)
    icon("lesson",hand+Vector2(7,16),INK,1.5)

var icon_sheet=false
const HELP_ICONS=["play","pause","fast","back","reset","settings","disk_save","failed_save","confirm","lesson","exit","wide","audio","mute","dice","normal","extreme","open","creative","plane","taxi","straight_taxi","free_taxi","bridge","grow","apron","pier","runway","extend","parallel","hangar","renew","erase","locked","mirror","shuttle","transit","hub","metro","rail","regional","cargo","ferry","ground","high","underground","one","two","three","center","plus","move","rotate","jam","road","port","exchange","outgoing","shape0","shape1","shape2","shape3","shape4","shape5","shape6","shape7","shape8","shape9","hut0","hut1","hut2","space0","space1","space2","corridor","trash"]

func help_sheet():
    painting=false
    for i in HELP_ICONS.size():
        var p=Vector2(70+100*(i%13),70+110*int(i/13))
        var key=HELP_ICONS[i]
        disk(p,40,LIGHT)
        if key.begins_with("shape"):
            var k=int(key.right(1))
            for row in skeleton(p,k,25,18):stroke(row,INK,6)
        elif key.begins_with("hut"):hub_art(p,int(key.right(1)))
        elif key.begins_with("space"):
            var count=int(key.right(1))+2
            for j in count:disk(p+Vector2((j-(count-1)*.5)*11,0),3,INK)
        elif key=="plus":plus_icon(p,17)
        elif key=="jam":
            icon("plane",p,INK)
            ring(p,26,CORAL,3)
        elif key=="move":
            disk(p,20,SKY)
            for j in 4:
                var v=Vector2.from_angle(j*PI/2)
                line(p,p+v*14,LIGHT,3)
                poly([p+v*16,p+v*9+v.orthogonal()*5,p+v*9-v.orthogonal()*5],LIGHT)
        elif key=="rotate":
            ring(p,24,SKY,2)
            disk(p+Vector2(24,0),7,SKY)
        elif key=="road":
            line(p-Vector2(30,0),p+Vector2(30,0),GRAY,9)
            disk(p,6,LIGHT)
        elif key=="port":
            ring(p,15,Color("ac5074"),2)
            disk(p,7,GRAY)
        elif key=="exchange":
            box(p.x-9,p.y-16,18,32,3,INK)
            rect(p.x-6,p.y-12,12,24,LIGHT)
            rect(p.x-6,p.y-12,12,10,HONEY)
        elif key=="outgoing":
            icon("taxi",p,CORAL)
        else:icon(key,p,INK,1.4)

func _draw():
    hits.clear()
    areas.clear()
    rect(-position.x,-position.y,visible_half.x*2,visible_half.y*2,Color("f6f4ec"))
    if icon_sheet:
        help_sheet()
        return
    match screen:
        "home":menu()
        "prefs":preferences()
        "map":atlas()
        "archive":
            button(Vector2(62,62),"back",30,false,"home")
            button(Vector2(1360,62),"reset",30,revision_page,"history_page")
            var total=versions.size() if revision_page else files.size()
            if page>0:button(Vector2(320,450),"back",28,false,"newer")
            if (page+1)*9<total:button(Vector2(1120,450),"play",28,false,"older")
            for i in mini(total-page*9,9):
                var y=120+78*i
                var idx=page*9+i
                var data
                if revision_page:
                    var entry1=versions[idx]
                    data=[entry1[2],entry1[3],Time.get_datetime_string_from_unix_time(int(entry1[0]/1000.0)+Time.get_time_zone_from_system().bias*60,true)]
                else:data=previews[files[idx]]
                choice(y,data[2],"slot"+str(idx))
                if not revision_page:button(Vector2(1180,y),"trash",24,false,"forget"+str(idx))
                icon(MODES[data[0]],Vector2(510,y),INK)
                label(Vector2(991,y),[["上海","深圳","东京"],["Shanghai","Shenzhen","Tokyo"]][lang][data[1]],22)
            if delete_path!="":
                hits.clear()
                areas.clear()
                rect(-position.x,-position.y,visible_half.x*2,visible_half.y*2,Color(.1,.15,.2,.34))
                box(394,300,652,292,36,LIGHT)
                label(Vector2(720,367),["删除这局及其本机历史？","Delete this save and its local history?"][lang],27)
                label(Vector2(720,426),previews[delete_path][2],23)
                button(Vector2(618,512),"back",32,false,"keep_save")
                button(Vector2(822,512),"trash",32,true,"delete_save")
        "modes":
            button(Vector2(60,60),"back",28,false,"atlas")
            for i in 4:
                var q=Vector2(330+i*260,415)
                var col=[Color("d59431"),CORAL,SKY,Color("735eb0")][i]
                icon_face(q,92+(4 if hover.distance_to(q)<95 else 0),col if mode==i else LIGHT)
                if mode==i:ring(q,106,col,3)
                icon(MODES[i],q,LIGHT if mode==i else col,3)
                hits.append([q,105,"mode"+str(i)])
            if mode<2:congestion_rules(552)
            button(Vector2(720,704),"begin",52,true)
        "leave":
            if mode<2:congestion_rules(633)
            choice(368,["返回地图","Map selection"][lang],"return_map")
            choice(450,["继续","Continue"][lang],"return_game",true)
            choice(532,["返回主菜单","Main menu"][lang],"home")
        "guide":guide_draw()
        "play":
            if plan in [1,2]:marine()
            else:field()
            if plan>=0:planner()
            elif tool=="erase":
                view_matrix(camera())
                erase_at(hover,true)
                view_pose(Vector2.ZERO)

    if screen=="play" and not gifts.is_empty() and not lose:gift_ui()

func shot(name):
    queue_redraw()
    await RenderingServer.frame_post_draw
    var img=get_viewport().get_texture().get_image()
    img.save_png(OS.get_environment("MINI_AIRPORT_VERIFY_DIR").path_join(name+".png"))

func test_drag(a,b):
    touch_mouse(a,true)
    var e=InputEventMouseMotion.new()
    e.position=b
    e.relative=b-a
    game_input(e)
    touch_mouse(b,false)

func test_click(p):
    var ev=InputEventMouseButton.new()
    ev.position=p
    ev.button_index=MOUSE_BUTTON_LEFT
    ev.pressed=true
    game_input(ev)
    ev.pressed=false
    game_input(ev)

func legacy_ready_fixture():
    assert(check)
    if primary or second:
        if manual_start and primary and not buildings().is_empty():
            var touch=Geometry2D.get_closest_point_to_segment(Vector2(720,464),axis(0)[0],axis(0)[1])
            commit(subdivide(snap(touch),Vector2(720,464)))
        elif not linked() and not slot_list().is_empty():plan_roads()
        if gates.is_empty():
            for g in slot_list().slice(0,2):place_gate(g)
    activate("ready")

func legacy_fixture():
    assert(check)
    fresh()
    reset()
    primary=true
    terminal=1
    stand_count=3
    if site==5:
        axes[0]=[Vector2(222,130),Vector2(222,760)]
        axes[1]=[Vector2(1350,130),Vector2(1350,760)]
    screen="play"
    paused=true
    tool="taxi"
    cue("day")

func settle_test():
    assert(check)
    while not gifts.is_empty():
        if gifts[0].type=="major":
            var n=gifts[0].step
            accept_gift("claim" if n==0 else ("right" if n==2 else "left"))
            continue
        accept_gift({"supply":"claim","runway":"more","terminal":"modern"}[gifts[0].type])

func test_step(dt):
    simulate(dt)
    if not gifts.is_empty():settle_test()

func test_rush():
    mode=0
    begin()
    layout_click(Vector2(720,570))
    activate("strip")
    runway_drag(Vector2(360,320))
    finish_strip(Vector2(1080,320))
    activate("pad")
    support_click(Vector2(900,504))
    support_click(Vector2(1020,504))
    assert(commit(subdivide(Vector2(900,320),Vector2(900,512))))
    var edges_before=segments.size()
    erase_at(Vector2(900,504),false)
    assert(stand_count==1 and stand_pos(0)==Vector2(1020,504) and segments.size()==edges_before)
    print("PAD REMOVAL OK")
    assert(commit(subdivide(Vector2(720,320),Vector2(720,464))))
    for k in slot_list():place_gate(k)
    history=590
    clock=7500
    days=10
    pending=20
    paused=false
    for k in 12500:
        test_step(.05)
        if lose or history>=630:break
    print("RUSH ",history," jam ",block_count," planes ",planes.size())
    if history<630:print("STALLED ",planes," gates ",gates," paused ",paused," pending ",pending)
    assert(history>=630 and not lose)
    for milestone in MILES:
        history=milestone-1
        var pad_before=pad_tokens
        reward()
        assert(gifts.size()==5 and pad_tokens==pad_before+50+MILES.find(milestone)*10)
        settle_test()
    print("ALL NINE REWARDS OK")

func test_edit_controls():
    mode=0
    begin()
    areas.clear()
    var center=Vector2(720,570)
    layout_click(center)
    assert(hall_tokens==0)
    piers=1
    join_pier(center,center-Vector2(0,112))
    assert(wings.size()==1)
    activate("relocate")
    assert(relocating and renew==0)
    test_drag(camera()*center,camera()*(center+Vector2(100,0)))
    assert(focus().p.distance_to(Vector2(820,570))<2)
    var c=pivot(focus())
    var radius=radius_of(focus())
    test_drag(camera()*(c+Vector2.RIGHT*radius),camera()*(c+Vector2.DOWN*radius))
    assert(absf(angles[editing]-PI*.5)<.01)
    var end=c+Vector2(112,-65)
    test_drag(camera()*wing_node(wings[0],1),camera()*end)
    assert(wing_node(wings[0],1).distance_to(end)<1)
    finish_edit()
    assert(renew==0 and wings.size()==1)
    erase_at(c.lerp(end,.6),false)
    assert(wings.is_empty() and piers==1)
    erase_at(c,false)
    assert(buildings().is_empty() and hall_tokens==1)
    layout_click(center)
    assert(buildings().size()==1)
    mode=1
    erase_at(center,false)
    assert(buildings().size()==1)
    mode=0
    pads=[Vector2(980,500)]
    stand_count=1
    activate("relocate")
    test_drag(camera()*pads[0],camera()*Vector2(1120,550))
    assert(pads[0].distance_to(Vector2(1120,550))<1)
    cancel_edit()
    assert(pads[0]==Vector2(980,500))
    zoom_level=2.0
    update_camera()
    var start=world_pos(MID)
    var angle=view_angle
    var factor=zoom_level
    for j in 2:
        var touch=InputEventScreenTouch.new()
        touch.index=j
        touch.pressed=true
        touch.position=MID+Vector2(200*j-100,0)
        game_input(touch)
    for j in 2:
        var motion=InputEventScreenDrag.new()
        motion.index=j
        motion.position=MID+Vector2(30,260*j-130)
        game_input(motion)
    assert(absf(view_angle-angle-PI*.5)<.01 and absf(zoom_level-factor*1.3)<.01)
    assert(world_pos(MID+Vector2(30,0)).distance_to(start)<1)
    for j in 2:
        var touch=InputEventScreenTouch.new()
        touch.index=j
        touch.pressed=false
        game_input(touch)
    assert(not pinching and fingers.is_empty())
    activate("strip")
    runway_drag(Vector2(360,320))
    finish_strip(Vector2(1080,320))
    assert(commit([Vector2(500,320),Vector2(500,450)]))
    activate("relocate")
    test_drag(camera()*Vector2(720,320),camera()*Vector2(720,230))
    assert(axis(0)[0].distance_to(Vector2(360,230))<1)
    test_drag(camera()*Vector2(500,400),camera()*Vector2(550,400))
    finish_edit()
    assert(segments[0][0].distance_to(Vector2(550,320))<1)
    save_run()
    load_run()
    assert(axis(0)[0].distance_to(Vector2(360,230))<1 and graph.size()>0)
    activate("relocate")
    test_click(camera()*Vector2(550,385))
    assert(not lane_selection.is_empty())
    var lane_pivot=lane_selection[1]
    var handle=lane_handle()
    test_drag(camera()*handle,camera()*(lane_pivot+(handle-lane_pivot).rotated(PI/2)))
    assert(absf(segments[0][0].y-segments[0][1].y)<.01)
    cancel_edit()
    assert(absf(segments[0][0].x-segments[0][1].x)<.01)
    for j in 24:
        var first=InputEventScreenTouch.new()
        first.pressed=true
        first.index=j
        first.position=MID
        touch_input(first)
        fit_window()
        first.pressed=false
        touch_input(first)
        assert(fingers.is_empty() and not pinching and not drag and pan_drag==0)
    mode=3
    begin()
    areas.clear()
    activate("layout")
    hits=[[Vector2(680,151),35,"shape4"]]
    touch_default=true
    alternate_input=false
    assert(drag_controls())
    activate("input_swap")
    assert(not drag_controls())
    activate("input_swap")
    for attempt in 3:
        var held=attempt!=0
        var finger=InputEventScreenTouch.new()
        finger.position=Vector2(680,151)
        finger.pressed=true
        game_input(finger)
        if held:touch_time-=550
        check_touch_hold()
        assert(touch_build==held)
        var slide=InputEventScreenDrag.new()
        slide.position=camera()*center
        game_input(slide)
        assert(buildings().is_empty())
        finger.position=slide.position
        finger.pressed=false
        finger.canceled=attempt==1
        game_input(finger)
        assert(buildings().size()==int(attempt==2))
        assert(fingers.is_empty() and touch_key=="" and not touch_build)
    assert(design(buildings()[0])[0]==4)
    begin()
    hits.clear()
    layout_click(center)
    layout_click(Vector2(900,570))
    activate("relocate")
    test_drag(camera()*Vector2(900,570),camera()*Vector2(760,570))
    assert(buildings()[1].p.distance_to(Vector2(760,570))<2)
    var ev=InputEventKey.new()
    ev.ctrl_pressed=true
    ev.pressed=true
    ev.keycode=KEY_RIGHT
    game_input(ev)
    assert(absf(angles[editing]-deg_to_rad(5))<.001)
    pads=[Vector2(1100,500)]
    stand_count=1
    test_click(camera()*pads[0])
    game_input(ev)
    assert(absf(bay_angles[0]-deg_to_rad(5))<.001)
    ev.shift_pressed=true
    game_input(ev)
    assert(pads[0]==Vector2(1104,500))
    finish_edit()
    save_run()
    load_run()
    assert(absf(bay_angles[0]-deg_to_rad(5))<.001)
    begin()
    layout_click(center)
    layout_click(Vector2(980,570))
    activate("pier")
    hits=[[Vector2(555,145),29,"corridor"]]
    var link=InputEventScreenTouch.new()
    link.position=hits[0][0]
    link.pressed=true
    game_input(link)
    touch_time-=550
    var stroke_event=InputEventScreenDrag.new()
    stroke_event.position=camera()*center
    game_input(stroke_event)
    stroke_event.position=camera()*Vector2(980,570)
    game_input(stroke_event)
    assert(halls_linked.is_empty())
    link.position=stroke_event.position
    link.pressed=false
    game_input(link)
    assert(halls_linked.size()==1)
    var obstacles=[[Vector2(400,600),Vector2(1040,600)]]
    var route=road_route(MID,Vector2.DOWN,obstacles)
    for j in route.size()-1:assert(road_clear(route[j],route[j+1],obstacles))
    touch_default=false
    assert(not drag_controls())
    begin()
    areas.clear()
    hits.clear()
    activate("layout")
    activate("shape4")
    assert(chosen==4 and buildings().is_empty())
    test_click(camera()*center)
    assert(buildings().size()==1 and design(buildings()[0])[0]==4)
    activate("bridge")
    activate("reach2")
    assert(bridge_proposal(center+Vector2(0,-45)).data.len==54)
    var slot=slot_pos(slot_list()[0])
    var ghost=bridge_proposal(slot)
    assert(not ghost.is_empty() and ghost.ok)
    test_click(camera()*slot)
    assert(gates.size()==1 and slot_pos(gates.keys()[0]).distance_to(ghost.q)<.01)
    activate("input_swap")
    assert(drag_controls())
    activate("input_swap")
    mode=0
    begin()
    areas.clear()
    touch_default=true
    for kind in ["strip","taxi"]:
        for step in 3:
            hits=[[Vector2(798,BOTTOM),32,kind]]
            var down=InputEventScreenTouch.new()
            down.position=hits[0][0]
            down.pressed=true
            game_input(down)
            touch_time-=550
            check_touch_hold()
            var motion=InputEventScreenDrag.new()
            motion.position=camera()*Vector2(410,320)
            game_input(motion)
            assert(sketch.is_empty() and draw_path.is_empty())
            if step>0:
                rest_since-=300
                check_touch_hold()
            if step==2:
                motion.position=camera()*(Vector2(940,320) if kind=="strip" else Vector2(410,480))
                game_input(motion)
            down.position=motion.position
            down.pressed=false
            game_input(down)
            if kind=="strip":assert(any_strip()==(step==2))
            else:assert(segments.is_empty()==(step!=2))
    assert(axis(0)[0]==Vector2(410,320) and axis(0)[1]==Vector2(940,320))
    activate("relocate")
    test_drag(camera()*Vector2(650,320),camera()*Vector2(650,280))
    finish_edit()
    assert(axis(0)[0].y==280)
    erase_at(Vector2(650,280),false)
    assert(not any_strip() and permits==0)
    activate("strip")
    runway_drag(Vector2(350,230))
    finish_strip(Vector2(940,230))
    assert(any_strip() and permits==0)
    permits=1
    activate("strip")
    runway_drag(Vector2(350,130))
    finish_strip(Vector2(940,130))
    assert(second and permits==0)
    erase_at(Vector2(650,230),false)
    assert(second and not primary and permits==1)
    mode=1
    erase_at(Vector2(650,130),false)
    assert(second)
    mode=0
    begin()
    hits.clear()
    areas.clear()
    activate("strip")
    test_click(camera()*Vector2(240,300))
    assert(not any_strip() and strip_start!=Vector2.INF)
    test_click(camera()*Vector2(1200,300))
    assert(any_strip() and axis(0)[1]==Vector2(960,300))
    activate("layout")
    var tap=InputEventScreenTouch.new()
    tap.position=camera()*Vector2(720,580)
    tap.pressed=true
    game_input(tap)
    tap.pressed=false
    game_input(tap)
    assert(buildings().size()==1)
    print("EDIT AND TOUCH OK")

func test_satellite_loop():
    mode=3
    begin()
    var a=Vector2(600,330)
    var b=a+Vector2(240,0)
    var c=b+Vector2(0,240)
    var d=a+Vector2(0,240)
    pier_click(a+Vector2(24,0))
    join_pier(a+Vector2(48,0),b)
    join_pier(b,c)
    join_pier(c,d)
    join_pier(d,a)
    assert(wings.size()==1 and wing_node(wings[0],5)==a)
    join_pier(a.lerp(d,.5),b.lerp(c,.5))
    assert(wings.size()==2 and sat_group[wings[1].id]==wings[0].id)
    assert(build_corridor(a.lerp(b,.5),d.lerp(c,.5)))
    assert(not build_corridor(d.lerp(c,.5),a.lerp(b,.5)))
    save_run()
    load_run()
    assert(roof_paths.size()==3 and sat_group.size()==2)
    await shot("satellite_loop")
    assert(commit([Vector2(260,320),Vector2(410,390),Vector2(410,540)]))
    activate("relocate")
    test_click(camera()*Vector2(410,470))
    var center=lane_selection[1]
    var h=lane_handle()
    test_drag(camera()*h,camera()*(center+(h-center).rotated(.7)))
    assert(segments[0][1]==segments[1][0])
    assert(absf(segments[1][0].distance_to(segments[1][1])-150)<.01)
    await shot("lane_angle")
    finish_edit()
    var saved_start=segments[0][0]
    save_run()
    load_run()
    assert(segments[0][0]==saved_start and graph.has(saved_start))
    print("SATELLITE LOOP AND ROTATION OK")

func test_run():
    for platform in ["macOS","iOS","iPadOS"]:
        assert(apple_glass(platform,"26.0") and apple_glass(platform,"27.1.3"))
        assert(not apple_glass(platform,"25.9") and not apple_glass(platform,""))
    for platform in ["Android","Windows","Linux","Web"]:
        assert(not apple_glass(platform,"26.0"))
    if "--edit-test" in OS.get_cmdline_user_args():
        test_edit_controls()
        get_tree().quit()
        return
    if "--rush" in OS.get_cmdline_user_args():
        test_rush()
        get_tree().quit()
        return
    await get_tree().process_frame
    await test_satellite_loop()
    home()
    icon_sheet=true
    await shot("icons")
    var capture=get_viewport().get_texture().get_image()
    var factor=capture.get_width()/1440.0
    var folder=OS.get_environment("MINI_AIRPORT_VERIFY_DIR").path_join("icons")
    DirAccess.make_dir_recursive_absolute(folder)
    for j in HELP_ICONS.size():
        var corner=Vector2(25+100*(j%13),25+110*int(j/13))
        capture.get_region(Rect2i(corner*factor,Vector2(90,90)*factor)).save_png(folder.path_join(HELP_ICONS[j]+".png"))
    icon_sheet=false
    await shot("home")
    if saved:
        press(Vector2(720,599))
        print("CONTINUE ",screen," ",history)
        assert(screen=="play")
        home()
        await shot("continue")
    press(Vector2(720,678 if saved else 600))
    await shot("settings")
    press(Vector2(62,62))
    await shot("return_menu")
    press(Vector2(720,520))
    await shot("choose")
    press(Vector2(1350,817))
    assert(screen=="modes")
    await shot("choose_mode")
    press(Vector2(1110,415))
    await shot("modes")
    press(Vector2(720,704))
    print("NEW ",screen," ",mode," ",history)
    assert(screen=="play")
    assert(mode==3 and history==0)
    assert(not primary and buildings().is_empty() and stand_count==0)
    load_run()
    assert(not any_strip() and buildings().is_empty() and segments.is_empty() and pads.is_empty())
    test_drag(MID,MID+Vector2(120,54))
    assert(eye.distance_to(MID-Vector2(120,54))<.1 and pan_drag==0)
    view_angle=PI*.5
    var camera_probe=Vector2(660,456)
    var pixel=camera()*camera_probe
    move_view(pixel,1.5)
    assert(world_pos(pixel).distance_to(camera_probe)<.1)
    activate("apron")
    test_click(pixel)
    assert(pads.size()==1 and pads[0].distance_to(camera_probe)<.1)
    var previous_half=visible_half
    for bounds in [Vector2(720,450),Vector2(800,450),Vector2(720,540),Vector2(1060,450)]:
        visible_half=bounds
        for angle in [0,15,45,75,90,137,180,270]:
            view_angle=deg_to_rad(angle)
            move_view(MID,.001)
            var limit=zoom_level
            for side in [-1,1]:
                move_view(MID,.01,Vector2(10000,-10000)*side)
                assert(is_equal_approx(limit,zoom_level))
                for x in [-1,1]:
                    for y in [-1,1]:
                        assert(WORLD.has_point(world_pos(MID+bounds*Vector2(x,y))))
    visible_half=previous_half
    print("CAMERA AND EMPTY SAVE OK")
    home()
    var prior_file=savefile
    activate("lesson")
    await shot("lesson")
    for step in GUIDE_TOOLS.size():
        var pts=guide_target()
        test_drag(pts[0],pts[-1])
        assert(lesson==step+2)
    assert(screen=="guide" and savefile==prior_file and history==0 and remote_free(0)==REMOTE)
    activate("home")
    for variant in 4:
        mode=variant
        begin()
        activate("ready")
        assert(paused and not primary and buildings().is_empty() and stand_count==0 and segments.is_empty() and gates.is_empty())
        activate("strip")
        test_drag(Vector2(360,320),Vector2(1080,320))
        assert(primary)
        activate("layout")
        layout_click(Vector2(720,570))
        assert(buildings().size()==1)
        activate("pad")
        support_click(Vector2(948,492))
        assert(stand_count==1)
        activate("taxi")
        test_drag(Vector2(720,320),Vector2(720,464))
        assert(not linked() and not taxi_route(slot_list()[0],0,false).is_empty())
        activate("ready")
        assert(paused and gates.is_empty())
        activate("bridge")
        bridge_click(slot_pos(slot_list()[0]))
        activate("ready")
        assert(not paused)
        for step in 1400:test_step(.05)
        assert(history>0)
        save_run()
        load_run()
        assert(manual_start and linked() and gates.size()==1)
    mode=0
    begin()
    activate("strip")
    test_drag(Vector2(144,320),Vector2(1104,320))
    assert(primary and axis(0)[1]==Vector2(864,320))
    begin()
    activate("strip")
    test_drag(Vector2(360,320),Vector2(1080,320))
    activate("strip")
    assert(tool!="strip" and not second)
    layout_click(Vector2(720,570))
    layout_click(Vector2(720,570))
    layout_click(Vector2(900,570))
    activate("geometry")
    assert(tool!="geometry" and buildings().size()==1 and buildings()[0].n==1 and not hall_credit())
    assert(commit(subdivide(Vector2(672,320),Vector2(672,464))))
    assert(commit(subdivide(Vector2(768,320),Vector2(768,464))))
    var gate=slot_list()[0]
    var first_lane=taxi_route(gate,0,false)
    assert(first_lane.size()>=6)
    planes=[{"id":5,"phase":"out","p":first_lane[3]}]
    var detour=taxi_route(gate,0,false)
    assert(detour.size()>=6 and first_lane[3] not in detour and detour[-1]!=first_lane[-1])
    planes=[]
    assert(commit(subdivide(Vector2(48,200),Vector2(1392,200))))
    assert(stock==50)
    daily=99
    history=299
    reward()
    assert(gifts.size()==5 and permits==0 and renew==0 and pad_tokens==53 and stock==1050)
    await shot("supply")
    test_click(Vector2(720,562))
    await shot("runway_choice")
    test_click(Vector2(550,445))
    save_run()
    load_run()
    assert(gifts.size()==3 and pad_tokens==53 and permits==2 and length_tokens==1)
    await shot("terminal_choice")
    test_click(Vector2(550,445))
    await shot("depot_choice")
    test_click(Vector2(890,445))
    await shot("final_choice")
    test_click(Vector2(550,445))
    assert(gifts.is_empty() and link_stock==720 and depot_tokens==1 and renew==1 and hall_tokens==1 and piers==100)
    print("FIVE GIFTS OK")
    activate("runway")
    activate("extend")
    var test_axis=axis(0).duplicate()
    runway_drag(test_axis[1])
    finish_strip(test_axis[0])
    assert(length_tokens==1)
    runway_drag(test_axis[1])
    finish_strip(test_axis[1]+Vector2(600,0))
    runway_drag(test_axis[0])
    finish_strip(test_axis[0]-Vector2(600,0))
    print("EXTEND ",axis(0))
    assert(runway==1 and length_tokens==0 and axis(0)[0].distance_to(axis(0)[1])==1080)
    pier_click(Vector2(492,550))
    assert(wings.size()==1 and wings[0].owner==-1 and piers==99)
    assert(hall_credit() and renew==1)
    layout_click(Vector2(900,570))
    assert(buildings().size()==2 and hall_tokens==0)
    activate("geometry")
    finish_edit()
    assert(renew==0 and designs.has(1))
    activate("leave")
    assert(screen=="leave")
    await shot("leave")
    activate("return_game")
    assert(screen=="play" and history==300)
    activate("leave")
    activate("return_map")
    assert(screen=="map")
    print("QUOTAS MENU AND DETOUR OK")
    for site_no in 15:
        set_site(site_no)
        for variant in 4:
            mode=variant
            activate("begin")
            activate("ready")
            activate("taxi")
            test_click(Vector2(720,416))
            activate("ready")
            assert(paused and not any_strip() and axes==[[],[]] and buildings().is_empty() and stand_count==0 and pads.is_empty() and segments.is_empty() and gates.is_empty())
    print("60 EMPTY STARTS OK")
    set_site(0)
    for variant in [0,3]:
        mode=variant
        begin()
        layout_click(Vector2(720,570))
        assert(not any_strip() and segments.is_empty() and gates.is_empty() and stand_count==0)
        for j in 6:
            if j>0 and mode==0:
                daily=99
                reward()
                settle_test()
                activate("runway")
                activate("parallel")
            elif tool!="strip":activate("strip")
            var y=320-j*72
            runway_drag(Vector2(360,y))
            finish_strip(Vector2(1080,y))
            assert(strip_on(j) and permits==0 and segments.is_empty())
        assert(axes.size()==6 and cooldown.size()==6)
        activate("apron")
        for j in 7:support_click(Vector2(900+j*60,504))
        assert(pads.size()==7 and stand_count==7 and segments.is_empty())
        activate("ready")
        assert(paused and segments.is_empty() and gates.is_empty())
        assert(commit(subdivide(Vector2(912,-40),Vector2(912,488))))
        assert(linked() and remote_free(0)==REMOTE)
        save_run()
        load_run()
        assert(axes.size()==6 and pads.size()==7 and cooldown.size()==6 and linked())
        for r in 6:
            assert(new_plane(r))
            var aircraft1=planes[0]
            assert(aircraft1.r==r and aircraft1.g==REMOTE)
            var before=pax
            for frame in 4200:
                if planes.is_empty():break
                cooldown[r]=maxf(0,cooldown[r]-.05)
                tick(aircraft1,.05)
            print("RUNWAY ",mode," ",r," ",aircraft1.phase," ",pax-before)
            assert(planes.is_empty() and pax>before and parked==1)
            assert(fleet[0].bay==0 and fleet[0].tail==aircraft1.id)
            fleet.clear()
            refresh_fleet()
        if mode==0:
            place_gate(slot_list()[0])
            assert(commit(subdivide(Vector2(720,320),Vector2(720,464))))
            spawn_id=3
            assert(new_plane(0) and planes[-1].g<REMOTE)
            planes=[]
            var temp_unit={"tail":91,"size":0,"bay":0,"away":true,"due":0}
            assert(new_plane(0,temp_unit) and planes[-1].g<REMOTE)
            planes=[]
            temp_unit.away=false
            fleet=[temp_unit]
            refresh_fleet()
            outbound=20
            assert(send_fleet() and planes[-1].g==REMOTE)
            planes=[]
            assert(commit(subdivide(Vector2(720,392),Vector2(912,392))))
            fleet=[temp_unit]
            refresh_fleet()
            outbound=20
            assert(send_fleet() and planes[-1].g<REMOTE)
            planes=[]
            print("BRIDGE PRIORITY OK")
        else:
            unbuild(Vector2(570,320))
            unbuild(Vector2(570,248))
            assert(not primary and not second and strip_on(5) and linked())
    print("SIX RUNWAYS AND REMOTE TRANSFERS OK")
    manage_detail(.016)
    assert(economy and use_base)
    await shot("cached_apron")
    assert(not base_dirty)
    commit(subdivide(Vector2(72,200),Vector2(312,200)))
    assert(base_dirty)
    await shot("cached_taxi")
    assert(taxi_lines.size()==segments.size()*2)
    print("CACHE EDIT OK")
    mode=3
    set_site(0)
    begin()
    layout_click(Vector2(720,570))
    place_gate(slot_list()[0])
    activate("relocate")
    test_drag(Vector2(720,570),Vector2(882,642))
    print("MOVE ",extras)
    assert(extras[0].p==Vector2(882,642))
    activate("discard")
    assert(extras[0].p==Vector2(720,570))
    activate("relocate")
    test_drag(Vector2(720,570),Vector2(882,642))
    activate("apply_edit")
    save_run()
    load_run()
    assert(extras[0].p==Vector2(882,642) and gates.size()==1)
    activate("taxi")
    test_drag(Vector2(220,218),Vector2(584,312))
    test_drag(Vector2(405,152),Vector2(405,418))
    assert(not path_to(segments[0][0],segments[-1][1]).is_empty())
    drag_from=Vector2(140,340)
    taxi_samples=[drag_from,Vector2(200,450)]
    activate("free_taxi")
    assert(taxi_stroke(Vector2(300,340),true).any(func(q):return q.y>390))
    activate("straight_taxi")
    assert(taxi_stroke(Vector2(300,340),true).all(func(q):return q.y==340))
    activate("save_game")
    assert(save_feedback>0)
    straight_taxi=false
    load_run()
    assert(straight_taxi and extras[0].p==Vector2(882,642))
    print("LINE MODES AND MANUAL SAVE OK")
    for depot_test in [false,true]:
        mode=0
        begin()
        layout_click(Vector2(720,570))
        activate("strip")
        runway_drag(Vector2(360,320))
        finish_strip(Vector2(1080,320))
        if depot_test:
            place_gate(slot_list()[0])
            hangar=true
            depot=Vector2(940,426)
            assert(commit(subdivide(Vector2(720,392),Vector2(936,392))))
            assert(commit(subdivide(Vector2(720,320),Vector2(720,464))))
        else:
            activate("apron")
            support_click(Vector2(900,504))
            assert(commit(subdivide(Vector2(912,320),Vector2(912,488))))
        spawn_id=6
        assert(new_plane(0))
        paused=false
        demand=2000.0
        pending=0
        for k in 1800:
            test_step(.05)
            if fleet.size()==1:break
        assert(fleet.size()==1 and fleet[0].tail==7 and stored+parked==1)
        assert(stored==int(depot_test))
        day=719
        for k in 220:test_step(.05)
        assert(fleet.size()==1 and planes.is_empty())
        outbound=38
        for k in 1600:
            test_step(.05)
            if flown>0:break
        print("FLEET OUT ",depot_test," ",flown," ",fleet)
        assert(flown==38 and outbound==0 and fleet[0].away and stored+parked==0)
        save_run()
        load_run()
        assert(flown==38 and fleet[0].away and fleet[0].tail==7)
        paused=false
        for k in 3200:
            test_step(.05)
            if stored+parked>0:break
        print("FLEET BACK ",depot_test," ",history," ",fleet)
        assert(history==3 and fleet.size()==1 and not fleet[0].away and fleet[0].tail==7 and stored==int(depot_test))
        assert(planes.is_empty() and parked+stored==1)
        if not depot_test:
            demand=.05
            for z in 9000:test_step(.05)
            print("LIVE APRON ",flown," ",history," ",fleet," ",backlog())
            assert(flown>38 and history>=7 and not lose and backlog()==0)
            planes=[]
            parked=1
        if depot_test:
            var stranded={"id":12,"g":slot_list()[0],"r":0,"phase":"unload","size":0,"remain":0.0,"passengers":37,"path":[],"p":slot_pos(slot_list()[0]),"dir":0.0,"block":0.0}
            var saved_edges=segments.duplicate(true)
            var prior_pax=pax
            segments=[]
            rebuild_junctions()
            for j in 6:tick(stranded,1)
            assert(stranded.phase=="hold_exit" and pax==prior_pax+37)
            segments=saved_edges
            rebuild_junctions()
            tick(stranded,1.1)
            assert(stranded.phase=="out" and pax==prior_pax+37)
            print("EXIT RETRY OK")
            stored=3
            fleet=[]
            restore_fleet({})
            assert(fleet.size()==3 and bay_reserved(-1))
        else:
            fleet=[]
            restore_fleet({})
            assert(fleet.size()==1 and bay_reserved(0))
    print("MOVE AND CROSSING OK")
    print("GUIDE AND FOUR STARTS OK")
    mode=0
    legacy_fixture()
    plan_roads()
    tool="erase"
    hover=Vector2(396,416)
    await shot("erase")
    press(Vector2(396,416))
    assert(segments.size()==39 and not graph[Vector2(384,416)].has(Vector2(408,416)))
    place_gate(0)
    place_gate(1)
    press(Vector2(663,547))
    assert(gates.has(1) and not gates.has(0))
    print("ERASE ",segments.size()," ",gates.keys())
    home()
    for j in 3:
        map_page(j)
        await shot("city"+str(j))
    for k in 15:
        set_site(k)
        legacy_fixture()
        assert(bridges==10 and stock==50)
        legacy_ready_fixture()
        assert(linked() and stock==50 and gates.size()==2)
    set_site(0)
    legacy_fixture()
    legacy_ready_fixture()
    for k in 220:test_step(.05)
    await shot("game")
    print("FIRST ",history)
    for k in 14200:test_step(.05)
    print("DAY ",days," ",history," ",pax," ",bridges," ",stock)
    assert(history>=10 and pax>0)
    planes=[]
    pending=0
    history=299
    daily=99
    reward()
    settle_test()
    assert(renew>=3 and permits>=2 and piers>=100)
    terminal=3
    second=true
    hangar=true
    for i in range(2,6):place_gate(i)
    await shot("upgrade")
    save_run()
    var first=history
    load_run()
    assert(history==first and gates.size()==6 and linked())
    for testmode in 3:
        mode=testmode
        legacy_fixture()
        legacy_ready_fixture()
        terminal=3
        for j in range(2,6):place_gate(j)
        for step in 72000:test_step(.05)
        print("MODE ",mode, " history ",history, " day ",days," lost ",lose," awards ",permits," jam ",block_count)
        assert(history>100 or lose)
    for m in 4:
        mode=m
        legacy_fixture()
        legacy_ready_fixture()
        for s in 50000:test_step(.05)
        print("SLOW ",m, " lost ",lose, " total ", history," block ",block_count)
        if m>=2:assert(not lose)
    map_page(2)
    activate('mode3')
    await shot("creative_map")
    legacy_fixture()
    second=true
    activate('extend')
    activate('extend')
    hangar=true
    activate('pier')
    terminal=5
    for i in 10:place_gate(i)
    facade=1
    plan_roads()
    commit(subdivide(Vector2(192,368),Vector2(1200,368)))
    assert(segments.size()>50 and gates.size()==10 and second and runway==2 and hangar and stock==50 and bridges==10)
    legacy_ready_fixture()
    for i in 4300:test_step(.05)
    await shot("creative")
    print("FREE ",segments.size()," ",gates.size()," ",history," ",lose)
    activate("erase")
    unbuild(slot_pos(3))
    unbuild(Vector2(720,200))
    assert(not second and gates.size()==9)
    mode=0
    set_site(1)
    legacy_fixture()
    history=499
    assert(not service_ok(0))
    reward()
    assert(service_ok(0) and not service_ok(3))
    history=3000
    assert(not service_ok(1) and not service_ok(2) and service_ok(3))
    set_site(10)
    legacy_fixture()
    history=3000
    plan_roads()
    hangar=true
    commit(subdivide(Vector2(1056,416),Vector2(1200,416)))
    commit(subdivide(Vector2(1200,416),Vector2(1200,632)))
    assert(linked() and hangar)
    for i in 4:
        activate(SERVICES[i])
        if i in [1,2]:
            for item in coasts[str(site)]:
                if valid_site(pt(item)):
                    pick=pt(item)
                    break
            tier=2
            if i==2:await shot("docks")
        else:
            pick=Vector2(252,660 if i==0 else 768)
            tier=1 if i==0 else 0
            rail_press(pick)
            rail_press(border_port(3))
            rail_release(pick)
        activate("confirm")
    legacy_ready_fixture()
    spawn_id=6
    var saw=false
    for step in 1800:
        test_step(.05)
        for a in planes:
            if a.phase=="park" and a.p.y>547 and not saw:
                saw=true
                await shot("taxi_in")
    print("STORAGE ",stored," spur ",saw," TRANSFERS ",carried)
    assert(saw and (stored>0 or flown>0 or planes.any(func(a):return a.get("service",false))) and carried.min()>0)
    activate("transit")
    await shot("links")
    save_run()
    load_run()
    assert((stored>0 or flown>0 or planes.any(func(a):return a.get("service",false))) and carried.min()>0 and not transit.has(false))
    legacy_fixture()
    history=3000
    for e in [[432,320,432,392],[432,392,960,392],[960,320,960,392]]:
        commit(subdivide(Vector2(e[0],e[1]),Vector2(e[2],e[3])))
    hangar=true
    depot=Vector2(960,434)
    assert(hangar and feeder()==Vector2(960,392))
    spawn_id=6
    legacy_ready_fixture()
    for step in 1800:test_step(.05)
    print("CUSTOM ",feeder()," stored ",stored)
    assert(stored>0 or flown>0 or planes.any(func(a):return a.get("service",false)))
    mode=3
    set_site(0)
    legacy_fixture()
    await shot("before_clear")
    press(Vector2(1032,830))
    press(Vector2(720,320))
    press(Vector2(720,572))
    save_run()
    load_run()
    legacy_ready_fixture()
    print("EMPTY ",terminal," ",primary," ",paused)
    assert(terminal==0 and not primary and paused)
    await shot("blank")
    press(Vector2(798,830))
    press(Vector2(360,320))
    finish_strip(Vector2(1080,320))
    press(Vector2(564,830))
    press(Vector2(720,570))
    press(Vector2(315,570))
    press(Vector2(315,570))
    assert(extras.size()==2 and extras[1].n==2)
    press(Vector2(720,830))
    await shot("snap")
    test_click(Vector2(608,504))
    print("WINGS ",wings)
    assert(wings.size()==1)
    test_click(Vector2(608,504))
    assert(wings[0].n==2)
    test_drag(Vector2(761,569),Vector2(850,478))
    for k in slot_list():place_gate(k)
    legacy_ready_fixture()
    for i in 1600:test_step(.05)
    print("REBUILT ",history," ",gates.size()," ",wings.size())
    assert(history>0)
    await shot("campus")
    save_run()
    load_run()
    assert(extras.size()==2 and wings.size()==2 and custom.size()==12)
    legacy_fixture()
    second=true
    legacy_ready_fixture()
    unbuild(Vector2(720,320))
    legacy_ready_fixture()
    for step in 1600:test_step(.05)
    print("SECOND ONLY ",history)
    assert(history>0 and not primary and second)
    legacy_fixture()
    await shot("layout_start")
    press(Vector2(564,830))
    await shot("catalog")
    press(Vector2(1080,151))
    press(Vector2(802,232))
    press(Vector2(720,570))
    print("TEMPLATE ",designs," slots ",slot_list())
    assert(designs.has(0) and designs[0][0]==9)
    for i in slot_list():place_gate(i)
    legacy_ready_fixture()
    await shot("star")
    for step in 1800:test_step(.05)
    assert(history>0)
    legacy_fixture()
    activate("depot")
    support_click(Vector2(246,666))
    activate("pad")
    support_click(Vector2(366,492))
    print("SUPPORT ",hangar," ",pads)
    assert(hangar and pads.size()==1)
    legacy_ready_fixture()
    await shot("support")
    legacy_fixture()
    activate("pier")
    pier_click(Vector2(648,504))
    pier_click(Vector2(602,452))
    assert(wings[0].n==2 and wing_node(wings[0],2).x==602)
    await shot("bend")
    for k in 10:
        legacy_fixture()
        chosen=k
        spacing=2
        layout_click(Vector2(720,570))
        assert(designs[0][0]==k and slot_list().size()>=3)
        for idx in slot_list():place_gate(idx)
        legacy_ready_fixture()
        for step in 400:test_step(.05)
        assert(history>0)
        if k in [4,9]:
            await shot('cross' if k==4 else 'star')
            for step in 8000:test_step(.05)
            print('RADIAL ',k,' ',history,' ',gates.size())
    save_run()
    load_run()
    print("DESIGNS ",designs," ",custom.size())
    assert(designs[0][0]==9 and custom.size()>=15)
    assert(not flanked and not second and primary)
    legacy_ready_fixture()
    for step in 280:test_step(.05)
    await shot("daxing")
    unbuild(Vector2(720,320))
    assert(not primary and not second)
    chosen=9
    layout_click(Vector2(720,606))
    assert(not primary and not second and not flanked)
    set_site(5)
    legacy_fixture()
    assert(axis(0)[0].x==axis(0)[1].x)
    legacy_ready_fixture()
    for step in 1800:test_step(.05)
    print("BAOAN ",history)
    await shot("baoan")
    set_site(0)
    legacy_fixture()
    activate("strip")
    runway_drag(axis(0)[1])
    finish_strip(Vector2(985,142))
    legacy_ready_fixture()
    for step in 2000:test_step(.05)
    print("CUSTOM AXIS ",axis(0)," score ",history)
    assert(history>=2)
    save_run()
    load_run()
    assert(axis(0)[1]==Vector2(985,142))
    await shot("diagonal")
    legacy_fixture()
    layout_click(Vector2(360,206))
    assert(extras.size()==1)
    activate("pier")
    var picks=root_points()
    for owner in [0,1]:
        for w in picks:
            if w.owner==owner:
                pier_click(w.root+w.step)
                break
    print("T1 T2 ",wings.size())
    assert(wings.size()==2)
    await shot("two_halls")
    legacy_fixture()
    chosen=9
    spacing=2
    layout_click(Vector2(720,570))
    activate("pier")
    assert(root_points().size()>0)
    await shot("radial_edit")
    activate("layout")
    await shot("handles")
    var center=pivot(buildings()[0])
    var pt0=arm_pos(buildings()[0],0)
    var down=InputEventMouseButton.new()
    down.button_index=MOUSE_BUTTON_LEFT
    down.position=pt0
    down.pressed=true
    game_input(down)
    assert(gesture==0 and tool=="geometry")
    var motion=InputEventMouseMotion.new()
    motion.position=center+Vector2.from_angle(deg_to_rad(-192))*102
    game_input(motion)
    down.position=motion.position
    down.pressed=false
    game_input(down)
    assert(arm_pos(focus(),0).distance_to(pt0)>12 and rays(focus())[1]==-147)
    gesture=10
    twist(center+Vector2(130,25))
    gesture=11
    twist(Vector2(902,828))
    gesture=-1
    await shot("geometry")
    finish_edit()
    print("EDIT ",angles," ",branches," ",lengths," ",slot_list().size())
    assert(slot_list().size()>15)
    for i in slot_list():place_gate(i)
    legacy_ready_fixture()
    await shot("expanded")
    assert(not second and not flanked and primary)
    save_run()
    load_run()
    assert(slot_list().size()>15)
    legacy_fixture()
    plan_roads()
    place_gate(0)
    place_gate(1)
    activate("pier")
    pier_click(Vector2(438,555))
    assert(wings.size()==1 and wings[0].owner==-1)
    var extra_id=wings[0].id*100
    assert(not gates.has(extra_id))
    place_gate(extra_id)
    commit(subdivide(Vector2(1056,416),Vector2(1152,416)))
    commit(subdivide(Vector2(1152,416),Vector2(1152,464)))
    assert(gates.has(extra_id) and slot_free(0)<100)
    for k in [0,1]:planes.append({"id":k+10,"g":k,"phase":"unload","r":0})
    assert(slot_free(0)==extra_id)
    planes.append({"id":12,"g":extra_id,"phase":"unload","r":0})
    assert(slot_free(0)==REMOTE)
    var spawned=new_plane(0)
    assert(spawned and planes[-1].g==REMOTE)
    var jet=planes[-1]
    planes=[jet]
    for j in 2000:
        tick(jet,.05)
        if jet.phase=="shuttle":break
    assert(jet.phase=="shuttle" and pax==0)
    tick(jet,10)
    assert(pax==0)
    tool=""
    await shot("overflow")
    tick(jet,10.1)
    assert(pax==jet.passengers)
    cooldown[0]=0.0
    for j in 2000:
        if planes.is_empty():break
        tick(jet,.05)
    assert(planes.is_empty())
    print("OVERFLOW PASS ",pax)
    activate("pier")
    pier_click(Vector2(438,555))
    assert(transfer_delay(extra_id)==20)
    await shot("bus_select")
    test_click(Vector2(976,145))
    assert(transfer_delay(extra_id)==8)
    await shot("satellite")
    save_run()
    load_run()
    assert(transfer_delay(extra_id)==8)
    activate("pier")
    down.position=Vector2(655,570)
    down.pressed=true
    game_input(down)
    down.position=Vector2(438,555)
    down.pressed=false
    game_input(down)
    assert(transfer_delay(extra_id)==0 and satellite(wings[0].id).is_empty())
    await shot("joined")
    activate("mono_service")
    assert(transfer_delay(extra_id)==0)
    unbuild(Vector2(552,561))
    assert(transfer_delay(extra_id)==20)
    legacy_fixture()
    chosen=9
    layout_click(Vector2(720,570))
    activate("bridge")
    await shot("before_manual")
    for j in 5:
        var bb=buildings()[0]
        var u=(arm_pos(bb,j)-pivot(bb)).normalized()
        press(pivot(bb)+u*80+u.orthogonal()*22)
    print("MANUAL ",manual.size()," ",gates.size())
    assert(manual.size()>=4)
    save_run()
    load_run()
    assert(manual.size()>=4 and gates.size()>=4)
    await shot("custom_gates")
    test_click(Vector2(954,830))
    assert(tool=="geometry" and not relocating)
    var fixed_pos=focus().p
    var fixed_size=span(focus())
    await shot("upgrade_only")
    test_drag(camera()*fixed_pos,camera()*fixed_pos+Vector2(80,40))
    test_click(Vector2(928,828))
    assert(focus().p==fixed_pos and span(focus())==fixed_size)
    test_click(Vector2(62,60))
    await shot("toolbar059")
    test_click(Vector2(247,60))
    assert(relocating)
    await shot("before_size")
    test_click(Vector2(928,828))
    gesture=-1
    await shot("edit_size")
    test_click(Vector2(1360,60))
    assert(span(buildings()[0])>1.8)
    activate("bridge")
    for j in 5:
        var bb=buildings()[0]
        var u=(arm_pos(bb,j)-pivot(bb)).normalized()
        for side in [-1,1]:
            for along in [89,115,141,167]:
                test_click(pivot(bb)+u*along+u.orthogonal()*side*21)
        test_click(arm_pos(bb,j)+u*23)
    print("DENSE ",gates.size()," manual ",manual.size())
    assert(gates.size()>27)
    legacy_ready_fixture()
    await shot("dense")
    for n in 1100:test_step(.05)
    assert(history>0)
    legacy_fixture()
    activate("metro")
    tier=1
    var testp=Vector2(360,660)
    rail_press(testp)
    rail_press(border_port(3))
    rail_release(testp)
    assert(exchanges().is_empty())
    rail_press(border_port(0))
    rail_release(border_port(7))
    assert(tracks.size()==1)
    tier=2
    rail_press(testp)
    assert(exchanges().is_empty())
    rail_press(border_port(5))
    rail_release(testp)
    assert(exchanges().size()==1)
    rail_press(border_port(0))
    rail_release(border_port(7))
    assert(tracks.size()==2)
    rail_press(Vector2(720,570))
    assert(rail_nodes.size()==3)
    rail_press(border_port(1))
    rail_release(Vector2(720,570))
    assert(tracks.size()==3)
    activate("confirm")
    activate("hub")
    hub_press(Vector2(720,570))
    activate("metro")
    tier=2
    rail_press(Vector2(720,570))
    assert(rail_nodes.size()==3 and tracks.size()==3)
    print("METRO ",rail_nodes.size()," ",tracks.size()," ",exchanges())
    await shot("metro")
    activate("confirm")
    save_run()
    load_run()
    assert(exchanges().size()==1 and tracks.size()==3)
    activate("rail")
    tier=1
    rail_press(Vector2(342,660))
    rail_press(border_port(3))
    rail_release(Vector2(342,660))
    rail_press(Vector2(1008,690))
    rail_press(border_port(7))
    rail_release(Vector2(1008,690))
    await shot("rail")
    activate("confirm")
    print("TRAINS ",rail_nodes.size()," ",tracks.size())
    assert(rail_nodes.size()==5)
    activate("metro")
    tier=1
    rail_remove=true
    rail_press(border_port(3))
    assert(exchanges().is_empty())
    activate("cancel")
    assert(exchanges().size()==1)
    for m in 3:
        mode=m
        legacy_fixture()
        place_gate(0)
        place_gate(1)
        for goal in [300,500,1000,3000,6000,100000]:
            history=goal-1
            reward()
            settle_test()
            if goal==300:
                await shot("upgrade_offer")
                test_click(Vector2(954,830))
                await shot("upgrade_review")
                test_click(Vector2(1360,60))
                assert(renew==2 and stages.get(0)==1)
            else:
                activate("geometry")
                assert(tool=="geometry")
                activate("apply_edit")
        print("UPGRADE ",mode," ",international()," ",span(buildings()[0]))
        assert(international())
        await shot("modern")
        var pos=road_paths["0o"][10]
        var pressed_road=road_press(pos)
        assert(pressed_road)
        _process(.4)
        road_move(pos+Vector2(30,19))
        end_road()
        assert(not roads.is_empty())
    mode=3
    set_site(0)
    legacy_fixture()
    activate("bridge")
    await shot("five_preview")
    for i in [0,1,90,91,92]:test_click(slot_pos(i))
    assert(gates.size()==5)
    legacy_ready_fixture()
    for j in 1000:test_step(.05)
    assert(history>0)
    await shot("five")
    legacy_fixture()
    activate("layout")
    chosen=0
    layout_click(Vector2(720,570))
    activate("pier")
    await shot("free_pier")
    test_drag(Vector2(692,558),Vector2(575,461))
    test_drag(Vector2(748,558),Vector2(865,461))
    assert(wings.size()==2)
    activate("layout")
    move_view(MID,.6)
    await shot("map_wide")
    test_click(Vector2(1210,151))
    test_click(camera()*Vector2(720,570))
    test_click(camera()*Vector2(720,990))
    print("MIRROR ",extras," ",wings.size()," ",angles)
    assert(extras.size()==1 and wings.size()==4 and extras[0].p.y>900)
    tool=""
    move_view(MID,1.3,Vector2(0,-206))
    await shot("paired")
    var pos2=camera()*Vector2(720,570)
    var anchor=world_pos(pos2)
    move_view(pos2,1.5)
    assert(world_pos(pos2).distance_to(anchor)<.1)
    save_run()
    load_run()
    assert(extras.size()==1 and wings.size()==4)
    for m in 4:
        mode=m
        legacy_fixture()
        gates={0:0}
        cooldown[0]=50
        planes=[{"phase":"unload","g":0,"remain":100,"id":1,"block":0.0,"r":0,"p":Vector2(400,500)},
            {"phase":"out","g":1,"path":[],"id":2,"block":0.0,"r":0,"p":Vector2(300,300),"size":0}]
        for j in 130:traffic_tick(.05)
        assert(not lose and block_count==0)
        for j in 4:
            var pos=Vector2(250-j*30,300)
            planes.append({"phase":"out","g":2+j,"id":3+j,"path":[Vector2(300,300)],"block":0.0,"r":0,"p":pos+Vector2(20,0),"size":0,"dir":0.0})
        gates[9]=0
        for j in 99:traffic_tick(.05)
        assert(block_count==0 and not lose)
        for j in 3:traffic_tick(.05)
        assert(block_count==4 and not lose)
        var separate=planes.slice(1,5).duplicate(true)
        for a in separate:
            a.id+=100
            a.p.y+=200
            if not a.path.is_empty():a.path[0].y+=200
            planes.append(a)
        for j in 101:traffic_tick(.05)
        assert(block_count==4 and not lose)
        planes.resize(6)
        for j in 2:
            var extra=planes[-1].duplicate(true)
            extra.id+=1
            extra.p.x-=30
            planes.append(extra)
        for j in 101:traffic_tick(.05)
        assert(block_count==6)
        assert(lose==(m<2))
        print("JAM RULE OK ",m)
    mode=0
    begin()
    layout_click(Vector2(720,570))
    history=300
    hall_tokens=2
    layout_click(Vector2(850,570))
    assert(buildings().size()==1)
    layout_click(Vector2(864,570))
    assert(buildings().size()==2 and concourses.size()==1)
    activate("shape9")
    layout_click(Vector2(1130,570))
    assert(designs[3][0]==9)
    print("CONTACT AND STAR OK")
    mode=3
    begin()
    chosen=4
    layout_click(Vector2(720,570))
    activate("relocate")
    var xhall=focus()
    var target_x=Vector2(555,475)
    test_drag(arm_pos(xhall,0),target_x)
    assert(arm_pos(xhall,0).distance_to(target_x)<1 and arm_length(xhall,1)==101)
    activate("apply_edit")
    save_run()
    load_run()
    assert(arm_pos(buildings()[0],0).distance_to(target_x)<1)
    print("X ARM OK")
    mode=0
    begin()
    history=299
    reward()
    for key in ["claim","right","right","left","right"]:accept_gift(key)
    assert(gifts.is_empty() and pad_tokens==58 and renew==3 and depot_tokens==4 and permits==1 and length_tokens==3)
    for j in 4:
        activate("depot")
        support_click(Vector2(380+j*150,440))
    assert(depots().size()==4 and depot_tokens==0)
    save_run()
    load_run()
    assert(depots().size()==4 and depot_pos(-4)==Vector2(830,440))
    print("HANGARS OK")
    begin()
    layout_click(Vector2(720,570))
    hall_tokens=1
    layout_click(Vector2(968,570))
    link_stock=120
    assert(build_corridor(Vector2(784,570),Vector2(904,570)) and link_stock==0)
    assert(taxi_snap(Vector2(786.72,449.1))==Vector2(786.72,449.1))
    print("LINK OK")
    mode=3
    begin()
    layout_click(Vector2(720,570))
    join_pier(Vector2(720,570),Vector2(720,458))
    activate("relocate")
    test_drag(Vector2(720,458),Vector2(810,430))
    assert(wing_node(wings[0],1).distance_to(Vector2(810,430))<1)
    activate("discard")
    assert(wing_node(wings[0],1)==Vector2(720,458))
    activate("taxi")
    zoom_level=2.15
    view_angle=.43
    eye=Vector2(719,522)
    var cursor_a=Vector2(608.25,399.75)
    var cursor_b=Vector2(843.4,427.1)
    test_drag(cursor_a,cursor_b)
    assert((camera()*segments[0][0]).distance_to(cursor_a)<.01)
    assert((camera()*segments[-1][1]).distance_to(cursor_b)<.01)
    print("PRECISE TAXI OK")
    mode=0
    begin()
    activate("strip")
    runway_drag(Vector2(360,320))
    finish_strip(Vector2(1080,320))
    length_tokens=2
    activate("runway")
    activate("extend")
    test_click(Vector2(720,320))
    assert(selected_strip==0 and length_tokens==2)
    test_click(Vector2(1260,320))
    assert(axis(0)[1].x==1260 and length_tokens==1)
    test_click(Vector2(1440,320))
    assert(axis(0)[1].x==1440 and length_tokens==0)
    assert(extension[0][0]==360)
    print("CLICK EXTENSION OK")
    mode=0
    begin()
    hall_tokens=2
    layout_click(Vector2(570,570))
    layout_click(Vector2(870,570))
    piers=2
    join_pier(Vector2(570,570),Vector2(570,425))
    join_pier(Vector2(870,570),Vector2(870,425))
    assert(wings.size()==2 and red_roof(wings[0].owner) and red_roof(wings[1].owner))
    renew=1
    activate("geometry")
    finish_edit()
    assert(not red_roof(wings[0].owner) and red_roof(wings[1].owner))
    await shot("two_roofs")
    test_rush()
    home()
    print("CHECK COMPLETE")
    get_tree().quit()

func pick_object(p):
    active_arm=-1
    for other in buildings():
        if p.distance_to(pivot(other))<16/zoom_level and other.id!=editing:
            lane_selection=[]
            picked=[]
            editing=other.id
            move_anchor=p-other.p
            gesture=12
            return
    turn_offset=0.0
    var active=object_center()
    if active!=Vector2.INF and p.distance_to(object_handle())<26/zoom_level:
        turn_offset=(p-active).angle()
        gesture=21
        return
    object_angle=-PI/2-view_angle
    if not lane_selection.is_empty() and p.distance_to(lane_handle())<26/zoom_level:
        var c=lane_selection[1]
        var group=lane_selection[0]
        picked=["turn_lane",group,c,(p-c).angle(),segments.slice(group[0],group[0]+group[1],1,true),lane_angle]
        gesture=20
        blocked=false
        return
    var had_lane=not lane_selection.is_empty()
    lane_selection=[]
    picked=[]
    blocked=false
    var b=focus()
    if active==Vector2.INF and not had_lane and not b.is_empty() and p.distance_to(pivot(b)+Vector2.from_angle(angles.get(editing,0.0))*maxf(radius_of(b),78/zoom_level))<26/zoom_level:
        gesture=10
        turn_offset=wrapf((p-pivot(b)).angle()-angles.get(editing,0.0),-PI,PI)
        return
    for w in wings:
        if p.distance_to(wing_node(w,w.n))<maxf(12,16/zoom_level):
            picked=["tip",w]
            gesture=20
            return
    for hall1 in buildings():
        if hubs.has(hall1.id) and p.distance_to(hub_point(hall1))<19:
            picked=["hub",hall1]
            gesture=20
            return
        if design(hall1)[0] in [4,9]:
            var arm=arm_at(hall1,p,true)
            if arm>=0:
                editing=hall1.id
                active_arm=arm
                gesture=arm
                return
        for part in panels(hall1):
            if Geometry2D.is_point_in_polygon(p,part):
                editing=hall1.id
                move_anchor=p-hall1.p
                gesture=12
                return
    gesture=20
    for w in wings:
        for j in w.n:
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p,wing_node(w,j),wing_node(w,j+1)))<14:
                picked=["wing",w,p-w.root]
                return
    for k in gates:
        if slot_pos(k).distance_to(p)<15:
            picked=["gate",k]
            return
    for j in pads.size():
        if Rect2(pads[j]-Vector2(25,27),Vector2(50,54)).has_point(bay_pose(j).affine_inverse()*p):
            picked=["pad",j,p-pads[j]]
            return
    for id in depots():
        if Rect2(depot_pos(id)-Vector2(54,29),Vector2(108,58)).has_point(bay_pose(id).affine_inverse()*p):
            picked=["depot",id,p-depot_pos(id)]
            return
    for s in rail_nodes:
        if s.p.distance_to(p)<23:
            picked=["rail",s]
            return
    for j in [1,2]:
        if transit[j] and sitepos[j].distance_to(p)<35:
            picked=["port",j]
            return
    for r in axes.size():
        if not strip_on(r):continue
        var ab=axis(r)
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p,ab[0],ab[1]))<24:
            picked=["axis",r,p-ab[0]]
            return
    for j in segments.size():
        var ab=segments[j]
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p,ab[0],ab[1]))<12:
            var group=[j,1]
            for entry in undo:
                if j>=entry[0] and j<entry[0]+entry[1]:group=entry
            lane_selection=[group,lane_center(group)]
            lane_angle=-PI*.5-view_angle
            picked=["lane",group,p]
            return
    gesture=-1
    if road_press(p):
        previous_pause=true
        bending=true

func reposition(p):
    blocked=true
    if picked.is_empty() or not WORLD.grow(-20).has_point(p):return
    var item=picked[1]
    match picked[0]:
        "tip","wing":
            var w=item
            var nodes=wing_path(w)
            if picked[0]=="tip":
                if nodes[-2].distance_to(p)<24:return
                nodes[-1]=p
            else:
                var target=p-picked[2]
                if w.owner>=0 and not w.has("link_from"):
                    var best=55.0
                    var snap_root=null
                    for e in roof_edges():
                        if e[0]!=w.owner:continue
                        var pt1=Geometry2D.get_closest_point_to_segment(target,e[2],e[3])
                        if pt1.distance_to(target)<best:
                            best=pt1.distance_to(target)
                            snap_root=pt1
                    if snap_root!=null:target=snap_root
                for i in nodes.size():nodes[i]+=target-w.root
            w.root=nodes[0]
            w.nodes=nodes.slice(1)
            w.step=nodes[-1]-nodes[-2]
            w.offset=w.step.normalized()*39
            w.free=true
        "gate":
            var size=gates[item]
            gates.erase(item)
            var prop=bridge_proposal(p)
            gates[item]=size
            if prop.is_empty():return
            manual[item]=prop.data
        "pad":pads[item]=p-picked[2]
        "depot":
            if item==-1:depot=p-picked[2]
            else:more_depots[item]=p-picked[2]
        "rail":
            item.p=p
        "hub":hub_offsets[item.id]=pose(item).affine_inverse()*p-frontage(item)
        "port":
            var previous=plan
            plan=item
            var dest=locate(p)
            var valid=dest!=Vector2.ZERO
            plan=previous
            if not valid:return
            sitepos[item]=dest
        "turn_lane":
            var c=picked[2]
            if p.distance_to(c)*zoom_level<12:return
            var turn=(p-c).angle()-picked[3]
            var changed=[]
            for ab in picked[4]:
                var a=c+(ab[0]-c).rotated(turn)
                var b=c+(ab[1]-c).rotated(turn)
                if not WORLD.has_point(a) or not WORLD.has_point(b):return
                changed.append([a,b])
            for i in changed.size():segments[item[0]+i]=changed[i]
            taxi_lines.clear()
            lane_angle=picked[5]+turn
        "lane":
            var delta=p-picked[2]
            for j in range(item[0],mini(segments.size(),item[0]+item[1])):
                for point in segments[j]:
                    if not WORLD.has_point(point+delta):return
            for j in range(item[0],mini(segments.size(),item[0]+item[1])):
                segments[j]=[segments[j][0]+delta,segments[j][1]+delta]
            picked[2]=p
            taxi_lines.clear()
            lane_selection[1]+=delta
        "axis":
            var ab=axis(item)
            var a=p-picked[2]
            var b=a+ab[1]-ab[0]
            if not WORLD.has_point(a) or not WORLD.has_point(b):return
            axes[item]=[a,b]
    blocked=false
    if picked[0] not in ["lane","turn_lane"]:refresh_slots()

var turn_offset=0.0
var object_angle=0.0
var active_arm=-1
var accessory_angles={}

func object_center():
    if not relocating or picked.is_empty():return Vector2.INF
    var item=picked[1]
    match picked[0]:
        "pad":return pads[item]
        "depot":return depot_pos(item)
        "axis":return axis(item)[0].lerp(axis(item)[1],.5)
        "wing","tip":return item.root
        "gate":return roots.get(item,slot_pos(item)+Vector2(0,46))
        "rail":return item.p
        "hub":return hub_point(item)
        "port":return sitepos[item]
    return Vector2.INF

func object_handle():
    return object_center()+Vector2.from_angle(object_angle)*82/zoom_level

func transform_object(turn,delta):
    var center=object_center()
    if center==Vector2.INF or not WORLD.has_point(center+delta):return
    var item=picked[1]
    object_angle+=turn
    match picked[0]:
        "pad","depot":
            var key=item if picked[0]=="depot" else stand_count-pads.size()+item
            bay_angles[key]=wrapf(bay_angles.get(key,0.0)+turn,-PI,PI)
            if key>=0:pads[item]+=delta
            elif key==-1:depot+=delta
            else:more_depots[key]+=delta
        "axis":
            var ab=axis(item)
            var a=center+delta+(ab[0]-center).rotated(turn)
            var b=center+delta+(ab[1]-center).rotated(turn)
            if WORLD.has_point(a) and WORLD.has_point(b):axes[item]=[a,b]
        "wing","tip":
            var path=wing_path(item)
            for j in path.size():path[j]=center+delta+(path[j]-center).rotated(turn)
            item.root=path[0]
            item.nodes=path.slice(1)
            item.step=item.step.rotated(turn)
            item.offset=item.get("offset",Vector2(42*item.side,-8)).rotated(turn)
            item.free=true
        "gate":
            var tip=center+(slot_pos(item)-center).rotated(turn)+delta
            var closest=edge_near(center+delta,80)
            if closest.is_empty():return
            var v=closest[3]-closest[2]
            var base=Geometry2D.get_closest_point_to_segment(center+delta,closest[2],closest[3])
            manual[item]={"id":closest[0],"segment":closest[1],"u":base.distance_to(closest[2])/maxf(1,v.length()),"a":v.angle_to(tip-base),"len":clampf(base.distance_to(tip),18,65)}
        "rail":
            item.p+=delta
            item.spin=item.get("spin",0.0)+turn
        "hub":
            var key="hub"+str(item.id)
            accessory_angles[key]=accessory_angles.get(key,0.0)+turn
            hub_offsets[item.id]=pose(item).affine_inverse()*(center+delta)-frontage(item)
        "port":
            var key="port"+str(item)
            accessory_angles[key]=accessory_angles.get(key,0.0)+turn
            if delta!=Vector2.ZERO:
                var step=INF
                var dest=sitepos[item]
                for entry in coasts[str(site)]:
                    var diff=pt(entry)-sitepos[item]
                    if diff.dot(delta)>0 and diff.length()<step:
                        dest=pt(entry)
                        step=diff.length()
                sitepos[item]=dest
    base_dirty=true
    if picked[0] in ["wing","tip","gate"]:refresh_slots()

func object_shortcut(e):
    if not (e is InputEventKey and e.pressed and e.ctrl_pressed and editable()):return false
    var vectors={KEY_LEFT:Vector2.LEFT,KEY_UP:Vector2.UP,KEY_RIGHT:Vector2.RIGHT,KEY_DOWN:Vector2.DOWN}
    if not vectors.has(e.keycode):return false
    if tool=="geometry" and not relocating:return true
    if not relocating:
        start_edit(true)
        pick_object(world_pos(pointer))
        gesture=-1
        end_road()
    var delta=vectors[e.keycode].rotated(-view_angle)*4.0 if e.shift_pressed else Vector2.ZERO
    var turn=0.0 if e.shift_pressed else deg_to_rad(-5 if e.keycode in [KEY_LEFT,KEY_UP] else 5)
    if not lane_selection.is_empty():
        var group=lane_selection[0]
        var c=lane_selection[1]
        var changes=[]
        for i in range(group[0],group[0]+group[1]):
            var ab=[]
            for v in segments[i]:
                var next=c+delta+(v-c).rotated(turn)
                if not WORLD.has_point(next):return true
                ab.append(next)
            changes.append(ab)
        for i in changes.size():segments[group[0]+i]=changes[i]
        lane_selection[1]+=delta
        lane_angle+=turn
        taxi_lines.clear()
    elif object_center()!=Vector2.INF:
        transform_object(turn,delta)
    elif not focus().is_empty():
        var b=focus()
        if active_arm>=0 and active_arm<rays(b).size():
            gesture=active_arm
            twist(pivot(b)+(arm_pos(b,active_arm)-pivot(b)).rotated(turn)+delta)
        elif e.shift_pressed:
            move_anchor=Vector2.ZERO
            move_hall(b,b.p+delta)
        else:
            gesture=10
            turn_offset=0.0
            twist(pivot(b)+Vector2.from_angle(angles.get(b.id,0.0)+turn)*radius_of(b))
    gesture=-1
    queue_redraw()
    return true


var touch_key=""
var touch_build=false
var touch_invalid=false
var touch_left_panel=false
var touch_anchor=Vector2.INF
var touch_rest=Vector2.INF
var rest_since=0
var old_tool=""
var old_choice=-1
var old_corridor=false
var old_spacing=0
var old_taxi=false
var old_mirror=false
var old_hub=0
var old_pause=false

func touch_map_drag_only(pos):
    if not drag_controls():return false
    if not editable() or tool not in ["layout","pad","depot","bridge","hub","pier","strip","taxi"]:return false
    if tool=="layout" and mirror_pick:return false
    if tool=="pier" and not sat_at(world_pos(pos)).is_empty():return false
    for h in hits:
        if pos.distance_to(h[0])<=h[1]:return false
    for a in areas:
        if a[0].has_point(pos):return false
    return true

func clear_touch_build():
    if touch_build:
        sketch=[]
        edit_strip=-1
        pier_origin=Vector2.INF
        draw_path=[]
        taxi_samples=[]
        drag=false
        tool=old_tool
        chosen=old_choice
        corridor=old_corridor
        spacing=old_spacing
        straight_taxi=old_taxi
        mirror_pick=old_mirror
        hub_kind=old_hub
        gate_reach=old_gate_reach
        paused=old_pause
    touch_key=""
    touch_build=false
    touch_invalid=false
    touch_left_panel=false
    touch_anchor=Vector2.INF
    touch_rest=Vector2.INF

func check_touch_hold():
    if touch_key=="" or touch_invalid or fingers.size()!=1:return
    var now=Time.get_ticks_msec()
    if not touch_build:
        if now-touch_time<500:
            queue_redraw()
            return
        old_tool=tool
        old_choice=chosen
        old_corridor=corridor
        old_spacing=spacing
        old_taxi=straight_taxi
        old_mirror=mirror_pick
        old_hub=hub_kind
        old_gate_reach=gate_reach
        old_pause=paused
        var key=touch_key
        if key.begins_with("shape"):
            if not hall_credit() or (mode!=3 and history<300):
                touch_invalid=true
                cue("warn")
                return
            tool="layout"
            chosen=int(key.right(1))
            mirror_pick=false
        elif key.begins_with("reach"):
            gate_reach=int(key.right(1))
        elif key.begins_with("hut"):
            hub_kind=int(key.right(1))
        elif key.begins_with("space"):
            spacing=int(key.right(1))
            if tool=="pier":corridor=false
        elif key=="corridor":
            corridor=true
        elif key in ["free_taxi","straight_taxi"]:
            straight_taxi=key=="straight_taxi"
        else:
            var action="strip" if key=="parallel" else key
            if tool!=action:activate(action)
            if tool!=action:
                touch_invalid=true
                return
        strip_start=Vector2.INF
        touch_build=true
        paused=true
        cue("ping")
        pointer=touch_start
        hover=world_pos(pointer)
        queue_redraw()
    elif touch_left_panel and touch_anchor==Vector2.INF and tool in ["taxi","strip","pier"] and touch_rest!=Vector2.INF and now-rest_since>=260:
        if tool=="pier" and edge_near(hover,48).is_empty():return
        touch_anchor=hover
        if tool=="pier":pier_origin=hover
        if tool=="taxi":
            drag_from=taxi_snap(hover)
            taxi_samples=[drag_from]
        cue("ping")
        queue_redraw()

func drag_preview(pos):
    pointer=pos
    hover=world_pos(pos)
    touch_left_panel=pos.distance_to(touch_start)>44 and pos.y>90 and pos.y<BOTTOM-46
    if not touch_left_panel:
        touch_rest=Vector2.INF
        return
    if touch_rest==Vector2.INF or pos.distance_to(touch_rest)>14:
        touch_rest=pos
        rest_since=Time.get_ticks_msec()
    if tool in ["strip","taxi"] and touch_anchor==Vector2.INF:
        queue_redraw()
        return
    if tool=="pier" and touch_anchor==Vector2.INF and corridor:
        var edge=edge_near(hover,45)
        if not edge.is_empty():
            touch_anchor=Geometry2D.get_closest_point_to_segment(hover,edge[2],edge[3])
            pier_origin=touch_anchor
    if tool=="strip":
        if sketch.is_empty():
            edit_strip=axes.size()
            for j in axes.size():
                if not strip_on(j):
                    edit_strip=j
                    break
        sketch=[touch_anchor,hover,false] if hover.distance_to(touch_anchor)>3 else []
        if not sketch.is_empty():sketch[1]=strip_tip(hover)
    if tool=="taxi":
        draw_path=taxi_stroke(hover) if hover.distance_to(touch_anchor)>6 else []
    queue_redraw()

func drop_build(pos):
    drag_preview(pos)
    if not touch_left_panel:return
    for h in hits:
        if pos.distance_to(h[0])<=h[1]:return
    if tool in ["strip","taxi"]:
        if touch_anchor==Vector2.INF or touch_anchor.distance_to(hover)<8:
            if tool=="strip":
                strip_start=hover
                old_tool="strip"
                old_pause=true
                cue("ping")
            elif tool=="taxi":
                old_tool="taxi"
                old_pause=true
            return
        if tool=="strip" and sketch.is_empty():return
    match tool:
        "layout":layout_click(hover)
        "bridge":bridge_click(hover)
        "pad","depot":support_click(hover.snapped(Vector2(6,6)))
        "hub":hub_press(hover)
        "pier":
            if touch_anchor!=Vector2.INF and hover.distance_to(touch_anchor)>24:
                if corridor:cue("link" if build_corridor(touch_anchor,hover) else "warn")
                else:join_pier(touch_anchor,hover)
            elif not corridor:pier_click(hover)
            else:cue("warn")
        "strip":finish_strip(sketch[1])
        "taxi":
            if not commit(draw_path):cue("warn")
    touch_build=false
    sketch=[]
    draw_path=[]
    taxi_samples=[]
    pier_origin=Vector2.INF
    base_dirty=true

func touch_construction(e):
    if e is InputEventScreenTouch and e.pressed:
        if not fingers.is_empty():
            clear_touch_build()
            return false
        if not editable() or tool=="geometry" or pinching:return false
        for h in hits:
            if e.position.distance_to(h[0])>h[1]:continue
            var k=h[2]
            if k in ["pad","depot","bridge","strip","parallel","taxi","straight_taxi","free_taxi","corridor","hub"] or k.begins_with("shape") or k.begins_with("hut") or k.begins_with("reach") or (k.begins_with("space") and tool=="pier") or (k=="layout" and mode!=3 and history<300):
                touch_key=k
            break
        return false
    if touch_key=="" or not fingers.has(e.index):return false
    if e is InputEventScreenTouch and e.canceled:
        cancel_pointer()
        return true
    check_touch_hold()
    if e is InputEventScreenDrag:
        fingers[e.index]=e.position
        if not touch_build and not touch_invalid and touch_key in ["pad","depot","bridge","layout"] and touch_start.distance_to(e.position)>12:
            touch_time-=500
            check_touch_hold()
        if touch_build:drag_preview(e.position)
        elif touch_start.distance_to(e.position)>22:touch_invalid=true
        return true
    if not e.pressed:
        fingers.erase(e.index)
        var tapped=not touch_build and not touch_invalid and touch_start.distance_to(e.position)<22
        if touch_build and touch_left_panel:drop_build(e.position)
        elif touch_build and e.position.distance_to(touch_start)<22:
            old_tool=tool
            old_choice=chosen
            old_corridor=corridor
            old_spacing=spacing
            old_taxi=straight_taxi
            old_gate_reach=gate_reach
            old_hub=hub_kind
            old_pause=true
        clear_touch_build()
        if tapped:
            touch_mouse(touch_start,true)
            touch_mouse(e.position,false)
        queue_redraw()
    return true
