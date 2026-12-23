extends SceneTree
# Run with Godot --headless --path Game --script ../Tools/bake_ember.gd
# Keep the three independent seamless noise channels used by ember.gdshader.
func _initialize():
 var f=FastNoiseLite.new()
 f.frequency=.036
 f.fractal_octaves=5
 f.seed=301
 var image=Image.create(256,256,false,Image.FORMAT_RGB8)
 for i in 3:
  f.seed+=385
  var layer=f.get_seamless_image(256,256,false,false,.2)
  for y in 256:
   for x in 256:
    var c=image.get_pixel(x,y)
    c[i]=layer.get_pixel(x,y).r
    image.set_pixel(x,y,c)
 quit(image.save_png("res://art/ember_noise.png"))
