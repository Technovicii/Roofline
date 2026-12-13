extends SceneTree
## Yanhui contact print. This is a studio view of the live in-engine assets, not gameplay.
const C = preload("res://game/v6_cast.gd")
const F = preload("res://assets/ui-font.otf")
const TW := 640
const TH := 480
const CAST := [
	["xuyao","许遥","声音记录者","54aba9",-0.28,0.07],
	["linran","林苒","社区应急志愿者","d46e47",0.25,-0.02],
	["shenheng","沈衡","迁居工程总协调官","7197be",-0.34,0.03],
	["aqi","阿栖","七号楼女孩","d7913d",0.02,0.085],
	["gubo","顾伯","旧车站退休广播员","a88657",-0.34,-0.02],
	["florist","花婆婆","回湾旧城花市","a16d87",-0.11,0.045],
	["boss","早餐老板","回湾旧城","d96c4e",-0.21,0.04],
	["zhou","小周","都市跑酷团","6c9a9b",0.30,0.06],
	["worker","海边工人","南栈","be7a41",-0.51,0.057],
	["father","阿栖父亲","七号楼住户","87996c",0.47,-0.01],
	["mother","母亲","风暴撤离居民","9584b2",0.26,-0.08],
]
const NAV := Color("071522")
const INK := Color("0e1f2d")
const W := Color("f6f2e8")
const A := Color("f7b76d")
const B := Color("9eccc9")
var sheet:SubViewport
var cards: Array[ImageTexture] = []
var layers:Array[GradientTexture2D]=[]

var cv:Node2D
func _initialize(): run.call_deferred()

func frame(sz:Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size=sz
	v.own_world_3d=true
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	v.msaa_3d=Viewport.MSAA_4X
	v.transparent_bg=true
	root.add_child(v)
	return v

func lamp(v:SubViewport,e:float,h:String,p:Vector3):
	var l:=DirectionalLight3D.new()
	l.light_energy=e
	l.light_color=Color(h)
	l.rotation_degrees=p
	v.add_child(l)

func photograph(i:int):
	var details:Array=CAST[i]
	var tone:=Color(details[3])
	var image:=frame(Vector2i(TW*2,TH*2))
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("071522")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("dce8f0")
	env.environment.ambient_light_energy=.68
	env.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_exposure=.97
	env.environment.tonemap_white=1.33
	image.add_child(env)
	lamp(image,1.64,"ffedd5",Vector3(-33,142,0))
	lamp(image,0.44,"e1edff",Vector3(-12,221,0))
	lamp(image,2.06,tone.lightened(.46).to_html(false),Vector3(-31,-48,0))
	var cam:=Camera3D.new()
	image.add_child(cam)
	var who:=C.make(details[0])
	image.add_child(who)
	who.set_process(false)
	who.rotation.y=details[4]
	var head:=who.find_child(details[0]+"_Head",true,false) as Node3D
	head.rotation.y=-details[4]*.43
	head.rotation.z=details[5]
	var v:float=who.get("height_m")
	var hs:float = [.69,.61,.74,.70,.77,.74,.82,.66,.71,.68,.82][i]
	var off:float = [.201,.201,.228,.166,.173,.187,.203,.213,.26,.23,.201][i]
	var target:=Vector3(hs*off,v-hs*.412,0)
	cam.fov=27.0
	cam.near=.08
	cam.position=target+Vector3(0,hs*.15, -hs/.4802)
	cam.look_at(target)
	await process_frame
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var img:=image.get_texture().get_image()
	img.resize(TW,TH,Image.INTERPOLATE_LANCZOS)
	cards.append(ImageTexture.create_from_image(img))
	image.free()

func bar(x:float,y:float,w:float,h:float,c:Color):
	cv.draw_rect(Rect2(x,y,w,h),c)

func words(t:String,x:float,y:float,px:int,c:Color):
	cv.draw_string(F,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,c)

func info():
	bar(0,0,TW,TH,NAV)
	for j in 21:
		var pts:=PackedVector2Array()
		for n in 86:
			var t:=n/85.
			pts.append(Vector2(TW*t,102+11*j+47*sin(-t*5.2+j*.061)+32*sin(t*7.2-.66)+19*cos(t*14.7+.08*j)))
		cv.draw_polyline(pts,Color(.24,.5,.61,.088+.033*j),1.15,true)
	bar(46,45,6,22,A)
	words("越脊   /   ROOFLINE",67,65,23,W)
	words("V6",548,65,25,A)
	words("逆风之城",43,214,82,W)
	words("雁 回 市  ·  人 物 志",48,285,35,A)
	bar(48,385,537,1,Color("32505e"))
	words("YANHUI",48,430,19,B)
	words("STORY   /   11",439,430,19,B)

func compose():
	bar(0,0,TW*4,TH*3,NAV)
	info()
	for i in CAST.size():
		var actor:Array=CAST[i]
		var tone:=Color(actor[3])
		var col:=(i+1)%4
		var row:=floori((i+1)/4.)
		cv.draw_set_transform(Vector2(col*TW,row*TH))
		var g:=GradientTexture2D.new()
		g.width=TW
		g.height=TH
		g.fill=GradientTexture2D.FILL_RADIAL
		g.fill_from=Vector2(.734,.36)
		g.fill_to=Vector2(-.075,.83)
		g.gradient=Gradient.new()
		g.gradient.set_color(0,tone.lightened(.11))
		g.gradient.set_color(1,INK)
		g.gradient.add_point(.62,INK.lerp(tone,.32))
		layers.append(g)
		cv.draw_texture(g,Vector2.ZERO)
		# Fine horizon and registration line.
		cv.draw_line(Vector2(0,172),Vector2(TW,172),Color(1,1,1,.053),1.)
		cv.draw_line(Vector2(0,183),Vector2(TW,183),Color(1,1,1,.075),1.)
		cv.draw_texture(cards[i],Vector2.ZERO)
		var gg:=GradientTexture2D.new()
		gg.width=TW
		gg.height=TH
		gg.fill_from=Vector2(0,.95)
		gg.fill_to=Vector2(.70,.4)
		gg.gradient=Gradient.new()
		gg.gradient.set_color(0,Color("071522f9"))
		gg.gradient.set_color(1,Color("07152200"))
		gg.gradient.add_point(.5,Color("07152269"))
		layers.append(gg)
		cv.draw_texture(gg,Vector2.ZERO)
		words("%02d"%[i+1],39,59,24,tone.lightened(.62))
		bar(87,49,52,2,tone.lightened(.29))
		words(actor[1],36,381,49 if actor[1].length()<=3 else 44,W)
		words(actor[2],39,425,23,tone.lightened(.73))
	cv.draw_set_transform(Vector2.ZERO)
	for j in [1,2,3]:bar(TW*j-2,0,4,TH*3,NAV)
	for j in [1,2]:bar(0,TH*j-2,TW*4,4,NAV)

func run():
	for i in CAST.size():
		await photograph(i)
	sheet=frame(Vector2i(TW*4,TH*3))
	sheet.transparent_bg=false
	cv=Node2D.new()
	sheet.add_child(cv)
	cv.draw.connect(compose)
	cv.queue_redraw()
	await process_frame
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var args:=OS.get_cmdline_user_args()
	var out:=args[0] if args.size() else "user://Yanhui-Cast.jpg"
	var img:=sheet.get_texture().get_image()
	var error:=img.save_jpg(out,.96)
	print("CAST STUDIO ",img.get_size()," ",out," ",error)
	sheet.free()
	quit(0 if error==OK else 1)
