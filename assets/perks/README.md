# Armory perk texture

`Armory.png` is the transparent source atlas generated with the built-in ImageGen tool. The index in `src/client/PerkArt.luau` maps each cell to a perk. Armory, its preview and the range share one 576 × 288 texture.

After replacing the PNG, run `node scripts/pack-perks.mjs` with Node 24 and FFmpeg and commit the updated `src/client/PerkPixels.txt` alongside the source. Normal Rojo builds use the packed texture directly. For a published experience, enable Mesh / Image APIs to display the editable texture.

## Generation prompt

A single production-ready game UI texture atlas, exactly 2:1 landscape, FOUR columns and TWO rows of equal square cells, on a transparent background. 8 isolated 3D inventory renders. Clean precise 4x2 regular grid, objects centered within their cells (x 12.5%,37.5%,62.5%,87.5%, y 25%,75%), each object fits within 84% of its cell and visually fills it. Absolutely no visible grid lines, no cards, no badge frames, no circles around items, no labels, no numbers or text, no watermark, no floor. Bold AAA stylized tactical shooter game loot icons, chunky beveled hard surface models, beautifully lit 3D product renders, charcoal metal and matte rubber, highly readable saturated accent panels, bright cool white edge highlights, front three-quarter perspective, sharp silhouettes and large simple shapes readable down to 48px.
TOP ROW left to right:
1 a single charcoal stealth combat boot with ice blue panels and luminous cyan tread on the sole, toe toward lower left.
2 a sky blue aerodynamic winged running sneaker with silver speed wings swept back from heel, toe to lower left.
3 a clenched raised tactical gloved fist, black and orange with chunky golden armored knuckles, back of hand facing viewer.
4 a compact black and amber holographic reflex gun sight with a glowing orange dot in its amber glass, detached standalone scope.
BOTTOM ROW left to right:
5 mint green and graphite tactical armored plate carrier vest, front view with 3 magazine pouches.
6 futuristic wraparound protective tactical goggles, glossy mirror emerald teal lens with strong white reflections and black frame.
7 a tilted gun magazine showing two brass cartridges at the top, with a large bright golden yellow circular reload arrow wrapping around the magazine.
8 a menacing bright red metallic skull with black eyes flanked by thick short linked steel chains, a single compact icon.
Keep columns separated, same relative sizes, crisp and vibrant, true alpha transparency.
