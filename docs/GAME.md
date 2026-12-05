# The game

![The foe's info card in a B4F elite fight](shots/foe-level-info.png)

NEW GAME opens with a 15-second film (any key skips it): you look into a chest, fall through halls that reshuffle themselves, and a very small witch waves at the end of a corridor. Then the first run begins, on a practice floor if it is your first. The main menu has Continue, New Game, Load Game, the save manager, Legacy, Achievements, Settings, Credits and Quit. You reached for the Hoard's gold, and it was bait: a run is five floors down to the Last Door, the only way out.

This page describes the game as it ships. A few features can be turned off one at a time with a flag ([Development](DEVELOPMENT.md#features)).

## Walking

Each floor belongs to a biome with its own generator, colours and monsters, and floors grow as you go down:

| Biome | How it is built | Size by floor | Lives here most |
| --- | --- | --- | --- |
| The halls | A maze with a hall in the middle | 21 to 37 | Bandits, rocks |
| The Undercroft | Authored rooms that nearly fit; half its floors are long or tall, not square | 31 to 55 | Rocks, bandits |
| The Wet Caves | Cave rock, no straight walls | 27 to 51 | Slimes, snakes |

**Every floor has its own five kinds of monster**, 25 in all, and no kind lives on two floors (`data/kinds.json`). Each of the four clans has at least one kind on every floor, so a clan's mood, its acts and the charm it gives as a friend carry on all the way down, while how it looks, how it moves and how it attacks change from floor to floor. A floor has one of each of its kinds and more on a bigger floor (the biome says of which clans); a warren holds every kind of its clan met so far, the floor's own first. The name over a monster's head is its kind; the map's legend lists the floor's five with their attacks.

Under the picture is the status row, always up, in a fight and in an intro's conversation too: **LVL** (the level the run has reached), **HP** and the health bar with a thin line under it filling toward the next level, **GOLD**, **PARTY** (the three monsters that can come along), and how you are eating — **FED**, **HUNGRY** or **STARVING**.

The camera glides from cell to cell, and the automap in the corner learns what the camera sees. It is a window of 15 cells round you; **M**, or a click on it, puts the whole floor over the picture, and you can walk with it up. Late on a floor the rest of its layout, stairs included, goes onto the map: your instinct fills it in once you have seen 80% of the floor, and before that a monster you put out of the way, spared or slain, may have been carrying a map of it (5% with nothing seen, rising to 50%). A charted floor still hides who and what is on it: monsters, chests, pads and what lies behind a cracked wall show only when seen. A champion stands on the stairs of every floor, hidden from the map until seen, so there is no way down without facing it. Beaten or won over, it leaves you stronger: 4 more max HP and 6 health back.

**A champion leaves keepsakes.** On every floor but the last, the champion out of your way leaves three keepsakes and you take one, yours for the rest of the run. The same run offers the same three on the same floor, and never one you already hold, so four champions make four choices out of nine. What you carry is listed beside the dodge box, and sitting down (Enter on the walk) says it too.

**One floor of a run holds a vault** (#161). The run's seed picks one of the floors between the first and the last, and arriving there says so: something of the Hoard's is walled up on it, behind a cracked wall. A save left on that floor says it again when it is loaded, until the wall is broken into or the vault is emptied. Break in and the wall gives into the vault, which offers three keepsakes of its own, drawn apart from that floor's champion and never one you already hold — five choices out of nine in a run that looks for it. A game with keepsakes off has no vault, and its floors hide purses as they always did.

| Keepsake | What it does |
| --- | --- |
| EMBER HEART | 6 more max HP, and all your health back |
| SHARP TOOTH | Every strike of yours that lands does 2 more |
| STEADY HAND | The perfect mark on the strike bar is twice as wide |
| THICK HIDE | Every hit in the box costs 1 less (never less than 1) |
| QUICK FEET | A close call counts from 0.45 seconds out instead of 0.3, so nerve comes easier |
| DEEP BREATH | Every fight starts with 2 nerve |
| OPEN HAND | Every monster is 15% likelier to take mercy |
| LUCKY COIN | Half again as much gold from every purse and chest |
| SECOND WIND | Once a fight, the hit that would fell you leaves you on 1 HP |

**Fights teach.** Every monster you finish with teaches experience, and it does not matter how: slain, spared, won over or sent on its way are worth the same, and only backing out teaches nothing. Enough experience makes a level — 2 more max HP and 2 health back, and every second level every strike that lands hits 1 harder — announced when the fight ends, with the log keeping it and the status row's thin line filling toward the next. A run of the five floors reaches about level 6. The curve is in `data/experience.json`.

Floors hide things: chests behind cracked walls (walk into a crack to break it), pads that carry you across the floor, items lying about, something stirring in plain sight that you can walk round or walk into, and clan members with a request, who want a favour instead of a fight. Floors 2 and 4 have a trader, and one floor of every run hides the Hoard's vault behind a crack, with the keepsakes above in it.

**The clans' requests.** Every clan has a handful of requests, and each one is asked by a clan member of its own (`data/envoys.json`, the feature `clan-requests`). The run spreads the nineteen of them over the floors before the last, four or five to a floor and along the floor's walk rather than stood together, so there are fights between them. A floor leans toward the clans at home in its region (the Crew in the Old Halls, the Old Stone in the Undercroft, the Burrow and the Coil in the Wet Caves), and the others still turn up there, as their monsters do. Walk into an asker to hear it. A request you take is kept for the run and listed on the quest bar. One you walked past is asked again on a later floor, and so is one that only an asker can finish; any asker of the clan will finish it. Each one done pays 6 gold and 4 health and pleases its clan.

| Clan | Asker | Request | How it is done |
| --- | --- | --- | --- |
| The Burrow | DOLLOP | ASK A DRAGON | In a fight with a dragon, ACT and SAY SOMETHING: ask whether it likes slimes. It answers |
| The Burrow | PUDDLE | BRING A SLIME | Come back with a slime that chose to follow you. It is taken home |
| The Burrow | BLORP | MAKE A SLIME SOUND | Type a sound a slime would make: a bloop, a blorp |
| The Burrow | WOBBLE | TAKE A SLIME TO A DRAGON | Meet a dragon with a slime in your party. The dragon eats it, and that is an achievement |
| The Burrow | SQUISH | DESCRIBE A DRAGON | Type what an amazing dragon is like, with an adjective worth it |
| The Old Stone | SLATE | WIN HEAVY | End a fight with no light strike in it: fell the foe with HEAVY strikes only, or spare it or win it over without striking at all |
| The Old Stone | FLINT | SPEAK LIKE A ROCK | Type something to it as flat and monotone as you can |
| The Old Stone | COBBLE | SAY HOW HEAVY YOU ARE | Type how much you weigh. Very heavy pleases it |
| The Old Stone | GRAVEL | FALL ON FIVE BANDITS | Kill 5 bandits, on any floors, counted from when you said you would |
| The Old Stone | PEBBLE | EAT A SLIME | Make a meal of a slime that follows you, at CAMP |
| The Crew | MAGPIE | BAG FIVE SNAKES | Kill 5 snakes, on any floors, counted from when you said you would |
| The Crew | FILCH | HAND OVER 50 GOLD | Come back with 50 gold and give it up |
| The Crew | SWIPE | BRAG ABOUT A THEFT | Type the most expensive thing you ever stole |
| The Crew | NICK | ANSWER THE BANDIT | Type whether you like it here in the dungeon. It wants a yes |
| The Coil | SISSEL | BRING A BANDIT | Come back with a bandit that chose to follow you. It is lectured, and storms off |
| The Coil | ASP | HISS AT IT | Type a hiss, and a long one: "hiss" is an insult, "hisssssss" will do |
| The Coil | SLINK | BE NICE TO A SLIME | In a fight with a slime, ACT and SAY SOMETHING: say something nice to it |
| The Coil | VESPER | SHOW IT A FRIEND | Come to it with a slime or a snake in your party. The friend stays with you |
| The Coil | NOOSE | LIE TO A BANDIT | In a fight with a bandit, ACT and SAY SOMETHING: lie about how scary or impressive snakes are |

**The quest bar.** In the picture's top left corner while you walk, once you have taken a request: each clan you have dealings with in its own colour, how many of its requests are done of how many, and under it the ones you took and haven't done, with a count where there is one (2/5). When a clan's teleporter is open its row says so.

Where the fight menu has no HEAVY (`no-heavy-strike`, or the `skill-combat` experiment, whose menu has SKILLS where FIGHT and HEAVY were), WIN HEAVY asks only for a fight ended without a strike.

Something said in a fight for a request is not the fight's one line until it is said: while the request is taken, the fight menu's SAY SOMETHING says what to say, and a line that misses it is said to miss it and leaves SAY open, so a champion that can't be fled can still be asked.

What is typed is judged by the mind: Jev when the game can reach it, and otherwise a rule (the longest run of s; no capitals, question or exclamation; a question about liking that names slimes; a bloop; an adjective; something dear or a big price; a yes; a big weight; a kind word; snakes and something frightening). Some requests cost you with another clan, as any deed does: five dead snakes enrage the Coil.

**A clan's teleporter.** Every request of a clan done opens its teleporter, which the next stairs offer beside the ways down. It leads to the clan's hall, a room off the run's count of floors: every kind of the clan stands either side of an aisle, nobody there fights, and its lord waits at the far end. Heard out, the lord tells its part of what happened down here, pays 8 gold and 6 health and moves its clan well towards you. The hall's stairs go on down to the next floor. Going through shows on the picture: the warp of a pad on the floor, and with it the picture floods with light and its colours tear apart and settle.

**Floor pads.** Stepping on a pad washes the view in the run's accent colour before the floor carries you to its other end; the picture then clears onto the new place. You cannot take another step until the view has cleared.

**Monsters move when you move**, and turning is free. Slimes drift, bandits patrol, snakes follow for a while, and rocks and dragons stay put, and some kinds have their own ways: a gumdrop or a tide never stops moving, an adder, a pickpocket or a hypnocoil follows you, a boulder patrols, and spitters, lookouts, gazers, cobras, sappers, crushers, brood mothers and golems hold their ground; an angry monster, or one whose clan you have wronged, comes after you. One that has seen you is tagged HUNTING with an alert sound, one in sight makes a soft step as it moves, and an arrow at its feet shows the way it went. A hunter that has not had you in sight for five steps loses your track and goes back to its own way about the floor for ten, so a wall, a corner or a pad ends a chase; and a monster that chases you onto a pad is carried to the other one, away from you. A monster that catches you starts the fight and strikes first.

**Hunger.** Walking slowly brings health back until you are hungry; starving, it costs you health every few steps. Press **Enter** to make camp and eat. Floors leave rations about, traders sell them, and going down a floor takes the edge off.

**The stairs** offer two ways down to compare, chosen from the seed: a steep stair (tougher monsters, more gold), a quiet one (fewer monsters, a longer rest), a market stair (a trader below) or a warren (every monster below is one kind). On the third stairs a gate drops unless someone holds its chain and stays: hold it yourself for 10 HP, or leave a friend behind, which the others see. The last stairs open only for someone with a friend; alone you can turn back, or take the lonely ending.

**The halls answer what you do.** Spare monsters and the corridor warms: torches grow eyes, turn to you and lean in as you pass, skulls nod, and a cracked wall that gives is a guilty smile. Kill and they look away, then shut their eyes; faces go blank one monster at a time, champions last, and at the bottom the set is cold wire. Eating or abandoning a friend costs more than a kill. And the colder they are, the harder they fight (`data/warmth.json` `harder`): wary, the attacks come a little faster and mercy is a little harder to find; shut, they hit a point harder, and mercy and a monster's wish to come along fall by a third; cold, faster still, and both under half. The log says what each turn means, the torches' line stands on the picture, and sparing warms them back. See [ART.md](ART.md).

**Writing on the walls.** Every floor has one piece of writing, a banner in the accent colour on the closed end of a quiet corridor, marked in gold on the map once seen (grey once read). Step up to it to read it. What it says depends on the floor and on how the halls feel about you as you read: warm (kind or beloved), wary, or cold (shut or cold). So a kind run, a mixed one and a cruel one each read their own five of the fifteen, which tell why the walls watch (they are the thieves who came down alone, folded into the stone), who lights them (Wick, who is in the wall too), what the clans hold against each other, and who built the place and why its Last Door wants two. What has been read is kept across runs, the log counts it ("Writing 4 of 15 found"), and reading all of it is an achievement. The words are in `data/lore.json`.

**Folded joints.** On some B2F, B4F, and B5F layouts, three marks beneath old chains and a niche identify a joint that answers touch. It can open into a passage between corridors already reachable by a longer walk. The B2F joint can add the existing three-knock observation to the journal, which Old Stone can discuss through ACT. Sounding a joint takes several turns while monsters move; the B3F survey shortens the sequence, and a loyal Old Stone friend can settle it at once. A Crew friend may speak up but dislike the sound. These passages are optional and never replace the stairs, pads, or cracked treasure walls. See [Architectural folds](ARCHITECTURAL_FOLDS.md).

**Story pictures.** Every moment of the story comes up as a drawing over the whole screen, its words under it, and waits for a key while the game holds still: the premise of a run the opening film didn't open, the gate, the Last Door shut to someone alone, each ending, each clan's hall, VEXALITH, and every piece of writing on the walls. Each shows once a run; STORY PICTURES in the gameplay settings turns them off. See [ART.md](ART.md).

## Fights

- **FIGHT** is a timing bar: strike when the line crosses the middle. A hit sours the monster's mood.
- **HEAVY** is a faster line and a smaller mark for a harder hit, which some monsters take worse than others. Only the middle is that hard hit: the further along the mark you stop it, the softer it falls, down to a plain strike's floor at the mark's far edge, so a blow landed wide is worth less than the FIGHT the same hand would have had — and a miss leaves you open.
- **Friends follow through.** With monsters in your party, a FIGHT that lands doesn't stop the line: each friend has a mark further along the bar in its own colour, and each press after yours is the next friend's. On its mark that friend strikes for 3; off it, that friend's moment is gone, so hammering the key gets nothing. Not pressing costs nothing, and a HEAVY blow is too quick for them.
- **ACT** has CHECK (free, one clue at a time), three acts for that species, and SAY SOMETHING: type a line and ask about the stairs, the champion or another monster, or just try to win it over. What a monster likes and hates is found by trying it, and it answers in its own words: pleased, stung, hurt, scared or puzzled. Bandits and snakes can take a 6-gold cut to stand down; you start with 8.
- **ITEM** heals, sharpens your next strike, slips you out of the fight, or gives a gift a monster may love.
- **SPARE** rolls against the monster's mercy, shown as a gauge by its health with how far each deed moved it, and the odds themselves beside its health (`15/15 · MERCY 54%`). Its name turns gold when the odds are at least even. It then asks to come along, and you answer.
- **FLEE** works except against a champion, and costs 2 gold. You give a step of ground (into plain floor, when there is one behind you) and the monster keeps its wounds and holds a grudge; it holds still for a few of your steps, so the step is a head start.

Then the monster attacks, unless what you did calmed it. Monsters belong to clans that hear what you did: later ones say so and start in a different mood.

**Clans keep count, and have feelings about each other.** A kill angers the monster's clan; a champion counts one and a half. The other clans take it by how they feel about that clan (`data/clans.json` `feels`):

| Clan | Likes | Dislikes | Why |
| --- | --- | --- | --- |
| The Burrow (slimes) | The Hoard, the Coil | Nobody | The dragons once saved it from a fire and never noticed; it shares the Wet Caves with the snakes |
| The Old Stone (rocks) | Nobody | The Burrow | Slimes are too soft |
| The Crew (bandits) | Nobody | The Coil, the Old Stone | It hunts snakes for sport, and rocks keep falling on it (the rocks have no idea) |
| The Coil (snakes) | The Burrow | The Crew | It is hunted, and wants that paid back |
| The Hoard (dragons) | Nobody | The Crew | Bandits are thieves. It has never noticed the slimes, and hears a quarter of what is done to the rocks and snakes |

A clan that likes the victim's takes your deed as its own, by half: sore at a killing, glad of a sparing. A clan that dislikes it is glad of a killing (half a kill's worth, the other way), doesn't mind a sparing, and is sore when you take one in as a friend. After a fight the log says each of these in a line: "The Old Stone likes that you killed a slime: slimes are too soft." A monster that has heard says so in its own words when you meet it. One kill of its own makes a clan ANGRY (its own start out angrier). Two, with nothing made up for them, make it FURIOUS: every floor reached after that has its kind as elites, tagged ELITE over their heads and in the header, with a quarter more health, faster attacks and a point more per hit (never the champion). Four make it ENRAGED: none of its own takes mercy, a cut or an offer, and SPARE greys out, even for a champion of the Hoard. Sparing one of its own or of a clan it likes, or doing one of its kind a favour, cools it back down. A banner says so whenever a clan moves.

The other way up, a clan that likes you does something for you (`data/clans.json` `favour`). FRIENDLY (standing 30, about three sparings): its own never hunt you on the floor. TRUSTED (60, about five): the first of its own you meet on a floor draws you the floor, which goes onto your map. DEVOTED (90, about seven): its own take mercy at least three times in four (never a champion), and the first strike that lands on one breaks the clan's faith, back to calm. Several clans can be devoted in one run, but each takes most of a run's kindness. Each level reached or lost is said on a banner like hostility, and the foe's card says when its clan is devoted.

**What makes it harder** is on the screen: in a fight, press **I** on the foe for its **LEVEL B#F** and the exact floor effects — the floor's HP increase and attack pace (the base pace gains 0.06 per floor), plus an elite's extra HP, attack intensity and damage. The header also tags how much tougher this floor's monsters are (FOES +12% HP for each floor below B1F, a quarter more down the steep stair), the map's legend (the info key on the walk) gives every clan's mood and what its levels mean, and an elite's or an enraged clan's fight opens with a banner saying which. These are the existing floor and clan rules made legible, not a new monster-level stat: a furious clan's elites are 25% tougher in HP, have 20% more attack intensity and add 1 damage per hit (never the champion).

How long winning a monster over takes, from `tools/sim_recruit.gd` over 1000 seeds, playing the best ACT every time:

| Monster | Mercy odds at the start | ACTs to reach even odds | Join odds by then | Strikes to kill |
| --- | --- | --- | --- | --- |
| Slime | 13% | 1 | 81% | 2 |
| Bandit | 1% | 2 | 79% | 3 |
| Snake | 1% | 2 | 82% | 3 |
| Rock | 1% | 2 | 87% | 3 |
| Dragon | 0% | 4 | 79% | 7 |

A run with no strike in it reaches the end: `tools/autoplay.gd -- pacifist` does, 5 games of 5, and the test suite keeps it that way. So does one that never takes ACT or SPARE from the fight menu (`-- fight-only`), and the two roads do not cost the same. Over the same five seeds the attack-only games end with 151 health left of 272 between them, in one fight started over, and take 1574 s of game time; the peaceful ones end with 218 of their 260, in 1806 s, and start nothing over. Talking is the safer road as the game stands and killing the quicker one, which is what #163 asks about: what a kill should be worth that a mercy is not.

## The box: lit squares hurt

You dodge on a 7×7 grid. Each kind attacks in its own way, and its pace follows its friendliness, the floor, how you are doing and the EASY DODGE setting; your first fights go slower. The attacks get trickier as you go down: B1F teaches the four old ones, B2F adds things that move and traps to remember, B3F shapes that stay, B4F two-step tricks, and B5F mixes them.

| Floor | Kind (clan) | Attack | How it attacks | Bot hits |
| --- | --- | --- | --- | --- |
| B1F | Slime (slime) | Goo rain | Falling goo; watch where it will land | 0.75 |
| B1F | Gumdrop (slime) | Bounce | Gumdrops bounce round the box off the walls, squashing along a wall as they hit it | 0.40 |
| B1F | Bandit (bandit) | Chess | Rook (row and column), bishop (diagonals), knight (L-jumps), each shown by its shape and reach | 0.72 |
| B1F | Snake (snake) | Shadow | A lantern flares; hide in a pillar's shadow | 0.00 |
| B1F | Rock (rock) | Rhythm | It stomps on the beat; move between beats | 0.00 |
| B2F | Spitter (slime) | Spit | Globs fly down rows and columns; step out of a lane that glows | 0.45 |
| B2F | Pickpocket (bandit) | Traps | Traps flash for a moment, then hide until they spring; remember them | 0.00 (not its memory) |
| B2F | Lookout (bandit) | Crossfire | Bolts down your row, then your column, then your row again | 0.55 |
| B2F | Adder (snake) | Slither | A snake slithers after you; its head and body hurt | 0.38 |
| B2F | Pebbles (rock) | Rockfall | Stones land, then stay in your way for a while | 0.33 |
| B3F | Ooze (slime) | Puddles | Goo lands and stays as puddles; don't get cornered | 0.70 |
| B3F | Duelist (bandit) | Queen | A queen takes her row, column and both diagonals | 1.05 |
| B3F | Gazer (snake) | Gaze | A beam turns round the middle like a lighthouse, and turns back | 1.00 |
| B3F | Cobra (snake) | Venom | A ring closes round you; get out through its gap | 1.00 |
| B3F | Boulder (rock) | Roll | Boulders two lanes wide roll across | 0.85 |
| B4F | Splitter (slime) | Split | A big blob lands, then splits four ways | 0.97 |
| B4F | Sapper (bandit) | Bombs | Bombs count down 3, 2, 1, then blow along their row and column | 0.45 |
| B4F | Twinhead (snake) | Twin lanterns | Two lanterns flare in turn; hide from each behind a pillar | 1.02 |
| B4F | Quakestone (rock) | Quake | A stomp rings out across the box but for a crack running from it; stand in the crack | 0.65 |
| B4F | Crusher (rock) | Crush | The walls close in from two sides; be at the gap when they meet | 0.97 |
| B5F | Brood mother (slime) | Brood | Her babies hop after you, then pop | 1.38 |
| B5F | Tide (slime) | Tide | The tide floods all but an island, and the island moves | 1.30 |
| B5F | Captain (bandit) | Pawns | A rank of pawns marches at you, taking the squares diagonally ahead | 1.80 |
| B5F | Hypnocoil (snake) | Hypnosis | Left is right and up is down, and goo lands where it glows | 1.20 (not its mirror) |
| B5F | Golem (rock) | Fists | Its fists land where you stand, on the beat, then a sweep | 0.55 |
| Any | Champion (the Hoard) | All five | Every attack of its floor's kinds, one a turn, and its goo warns less than a slime's: 0.7 s against 0.82 s | – |

Bot hits is how often a slow bot (it sees a warning 0.38 s after it shows and steps every 0.26 s) is hit in one dodge at the pace of a monster pressed a little (intensity 1.3), over 40 dodges; by floor it averages 0.37, 0.34, 0.92, 0.81 and 1.25. Measured on **0.9.5**; every row was re-read from the build with `godot --headless --path . -s res://tools/sim_dodge.gd -- nosave nosound seeds=40 csv=1` (the `slow` column at intensity 1.3), and the floor averages are the average of each floor's five. `tools/sim_dodge.gd` plays every attack with a bot that reads the warnings, over many seeds, and prints how often it is hit, how much of the box is lit, and whether any moment left no way out; `tools/kinds_test.gd` fails an attack that lights the whole box, walls you in, or lands on your square with less than 0.3 s of warning.

A champion's goo is read with `-- boss=1`: over 40 dodges its splash is the same cross on 0.7 s of warning, and the slow bot is hit 2.8 times by it at intensity 1.2 where the rain's 0.82 s let it be hit 1.1, while the bot that reads every warning is hit at neither (#170). The rain a slime fights in is unchanged.

### Mini-games

Every other attack is a mini-game instead of the monster's own attack, and most of them are not "lit squares hurt" at all (#320). A card names the game before anything comes: its name, its level as five pips, its rule, its keys, and why the level is what it is. The card stands a little over a second the first time a run meets a game and less after that, and no key counts while it is up. The practice floor has none.

| Game | Kind | From | What you do |
| --- | --- | --- | --- |
| WALLS | Dodge | B1F | Walls fly in; be at the gap when one reaches you |
| STARS | Catch | B1F | Catch the stars, each a prize; keep off the red |
| DANCE | Rhythm | B1F | Be on the light when the beat lands |
| DRUMS | Rhythm | B1F | Four lanes, one an arrow: press each as its note crosses the line |
| SHIELD | Block | B1F | You stand still and turn a shield to meet each bolt; a hollow bolt swaps sides on its way in |
| SNUFF | Chase | B1F | Step on a lit bomb to put it out; one left burning blows along its row and column |
| THE LINE | Reflex | B1F | Wait for the float to go under, then pull, and not before |
| LEAP | Jump | B2F | You have weight: jump the rolling stones, stay low under the beams |
| ECHO | Memory | B2F | Four lights play a sequence; play it back |
| RUNAWAY | Steer | B2F | You can't stop: steer for the stars and off the walls |
| SIGILS | Command | B2F | Press a row of arrows in order before its fuse burns down |
| HOT AND COLD | Nerve | B3F | Stand still while a blue bar passes over you; keep stepping through a red one |
| STATUES | Nerve | B3F | Cross to the star, and touch no key while the eye is open |
| VOLLEY | Shoot | B3F | Shoot them down before they land |
| DIG | Dig | B4F | The roof is coming down: chip your way to the bottom |
| TIGHTROPE | Balance | B4F | The wind pushes; lean against it and stay on |

**Which one comes.** The run brings the games it has played least first, so a run meets many of them, and never the same one twice running. Among those it leans to how things stand: a monster that likes you, or whose clan does, brings one to play (DRUMS, ECHO, THE LINE...), and one that is angry, or whose clan is, brings a test (SHIELD, VOLLEY, DIG...). `mini=<id>` picks one to try ([Development](DEVELOPMENT.md#a-mini-game)).

**What it asks: a level, 1 to 5.** A level is faster, and it adds something to read: a second lane, a bolt that swaps sides, harder rock. It is the sum of where you are and what you have done (`data/minigames.json`), and the card says every part of it that moved:

| What | How much |
| --- | --- |
| The floor | Half a level a floor: level 1 on B1F, 2 on B3F, 3 on B5F |
| Your hands | A mini-game played with no hit in it adds half a level to the next ones, up to two levels; one hit takes a quarter off, more take a half, down to one level under. So the games settle where you are hit now and then |
| The monster's clan | ANGRY with you adds half a level, FURIOUS one, ENRAGED one and a half |
| The halls | Half a level once they have shut their eyes on you, one when they are cold |
| The monster | Half a level more from an angry one, half a level less from a frightened one |
| EASY DODGE | One level less, and the slower pace it gives every dodge |

A mini-game also runs at the dodge's own pace, so a friendly monster, friends at your side and hits taken lately slow it as they slow any attack.

**What it pays.** Something done right (a star caught, a bolt met, a note struck) counts toward a prize, and a prize heals 1. A clan that likes you plays for more: each prize heals 2 from a FRIENDLY or TRUSTED clan and 3 from a DEVOTED one. So kindness is paid in health and cruelty in harder games. A mini-game left unplayed is not a clean dodge: it earns no nerve and teaches your hands nothing.

You start with 20 HP. A hit costs 3, or 4 from the champion. If you die you can try the fight again at full health.

**Nerve** is what holding your ground earns. A dodge with no hit in it gives a point, and so does every close call: stepping off a square in its last moments before it lands (its outline turns white for the last 0.3 seconds, and a ring flies off you when you make it). You hold up to five, shown as pips beside the dodge box, or under the kind of fight when the box is away, once you hold any; a close call or a clean dodge also says the total it left you with (`CLOSE CALL · NERVE 3/5`). The next FIGHT or HEAVY that lands spends them all for 2 more damage a point, or SPARE spends them for 8% better odds a point; a miss keeps them, and a hit shakes one out of you. A wall's columns count as one thing, so there is one close call in a wall.

**How it feels shows in its attack.** The word by a monster's name (WARY, ANGRY, AFRAID, FRIENDLY) is read off its meters. A friendly one's attack drops a heart now and then on a square nothing is coming for: catch it and it heals you 1 and pleases the monster, which moves its mercy with no deed of yours. A frightened one falters: one hazard in three never comes, and it breaks off a quarter early. An angry one presses harder, as before.

## The mind

Every monster has a species' tastes, its own traits and a motive, and meters for friendliness, anger and fear. Each act asks the mind how it feels, whether it would accept mercy and how hard it attacks. Hover the foe or press **I** to see its mood, what you have found out about it, and the mind's answers. Its health and mood sit over its head, and a bubble shows how a deed landed. The info key also keeps the talk so far.

Monsters think through one interface (`src/mind/`): local rules, a seeded random mind (`mock`), or Jev through the proxy (the default, `nojev` turns it off), falling back to the local rules whenever it can't answer.

## Allies

**Wick** finds you first. A run opens with a very small witch hopping down the corridor to hand you a heart; she lights the torches down here, and she walks with you from then on. On the practice floor she is the one who teaches: how to walk, what the slime is, ACT then SPARE, and the tips there are in her voice. She takes nobody's place in the party, adds no strength, and leaves the way any friend does: you can drive her off, leave her at the gate or put her in the bag.

Up to three spared monsters travel with you, and each gives a passive charm. Each also adds to your strikes, and two or more take the edge off every hit.

| Ally | Charm | Effect |
| --- | --- | --- |
| Slime | BOUNCY | Absorbs the first hit of every fight |
| Bandit | KEEN EYE | Warnings stay lit longer |
| Snake | SLIPPERY | Longer safety after you get hit |
| Rock | STEADY | The strike bar moves slower |
| Dragon | HOARD-FIRE | +4 damage on every strike |

Allies have values and judge what you do. Upset one enough and it walks out. Every deed that moves an ally's loyalty says so in the log ("WICK thinks less of you: loyalty 55 (CONTENT)."), and its chip carries the number. Hover the chip or press **I** to see its mood and what it cares about.

At camp a friend can also become two roasts: to eat, to sell to a trader who won't ask, or to feed to the others, who like you for it, until one works it out, walks out and tells. The ending remembers.

**It costs.** The friend's clan takes it as three deaths in a fight, at once (`data/survival.json` `clan_worth`, -54): from nothing that is FURIOUS, so its kind come as elites from the next floor, and the log says so. Its kin name the one you killed when they meet you. The clans that like that clan take half of it; a clan that dislikes it is glad of one death and no more. Every friend left thinks less of you, seen or not (12 loyalty for one who only misses it, 35 for one who is told), and the log names them. If one saw, or works it out over a bowl, it walks out and tells, and the clan hears how it went: two deaths more (`found_out_worth`, -36), which with the first makes it ENRAGED.

## What outlasts a run

A run that ends leaves embers, by what you did in it. On the main menu's Legacy page they buy boons every later run starts with: more max HP, gold, salves in the bag, a harder first strike. Deeds worth keeping are achievements (18 of them, four of them secrets until earned), and stay earned whichever slot you play. Each has a badge of its own in its group's colour. The moment one is earned a toast slides in at the picture's top left with its badge, its name and how many that makes, and a jingle plays. The header keeps the count beside a trophy: a click on it, or **K**, opens the achievements' panel over the game, which holds still under it. The panel is also on the main menu and the pause menu: a meter of how many are earned, then every one by group, lit with the day it was earned, or grey with what to do to earn it. The card that ends a run shows the badges that run earned.

## The test room

TEST ROOM on the main menu is one hall with every monster in it: each floor's five kinds in a row, B1F nearest, then an elite of each clan, then the five champions. Walk into one to fight it as it is on its own floor. A clan's lord stands on the aisle beside you with a favour to ask — fetch the thing lying beside it, hand it over, and it pays. After every fight everyone is back in their place, the lord and what it wants with them, and you are as you walked in; nothing there is saved or counted. The stairs in the corner behind you lead out.

## Routes and saves

The stairs name how you played: ghost (met no one), quiet (killed no one), blood (spared no one) or tangled.

A run is autosaved when a floor starts and whenever you are back to walking. The pause menu saves into six slots while you walk; a fight in progress isn't saved.
