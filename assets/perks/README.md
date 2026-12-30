# Armory perk texture

`Armory.png` and `Training.png` are transparent source atlases generated with the built-in ImageGen tool. The index in `src/client/PerkArt.luau` maps each cell to a perk. Armory, its preview and the range share one 576 × 432 texture.

After replacing the PNG, run `node scripts/pack-perks.mjs` with Node 24 and FFmpeg and commit the updated `src/client/PerkPixels.txt` alongside the source. Normal Rojo builds use the packed texture directly. For a published experience, enable Mesh / Image APIs to display the editable texture.

## Generation prompt

A single production ready transparent game UI sprite atlas, exactly 2:1 wide landscape. Exactly FOUR columns by TWO rows of equal square cells, 8 matching original military multiplayer perk insignias, no text anywhere. Center each shield precisely within a square at x 12.5%,37.5%,62.5%,87.5%, y 25%,75%. Even spacing, uniform size, 90% of height and 88% of width of each cell, no cropping.
Art direction inspired by vintage 2009 tactical shooter create-a-class UI. A clean realistic render of 8 matching enameled SHIELD pins, orthographic exact front view. Each is a compact broad military pentagonal SHIELD like a soldier's shoulder patch with a straight horizontal top, short vertical sides, two slightly curved lower edges meeting in one downward point. No diamonds. Polished narrow black gunmetal bevel, thin cool silver outline, vivid jewel-toned glossy enamel background with subtle darker vertical bands and a little grunge along edges, diagonal reflected light streak. On each shield ONE bold, solid, almost flat chalk white military stencil pictogram with a hard black drop shadow and sparse negative-space cuts. Readable from afar at 48px. Serious old-school tactical HUD, bold simple graphic shapes with a rendered 3D rim and crisp edge lighting. No busy detailing or sculpted silver figurines. No characters from other games, no logos, original artwork. No stars, no banner ribbons, no frames around the atlas, absolute alpha transparency between shields.
TOP ROW from left to right:
1 OLIVE GREEN shield. An angular masked commando face with narrow black slit eyes and two ragged scarf tails flowing left.
2 BLUE TEAL shield. A sprinting soldier silhouette in side view, trailing speed streaks.
3 BLUE TEAL shield. A white hand gripping an inclined rifle magazine with three rounds protruding.
4 OLIVE GREEN shield. A large menacing eye in the center of a four-notch targeting reticle.
BOTTOM ROW left to right:
5 VERMILION RED shield. White tactical vest silhouette with a small black explosion starburst cut out in the chest.
6 OLIVE GREEN shield. Frontal military gas mask with two oversized black eye lenses and round filter cans.
7 BLUE TEAL shield. Three upright rifle bullets surrounded by a single bold circular reload arrow.
8 VERMILION RED shield. White skull with black eyes above two crossed chain links.
The symbols are high contrast pure white screen printed graphics, the enamel shield itself is a realistic game asset render. All shields equal in size, aligned. No lettering or numbers.

## Supplementary shields

Use the provided source atlas as the style reference. Create ONE NEW supplementary square transparent texture atlas with EXACTLY FOUR NEW perk shields in a tight 2 by 2 square grid, not eight. Match the reference in materials, geometry, typography-free shape and lighting exactly: broad straight horizontal top shoulder patch, clipped curving bottom edges to one point, narrow shiny steel black border, subtle vertical darker enamel stripes and worn diagonal gloss, high contrast flat white bold stencils with hard black drop shadow and sparse cuts. Keep the four shields identical in size, each occupying 90% width and 94% height of its own quadrant. Center them at (25%,25%), (75%,25%), (25%,75%), (75%,75%). Camera front view. No old symbols. Top left: OLIVE GREEN shield, thick solid white broken circular aiming reticle with four short ticks and three tightly grouped white bullet dots in the center, no eye. Top right: OLIVE GREEN shield, two large crossed white tactical combat knives with serrated edges pointing up diagonally, black grip cuts. Bottom left: VERMILION RED shield, a bold white fragmentation grenade tilted to the right, big stylized burst behind it, black grid cuts on grenade. Bottom right: VERMILION RED shield, a single large white rifle bullet flying diagonally toward the top right with three bold white speed lines trailing down left and angular white impact sparks at the point. Keep everything legible at 48px. No numbers. No letters. No stars or badges outside, no labels. Empty real alpha-transparent space everywhere between shields.
