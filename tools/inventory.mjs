// Run with Node 24 --experimental-transform-types and WASD_ASSET_TOOLS set to game-assets/src.
import {stat,readFile,writeFile} from 'node:fs/promises'
import {join,resolve} from 'node:path'
import {pathToFileURL} from 'node:url'
import {createHash} from 'node:crypto'
const project=resolve(process.argv[2] || '.')
const base=process.env.WASD_ASSET_TOOLS
const {scanProject}=await import(pathToFileURL(join(base,'scan.ts')))
const {ModelCosts,MODEL_COST_LIMITS}=await import(pathToFileURL(join(base,'model-cost.ts')))
const signal=new AbortController().signal
const catalog=await scanProject(project,project,{maxAssets:10000,maxFolders:1000},signal)
if(catalog.unreadable||catalog.truncated)throw new Error('Incomplete inventory')
const costs=new ModelCosts(MODEL_COST_LIMITS)
const verified=[]
for(const a of catalog.assets.filter(entry=>entry.path.endsWith('.glb'))){
 const path=join(project,a.path)
 const file=await stat(path)
 const counts=await costs.cost({path,decoder:a.format.decoder,size:file.size,mtimeMs:file.mtimeMs,root:project,maxBytes:64000000},signal)
 const data=await readFile(path)
 const doc=JSON.parse(data.toString('utf8',20,20+data.readUInt32LE(12)))
 const model={path:a.path,bytes:file.size,sha256:createHash('sha256').update(data).digest('hex'),clips:doc.animations?.length||0,bones:doc.skins?.[0]?.joints.length||0,meshes:doc.meshes?.length||0,referencedFiles:counts.named}
 if(a.path.startsWith('art/people/')&&model.bones!==55)throw new Error('Rig '+a.path)
 verified.push(model)
}
console.log('WASD inventory',verified.length,'GLB files with',verified.reduce((sum,m)=>sum+m.clips,0),'clips')
await writeFile(join(project,'source/catalog.json'),JSON.stringify(verified,null,2)+'\n')
