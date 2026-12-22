const fs = require('fs')
const decoder = require('./meshopt/meshopt_decoder.js')
function unpack(path) {
  const b = fs.readFileSync(path)
  const length = b.readUInt32LE(12)
  const doc = JSON.parse(b.subarray(20,20+length).toString())
  const ext = 'EXT_meshopt_compression'
  if (!doc.extensionsUsed?.includes(ext)) return
  const bin = b.subarray(28+length)
  const parts = []
  let offset = 0
  for (const v of doc.bufferViews) {
    const src = v.extensions?.[ext]
    let out
    if (src) {
      if(src.buffer || src.count*src.byteStride !== v.byteLength) throw Error(path)
      out = Buffer.alloc(v.byteLength)
      const start = src.byteOffset || 0
      decoder.decodeGltfBuffer(out,src.count,src.byteStride,bin.subarray(start,start+src.byteLength),src.mode,src.filter)
      delete v.extensions[ext]
      if (!Object.keys(v.extensions).length) delete v.extensions
    } else {
      if(v.buffer) throw Error(path)
      out = bin.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength)
    }
    v.buffer = 0
    v.byteOffset = offset
    parts.push(out,Buffer.alloc((4-out.length%4)%4))
    offset += out.length + parts.at(-1).length
  }
  doc.buffers = [{byteLength:offset}]
  for(const field of ['extensionsUsed','extensionsRequired']) {
    doc[field] = (doc[field]||[]).filter(x=>x!==ext)
    if(!doc[field].length) delete doc[field]
  }
  const json = Buffer.from(JSON.stringify(doc))
  const pad = Buffer.alloc((4-json.length%4)%4,32)
  const h = Buffer.from(b.subarray(0,20))
  const t = Buffer.from(b.subarray(20+length,28+length))
  h.writeUInt32LE(28+json.length+pad.length+offset,8)
  h.writeUInt32LE(json.length+pad.length,12)
  t.writeUInt32LE(offset,0)
  fs.writeFileSync(path+'.tmp',Buffer.concat([h,json,pad,t,...parts]))
  fs.renameSync(path+'.tmp',path)
  console.log(path,doc.animations?.length,offset)
}
async function run(){
  await decoder.ready
  for(const dir of ['assets/wildlife/ambient','assets/wildlife/prehistoric','assets/characters/enemies']) {
    for(const f of fs.readdirSync(dir)) if(f.endsWith('.glb')) unpack(dir+'/'+f)
  }
}
module.exports=run
if(require.main===module) run().catch(e=>{console.error(e);process.exitCode=1})
