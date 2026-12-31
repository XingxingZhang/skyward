extends RefCounted

# Use surface overrides so replays and other paint schemes keep the original mesh.
static func apply(jet,id):
 if id not in [1,2]:return
 var body=jet.get_node("Body")
 for i in body.mesh.get_surface_count():
  var base=body.mesh.surface_get_material(i)
  if not base:continue
  var finish
  if base.albedo_texture:
   var file=base.albedo_texture.resource_path.get_file()
   var prefix="jet%d_Paint%d_"%[id,id]
   if not file.begins_with(prefix):continue
   var slot=file.trim_prefix(prefix).get_basename().to_int()
   finish=base.duplicate()
   finish.albedo_texture=load("res://art/factory_%d_%d.png"%[id,slot])
   finish.albedo_color=Color.WHITE
   finish.metallic=.26
   finish.roughness=.51
  elif base.resource_name.begins_with("04 |"):
   finish=base.duplicate()
   finish.albedo_color=Color("8b969e")
  else:continue
  body.set_surface_override_material(i,finish)
