extends SceneTree
# Source relief from the original two maps. Godot --headless --path Game
# --script "$PWD/Tools/base_relief.gd" -- --out_directory_path
const N=384
const STEP=80.
const WIDTH=N*STEP
func _initialize():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:quit(1);return
 for i in 2:
  var file=FileAccess.open(args[0].path_join("base%d.raw"%i),FileAccess.WRITE)
  if not file:quit(1);return
  file.store_buffer(generate(i).to_byte_array())
  file.close()
 quit()

func generate(which):
 var heights=PackedFloat32Array()
 var f=FastNoiseLite.new()
 f.seed=6743+which*7111
 f.frequency=.00044
 f.fractal_octaves=6
 f.fractal_gain=.53
 f.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 heights.resize(N*N)
 for j in N:
  for i in N:
   var x=(i-N*.5)*STEP
   var z=(j-N*.5)*STEP
   var ridge=absf(x-720*sin(z*.00044))
   var coast=absf(ridge-3570.-550.*sin(z*.00075))
   var hill=maxf(1.-coast/3450.,.54-absf(ridge-11000.)/5000.)
   var n=f.get_noise_2d(x,z)
   var h=hill*1090+n*1010-424.
   if which==1:h=h*1.37+215
   h=minf(h, maxf(-110.,(ridge-1090)*.73))
   h=minf(h,(WIDTH*.5-900.-maxf(absf(x),absf(z)))*.69)
   # The airfield occupies a low artificial island in the northern channel.
   var outside=maxf(absf(x)-286.,absf(z-9600.)-1170.)
   h=lerpf(minf(h,-40.),h,smoothstep(0.,490.,outside))
   heights[j*N+i]=h
 return heights
