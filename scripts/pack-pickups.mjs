import {execFileSync} from 'node:child_process'
import {readFileSync,writeFileSync} from 'node:fs'
import {zstdCompressSync} from 'node:zlib'
import assert from 'node:assert/strict'

// Gutters in the original 1536 x 1024 illustration. Center each item independently.
const X=[18,325,620,901,1220,1520], Y=[48,349,665,985]
const cell=96, stride=cell*4
const out=Buffer.alloc(cell*cell*15*4)
for(let i=0;i<15;i++){
  const c=i%5, r=Math.floor(i/5)
  const crop=[X[c+1]-X[c],Y[r+1]-Y[r],X[c],Y[r]].join(':')
  const rgba=execFileSync('ffmpeg',['-v','error','-i','assets/perks/Pickups.png',
    '-vf','format=rgba,crop='+crop+',scale=88:88:force_original_aspect_ratio=decrease:flags=lanczos,pad=96:96:(ow-iw)/2:(oh-ih)/2:color=black@0',
    '-frames:v','1','-pix_fmt','rgba','-f','rawvideo','pipe:1'])
  assert.equal(rgba.length,cell*stride)
  let opaque=0
  for(let y=0;y<cell;y++){
    rgba.copy(out,((r*cell+y)*5+c)*stride,y*stride,(y+1)*stride)
    for(let x=0;x<cell;x++){
      const a=rgba[y*stride+x*4+3]
      if(x<3||y<3||x>=93||y>=93) assert.equal(a,0)
      if(a>127) opaque++
    }
  }
  assert(opaque>1000 && opaque<7000)
}
const encoded=zstdCompressSync(out).toString('base64')+'\n'
const dest='src/client/PickupPixels.txt'
if(process.argv.includes('--check')) assert.equal(readFileSync(dest,'utf8').trim(),encoded.trim())
else writeFileSync(dest,encoded)
console.log('15 pickup cells verified',encoded.length)
