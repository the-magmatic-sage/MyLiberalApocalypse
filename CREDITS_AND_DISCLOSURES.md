# Credits and disclosures

Add a row on the day something is used, before the commit. Never fill this in from memory at the end.

## AI tools

| Date (Manila) | Tool | Used for | In the final game? |
| --- | --- | --- | --- |
| 2027-01-01 | Claude Opus 5.6 | Code, placeholder shapes, tests, build scripts, documents | Yes |
| 2027-01-01 | Claude Opus 5.6 | Sculpting Chad and his nail gun in Python code (`tools/sculpt/`), his skeleton and his full-body IK movement | Yes |
| 2027-01-01 | Claude Opus 5.6 | Changing the zombie model below into our crowd: clothes, hair, hats, signs, shape, colours | Yes |
| 2027-01-01 | Claude Opus 5.6 | Writing the music, stings and ambience as notes and sound code (`tools/music/`). No AI music generator was used | Yes |
| 2027-01-01 | Google AI tool (Engelbert to confirm the exact name) | Project brief | No, document only |

## Engine, add-ons and assets

| Date | Name | Source | Licence | Used for |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Godot Engine 4.7.2 | godotengine.org | MIT. Show its licence text in the credits | Engine, web template, default font |
| 2027-01-01 | Graphify | PyPI: graphifyy | Apache-2.0 | Code map for development. Not in the ZIP |
| 2027-01-01 | numpy, scipy, scikit-image | PyPI | BSD | Sculpting tool only. Not in the ZIP |
| 2027-01-01 | xatlas, fast-simplification, trimesh | PyPI | MIT | Sculpting tool only. Not in the ZIP |
| 2027-01-01 | Pillow | PyPI | MIT-CMU | Sculpting tool only. Not in the ZIP |

| 2027-01-01 | "Zombie" by pxltiger | sketchfab.com/3d-models/zombie-73ef58af341e46afba1da53366ed79cf | CC BY 4.0 (creativecommons.org/licenses/by/4.0). **Needs credit wherever the game is shown or shared** | Base for the crowd. **We changed it**, see below |
| 2027-01-01 | FluidR3 GM by Frank Wen | Debian package fluid-soundfont-gm 3.1 | MIT. Show the notice below | The sampled instruments in the music (brass, strings, choir, drums and others). The library itself is not in the ZIP |
| 2027-01-01 | FluidSynth | fluidsynth.org | LGPL-2.1 | Plays the notes when rendering music. Not in the ZIP |
| 2027-01-01 | mido, soundfile, pyloudnorm | PyPI | MIT, BSD, MIT | Music tool only. Not in the ZIP |
| 2027-01-01 | FFmpeg (libvorbis) | ffmpeg.org | LGPL/GPL | Saves the music as OGG. Not in the ZIP |
| 2027-01-01 | DejaVu Sans Bold | dejavu-fonts.github.io | Free licence (Bitstream Vera terms) | The lettering in the sign picture |

### Credit to show in the game's credits

> Zombie crowd and citizens based on "Zombie" by pxltiger (Sketchfab), licensed under CC BY 4.0. Changed by us.

> Music instruments: FluidR3 GM, copyright 2000-2002, 2008 Frank Wen, MIT licence.

What we changed on the zombies: bigger head, hands and chest; a second, slimmer body for women; fewer triangles; new shirts, trousers, shoes, five kinds of hair and hats, glowing eyes and protest signs; new colours and texture; its idle, walk, run and attack clips stored as pictures for the crowd; bones renamed. The uninfected citizens use the same bodies with human skin, clean clothes and our own stand, walk, panic and cower moves.

All music and ambience is original, written for this game on January 1, 2027.

## Rejected

| Date | Name | Reason |
| --- | --- | --- |
| 2027-01-01 | "Zombie Scream" by Juangamer (Sketchfab) | Marked CC BY, but its own page compares it to Call of Duty, and its material is called "WorldWar_zombie_material". We can't trust that the uploader owns it |
| 2027-01-01 | Citizen NPC Pack 1 by 00amza (Sketchfab) | Marked CC BY, but the author's profile lists "Ripping and Sorting" as a service and another upload offers "assets of any game". The faces are also photo-like, and the jam bars real people's likenesses |
| 2027-01-01 | "Zombie" by DJMaesen (Sketchfab) | CC BY. Not needed: one clip, no clothes, and the pxltiger model moves better |
| 2027-01-01 | Polyart Zombies by Denys Almaral (Sketchfab) | Engelbert sent it as a reference. Its licence bans sharing the files, and it is tagged "noai". Looked at only; nothing copied |
| 2027-01-01 | Terrain3D | Its docs say the Compatibility renderer is not fully supported |
