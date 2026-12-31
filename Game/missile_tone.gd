extends AudioStreamPlayer
# Original headset-style cues. Keep them separate from the gun and alarm player.
enum { QUIET, SEEKING, READY }
const RATE=24000
var phase=QUIET
var seeking
var ready_tone

func _ready():
 seeking=synthesize(false)
 ready_tone=synthesize(true)

func synthesize(locked):
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=RATE
 wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
 # Play the confirmation attack once, then repeat a full second. All partials
 # complete an integer number of cycles across the loop, including the wobble.
 wave.loop_begin=RATE>>1
 wave.loop_end=wave.loop_begin+RATE
 var samples=PackedByteArray()
 # Pad the read-ahead at the loop boundary for interpolating mixers.
 samples.resize((wave.loop_end+8)*2)
 for i in wave.loop_end+8:
  var t=float(i)/RATE
  var u=t*TAU
  var v
  if locked:
   # Brief upward catch into a bright, stable tone. Ease back for long holds.
   var catch=pow(maxf(0.,1.-t/.085),2.)*TAU*8.
   var carrier=796.*u+catch+.24*sin(52.*u)+.085*sin(6.*u)
   var ring=sin(carrier)+.28*sin(2.*carrier)+.15*sin(3.*carrier)+.22*sin(398.*u)
   v=ring*(.94+.06*cos(52.*u))*(.147+.113*(1.-smoothstep(.14,.49,t)))
  else:
   # A rougher, pulsed growl accelerates with the actual lock bar.
   var carrier=364.*u+1.1*sin(38.*u)+.65*sin(8.*u)
   var pulse=.10+.90*smoothstep(-.62,.52,cos(5.*u))
   v=(sin(carrier)+.42*sin(2.*carrier)+.21*sin(3.*carrier))*pulse*.138
  samples.encode_s16(2*i,roundi(32767.*v*smoothstep(0.,.008,t)))
 wave.data=samples
 return wave

func silence():
 if phase!=QUIET:
  stop()
  phase=QUIET

func sync_cue(enabled,p,enemy,threshold,warning):
 if not enabled or not p or not enemy or p.hp<=0 or enemy.hp<=0 or not p.armed or p.missiles<=0 or p.cooldown>0. or p.release>0. or p.lock_time<=0.:
  silence()
  return
 var next=READY if p.lock_time>=threshold else SEEKING
 pitch_scale=1. if next==READY else lerpf(.83,1.31,p.lock_time/threshold)
 volume_db=-6. if warning else 0.
 if phase!=next:
  phase=next
  stream=ready_tone if next==READY else seeking
  play()
