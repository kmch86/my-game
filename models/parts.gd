extends Node2D
# The web pck leaves out the large character meshes (see build_web/build.py).
# Fetch each one the first time it is shown, then put it at its res:// path so
# every load() keeps working. Editor, desktop and offline builds never fetch.
const KIT="res://models/kit/"
const HAIR="res://models/hair/"
const Notice=preload("res://models/loading_notice.gd")
var held={}
var busy=false
var failed=false
var done=0
var wanted=0
var active=[]
var game

static func available(path):
	return ResourceLoader.has_cached(path) or ResourceLoader.exists(path)

static func missing(account,tiles=false):
	return names(account,tiles).filter(func(path):return not available(path))

static func names(account,tiles=false):
	var tag=["Jin","Mina"][account.data.sex]
	var list=[HAIR+tag+".res",KIT+tag+"Art.res",KIT+tag+str(account.shape())+".res"]
	var style=account.appearance().get("hair",0)
	if style>0:list.append(HAIR+tag+str((style-1)/16)+".res")
	if tiles:list.append(HAIR+tag+"Tiles.res")
	return list

static func file_name(path):
	return path.trim_prefix("res://models/").replace("/","-")

# The web page starts downloading this list next visit, while the engine boots.
var remembered=[]
func remember(account):
	if not OS.has_feature("web"):return
	var list=names(account)
	if list==remembered:return
	remembered=list
	var saved=JSON.stringify(list.map(func(path):return file_name(path)))
	JavaScriptBridge.eval("try{localStorage.setItem('golmok:parts',JSON.stringify(%s))}catch(e){}"%saved)

# Bytes the page already downloaded, if they have arrived.
func early(path):
	if not OS.has_feature("web"):return false
	var key=file_name(path)
	var data=JavaScriptBridge.eval("window.golmokParts&&window.golmokParts['%s']||null"%key)
	if not data is PackedByteArray:return false
	JavaScriptBridge.eval("delete window.golmokParts['%s']"%key)
	return keep(path,data)

func fetch(list):
	busy=true
	failed=false
	done=0
	wanted=list.size()
	show()
	queue_redraw()
	for path in list:
		if early(path):
			done+=1
			continue
		var request=HTTPRequest.new()
		# The browser already unpacks compressed responses.
		request.accept_gzip=false
		request.timeout=90.
		add_child(request)
		active.append(request)
		request.request_completed.connect(_arrived.bind(path,request),CONNECT_ONE_SHOT)
		var url=str(JavaScriptBridge.eval("new URL('parts/',location.href).href"))
		if request.request(url+file_name(path))!=OK:
			_arrived(HTTPRequest.RESULT_CANT_CONNECT,0,[],PackedByteArray(),path,request)

func _arrived(result,code,_headers,body,path,request):
	active.erase(request)
	request.queue_free()
	if result==HTTPRequest.RESULT_SUCCESS and code==200 and keep(path,body):done+=1
	else:failed=true
	queue_redraw()

func keep(path,body):
	var temp="user://part-"+path.get_file()
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not file:return false
	file.store_buffer(body)
	file.close()
	var resource=ResourceLoader.load(temp,"",ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(temp)
	if not resource:return false
	resource.take_over_path(path)
	held[path]=resource
	return true

# Hiding (not just redrawing) reliably removes the overlay on the web build.
func close():
	busy=false
	failed=false
	hide()

func progress():
	var part=0.
	for request in active:
		var size=request.get_body_size()
		var got=request.get_downloaded_bytes()
		part+=clampf(got/float(size if size>0 else 2500000),0.,.95)
	return (done+part)/maxi(1,wanted)

func _process(_dt):
	if busy:queue_redraw()

func _draw():
	if busy and game:Notice.draw(self,game,progress(),failed)
