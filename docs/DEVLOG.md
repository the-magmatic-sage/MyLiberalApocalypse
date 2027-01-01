# Development log

Dated record of the work. Never change the date of an entry.

## 2027-01-01

- Repository started from empty. Engelbert set aside an earlier repository of the same name and asked for a fresh start. None of its files were copied here.
- Design posted by Engelbert in the project chat and written up in `DESIGN.md`. Engelbert says the project brief was generated the same day with a Google AI tool.
- Built with Claude: Gus, two weapons, the swarm, three causes, a short test mission with an ending, tests and the browser export.
- Found and fixed: the web renderer drew the swarm black without instance colours.
- Engelbert changed the satire rule: causes may closely parody real ones.
- Engelbert set the story and asked for a Screecher, a mind-controlling professor, a tycoon who becomes a lizard zombie, and the elites as final boss. Written up with Claude in `LORE.md` and `DESIGN.md`.
- Engelbert changed Gus from one braincell to a 150 IQ giga chad.
- Engelbert asked for innuendo instead of naming liberals as the target. The horde is now called Free Thinkers.
- Engelbert cut The Apology Tour to make room for the new enemy and bosses.
- The box zombie is replaced by the first sculpted model, the Follower, made in code with Claude. It walks in a shader, without a skeleton.
- Engelbert sent base zombie models from Sketchfab and asked for full-body IK on all models, with every outside model changed to fit our game and credited. The crowd is now a re-edited version of pxltiger's "Zombie", with its real walk, run and attack.
- Engelbert renamed Gus to Chad and made him a 32-year-old construction worker. His model now has a skeleton, and full-body IK moves him in the game.
- Half the crowd are now women, made from the same model. An orange ring under Chad shows faintly through the crowd, because he got lost in it. Signs near him are lowered.
- Engelbert sent a citizen pack for people who are not infected yet. Its origin looked unsafe, so Claude made citizens from our own crowd model instead: 4 skin tones, pale clean clothes, and stand, walk, panic and cower moves. They are not placed in the game yet.
- Zombies now stop at arm's length and queue behind each other instead of standing on Chad. His body shoves them aside when he walks or dodges.
- Engelbert asked for stat boosts like Vampire Survivors, Megabonk and zombie survivors games. Built with Claude: Brain Cells, levels, and ten Gains on level-up cards with rarities, rerolls and caps.
- Engelbert renamed Gus to Chad. Entries above keep the old name.
- Engelbert chose six playable heroes: Chad, Dot, John, Roxy, Aleika and Kevin. Built with Claude: character select, their skills, critical hits, and box figures. Engelbert asked that no hero is locked to a weapon, and for active skills: brute strength for Chad, a summon for Kevin, cooking for Aleika. Dot became a former private and marksman, and Kevin a former officer with leadership and marksman bonuses.
- Engelbert asked for every hero to be right-handed. Box figures now hold the gun on the right and have arms. Chad's right hand is a real right hand, his hammer hangs on his right hip, and shots start at the gun.
- Engelbert approved merging the heroes, the models and the ten bosses into one game. Chad uses his sculpted model; the other five keep their box figures for now. Every hero has a ring in their own colour.
- Engelbert renamed Kevin to Red, who is Asian, and John to Mark, who is Indian American.
- Engelbert asked for deeper character work on the models: skin that scatters light, light through ears and nose, veins, melanin, a procedural iris, better rigging, and cloth that collides. Built with Claude on Chad first, in our own shaders and code because the browser renderer has none of these built in. `tools/build_viewer.sh` makes a close-up viewer, since the game camera is too far away to show it.
- Engelbert approved citizens in the fight: they run from the horde, turn if bitten, drop Brain Cells when saved, and shots cannot hurt them. Built with Claude, using the citizen models above. Claude proposed the way to save them: stand close until the badge fills.
- Engelbert asked for sound effects. Built with Claude: 81 effects synthesised in code (`tools/sound/`), with no recordings, played through a limit of 24 at once. The ones for the current fight and menus are in the game; those for loot, call-ins, later enemies and bosses are ready and unused.
- Engelbert asked for a better UI and UX, "Dead Rising kind of", for the menus and everything else. Built with Claude: a hardware-store clearance flyer look of our own, drawn in code, with a new title, hero select, level-up tags, fight display, break, settings, results and credits. Only the mood comes from Dead Rising; no layout, icon, font or logo of it was copied.
- Engelbert asked for thirteen kinds of body movement: gait, foot locking, counter-rotation, overlapping action, additive lean, stride warping, anticipation, hang time, bending recovery, surface normals, inertialization, kinetic chain and active ragdoll. Built with Claude in `scripts/motion/`. Chad has all of them. Zombies have the ones that work without a skeleton, and box heroes can only lean, hop, squash and topple. Movement speed, dodge distance and damage are unchanged.
- Engelbert sent ten parts of a weapon pack and asked for the guns taken apart with moving parts, both hands on them, real reloads, punchy sounds, attachments, effects, a silencer, a laser sight, balanced stats and custom colours. Built with Claude: nine guns from the pack (one of them for the Boomstick), eight attachments, a weapon bench, and about 70 synthesised sounds. Engelbert approved new rows in `data/` and kept the Nail Gun and Boomstick numbers. Names, jokes and numbers are Claude's.
- Engelbert sent four melee packs as references and asked that every model looks good, is game ready and is stylized to fit. Built with Claude: seven melee weapons remodeled from them, held in the right hand during the heavy swing, with a trail and hit sounds of their own, chosen at the weapon bench. The swing hits as before. Names, jokes and who brings what are Claude's.
- Engelbert found the synthesised gun sounds weird and asked for real ones, with casings and reloads. Claude replaced them with cuts of 85 CC0 recordings (shots, echoes, silencers, reloads, casings, explosions, melee hits). Claude cannot hear them, so they were only checked by level, timing and spectrum.
- Engelbert asked that the character looks at the place being shot at. Every hero's head now follows the point under the cursor.
- Engelbert suggested unlocking weapons through chests. Built with Claude: supply crates that drop during a run and hold guns, attachments and melee weapons, kept between runs. How many drop, and when, are Claude's numbers.
- Engelbert pointed to OpenCV for checking art against references. The seven melee models were compared with their originals that way.
- Engelbert asked for zombies that spill blood and lose limbs and heads when shot, "similar to left for dead". Built with Claude: shots take the arm, leg or head they hit, critical kills take the head, blades cut, hammers launch and blasts tear. Zombies can fight on with one arm. Blood is a dark red so it does not look like a danger zone. Claude added a Gore setting: blood, green slime, or off.
- Engelbert asked for clothes and a currency, and suggested a shop or mall as the menu and "Aura Coins" as the name. Built with Claude: coins that drop in the fight and are kept between runs, a mall with seven stores, and 28 pieces to try on, buy and wear. All models and patterns are our own, made in code. Clothes change looks only. Names, jokes, prices and pay are Claude's.
