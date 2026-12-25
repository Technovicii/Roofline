extends "res://tests/v64_pilot.gd"
## Use a fresh user-data directory when running local fixtures.
## Production F5, one settled start per site and ordinary input thereafter.
## Optional VISTA_SHOTS folder: render pairs in a single simulation frame.
## Off -> on -> off must not move the runner, camera, or menu settings.
const LOC:=[
	[Vector3(71.,20.,-106.7),Vector3(.49,0.,-1.),.055],
	[Vector3(117.,19.,-116.),Vector3(-.68,0.,-1.),-.16],
	[Vector3(-69.83,0.,101.5),Vector3.LEFT,-.017]]
var v
var owner
var folder:=""

func _initialize():run.call_deferred()

func owner_state()->Array:
	var a=owner
	var e=a.environment
	var c=a.cinema
	var trace:Array=[a.preset,a.chapter_profile,a.sun.basis,a.sun.light_color,a.sun.light_energy,a.sun.shadow_opacity,
		a.bounce.basis,a.bounce.visible,a.bounce.light_color,a.bounce.light_energy]
	for k in ["sky","ambient_light_color","ambient_light_energy","fog_mode","fog_enabled","fog_density","fog_depth_begin","fog_depth_curve","fog_depth_end",
		"fog_light_color","fog_light_energy","fog_sun_scatter","fog_aerial_perspective","tonemap_exposure",
		"tonemap_white","adjustment_contrast","adjustment_saturation"]:trace.append(e.get(k))
	trace.append(e.sky.sky_material)
	trace.append(e.sky.radiance_size)
	for m in [c.specks,c.glass,c.mist]:
		for k in m.shader.get_shader_uniform_list():
			if k.type!=TYPE_OBJECT:trace.append(m.get_shader_parameter(k.name))
	return trace

func different(a:Array,b:Array)->Array:
	var indexes:=[]
	for x in a.size():
		if a[x]!=b[x]:
			# Node3D can orthonormalize the host bounce when restoring it.
			if typeof(a[x])==TYPE_BASIS and typeof(b[x])==TYPE_BASIS:
				var delta:float=maxf(a[x].x.distance_to(b[x].x),maxf(a[x].y.distance_to(b[x].y),a[x].z.distance_to(b[x].z)))
				if delta<.000001:continue
			indexes.append([x,a[x],b[x]])
	return indexes

func profile(level:int,still:bool):
	game.settings.options.quality=level
	game.settings.options.reduced_motion=still
	game.settings._apply("quality")
	game.settings._apply("reduced_motion")
	await ticks(21)

