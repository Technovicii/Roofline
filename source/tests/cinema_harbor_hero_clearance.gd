extends "res://tests/cinema_harbor_rack_projection.gd"
## Project the completely new façade into old F5 approach and roof
## ray probes, without using those visual meshes as collision.
func compare(rack:Node3D):
 super.compare(rack)
 var office:=story.stage.get_node_or_null("DistrictArt/NorthTidalOffice") as Node3D
 if not check(office!=null,"new North Quay geometry"):return
 for m in office.find_children("*","MeshInstance3D",true,false):
  var tr:Transform3D=m.global_transform
  intersects.append([(tr*m.get_aabb()).grow(.1),tr.affine_inverse(),m.mesh.generate_triangle_mesh(),m.name])
