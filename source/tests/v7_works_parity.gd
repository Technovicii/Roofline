extends SceneTree
## Run this same external test against V6.4 and V7 Beta. Hash only authored
## gameplay data and body slots, never identity, Node paths or render batches.
const Roof:=preload("res://game/escape/roof.gd")
const Route:=preload("res://game/escape/route.gd")

func _initialize() -> void:
	_audit.call_deferred()

func _audit() -> void:
	var runner:=Roof.new()
	var dummy:=StandardMaterial3D.new()
	runner.init([dummy,dummy,dummy,dummy,dummy],BoxMesh.new())
	root.add_child(runner)
	var fingerprint:=HashingContext.new()
	fingerprint.start(HashingContext.HASH_SHA256)
	var count:=0
	var active:=0
	for code in [387602,720391,284419,966040]:
		for gale in [false,true]:
			for n in 128:
				var plan:=Route.make(code,n,gale)
				runner.fill(plan,-32.*(n%12),code)
				var slots:Array=[]
				for col in runner.slots:
					slots.append([col.transform,col.disabled,col.shape.size])
					active+=0 if col.disabled else 1
				var tags:Array=[]
				for i in runner.labels:
					var label:=runner.tags[i]
					tags.append([label.position,label.text,label.pixel_size,label.modulate])
				var entry:=[code,n,gale,plan,runner.transform,runner.collision_layer,runner.collision_mask,runner.bodies,slots,tags]
				fingerprint.update(var_to_bytes(entry))
				count+=1
	runner.free()
	print("WORKS_F9_CHECKSUM cells=",count," active=",active," sha256=",fingerprint.finish().hex_encode())
	quit(0)
