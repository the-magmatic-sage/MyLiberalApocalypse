# Game design

Source: Engelbert's design, posted in the project chat on January 1, 2027, with the changes listed at the end. **Locked:** change it only when Engelbert approves. Art direction is being worked out separately and will get its own file.

## 1. Pitch

It is 2045. A virus makes people obey whatever cause is trending, and the cause changes every minute. You are Gus, a forklift driver with exactly one braincell, so the virus has nothing to infect. Drive a stolen camper van across the city, mow down the mob, collect absurd loot and cancel the apocalypse.

- Single-player, top-down 3D horde looter shooter
- Look: a bootleg action-figure set from a late-night toy commercial
- Length: about 56 minutes for a first run, never under 35
- Audience: Asmongold's viewers, who vote on a trailer first and a game second

Pillars, in order:

1. **The Current Thing is always changing.** It is the joke, the main mechanic and the trailer hook.
2. **Loot makes you laugh, then makes you stronger.** Every rare item changes how you play.
3. **Readable chaos.** A viewer understands the screen within one second.
4. **Finished beats big.** Cut content before cutting polish.

## 2. The Current Thing

Every 60 seconds a siren plays, a banner drops and the whole horde adopts a new cause. Each cause changes how zombies behave and always gives the player an opening.

| Cause | What the horde does | The opening |
| --- | --- | --- |
| BAN RUNNING | Everyone power-walks, in a wider formation | Kite freely, line up shots |
| MANDATORY HUGS | Zombies lunge to grab | Lunges miss if you dodge, and leave them stunned |
| END PERSONAL SPACE | They pack into tight clumps | Explosives hit everyone |
| SILENCE IS VIOLENCE | They scream, and screams push you back | Screamers stand still |
| ABOLISH LEFT TURNS | They can only curve right | Circle them the other way |
| EVERYONE IS A LEADER | Random zombies get crowns and buffs | Crowned zombies drop double loot |
| RESPECT THE QUEUE | They line up in single file | Piercing shots |
| PROTEST THE PROTEST | Half the horde fights the other half | Breathe, loot, reposition |

- Show the banner for 3 seconds before the effect starts. Never repeat a cause twice in a row.
- Each effect is a small change to shared movement numbers, not new AI.
- Ship at least five causes. Eight is the target.
- Causes may closely parody real slogans and movements. _(Changed January 1, see the end.)_

## 3. Loop

One mission, 11 to 14 minutes:

1. The van drops Gus off. Follow the marker to the first objective.
2. Kill, pick up Brain Cells (XP), level up, choose one of three Bad Ideas.
3. Finish objectives while the mob grows and the Current Thing keeps changing.
4. Beat a mini-boss halfway and the main boss at the end.
5. Call the van and hold the ground for 90 seconds, the largest wave of the mission.
6. Keep the loot. Lose the Bad Ideas.

Between missions, about 1 minute in the van: open toy packs, equip three items, pet the dog, pick the next stop.

Death restarts from the last checkpoint (mission start, objective done, or boss door) with loot kept. Nobody should lose more than four minutes.

## 4. Player

| Action | Mouse and keyboard | Controller |
| --- | --- | --- |
| Move / aim | WASD / mouse | Left / right stick |
| Shoot | Left click | Right trigger |
| Heavy swing | Right click | Right bumper |
| Dodge | Space | A |
| Call-in | Hold Q, enter the code on WASD (Gus stands still) | Hold left bumper + D-pad |
| Interact | E | X |

Do not bind Ctrl: Ctrl+W closes the browser tab.

- Health 100, move speed 6 m/s, pickup radius 2.5 m
- Dodge: 4 m in 0.25 s, cannot be hit for 0.2 s, ready again after 1.2 s
- Heavy swing: 0.35 s wind-up that cannot be cancelled, 60 damage in a wide arc, big knockback
- XP for the next level: 10 + 6 x current level. Aim for 12 to 15 levels per mission

| Weapon | Role | Damage | Fire rate |
| --- | --- | --- | --- |
| Boomstick | Close range, knockback | 9 x 8 pellets | 1.1 per second |
| Nail Gun | Steady, accurate | 11 | 9 per second |
| Propane Launcher | Area damage | 70, 3 m radius | 0.8 per second |
| Leaf Blower Flamer | Short cone, burning | 6 | 15 ticks per second |

No ammo. Each weapon overheats instead, so the player keeps moving rather than reloading.

## 5. Loot

Sealed toy packs that burst open. Three slots: weapon, jacket, trinket.

