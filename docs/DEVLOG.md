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
- Engelbert approved citizens in the fight: they run from the horde, turn if bitten, drop Brain Cells when saved, and shots cannot hurt them. Built with Claude, using the citizen models above. Claude proposed the way to save them: stand close until the badge fills.
- Engelbert asked for Mission 1 in Texas. Built with Claude as simple shapes, from the gate to the van: Pleasant Acres as a real map with walls the horde walks around, three mascots with timed shields, Lawnmower Larry, The Board, a checkpoint after every objective and the 90-second hold. A test bot plays the whole mission; its runs show 10 to 12 minutes on the mission clock, which leaves out the time lost to deaths. Not built yet: the Petitioner, Screecher, Hall Monitor, loot and Bad Ideas.
- Engelbert asked for better terrain with eleven rendering effects. Built with Claude on the Mission 1 map: textured ground, soft shadows, mist, a pond with caustics and a reflection, bloom and ACES colours. The web renderer has no volumetric fog or subsurface scattering, so those two are cheaper stand-ins. G switches the costly effects off.
- Engelbert sent seven more packs of props as references and asked for models that look good, are game ready and fit the game's style. Built with Claude: 32 props rebuilt from scratch after the packs, with our own paint and jokes, and placed all over Pleasant Acres. They share one material. Also fixed: a Board seat that came back during a vote could break the count.
- Engelbert sent four packs of vehicles as references. Built with Claude: 24 vehicles rebuilt from scratch in the game's style, from the Tone Police car to Chad's camper van. They replace the box cars and the box van in Pleasant Acres, and more wait for later places (school bus, city bus, fire truck, cement mixer). The construction pack was not used: its file names point to real truck makers, so those four are our own designs.
- Engelbert sent packs of grass, garden tools, plants, fir trees and flowers. Built with Claude: nine garden things, ten low plants and three firs, rebuilt in the game's style. The plants are made in code and sway in the wind. Gardens, house fronts and the pond in Pleasant Acres are planted. The firs wait for Tennessee and New Jersey.
- Engelbert sent a drone scan of an American suburb for the houses. Built with Claude: new houses in the same places and sizes, with garages, awnings, dormers, shingles, solar panels. Roofs and trees now open up around the hero when they stand in the way.
