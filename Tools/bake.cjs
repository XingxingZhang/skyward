// Offline art pipeline. The exported game has no browser or Three.js dependency.
const {chromium}=require('playwright'),sharp=require('sharp'),fs=require('fs'),path=require('path')
const src=path.resolve(__dirname,'../../Skyward/src'),out=path.resolve(__dirname,'../Game/art')
function pack({parts,mats},id){
 const gl={asset:{version:'2.0',generator:'Skyward Mesh Baker'},scene:0,scenes:[{nodes:[]}],nodes:[],meshes:[],materials:[],accessors:[],bufferViews:[],buffers:[],images:[],textures:[]}
 let bytes=[],size=0
 function add(b){
  let result=gl.bufferViews.push({buffer:0,byteOffset:size,byteLength:b.length})-1
  bytes.push(b);size+=b.length
  const pad=(4-size%4)%4
  bytes.push(Buffer.alloc(pad));size+=pad
  return result
 }
 function acc(a,n){
  const b=Buffer.from(new (n===1?Uint32Array:Float32Array)(a).buffer)
  let o={bufferView:add(b),componentType:n===1?5125:5126,count:a.length/n,type:n===1?'SCALAR':'VEC'+n}
  if(n===3){
   o.min=[Infinity,Infinity,Infinity];o.max=[-Infinity,-Infinity,-Infinity]
   a.forEach((x,i)=>{o.min[i%3]=Math.min(o.min[i%3],x);o.max[i%3]=Math.max(o.max[i%3],x)})
  }
  return gl.accessors.push(o)-1
 }
 for(let {color,map,r,m,lit} of mats){
  let pbr={baseColorFactor:[...color,1],metallicFactor:m,roughnessFactor:r}
  if(map){
   const idx=gl.images.push({bufferView:add(Buffer.from(map.split(',')[1],'base64')),mimeType:'image/png',name:'Paint'+id+'_'+gl.images.length})-1
   pbr.baseColorTexture={index:gl.textures.push({source:idx})-1}
  }
  gl.materials.push({name:'Finish'+gl.materials.length,pbrMetallicRoughness:pbr,doubleSided:true,...(lit?{emissiveFactor:color}:{})})
 }
 for(const [name,batches] of Object.entries(parts)){
  const primitives=Object.values(batches).map(o=>({attributes:{POSITION:acc(o.p,3),NORMAL:acc(o.n,3),TEXCOORD_0:acc(o.uv,2)},indices:acc(o.idx,1),material:o.mat}))
  let mesh=gl.meshes.push({name,primitives})-1
  gl.scenes[0].nodes.push(gl.nodes.push({name,mesh})-1)
 }
 gl.buffers.push({byteLength:size})
 let j=Buffer.from(JSON.stringify(gl))
 j=Buffer.concat([j,Buffer.alloc((4-j.length%4)%4,32)])
 let header=Buffer.from(new Uint32Array([0x46546c67,2,28+size+j.length,j.length,0x4e4f534a]).buffer)
 let bin=Buffer.from(new Uint32Array([size,0x004e4942]).buffer)
 fs.writeFileSync(path.join(out,'jet'+id+'.glb'),Buffer.concat([header,j,bin,...bytes]))
 console.log(id,Object.keys(parts).length,size)
}
;(async()=>{
 const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true})
 try{
 const page=await browser.newPage()
 for(let f of ['three.min.js','models.js','thumbs.js'])await page.addScriptTag({path:path.join(src,f)})
 await page.addScriptTag({path:path.join(__dirname,'firebird.js')})
 for(let i=process.argv.includes('--bonus')?8:0;i<9;i++){
  // Preserve the Blender airframes and thumbnails during a fleet rebuild.
  if((i<=4 || i===6 || i===7) && fs.existsSync(path.join(out,'jet'+i+'.glb')))continue
  const data=await page.evaluate(id=>{
   const bonus=id===8?newFirebird():null,plane=bonus?bonus.p:aircraft(id),{gear,jets,pods,sweep}=plane.userData
   plane.updateMatrixWorld(true)
   let refs=new Map([[gear,'Gear'],[jets,'Burn']])
   pods.children.forEach((o,i)=>refs.set(o,'Charm'+i))
   if(sweep)sweep.hinges.forEach((o,i)=>refs.set(o,'Swing'+i))
   let parts={},mats=[],keys=[]
   plane.traverse(o=>{
    if(!o.isMesh||o.material.isShaderMaterial)return
    let part='Body'
    for(let q=o;q;q=q.parent)if(refs.has(q))part=refs.get(q)
    const m=o.material
    let mat=keys.indexOf(m)
    if(mat<0){mat=keys.push(m)-1;mats.push({color:m.color.toArray(),map:m.map?.image.toDataURL(),r:m.roughness??.42,m:m.metalness??.18,lit:!!m.isMeshBasicMaterial})}
    const b=parts[part]??={}
    const output=b[mat]??={p:[],n:[],uv:[],idx:[],mat}
    const g=o.geometry.clone().applyMatrix4(o.matrixWorld),{position:p,normal:n,uv}=g.attributes
    g.computeBoundingBox()
    let center=g.boundingBox.getCenter(V()),score=0
    for(let j=0;j<p.count;j++)score+=V().fromBufferAttribute(p,j).sub(center).dot(V().fromBufferAttribute(n,j))
    let flip=score<0?-1:1
    let start=output.p.length/3
    for(let j=0;j<p.count;j++){
     output.p.push(p.getX(j),p.getY(j),p.getZ(j))
     let normal=V().fromBufferAttribute(n,j)
     if(normal.lengthSq()<.00001)normal.set(0,1,0)
     output.n.push(...normal.normalize().multiplyScalar(flip).toArray())
     output.uv.push(uv?uv.getX(j):0,uv?1-uv.getY(j):0)
    }
    for(let j=0;j<(g.index?g.index.count:p.count);j+=3){
     const rev=o.matrixWorld.determinant()*flip<0
     for(let k of (rev?[0,2,1]:[0,1,2]))output.idx.push(start+(g.index?g.index.getX(j+k):j+k))
    }
   })
   return {mats,parts,thumbnail:bonus?bonus.thumbnail:thumbs[id]}
  },i)
  pack(data,i)
  await sharp(Buffer.from(data.thumbnail.split(',')[1],'base64')).png().toFile(path.join(out,'thumb'+i+'.png'))
 }
 }finally{await browser.close()}
})()
