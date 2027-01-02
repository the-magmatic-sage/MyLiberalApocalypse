# Game design

Source: Engelbert's design, posted in the project chat on January 1, 2027, with the changes listed at the end. **Locked:** change it only when Engelbert approves. Art direction is being worked out separately and will get its own file.

## 1. Pitch

In 2040 a secret society of global elites released Mad Cause Disease to build a New World Order. They tested it on the Free Thinkers, proud independent minds who always arrive at the approved opinion. Every bite makes another one, and the horde obeys whatever cause it is told to. The elites cannot agree on one, so the cause changes every minute.

It is 2045. You are Chad: 150 IQ, jaw like a loading dock, and he drives a forklift by choice. Sheer will and Stoicism make him immune: the disease starts an argument in his head and loses. Drive a stolen camper van from Texas to New York over one long weekend, mow down the mob, collect absurd loot and cancel the apocalypse. Full story: `docs/LORE.md`.

- Single-player, top-down 3D horde looter shooter
- Look: a bootleg action-figure set from a late-night toy commercial
- Length: about 55 minutes for a first run, never under 35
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

1. The van drops Chad off. Follow the marker to the first objective.
2. Kill, pick up Brain Cells (XP), level up, choose one of three cards: Bad Ideas (attacks) or Gains (stat boosts).
3. Finish objectives while the mob grows and the Current Thing keeps changing.
4. Beat a mini-boss halfway and the main boss at the end. Mission 3 has no halfway boss; its four mini-bosses open the final fight.
5. Call the van and hold the ground for 90 seconds, the largest wave of the mission.
6. Keep the loot. Lose the Bad Ideas and Gains.

Between missions, about 1 minute in the van: open toy packs, equip three items, pet the dog, pick the next stop.

Death restarts from the last checkpoint (mission start, objective done, or boss door) with loot kept. Nobody should lose more than four minutes.

## 4. Player

| Action | Mouse and keyboard | Controller |
| --- | --- | --- |
| Move / aim | WASD / mouse | Left / right stick |
| Shoot | Left click | Right trigger |
| Heavy swing | Right click | Right bumper |
| Dodge | Space | A |
| Hero skills | Q, E, R | Left bumper, B, left trigger |
| Weapons | 1 to 4, or the mouse wheel | D-pad, or Y for the next one |
| Reload | C | X |
| Pick up | F | X |
| Call-in | Not decided: Q is a skill now. See `FLAGS.md` | Not decided |

Do not bind Ctrl: Ctrl+W closes the browser tab.

- Health 100, move speed 6 m/s, pickup radius 2.5 m
- Dodge: 4 m in 0.25 s, cannot be hit for 0.2 s, ready again after 1.2 s
- Heavy swing: 0.35 s wind-up that cannot be cancelled, 60 damage in a wide arc, big knockback
- XP for the next level: 10 + 6 x current level. Aim for 12 to 15 levels per mission

### Heroes

Choose one before the run. Numbers live in `data/characters.json`. The numbers above are Chad's.

| Hero | Build | Always on | Trade-off |
| --- | --- | --- | --- |
| Chad, 32, construction worker | Strength | Heavy swing does 40% more | None |
| Dot, 24, ex-private, courier and student | Dexterity | Marksman: 15% crit chance, half the spread, +25% range. +10% move speed | -20% health |
| Mark, 28, night-shift robotics engineer | Intelligence | A robot he built that shoots by itself, +25% pickup radius | -10% health |
| Roxy, 27, karate champion | Strength and dexterity | Dodge is a flying kick, 25 damage. 15% shorter dodge wait | None |
| Aleika, 30, sous chef | Strength and intelligence | Every 20th kill heals 8, +10% health | -5% move speed |
| Red, 34, ex-captain and intern | Dexterity and intelligence | Marksman: 8% crit chance, 30% less spread, +10% range. Starts with a free Gain | None |

Three skills each, with the cooldown in brackets:

