function newFirebird(){
 // Reuse the game's wheels and inventory art beneath a new split-wing airframe.
 const p=aircraft(1),{gear,jets,pods}=p.userData
 p.userData.body.removeFromParent()
 const body=group(p)
 const ice=mat(0xffffff,{map:tex(512,512,(c,w,h)=>{
   c.fillStyle='#cedde7';c.fillRect(0,0,w,h)
   for(let i=0;i<5;i++)path(c,[[0,64+i*99],[169,64+i*99],[240,19+i*99],[512,19+i*99]],'#2536569a',false,1)
   for(let i=0;i<3;i++)path(c,[[60+i*172,0],[60+i*172,195],[102+i*172,254],[102+i*172,512]],'#4c638387')
   for(let i=0;i<14;i++){c.fillStyle='#ffffff41';c.fillRect(0,i*36,512,1)}
 })})
 const blue=mat(0x142039),gold=mat(0xf9a534,{metalness:.35}),glass=mat(0x163850,{metalness:.65,roughness:.1}),neon=flat(0x62f6ff)
 loft(body,ice,[[-10.9,.02,.02],[-8,.61,.37],[-6,.89,.64],[-2,1.45,.81],[1,1.68,.84],[4,1.54,.74],[8,.65,.35],[9.6,.02,.02]],.7)
 loft(body,blue,[[-7.18,.12,.15,.42],[-5,.84,.56,.58],[-3,.79,.63,.65],[1,.53,.49,.7],[6,.02,.02,.39]])
 loft(body,glass,[[-6.96,.04,.04,.6],[-5.6,.61,.52,.75],[-4.4,.71,.65,.86],[-3,.61,.6,.82],[-1.2,.015,.015,1.12]],1)
 for(let s of [-1,1]){
  const a=group(body);a.scale.x=s
  plate(a,ice,[[.45,-7.8],[2,-4.2],[4,-2],[9.7,3.25],[9.15,4.2],[5.3,2.45],[3.4,3.6],[5.2,6.75],[4.68,7.32],[.53,5.6]],.098)
  plate(a,blue,[[.65,-6],[2.4,-2.9],[8.6,3.52],[4.4,1.8],[2.3,4.4],[1.2,3.8]],.111)
  plate(a,gold,[[2.1,-3.7],[8.95,2.86],[9.52,3.9],[7.3,2.17]],.13)
  plate(a,neon,[[7.53,2.48],[9.33,3.6],[9.18,3.98]],.142)
  plate(a,gold,[[1.85,2.4],[4.94,6.8],[4.55,7.04],[1.85,4.55]],.135)
  loft(a,blue,[[-3,.02,.02,0,1.24],[-1.5,.84,.59,0,1.28],[3,.78,.72,0,1.24],[7.85,.55,.51,0,.91]],.6)
  loft(a,ice,[[-3.3,.035,.025,.08,1.34],[-1,.57,.55,.22,1.48],[3,.61,.63,.23,1.39],[6.8,.54,.3,.27,1]],.65)
  let fin=group(a,1.25,.12,0);fin.rotation.z=-.88
  plate(fin,blue,[[0,1.6],[3.64,6.43],[3.48,7.61],[0,5.94]],.087,true)
  plate(fin,gold,[[.23,2.16],[3.61,6.52],[3.52,7.04]],.092,true)
  plate(fin,neon,[[1.25,5.5],[3.11,6.9],[2.55,6.76]],.095,true)
  rod(a,neon,V(1.74,.54,1.44),V(1.46,.49,4.3),.03)
 }
 gear.visible=false;pods.visible=false
 let scene=new T.Scene(),sun=new T.DirectionalLight(0xffeee6,3.1)
 sun.position.set(-3,10,5);scene.add(p,sun,new T.HemisphereLight(0xeaffff,0x889fc8,1.8))
 const cam=new T.OrthographicCamera(-12,12,6,-6,.1,100)
 cam.position.set(-24,15,-11);cam.lookAt(0,0,-.45);cam.rotateZ(.19)
 const renderer=new T.WebGLRenderer({alpha:true,antialias:true})
 renderer.setSize(320,160);renderer.render(scene,cam)
 const thumbnail=renderer.domElement.toDataURL()
 p.removeFromParent()
 return {p,thumbnail}
}
