// Run from the repository root with Node 24 and ffmpeg after replacing the 4x2 PNG.
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { zstdCompressSync } from 'node:zlib'
import { strict as assert } from 'node:assert'

const source = 'assets/perks/Armory.png'
const png = readFileSync(source)
assert.equal(png.readUInt32BE(16), 2 * png.readUInt32BE(20))
const pixels = execFileSync('ffmpeg', [
  '-v', 'error', '-i', source, '-vf', 'scale=576:288:flags=lanczos',
  '-frames:v', '1', '-pix_fmt', 'rgba', '-f', 'rawvideo', 'pipe:1'
])
assert.equal(pixels.length, 576 * 288 * 4)
const packed = zstdCompressSync(pixels).toString('base64')
const target = 'src/client/PerkPixels.txt'
if (process.argv.includes('--check')) {
  assert.equal(readFileSync(target, 'utf8').trim(), packed)
} else {
  writeFileSync(target, packed + '\n')
}
console.log('Perk atlas packed', packed.length, 'bytes')
