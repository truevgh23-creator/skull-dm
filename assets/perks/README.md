# Armory perk texture

`Armory.png` is the transparent source atlas generated with the built-in ImageGen tool. The index in `src/client/PerkArt.luau` maps each cell to a perk. Armory, its preview and the range share one 576 × 288 texture.

After replacing the PNG, run `node scripts/pack-perks.mjs` with Node 24 and FFmpeg and commit the updated `src/client/PerkPixels.txt` alongside the source. Normal Rojo builds use the packed texture directly. For a published experience, enable Mesh / Image APIs to display the editable texture.

## Generation prompt

Create one single premium military multiplayer shooter perk insignia texture atlas. Transparent canvas, strictly landscape 2:1, FOUR columns by TWO rows of equal square cells exactly. 8 original unique matching insignias. A serious early-2010s covert operations create-a-class combat UI mood, designed like a set of collectible special forces military qualification pins. Cinematic realistic 3D orthographic frontal product renders of physical raised relief metal, crisply baked lighting, NOT drawings, NOT inventory objects.
LAYOUT: Each cell contains ONE centered upright diamond-shaped clipped-corner steel badge of IDENTICAL size and outline, width and height 88% of the cell. All badges face us directly. EXACTLY centered at x 12.5%, 37.5%, 62.5%, 87.5% and y 25%, 75%. Leave tidy transparent spaces between badges and all outer edges. No background, no card, no shadows outside. No words or numbers, no lettering whatsoever.
ART DIRECTION: Each badge is a square rotated 45 degrees with sharply clipped tips, thin battle-worn dark gunmetal edge, bright thin silver bevel, recessed deep saturated colored enamel field with faint striated texture and two fine angular tone-on-tone chevrons. One huge unmistakable sculpted solid ivory-silver relief symbol covers 75% of each badge, can slightly break the sides; sharp polished highlights, dark occlusion shadows, minimal detail, iconic silhouette readable at 48px. High contrast, tactile, restrained, precision cut, light coming from upper left. No cartoon outlines, no neon, no fantasy, no glossy toy style. Each emblem has only one enamel color plus silver, charcoal black. All central symbols are silver, thick, sharp, graphic.
TOP left to right:
1 Deep cobalt BLUE enamel, sinister front-facing stealth ninja hood framing narrowed silver eyes and featureless black mask, three diagonal slits across lower mask.
2 Deep cobalt BLUE enamel, dynamic silver sprinting commando in profile leaning far forward right with three horizontal speed streaks trailing him.
3 Burnt amber ORANGE enamel, silver armored hand tightly gripping a tilted rifle magazine with two cartridges poking from the top.
4 Burnt amber ORANGE enamel, silver predatory hawk eye inside a broken circular crosshair with four heavy sights, bold simple design.
BOTTOM left to right:
5 Emerald GREEN enamel, thick raised angular silver ballistic shield deflecting a small exploding shell, sharp impact burst off its top left edge.
6 Emerald GREEN enamel, front-facing menacing silver tactical gas mask with two oversized black eye lenses and round filter cans.
7 Burnt amber ORANGE enamel, three upright silver rifle cartridges inside a thick almost complete circular silver reload arrow.
8 Deep crimson RED enamel, silver grim military skull in front of two crossed thick silver linked chains.
Uniform badge scale and shape, readable distinct symbols, no foreground elements outside the cells. Absolutely no titles, lettering, stars or frames around the atlas. True transparent background.
