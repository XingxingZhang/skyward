const sharp=require('sharp'),fs=require('fs')
;(async()=>{
const root='Tools/Logs/departure_frames',files=fs.readdirSync(root).filter(f=>/^f\d{3}\.jpg$/.test(f)).sort()
const width=800,height=500,buf=[]
for(let f of files)buf.push(await sharp(root+'/'+f).resize(width,height).removeAlpha().raw().toBuffer())
const out='Previews/跑道起飞.webp'
await sharp(Buffer.concat(buf),{raw:{width,height:height*buf.length,pageHeight:height,channels:3}}).webp({loop:0,delay:files.map((_,i)=>65),quality:82,effort:2}).toFile(out)
let info=await sharp(out,{animated:true}).metadata()
console.log('Verified',info.pages,info.pageHeight)
if(info.pages!==files.length)throw Error('missing frames')
const cells=await Promise.all([9,80,110,126,140,192].map(async(f,i)=>({input:await sharp(out,{page:f}).resize(510).png().toBuffer(),left:i%2*510,top:Math.floor(i/2)*319})))
await sharp({create:{width:1020,height:957,channels:3,background:'#101722'}}).composite(cells).png().toFile('Tools/Logs/runway/tour.png')
})()

