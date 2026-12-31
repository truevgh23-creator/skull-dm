// Run from the repository root with Node 24 and ffmpeg after replacing either source PNG.
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { zstdCompressSync } from 'node:zlib'
import { strict as assert } from 'node:assert'

const source = 'assets/perks/Armory.png'
const png = readFileSync(source)
assert.equal(png.readUInt32BE(16), 2 * png.readUInt32BE(20))
const original = execFileSync('ffmpeg', [
  '-v', 'error', '-i', source, '-vf', 'scale=576:288:flags=lanczos',
  '-frames:v', '1', '-pix_fmt', 'rgba', '-f', 'rawvideo', 'pipe:1'
])
assert.equal(original.length, 576 * 288 * 4)
// Append the two pairs of supplemental shields as one row of four cells.
const extra = execFileSync('ffmpeg', [
  '-v', 'error', '-i', 'assets/perks/Training.png', '-vf', 'scale=288:288:flags=lanczos',
  '-frames:v', '1', '-pix_fmt', 'rgba', '-f', 'rawvideo', 'pipe:1'
])
const stride = 288 * 4
assert.equal(extra.length, 288 * stride)
const rows = [original]
for (let y = 0; y < 144; y++) {
  for (const row of [y, y + 144]) rows.push(extra.subarray(row * stride, (row + 1) * stride))
}
const pixels = Buffer.concat(rows)
const packed = zstdCompressSync(pixels).toString('base64')
const target = 'src/client/PerkPixels.txt'
if (process.argv.includes('--check')) {
  assert.equal(readFileSync(target, 'utf8').trim(), packed)
} else {
  writeFileSync(target, packed + '\n')
}
console.log('Perk atlas packed', packed.length, 'bytes')