| Hero | Q | E | R |
| --- | --- | --- | --- |
| Chad | **Coming Through** (8 s): charges 6 m, 45 damage and a big shove on the way | **Hard Hat** (16 s): heals 15, then 5 s of -40% damage taken | **Brute Strength** (12 s): ground punch, 90 damage within 5 m, huge knockback |
| Dot | **Signature Required** (9 s): one shot of 140 damage through everyone in a 26 m line | **Fragile** (10 s): throws a package, 70 damage within 3 m | **Rush Order** (16 s): 5 s of +20% speed, +30% fire rate, +20% crit chance |
| Mark | **Magnet Test** (11 s): drags zombies within 8 m in and leaves them dizzy for 1.5 s | **Overclock** (16 s): 6 s of +35% fire rate, robot included, and +40% heat capacity | **Lights Out** (16 s): zombies within 8 m stop for 3 s |
| Roxy | **Flying Kick** (7 s): leaps 7 m, 35 damage on the way | **Kiai** (13 s): zombies within 5 m stop for 2 s | **Roundhouse** (10 s): four spins of 30 damage within 3 m |
| Aleika | **Flambé** (10 s): six licks of fire in front, 18 damage each, 5 m | **Hot Oil** (14 s): a 3 m patch that burns for 5 s, 14 damage twice a second | **Order Up** (18 s): heals 30, then 8 s of +30% damage and -20% damage taken |
| Red | **Covering Fire** (9 s): a fan of seven shots, 30 damage each, through two zombies | **Coffee Run** (18 s): heals 20, reloads every gun, 4 s of +20% speed | **Fall In** (20 s): two temps fight beside him for 10 s, with +20% fire rate and +15% damage for all |

**No hero is locked to a weapon.** As in Path of Exile 2, anyone can use anything they find, up to four weapons at once, and the skills are what set a hero apart. A skill uses the same caps as Gains, so a boost never goes past them.

Each hero is offered the Gains that suit them twice as often. A hero's own bonuses count toward the caps. Six heroes is the limit; models share one skeleton.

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

Twelve upgrades for one mission, four levels each. Choose one of three at each level-up; the game pauses. Five pairs fuse when both reach level 4. Three of them (Magnet Hat, Second Breakfast, Loud Opinions) are stat boosts, so they follow the rules for Gains below.

| Pair | Effects | Fusion |
| --- | --- | --- |
| Roomba With a Knife + Fork in Outlet | Circles you; lightning jumps between zombies | **Smart Home:** electric roomba swarm |
| Lawn Dart Rain + Magnet Hat | Darts on random targets; bigger pickup radius | **Orbital Recycling:** pulls scrap down in waves |
| Gas Station Chili + Industrial Fan | Burning trail; pushes zombies back | **Weather Event:** a fire tornado |
| Trampoline Boots + Bowling League | Shockwave after dodging; rolls a ball through the crowd | **Perfect Game:** zombies become pins |
| Angry Goose + Free Bread | A goose hunts one target; slow healing | **Goose Union:** nine geese |
| Second Breakfast | More max health | none |
| Loud Opinions | Bigger area for everything | none |

### Gains

Stat boosts in the style of Vampire Survivors and Megabonk, offered on the same three cards as Bad Ideas. Numbers live in `data/boosts.json`.

| Gain | Each level, at Mid | Cap with gear |
| --- | --- | --- |
| Firm Handshake | +10% damage | +60% |
| Sharp Remark | +5% chance of double damage | 35% |
| Gas Station Coffee | +6% fire rate | +50% |
| Loud Opinions | +10% area | +75% |
| Cool Head | +10% heat capacity | +75% |
| Second Breakfast | +10% max health | +100% |
| Thick Skin | -5% damage taken | -50% |
| Leg Day | +4% move speed | +35% |
| Selective Hearing | -5% dodge wait | -40% |
| Magnet Hat | +25% pickup radius | +200% |
| Lucky Penny | +12% luck | +100% |

- Four Gains at most, four levels each. Attacks get their own four places
- Every card rolls a rarity: Mid (70%), Solid (25%, 1.5 times the boost), Goated (5%, double). Luck raises the last two
- Two rerolls per mission. With nothing left to learn, the card heals 30
- Gains and the random stats on gear add together and share one cap. The named effects of special items sit on top of it
- A checkpoint remembers the Gains held when it was reached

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
| Screecher | 50 | Stops, breathes in, then screeches the mob into a rush | Hit her while she breathes in |
| Doomposter | 45 | Lobs puddles of despair from range | Close in |
| Lantern Bearer | 60 | Harmless, but makes everyone nearby tougher by feeling important | Kill first |
| Fact Checker | 70 | Halves the damage of the weapon you are using until it dies | Use the heavy swing |
| Hall Monitor | 120 | Riot shield from the front, writes tickets that mark floor zones | Flank |
| The Protester | 1,800 | The tank, below | Run, then flank |