# Independence test, not a second call to _relight(): compare against the
# original district negative and the host's pre-story chapter tables.
func old_look(i:int):
	var g:Dictionary=v.STOCK[i]
	var env:Environment=owner.environment
	var c=owner.cinema
	var legacy:int=owner.chapter_profile
	var lean:bool=owner._low_spec
	check(not v.is_film_active() and v._grade==g,"original district")
	check(env.sky.sky_material==v._sky_mat and
		env.sky.radiance_size==(Sky.RADIANCE_SIZE_32 if lean else Sky.RADIANCE_SIZE_128),"old sky budget")
	check(v._sky_mat.get_shader_parameter("plate")==v.ROLL[i] and
		is_equal_approx(v._sky_mat.get_shader_parameter("bias"),g.gain),"original panorama")
	check(v._water.get_shader_parameter("shallows")==v._tint(g.shoal),"ungraded shallows")
	for mat in [v._sky_mat,v._water,v._mountain]:
		check(mat.get_shader_parameter("key")==v._tint(g.key) and mat.get_shader_parameter("economy")==lean,"old key")
		# The optional shader branch defaults to false on the fallback path.
		for item in mat.shader.get_shader_uniform_list():
			if item.name=="film_stock":
				check(not mat.get_shader_parameter("film_stock"),"no optional grade")
	for mat in [v._sky_mat,v._water]:
		check(mat.get_shader_parameter("zenith")==v._tint(g.sky) and mat.get_shader_parameter("stratus")==v._tint(g.cloud),"old sky tones")
	check(v._mountain.get_shader_parameter("haze")==v._tint(g.fog) and
		v._water.get_shader_parameter("trough")==v._tint(g.water),"old cliff and sea")
	check(v._water.get_shader_parameter("still")==owner._quiet and
		v._wind.get_shader_parameter("still")==owner._quiet,"still water and wind")
	check(owner.sun.light_color==Color(g.key) and
		is_equal_approx(owner.sun.light_energy,g.key_e) and
		is_equal_approx(owner.sun.light_specular,g.key_s),"old lamp")
	check(owner.bounce.light_color==Color(g.shade) and
		is_equal_approx(owner.bounce.light_energy,g.fill) and
		owner.bounce.visible!=lean,"old fill")
	check(is_equal_approx(owner.sun.shadow_opacity,.83 if i==2 else .91),"old shadow")
	var ambient:Color=Color(g.ambient).lerp(Color.WHITE,.185) if lean else Color(g.ambient)
	check(env.ambient_light_color.is_equal_approx(ambient),"ambient restored")
	check(is_equal_approx(env.ambient_light_energy,g.amb+(.51 if lean else .0)) and
		is_equal_approx(env.tonemap_exposure,g.exposure+(.025 if lean else .0)) and
		is_equal_approx(env.tonemap_white,g.white),"old exposure")
	check(is_equal_approx(env.adjustment_saturation,g.sat) and
		is_equal_approx(env.adjustment_contrast,.994 if lean else g.contrast),"old contrast")
	check(env.fog_light_color==Color(g.fog) and
		is_equal_approx(env.fog_light_energy,g.fog_e) and
		is_equal_approx(env.fog_depth_begin,15.) and
		is_equal_approx(env.fog_depth_end,425. if i==0 else 458.) and
		is_equal_approx(env.fog_depth_curve,1.17),"old depth")
	check(env.fog_enabled and env.fog_mode==(Environment.FOG_MODE_EXPONENTIAL if i==1 else Environment.FOG_MODE_DEPTH),"original fog type")
	check(is_equal_approx(env.fog_density,.00245 if i==1 else (.82 if lean else .86)),"original fog density")
	check(is_equal_approx(env.fog_sun_scatter,0. if lean else .057) and
		is_equal_approx(env.fog_aerial_perspective,0. if lean else .145),"old fog")
	check(is_equal_approx(c.glass.get_shader_parameter("scatter"),c.GAIN[legacy]*(.63 if owner._quiet else 1.)) and
		c.glass.get_shader_parameter("scatter_color")==v._tint(c.COLOR[legacy]),"old lens")
	if c.drift.visible:
		var a:Array=c.AIR[legacy]
		check(c.specks.get_shader_parameter("family")==a[0] and
			c.specks.get_shader_parameter("wind")==a[5] and
			c.specks.get_shader_parameter("hue")==v._tint(a[2]),"old weather")
		check(is_equal_approx(c.specks.get_shader_parameter("radius"),a[3]) and
			is_equal_approx(c.specks.get_shader_parameter("density"),a[4]),"old particle shape")
		check(c.mist.get_shader_parameter("wind")==a[5] and
			c.mist.get_shader_parameter("hue")==v._tint(a[6]) and
			is_equal_approx(c.mist.get_shader_parameter("density"),a[7]),"old mist")

func axes(i:int):
	var c=owner.cinema
	var ray:Vector3=v._star
	var sky:Vector3=v._sky_mat.get_shader_parameter("star")
	var sea:Vector3=v._water.get_shader_parameter("star")
	var glass:Vector3=c.glass.get_shader_parameter("sun_direction")
	var air:Vector3=c.specks.get_shader_parameter("light")
	check(sky.distance_to(ray)<.0001 and sea.distance_to(ray)<.0001 and owner.sun.basis.z.distance_to(ray)<.0001,"plate, sea and lamp")
	check(air.distance_to(ray)<.0001 and glass.distance_to(ray)<.0001,"atmosphere and glass")
	check(is_equal_approx(float(c.glass.get_shader_parameter("scatter")),[.328,.376,0.][i]),"night lens")

