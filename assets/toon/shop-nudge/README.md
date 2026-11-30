# Shop invitation sprites

Generated using the built-in imagegen tool from the approved three menu previews. Production PNGs are cropped to visible alpha and resized with Godot's Lanczos interpolation to a maximum 256px edge. Full generation outputs stay outside the game repository.

- mango.png: 256x235, 71,362 bytes; gold Mango, goggles, happy closed eyes, star shopping bag.
- shopkeeper.png: 240x256, 70,294 bytes; purple shopkeeper, cream store hat, folded gold/coral chute; straight vertical edge corrected.
- mint.png: 256x219, 49,193 bytes; mint jelly with goggles, open left hand, vertical edge.

Total PNG size: 190,849 bytes. Uncompressed RGBA pixels: 710,656 bytes (about 0.68 MiB). Imports are lossless, mipmaps disabled. Speech bubbles including their text are now separate generated PNGs in bubbles/, displayed at 116 units wide. The game clips each character at its actual vertical edge column (Mango 253, shopkeeper 231, mint 231) and anchors that column to the physical screen edge.

Final prompt set (built-in imagegen):
1. Extract the exact gold-orange Mango jelly with pilot goggles, happy closed eyes and star shopping bag from the approved lower-right menu preview.
2. Extract the exact purple shopkeeper with cream shop-emblem hat, folded gold/coral parachute and gripping hand from its approved lower-right menu preview.
3. Extract the exact mint-green jelly with goggles, one hand gripping the right edge and the other gesturing toward the shop, from its approved menu preview.

Shared constraints: preserve character identity, expression, pose, colors, thick dark-plum painted outlines, clothing and accessories. Isolate only the visible peeking character on genuine transparency. No speech bubbles, text, UI, scenery, background or ground shadow. Minimal transparent padding. Preserve the right-edge peeking silhouette.

Shopkeeper corrective prompt: change only the crooked right screen-edge geometry into one perfectly straight vertical dark-plum line at a constant x coordinate; the gripping hand overlaps it naturally. Keep the character, face, pose, hat, parachute and painterly details unchanged.

Recreate the optimized PNGs from three full-resolution generated source paths:
Godot --headless --path PROJECT --script res://work/prepare-shop-nudge.gd -- MANGO_SOURCE SHOPKEEPER_SOURCE MINT_SOURCE
## Smaller generated speech bubbles
The built-in imagegen tool generated five complete cream/plum speech-bubble PNGs with two-line lettering: SHOPPING TIME!, SPEND YOUR CREDITS!, LET’S GO SHOPPING!, READY FOR A NEW LOOK?, GOT CREDITS? LET’S SHOP! Exact final prompts are in bubbles/prompts.json. Before the first shop visit only SPEND YOUR CREDITS! and GOT CREDITS? LET’S SHOP! are selected.

All bubble PNGs are trimmed to visible alpha and reduced to 256px wide (124–125px tall) with Lanczos interpolation. Together they occupy 240,363 bytes on disk and 638,976 bytes of RGBA pixels. Combined with the three mascot sprites: 431,212 PNG bytes (about 421 KiB) and 1,349,632 RGBA bytes (about 1.29 MiB), excluding small resource bookkeeping. No mipmaps or original full-resolution generation images are included in the project.

The 128x156-unit widget uses the available space directly above the shop icon, rather than staying centered against the television. Its speech bubble stays in safe bounds even with side insets; mascot pixels beyond the physical screen edge are clipped. The stronger shop icon animation is checked for safe-area fit and separation from the invitation across all tested aspect ratios.