**The Screecher:** a common zombie from Mission 1 on. A big, round, plus-sized woman with huge glasses and a tote bag, built like the sturdiest toy in the box. The joke is what she screeches about, never her size: "THIS OAT MILK IS ROOM TEMPERATURE!" She stops and breathes in for 1.2 s while a red ring fills around her. Then every zombie within 8 m sprints at Chad for 3 s. Any heavy swing or Boomstick blast during the breath makes her swallow it and sit down, stunned for 2 s. At most three at a time. She does not push Chad back, which keeps her different from SILENCE IS VIOLENCE and The Protester. While that cause is active she joins the crowd's scream instead of using her own. Followers come as men and women in several body shapes, so she is never the only woman or the only big body in the horde.

### Citizens

People who are not infected yet. Two arrive out of sight every 20 seconds, at most six at a time. Numbers live in `data/citizens.json`.

- They run from the horde and towards the hero. Zombies chase a citizen who is closer than the hero
- **Save:** stand within 2.5 m for 1.5 s. Each one saved drops 8 Brain Cells. Loot can join once loot packs exist
- **Bite:** if zombies hold on to one for 2 s, the citizen turns into a Follower with the same body
- No weapon, swing or skill can hurt them
- **Look:** human skin, pale clean clothes, no signs, and a round badge drawn over the crowd. Green fills as they are saved, violet as they turn. At the screen edge the badge points to them

**The Protester:** a towering slab of mutated muscle with glowing neon hair that shows above the crowd. The music changes and the ground shakes. Megaphone blast (knocks back, speeds up nearby zombies), sign slam (1 s wind-up, large area, the slogan changes every swing and contradicts the last), barricade throw (cover both sides can use), sit-in (immune from the front for 5 s, weak from behind). Once in mission 2, then in missions 3 and 4. Three hair colours on one body.

## 9. Missions

| Boss | Size | Where | The rule to learn | Own drop |
| --- | --- | --- | --- | --- |
| The Supervisor | Mini | Prologue | Rides a floor scrubber. Bait it into a shelf to stun it | Forklift Certification |
| Lawnmower Larry | Mini | Mission 1 | Mows in straight lines, cutting paths through hedges. Bait him into the planters | Dad's Cargo Vest |
| The Board | Major | Mission 1 | Votes on each attack. Break seats to force ties | Passive Aggressive Nail Gun |
| Professor Tenure | Mini | Mission 2 | Mind-controls students through three chalkboards. Smash all three and he tries it on Chad, which stuns him for 10 s | Expired Coupon |
| The Occupation | Major | Mission 2 | Twin Protesters. Lure them into fighting each other | Cursed Participation Medal |
| Industry Plant Streamer | Major, 3 phases | Mission 3 | Replays your last attack. Starve him of content and he wilts | Apology Cannon from the last of his four mini-bosses, Cursed Gamer Chair from him |
| Chip Premium III | Major | Mission 4 | Old tycoon who charges you for dodging, then mutates into a lizard zombie | Cursed Energy Drink |
| The New World Odor | Final | Mission 4 | The elites, fused into a three-headed eldritch horror that argues over causes | Odor Eater |

Each boss has its own arena, clear warnings, a name card and a health bar with phase marks. The first kill always drops its item; repeats have a 25% chance. Minis last 60 to 90 seconds, majors 2 minutes, the Industry Plant Streamer 3, the final boss 3 to 4. All use shared attack shapes plus one special rule each.