func photo_pair(tag:String,active:bool):
	if folder.is_empty():return
	RenderingServer.force_draw(false)
	var pos:Vector3=p.position
	var aim:Transform3D=p.camera.global_transform
	var before:PackedByteArray
	var cur:Vector3=p.velocity
	var budget:Vector2i
	for k in [0,4,5]:
		v.set_film_enabled(k==4)
		check(v.is_film_active()==(k==4 and active),tag+" budget")
		RenderingServer.force_draw(false)
		var im:=root.get_texture().get_image()
		var geometry:=Vector2i(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		print("FILM_FRAME ",tag,k," quality=",game.settings.options.quality," still=",owner._quiet," at=",p.position," calls/primitives=",geometry," px=",im.get_size())
		check(not im.is_empty() and im.save_png(folder.path_join(tag+str(k)+".png"))==OK,"capture "+tag)
		if k==0:
			before=im.get_data()
			budget=geometry
		elif not active or k==5:
			check(before==im.get_data() and geometry==budget,"equal control "+tag)
	v.set_film_enabled(true)
	check(pos==p.position and cur==p.velocity and aim==p.camera.global_transform,"camera and velocity")

func follow(i:int):
	await ready_at(LOC[i][0],LOC[i][1])
	p.pitch=LOC[i][2]
	await ticks(14)
	key(KEY_SHIFT)
	key(KEY_W)
	await ticks(12)
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	check(p.velocity.length()>2.5 and p.is_on_floor(),"runner grounded")

func run():
	await launch_game()
	if opengl:folder=OS.get_environment("VISTA_SHOTS")
	if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
	owner=game.world
	await profile(2,false)
	var before=owner_state()
	var preferences:Dictionary=game.settings.options.duplicate(true)
	for i in 3:
		if not await visit(i):continue
		v=story.stage.vista
		await follow(i)
		check(v.is_film_active(),"fine boot")
		axes(i)
		var film=owner_state()
		var pos=p.position
		var eye=p.camera.global_transform
		v.set_film_enabled(false)
		old_look(i)
		var cold=owner_state()
		check(not v.is_film_active() and v._grade==v.STOCK[i],"bypass")
		for n in 4:
			v.set_film_enabled(true)
			check(different(film,owner_state()).is_empty(),"repeated on")
			v.set_film_enabled(false)
			check(different(cold,owner_state()).is_empty(),"repeated off")
		v.set_film_enabled(true)
		check(pos==p.position and eye==p.camera.global_transform,"hero and eye")
		photo_pair("city"+str(i),true)
		for state in [[2,true],[1,false],[0,false],[3,false],[3,true],[2,false]]:
			await profile(state[0],state[1])
			var allowed=state[0]==2 and not state[1]
			check(v.is_film_active()==allowed,"quality "+str(state))
			if allowed:
				axes(i)
			else:
				old_look(i)
				var fallback=owner_state()
				v.set_film_enabled(false)
				v.set_film_enabled(true)
				check(v._grade==v.STOCK[i] and different(fallback,owner_state()).is_empty(),"inactive equal "+str(state))
				if state in [[3,false],[0,false]] or (i==1 and state in [[2,true],[1,false]]):
					await follow(i)
					photo_pair(["smooth","medium","still","igpu"][state[0]]+str(i),false)
		# A scaled GL viewport explicitly opts out of depth readers.
		# Relighting must never turn them on behind the budget's back.
		var scaled:bool=owner.cinema._scaled_target
		owner.cinema.set_scaled_target(true)
		v.set_film_enabled(false)
		v.set_film_enabled(true)
		check(not owner.cinema.lens.visible and not owner.cinema.veil.visible,"scaled target respected")
		owner.cinema.set_scaled_target(scaled)
		game.settings.options.rain_particles=false
		game.settings._apply("rain_particles")
		await ticks(24)
		axes(i)
		check(not owner.cinema.drift.visible and not owner.cinema.veil.visible,"respect disabled particles")
		game.settings.options.rain_particles=true
		game.settings._apply("rain_particles")
		await ticks(24)
		axes(i)
		owner.set_low_spec(true)
		await ticks(24)
		check(not v.is_film_active() and v._economy,"forced economy")
		old_look(i)
		owner.set_low_spec(false)
		await ticks(24)
		check(v.is_film_active() and not v._economy,"forced economy released")
		axes(i)
	game._show_menu()
	await ticks(11)
	var diff=different(before,owner_state())
	if not diff.is_empty():print("EXIT ",diff)
	check(diff.is_empty(),"host restored")
	check(game.settings.options==preferences,"settings unchanged")
	await report("VISTA_FILM")
