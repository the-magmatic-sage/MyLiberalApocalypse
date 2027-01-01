# Open flags

Conflicts between the design and the jam rules. Nothing here has been changed in the design. Engelbert decides.

| Flag | Why | Suggested answer |
| --- | --- | --- |
| Browser and Windows builds | The jam takes one ZIP as the only itch.io upload | Publish the browser ZIP only |
| Industry Plant Streamer | The draft entry terms bar any real person's name, likeness, voice or persona without written permission. The FAQ includes recognizable lookalikes | The cast is invented and the shock collar is gone. Check the finished models, voices and lines again before submitting |
| Parodies of real causes | The terms let organizers reject content that is hateful, breaks livestream platform rules, or carries "material legal, production, or operational risks". Twitch protects nationality, ethnicity and religion | Mock the slogan and the bandwagon, never a nationality, ethnicity or religion |
| 35-minute fastest run | Mascots and ring-light towers have no timer, so a strong build can rush them | Give them timed shield stages |
| Starting numbers the design does not give | Heat, spread, range, knockback, Follower speed and damage are placeholders in `data/` | Tune after playing |
| "Liberal" in the title | The story now says Free Thinkers, so the title is the only place a real political group is named. Politics is not on Twitch's list of protected characteristics, but the jam terms bar "hateful" content without defining it, so a reviewer still decides | Keep the title, and ask the organizers about it now. Keep the elites as villains and the ending where the zombies get their minds back |
| Secret elites and a New World Order | Twitch bars conspiracy theories that a group is evil because of a protected characteristic. Real versions of this story often target Jewish people | Keep the Committee an invented monster. No "Cabal" or "globalist". Full list in `LORE.md` |
| The Screecher | Sex is protected on Twitch, and a joke about a woman's body would be easy to clip | Joke about her complaints only, and keep men and women of all sizes in the horde |
| Time for the new story, enemy and bosses | About 3.5 extra days by estimate: Screecher 1, Tenure's mind control 1, Chip's second body 0.5, the Odor's robes and names 0.25, story cards and radio 0.75. Missions 2 and 3 already share seven days | Cut The Apology Tour, which saves about 1.5 days. Mission 3 already has four mini-bosses. Move the Apology Cannon to the Inner Circle. First to drop after that: _Group Project_, then the radio bulletins |
| Gus as a giga chad | The GigaChad meme is built on photos of a real model, and the draft terms bar a real person's likeness. Its usual song is copyrighted | Sculpt the type from the written look in `LORE.md`: slicked-back hair, big jaw, great physique. No meme photos as a reference, no meme song |
| Credit for the crowd model | Its CC BY 4.0 licence needs the author, the licence and our changes credited, and the jam bans links inside the game | `CREDITS.md` ships in the ZIP. Before release, show the credit line from `CREDITS_AND_DISCLOSURES.md` on a credits screen and on the itch.io page |
| Crowd spacing | How close zombies stop, hurt and queue is not in the design. The numbers sit at the top of `scripts/swarm/swarm.gd` because `data/` is locked | Tune them while playing, then move them into `data/enemies.json`. The Petitioner needs its own shorter stop so it can latch on |