- **Prologue, The Warehouse (4 min):** learn to move, shoot, swing and dodge. Ends with driving a forklift through the wall. The first Current Thing plays as a joke before it matters.
- **Mission 1, Pleasant Acres, Texas (11 min, dusk):** a gated suburb. Ring road around a pond and a village green, six back gardens, a clubhouse to the north and the gate to the south. Destroy three inflatable lawn mascots that broadcast the cause: an armadillo, a cactus and a longhorn. Each has three layers of air, and before each layer a shield runs down for 15 s, only while the hero stays within 14 m. Order: armadillo, cactus, Larry, longhorn, The Board, 90 s at the gate, van. Teaches loot, Bad Ideas, Petitioners, Screechers, Hall Monitors. The Board is three zombies fused into one committee table; raised hands show the coming attack, and ties stun them.
- **Mission 2, Unlearning University (12 min, night):** a long quad with a library, canteen and lecture hall, and shortcuts that open. Carry a stolen brain scanner to three buildings: no shooting while carrying, but it can be thrown. Teaches Fact Checkers and Lantern Bearers. The Occupation's two Protesters buff each other when close and fight when lured into one barricade.
  - **Professor Tenure:** controls up to 12 students at once, shown by violet spiral eyes. _Pop Quiz:_ they line up on a red line for 1 s, then charge along it. _Group Project:_ they form a wall around a chalkboard for 4 s, and only one of them does any work. Each smashed board frees a third of them. With none left he stares into Chad's mind, meets 150 IQ and total calm, loses the debate and is stunned for 10 s. Then the boards return. He never takes control away from the player.
- **Mission 3, Influencer Hills (11 min, neon):** terraces up to a mansion, then a live studio with a moving stage. Smash four ring-light towers while an audience meter votes on hazards. Teaches Doomposters. The Industry Plant Streamer is a huge bearded man with a tiny head who grows out of a corporate flowerpot. First come his four vampire-like fan club leaders, then his cyborg dog, then him. Full design: `docs/bosses/industry-plant-streamer.md`.
- **Mission 4, Premium Plaza (14 min, dawn):** a flooded financial district. Three rooftops linked by cranes, ending on a golden superyacht that floats in the flooded plaza, moored to the rooftops. Cut its three anchor chains while the Current Thing changes every 40 seconds.
  - **Chip Premium III:** a 97-year-old tycoon in a captain's hat who sponsored the outbreak, bought its naming rights and sells the cure as a subscription. There is no cure. _Free Trial:_ he fires invoices from a hovering deck chair. Losing, he takes his own Premium dose without reading the side effects, and over 6 s mutates into a huge lizard zombie, still in the hat. _Your Trial Has Expired:_ he fights with his tail; signs lock dodge, then heavy swing. Pay with floor coins or break the sign.
  - **The New World Odor:** the Steering Committee, the secret society behind it all, fused into one colossal eldritch horror in torn ceremonial robes, with an eye in a pyramid on its chest. Its heads are The Chair, The Vice Chair and The Other Chair. It wants to rule the world and has never finished a meeting. Its stink carries whatever the heads argue about, and that argument is the Current Thing. _Opening Remarks:_ the loudest head's cause takes effect. _Any Other Business:_ two causes at once; lure two heads into the same spot to stun the body for 5 s. _Motion to Devour:_ the deck tilts; ring three bells to open its mouth, then fire everything.
- **Ending:** sunrise. The signal dies, and the horde goes quiet and asks where its shoes are. The van drives off. The radio announces a new Current Thing. Chad turns it off.

### The route

One long weekend, Texas to New York. Each stop keeps its own light, so a viewer can tell them apart at a glance.

| Stop | Where | When |
| --- | --- | --- |
| The Warehouse | Texas | Friday afternoon |
| Pleasant Acres | Texas | Friday sunset |
| Unlearning University | Tennessee | Saturday night |
| Influencer Hills | New Jersey cliffs, with New York across the river | Sunday night |
| Premium Plaza, the Committee's headquarters | New York | Monday dawn |

- Every building, brand, sign and skyline is invented. No real landmarks.
- **New York:** no matching pair of towers, no damaged towers, and nothing stuck in or flying into a building. Those recall a real attack.
- **The university:** no clock tower, and it is not in Texas. Both recall a real shooting.

| Part | First run (min) | Fastest run (min) |
| --- | --- | --- |
| Prologue | 4 | 2 |
| Mission 1 | 11 | 7 |
| Mission 2 | 12 | 8 |
| Mission 3 | 11 | 7 |
| Mission 4 | 14 | 10 |
| Van stops | 3 | 1 |
| **Total** | **55** | **35** |

Timed holds and objective phases set the floor. Check both columns by playing. If a fast run is under 32 minutes, lengthen holds.

After the credits, if time allows, unlock Overtime: same missions, more zombies, two Current Things at once.

### Ten bosses

The story has eight boss fights. Overtime adds two, built from models and attacks that already exist, for ten in total. The streamer's four mini-bosses and his dog have their own name cards but count as part of his fight.