| Rarity | Random stats | Drop share |
| --- | --- | --- |
| Mid | 1 | 60% |
| Solid | 2 | 27% |
| Goated | 3, plus one special effect | 10% |
| Cursed | 3 strong stats, plus one real drawback | 3% |

- Stat pool: damage, fire rate, area, heat capacity, max health, armour, move speed, dodge recovery, pickup radius, luck
- Every boss drops at least one Goated or Cursed item. No duplicate special items until all have been seen
- Comparison uses green and red arrows only. Equipping takes one click

| Special item | Slot | Effect |
| --- | --- | --- |
| Expired Coupon | Trinket | Every 20th kill drops a second copy of its loot |
| Forklift Certification | Trinket | Dodging through zombies scoops them up and throws them |
| Dad's Cargo Vest | Jacket | Hold two call-ins of each type |
| Passive Aggressive Nail Gun | Weapon | More damage the longer you have not been hit |
| Apology Cannon | Weapon | Hits charm a zombie for 4 seconds, then it explodes |
| Cursed Gamer Chair | Jacket | +60% damage while standing still, but dodge is slower |
| Cursed Energy Drink | Trinket | +40% speed, but the camera shakes and health never regenerates |
| Odor Eater | Trinket | Zombies near you slow down and take damage |
| Cursed Participation Medal | Trinket | Cheat death once per mission, but all zombies cheer and speed up |

## 6. Bad Ideas

Twelve upgrades for one mission, four levels each. Choose one of three at each level-up; the game pauses. Five pairs fuse when both reach level 4.

| Pair | Effects | Fusion |
| --- | --- | --- |
| Roomba With a Knife + Fork in Outlet | Circles you; lightning jumps between zombies | **Smart Home:** electric roomba swarm |
| Lawn Dart Rain + Magnet Hat | Darts on random targets; bigger pickup radius | **Orbital Recycling:** pulls scrap down in waves |
| Gas Station Chili + Industrial Fan | Burning trail; pushes zombies back | **Weather Event:** a fire tornado |
| Trampoline Boots + Bowling League | Shockwave after dodging; rolls a ball through the crowd | **Perfect Game:** zombies become pins |
| Angry Goose + Free Bread | A goose hunts one target; slow healing | **Goose Union:** nine geese |
| Second Breakfast | More max health | none |
| Loud Opinions | Bigger area for everything | none |

## 7. Call-ins

Hold the button, enter a direction code, throw a beacon.

| Call-in | Code | Effect | Recharge |
| --- | --- | --- | --- |
| Forklift Drop | down, down, up | Crushes an area, then can be driven for 12 s | 90 s |
| Ice Cream Turret | up, right, down | Fires scoops that freeze | 60 s |
| Porta-Potty | left, down, right | Hide inside for 4 s, then it explodes | 75 s |

## 8. Enemies

| Enemy | Health | Behaviour | Answer |
| --- | --- | --- | --- |
| Follower | 20 | Walks at you, chants the Current Thing | Shoot |
| Petitioner | 30 | Latches on with a clipboard and slows you | Dodge to shake off |
| Doomposter | 45 | Lobs puddles of despair from range | Close in |
| Lantern Bearer | 60 | Harmless, but makes everyone nearby tougher by feeling important | Kill first |
| Fact Checker | 70 | Halves the damage of the weapon you are using until it dies | Use the heavy swing |
| Hall Monitor | 120 | Riot shield from the front, writes tickets that mark floor zones | Flank |
| The Protester | 1,800 | The tank, below | Run, then flank |

**The Protester:** a towering slab of mutated muscle with glowing neon hair that shows above the crowd. The music changes and the ground shakes. Megaphone blast (knocks back, speeds up nearby zombies), sign slam (1 s wind-up, large area, the slogan changes every swing and contradicts the last), barricade throw (cover both sides can use), sit-in (immune from the front for 5 s, weak from behind). Once in mission 2, then in missions 3 and 4. Three hair colours on one body.

## 9. Missions

