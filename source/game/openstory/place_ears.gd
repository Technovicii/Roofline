extends AudioStreamPlayer3D
## Near-field ambience, distinct from objective sounds. The emitter shares
## the scene's real listener, never follows the camera, and stops off-site.
const NOTES := [
	["west-timber",Vector3(-171.,-.28,-65.6),23.,-11.],
	["seven-berth",Vector3(9.,-.55,52.),26.,-10.],
	["service-vent",Vector3(-35.92,6.17,15.77),18.,-14.],
]
const DETAILS := [
	["salt-rill",Vector3(113.6,.74,55.2),17.,-16.],
	["pump-beat",Vector3(8.94,2.35,-26.95),18.,-17.],
	["rain-eaves",Vector3(157.1,2.6,-16.5),17.,-16.],
]
var area := -1
var slot := 0
var nearby := false
var covered := false
var close_gain := -12.
var _load_attempted := false

func _ready() -> void:
	bus = &"Master"
	name = "StreetAcousticDetail"
	unit_size = 5.5
	max_polyphony = 1
	volume_db = -65.
	attenuation_filter_cutoff_hz = 7900.
	attenuation_filter_db = -10.

func select_town(id: int) -> void:
	area = id if id>=0 and id<NOTES.size() else -1
	nearby = false
	covered = false
	_load_attempted = false
	volume_db = -65.
	if playing: stop()
	stream = null
	slot = 0
	if area<0: return
	_set_source(0)

func _set_source(index: int) -> void:
	slot = index
	nearby = false
	covered = false
	_load_attempted = false
	stream = null
	var cue: Array = NOTES[area] if slot==0 else DETAILS[area]
	global_position = cue[1]
	max_distance = cue[2]
	close_gain = cue[3]

func listen(walker: CharacterBody3D, ear: Vector3) -> void:
	if area<0 or not is_instance_valid(walker) or not walker.is_inside_tree(): return
	var next: int = slot
	var quality := INF
	for index in 2:
		var cue: Array = NOTES[area] if index==0 else DETAILS[area]
		var headroom: float = float(cue[2])+(1.2 if index==slot and nearby else -.7)
		var distance: float = ear.distance_to(cue[1])
		if distance>headroom: continue
		var relative := distance/float(cue[2])-(.09 if index==slot and nearby else 0.)
		if relative<quality:
			quality=relative
			next=index
	if next!=slot:
		if playing: # Finish fading before changing location; never teleport a sound.
			nearby=false
			return
		_set_source(next)
	var delta := global_position-ear
	var reach := max_distance + (1.2 if nearby else -.7)
	nearby = delta.length_squared()<=reach*reach
	if not nearby: return
	# Stop short of touching the authored rail, water surface or vent grille
	# itself. Real solid geometry between it and the runner still muffles it.
	var ray := PhysicsRayQueryParameters3D.create(ear,global_position-delta.normalized()*.65,1,[walker.get_rid()])
	covered = delta.length_squared()>1.2 and not walker.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	if playing: return
	if not stream:
		if _load_attempted: return
		_load_attempted = true
		var note: Array = NOTES[area] if slot==0 else DETAILS[area]
		var resource := "res://assets/v64/places/%s.ogg"%str(note[0])
		if not ResourceLoader.exists(resource): return
		var clip := load(resource) as AudioStreamOggVorbis
		if not clip: return
		var copy := clip.duplicate() as AudioStreamOggVorbis
		copy.loop = true
		stream = copy
	volume_db = -65.
	play(.7+float(area)*1.4+float(slot)*1.1)

func mix(dt: float, live: bool) -> void:
	if not playing: return
	var target := close_gain-(10. if covered else 0.)-(8. if not live else 0.) if nearby else -65.
	volume_db = lerpf(volume_db,target,1.-exp(-dt*4.))
	if not nearby and volume_db<-62.: stop()
