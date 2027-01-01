# Credits and disclosures

Add a row on the day something is used, before the commit. Never fill this in from memory at the end.

## AI tools

| Date (Manila) | Tool | Used for | In the final game? |
| --- | --- | --- | --- |
| 2027-01-01 | Claude Opus 5.6 | Code, placeholder shapes, tests, build scripts, documents | Yes |
| 2027-01-01 | Claude Opus 5.6 | Sculpting the six heroes and the nail gun in Python code (`tools/sculpt/`), their skeletons, faces and full-body IK movement, and the skin, eye and cloth code | Yes |
| 2027-01-01 | Claude Opus 5.6 | Changing the zombie model below into our crowd: clothes, hair, hats, signs, shape, colours | Yes |
| 2027-01-01 | Google AI tool (Engelbert to confirm the exact name) | Project brief | No, document only |

## Engine, add-ons and assets

| Date | Name | Source | Licence | Used for |
| --- | --- | --- | --- | --- |
| 2027-01-01 | Godot Engine 4.7.2 | godotengine.org | MIT. Show its licence text in the credits | Engine, web template, default font |
| 2027-01-01 | Graphify | PyPI: graphifyy | Apache-2.0 | Code map for development. Not in the ZIP |
| 2027-01-01 | numpy, scipy, scikit-image | PyPI | BSD | Sculpting tool only. Not in the ZIP |
| 2027-01-01 | xatlas, fast-simplification, trimesh | PyPI | MIT | Sculpting tool only. Not in the ZIP |
| 2027-01-01 | OpenCV (opencv-python-headless) | PyPI | Apache 2.0 | Suggested by Engelbert. Measures the heroes' outlines in `tools/sculpt/check_shape.py`. Not in the ZIP |
| 2027-01-01 | Pillow | PyPI | MIT-CMU | Sculpting tool only. Not in the ZIP |

| 2027-01-01 | "Zombie" by pxltiger | sketchfab.com/3d-models/zombie-73ef58af341e46afba1da53366ed79cf | CC BY 4.0 (creativecommons.org/licenses/by/4.0). **Needs credit wherever the game is shown or shared** | Base for the crowd. **We changed it**, see below |
| 2027-01-01 | DejaVu Sans Bold | dejavu-fonts.github.io | Free licence (Bitstream Vera terms) | The lettering in the sign picture |

### Credit to show in the game's credits

> Zombie crowd and citizens based on "Zombie" by pxltiger (Sketchfab), licensed under CC BY 4.0. Changed by us.

What we changed: bigger head, hands and chest; a second, slimmer body for women; fewer triangles; new shirts, trousers, shoes, five kinds of hair and hats, glowing eyes and protest signs; new colours and texture; its idle, walk, run and attack clips stored as pictures for the crowd; bones renamed. The uninfected citizens use the same bodies with human skin, clean clothes and our own stand, walk, panic and cower moves.

No music or sound yet.

## Rejected

| Date | Name | Reason |
| --- | --- | --- |
| 2027-01-01 | "Zombie Scream" by Juangamer (Sketchfab) | Marked CC BY, but its own page compares it to Call of Duty, and its material is called "WorldWar_zombie_material". We can't trust that the uploader owns it |
| 2027-01-01 | Citizen NPC Pack 1 by 00amza (Sketchfab) | Marked CC BY, but the author's profile lists "Ripping and Sorting" as a service and another upload offers "assets of any game". The faces are also photo-like, and the jam bars real people's likenesses |
| 2027-01-01 | Vest Armor Holster LowPoly GameReady Pack by 00amza (Sketchfab) | Engelbert sent it as a reference. Marked CC BY, but by the same author as the Citizen NPC Pack. The seven pieces look like they come from different games, and the material names read like in-game gear tiers. This is strong suspicion, not proof. Nothing copied; Chad's gear is our own design |
| 2027-01-01 | GarmentCode by Maria Korosteleva | Suggested by Engelbert. MIT. It drapes sewing patterns on a desktop graphics card and has no code that runs in a browser game. Our own cloth does the physics. Nothing copied |
| 2027-01-01 | UniRig by VAST-AI-Research | Suggested by Engelbert. Needs an NVIDIA graphics card with 8 GB, and would name and place bones its own way, which our movement, guns and ragdolls can't use. Nothing copied |
| 2027-01-01 | "Zombie" by DJMaesen (Sketchfab) | CC BY. Not needed: one clip, no clothes, and the pxltiger model moves better |
| 2027-01-01 | Polyart Zombies by Denys Almaral (Sketchfab) | Engelbert sent it as a reference. Its licence bans sharing the files, and it is tagged "noai". Looked at only; nothing copied |
| 2027-01-01 | Terrain3D | Its docs say the Compatibility renderer is not fully supported |