| Boss | Size | Where | The rule to learn | Own drop |
| --- | --- | --- | --- | --- |
| The Supervisor | Mini | Prologue | Rides a floor scrubber. Bait it into a shelf to stun it | Forklift Certification |
| Lawnmower Larry | Mini | Mission 1 | Mows in straight lines, cutting paths through hedges. Bait him into the planters | Dad's Cargo Vest |
| The Board | Major | Mission 1 | Votes on each attack. Break seats to force ties | Passive Aggressive Nail Gun |
| Professor Tenure | Mini | Mission 2 | Immune until three chalkboards are smashed, then open for 10 s | Expired Coupon |
| The Occupation | Major | Mission 2 | Twin Protesters. Lure them into fighting each other | Cursed Participation Medal |
| The Apology Tour | Mini | Mission 3 | Fakes dying twice, apologises, then attacks | Apology Cannon |
| Industry Plant Streamer | Major, 3 phases | Mission 3 | Replays your last attack. Starve him of content and he wilts | Cursed Gamer Chair |
| Chip Premium III | Major | Mission 4 | Corporate lizard who charges you for dodging | Cursed Energy Drink |
| The New World Odor | Final | Mission 4 | Three-headed alien arguing over causes | Odor Eater |

Each boss has its own arena, clear warnings, a name card and a health bar with phase marks. The first kill always drops its item; repeats have a 25% chance. Minis last 60 to 90 seconds, majors 2 minutes, the Industry Plant Streamer 3, the final boss 3 to 4. All use shared attack shapes plus one special rule each.

- **Prologue, The Warehouse (4 min):** learn to move, shoot, swing and dodge. Ends with driving a forklift through the wall. The first Current Thing plays as a joke before it matters.
- **Mission 1, Pleasant Acres (11 min, dusk):** a gated suburb. Ring road around a pond, six back gardens. Destroy three inflatable lawn mascots that broadcast the cause. Teaches loot, Bad Ideas, Petitioners, Hall Monitors. The Board is three zombies fused into one committee table; raised hands show the coming attack, and ties stun them.
- **Mission 2, Unlearning University (12 min, night):** a long quad with a library, canteen and lecture hall, and shortcuts that open. Carry a stolen brain scanner to three buildings: no shooting while carrying, but it can be thrown. Teaches Fact Checkers and Lantern Bearers. The Occupation's two Protesters buff each other when close and fight when lured into one barricade.
- **Mission 3, Influencer Hills (12 min, neon):** terraces up to a mansion, then a live studio with a moving stage. Smash four ring-light towers while an audience meter votes on hazards. Teaches Doomposters. The Industry Plant Streamer is a huge bearded man with a tiny head who grows out of a corporate flowerpot. First come his four vampire-like fan club leaders, then his cyborg dog, then him. Full design: `docs/bosses/industry-plant-streamer.md`.
- **Mission 4, Premium Plaza (14 min, dawn):** a flooded financial district. Three rooftops linked by cranes, ending at a golden superyacht wedged in a skyscraper. Cut three anchor chains while the Current Thing changes every 40 seconds.
  - **Chip Premium III:** a 97-year-old corporate lizard in a captain's hat who bought the naming rights to the apocalypse. He did not start the outbreak; he just charges for it. _Free Trial:_ fires invoices from a hovering deck chair. _Your Trial Has Expired:_ sheds his suit and fights with his tail; signs lock dodge, then heavy swing. Pay with floor coins or break the sign.
  - **The New World Odor:** a colossal three-headed zombie alien that crash-landed years ago. Its stink spreads whatever its heads argue about, and that argument is the Current Thing. _Opening Remarks:_ the loudest head's cause takes effect. _Any Other Business:_ two causes at once; lure two heads into the same spot to stun the body for 5 s. _Motion to Devour:_ the deck tilts; ring three bells to open its mouth, then fire everything.
- **Ending:** sunrise, silence, the van drives off. The radio announces a new Current Thing. Gus turns it off.

| Part | First run (min) | Fastest run (min) |
| --- | --- | --- |
| Prologue | 4 | 2 |
| Mission 1 | 11 | 7 |
| Mission 2 | 12 | 8 |
| Mission 3 | 12 | 7 |
| Mission 4 | 14 | 10 |
| Van stops | 3 | 1 |
| **Total** | **56** | **35** |

Timed holds and objective phases set the floor. Check both columns by playing. If a fast run is under 32 minutes, lengthen holds.

After the credits, if time allows, unlock Overtime: same missions, more zombies, two Current Things at once.

## Changes since the design was posted

| Date | Change | By |
| --- | --- | --- |
| 2027-01-01 | Causes were "invented nonsense, never a real cause". They may now closely parody real slogans and movements: "close to life but still satire" | Engelbert |
| 2027-01-01 | KingReact is replaced by the Industry Plant Streamer, a three-phase boss with an all-invented cast: four mini-bosses, a cyborg dog, and a buff bearded man with a tiny head. The shock collar, goblin mask and bathrobe are gone. Mission 3 is one minute longer | Engelbert asked for the boss and title; details proposed by Claude |