| Overtime boss | Where | The rule to learn | Reuses |
| --- | --- | --- | --- |
| The Merger | Start of Overtime Mission 1 | The Supervisor and Lawnmower Larry charge at the same time. Make them crash into each other | Both mini-bosses, unchanged |
| Chad Premium | End of Overtime Mission 4 | Chip's subscription copy of Chad. He carries the weapon you have equipped, so he changes with your loot. His gun overheats too: hit him while it cools | Chad's model in gold, and the player's weapons |

Each drops one Goated or Cursed item. Neither is needed to finish the game, so both are built last.

## Changes since the design was posted

| Date | Change | By |
| --- | --- | --- |
| 2027-01-02 | New controls: F picks up, 1 to 4 choose between up to four weapons, and Q, E and R are skills. Every hero has three skills instead of one | Engelbert asked for these keys and for more skills; the twelve new skills, their numbers, C for reload, the mouse wheel and the controller buttons are proposed by Claude |
| 2027-01-01 | Mission 1 is in Texas. The mascots are an armadillo, a cactus and a longhorn, with timed shields so a strong build cannot rush them. Health comes back slowly after 4 s without a hit, and a finished objective heals 50 | Engelbert chose Texas; the mascots, shields and healing are proposed by Claude |
| 2027-01-01 | Citizens to rescue: they flee the horde, turn if bitten, and drop Brain Cells when saved. Shots cannot hurt them | Engelbert approved the idea; the way to save them and the numbers are proposed by Claude |
| 2027-01-01 | Causes were "invented nonsense, never a real cause". They may now closely parody real slogans and movements: "close to life but still satire" | Engelbert |
| 2027-01-01 | KingReact is replaced by the Industry Plant Streamer, a three-phase boss with an all-invented cast: four mini-bosses, a cyborg dog, and a buff bearded man with a tiny head. The shock collar, goblin mask and bathrobe are gone. Mission 3 is one minute longer | Engelbert asked for the boss and title; details proposed by Claude |
| 2027-01-01 | Kevin is renamed Red, and John is renamed Mark. Mark is a robotics engineer instead of tech support | Engelbert chose the names and backgrounds; Mark's job is proposed by Claude |
| 2027-01-01 | Six playable heroes: Chad, Dot, John, Roxy, Aleika and Kevin, each with a skill on R and no weapon lock. Crit chance is a new stat, and the damage cap drops from 85% to 60% to make room for it | Engelbert chose the names, backgrounds, jobs and the ages of Chad and Dot; the other ages and the numbers are proposed by Claude |
| 2027-01-01 | Gus is renamed Chad. Same character, look and numbers | Engelbert |
| 2027-01-01 | Gains: stat boosts on the level-up cards, which last one mission. Gear and Gains share a cap per stat | Engelbert asked for boosts like Vampire Survivors and Megabonk; names and numbers proposed by Claude |
| 2027-01-01 | New story: global elites released the disease in 2040, it spreads by bite, and Gus is immune through will and Stoicism. New common enemy, the Screecher. Professor Tenure mind-controls students. Chip Premium III starts human and mutates into a lizard zombie. The New World Odor is now the elites, not a crashed alien | Engelbert asked for these; details proposed by Claude |
| 2027-01-01 | Gus is a 150 IQ giga chad, not a man with one braincell. He keeps the forklift, the Stoicism and the immunity. His numbers do not change | Engelbert |
| 2027-01-01 | The story no longer says the elites targeted liberals. The first victims, and the horde, are called Free Thinkers. "Liberal" stays in the title only | Engelbert asked for innuendo instead; the name is proposed by Claude |
| 2027-01-01 | The Apology Tour is cut to save about 1.5 days. The last of the streamer's four mini-bosses drops the Apology Cannon. Mission 3 is about one minute shorter | Engelbert |
| 2027-01-01 | Ten boss fights in total: eight in the story, and two in Overtime made from existing parts | Engelbert asked for ten for replayability; the two bosses are proposed by Claude |
| 2027-01-01 | The game runs from Texas to New York over one long weekend, instead of across one city. The superyacht floats in the flooded plaza instead of being wedged in a skyscraper | Engelbert suggested Texas and a New York headquarters, and approved the route; the two middle stops, the weekend and the yacht are proposed by Claude |
