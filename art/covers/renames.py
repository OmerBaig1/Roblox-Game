"""
Nov 21 catalogue fix: every made-up game (and made-up spin-offs of franchises already in the game, and real names used
without a parody twist) becomes a parody of a real, well-known game. Each new game takes the old one's exact slot
(level, GI, chance, rarity), so ownership, income and fusing are untouched; Config.RENAMED carries Index progress over.

old name -> (new name, console, rating, genre, players, tagline, description, "feature|feature|feature")
"""

R = {
# L20-22
"Half-Lite 3": ("Half-Lite: Alex", "PC", "M", "shooter", "1 PLAYER VR", "Grab the future.", "A resistance fighter with gravity gloves fights through an occupied city in virtual reality.", "VR combat|Gravity gloves|City 17-ish"),
"Subway Sharks": ("Jetpack Toyride", "POCKET", "E", "runner", "1 PLAYER", "Steal the jetpack. Keep flying.", "A salesman steals a bullet-firing jetpack and blasts down an endless secret lab corridor.", "Endless flight|Vehicles|Missions"),
"Bioshark Infinite": ("Hungry Shark Evilution", "POCKET", "T", "sea", "1 PLAYER", "Eat everything.", "Start as a small shark and eat your way up the food chain until you rule the whole ocean.", "Evolve sharks|Open ocean|Gold rush"),
"God of Water": ("Undertail", "PC", "E10+", "rpg", "1 PLAYER", "Nobody has to die.", "A child falls into a world of monsters, where every battle can be won without a single hit.", "Mercy battles|Bullet hell|Puns"),
"Kraken Krossing": ("Crossy Toad", "POCKET", "E", "runner", "1 PLAYER", "Why did the toad cross the road?", "Hop a blocky toad across endless roads, rivers and train tracks without getting flattened.", "Endless hopping|Unlockable critters|Blocky"),
"Tide Hunter Online": ("League of Leggings", "PC", "T", "fighting", "5V5 ONLINE", "Welcome to Summoner's Rift.", "Pick a champion and push three lanes with your team to destroy the enemy Nexus.", "5v5 MOBA|160 champions|Ranked"),
"Tsunami Dash": ("Chill Climb Racing", "POCKET", "E", "racing", "1 PLAYER", "Hold the gas. Don't flip.", "Drive a wobbly jeep up endless hills and try not to land on your head when the fuel runs out.", "Physics driving|Upgrades|Hills"),
# L23-24
"Camel Kart": ("Marco Party", "SWITCHBACK", "E", "party", "1-4 PLAYERS", "Roll the dice. Ruin friendships.", "Race around a board game, play wild minigames and steal stars from your friends.", "Board game|80 minigames|Star stealing"),
"Oasis Odyssey": ("Fallout: New Vegans", "PC", "M", "rpg", "1 PLAYER", "War. War never changes. Lunch does.", "A courier wanders a nuclear desert full of factions, robots and very strict salad bars.", "Open wasteland|Factions|Power armour"),
"The Mummy's Cursor": ("Bendy and the Pink Machine", "PC", "T", "horror", "1 PLAYER", "Dreams come true.", "Return to an old cartoon studio where a smiling ink demon has escaped the machine.", "1930s cartoon horror|Ink demon|Puzzles"),
"Pharaoh Phone": ("Clash of Clams", "POCKET", "E10+", "sim", "ONLINE", "Build. Raid. Clam.", "Build your village, train an army and raid other players' bases for gold and elixir.", "Base building|Raids|Clan wars"),
"Pyramid Head Start": ("Hatman", "NOVA", "M", "adventure", "1 PLAYER", "One target. Infinite hats.", "A bald assassin with a barcode slips into disguises to reach his target.", "Disguises|Sandbox kills|World tour"),
"Scarab Smash": ("Brawl Stairs", "POCKET", "E10+", "shooter", "3V3 ONLINE", "Brawl up the stairs.", "Fast 3v3 battles and showdowns with a cast of loud, colourful brawlers.", "3v3|Showdown|Brawlers"),
"Sunsinger of Ra": ("Guitar Zero", "NOVA", "T", "rhythm", "1-4 PLAYERS", "Rock the plastic.", "Grab the plastic guitar and shred along to rock anthems on a scrolling five-colour highway.", "Guitar controller|Rock songs|Star power"),
# L25-26
"Sugar Rush Racers": ("Need for Seed", "XENO", "T", "racing", "1-8 PLAYERS", "Run from the cops.", "Street racing at night: tune your car, outrun the police and become the most wanted driver.", "Police chases|Tuning|Night city"),
"Gummy Bear Grylls": ("Goat Stimulator", "PC", "T", "sandbox", "1 PLAYER", "Be a goat. Wreck everything.", "A goat with a sticky tongue headbutts its way through a small town in glorious ragdoll chaos.", "Ragdoll physics|Headbutts|Mutators"),
"Kirbo's Snack Land": ("Stardew Volley", "PC", "E", "sim", "1-4 PLAYERS", "Grandpa left you a farm.", "Leave the city for an old farm: grow crops, fish, mine and make friends in a little valley town.", "Farming|Fishing|Town friends"),
"Willy's Wonka Kart": ("Forza Horizontal", "XENO", "E", "racing", "1-12 PLAYERS ONLINE", "The festival is calling.", "Drive hundreds of real cars across an open-world festival of races, stunts and road trips.", "Open world|500 cars|Festival"),
"Choco Bombo": ("Bomber Gran", "RETRO", "E", "puzzle", "1-4 PLAYERS", "Drop it and run.", "Drop bombs in a grid maze to blast the soft blocks and trap your rivals in the flames.", "Grid bombing|Power-ups|Battle mode"),
"Marshmallow Mayhem": ("Human: Fell Flat", "PC", "E", "puzzle", "1-8 PLAYERS", "Wobble with purpose.", "A floppy dreamer solves physics puzzles in floating worlds, mostly by falling off them.", "Wobbly physics|Co-op|Dream levels"),
"Sweet Tooth Twisted": ("Twisted Medal", "NOVA", "M", "racing", "1-4 PLAYERS", "Win the medal. Wreck the rest.", "Armed cars smash each other in a deadly demolition tournament run by a clown in an ice cream truck.", "Car combat|Arenas|Ice cream truck"),
# L27-28
"Snowboard Dudes": ("SSX Tacky", "NOVA", "E", "sports", "1-2 PLAYERS", "It's tricky.", "Huge snowboard tricks off ridiculous jumps on wild mountain courses to a booming soundtrack.", "Uber tricks|Race and trick|Snow"),
"Glacier Glide": ("Untitled Moose Game", "SWITCHBACK", "E", "party", "1-2 PLAYERS", "It's a lovely morning in the village.", "You are a horrible moose. Honk, steal and ruin everyone's day in a quiet English village.", "Prank list|Honking|Village"),
"Yeti Spaghetti": ("It Takes Glue", "NOVA", "E10+", "platformer", "2 PLAYERS", "Two players. Always.", "A couple turned into tiny dolls must work together across a world of wild co-op adventures.", "Co-op only|New skills every level|Split screen"),
"Avalanche Ave": ("Only Uphill", "PC", "T", "platformer", "1 PLAYER", "Don't look down.", "Climb a floating tower of random junk to the sky. One slip and you fall all the way back.", "Climb|No checkpoints|Sky"),
"Abominable Snowball": ("Terrarium", "PC", "T", "sandbox", "1-8 PLAYERS", "Dig. Fight. Explore. Build.", "Dig through a 2D world, build a base and take on bosses from the slime king to the moon lord.", "2D sandbox|Bosses|Crafting"),
# L29-30
"Gun Slinger Slinky": ("Steam Fortress 2", "PC", "M", "shooter", "ONLINE", "Nine classes. Hats.", "Nine silly classes fight over capture points and carts in the most hat-filled shooter ever made.", "Nine classes|Payload|Hats"),
"Tumbleweed Tycoon": ("Crust", "PC", "M", "sandbox", "ONLINE", "Wake up with a rock.", "Wake up on a hostile island with nothing but a rock and a torch, then survive everyone else.", "Survival|Raiding|Building"),
"Wild Gun Fun": ("Call of Booty", "XENO", "M", "shooter", "1-12 PLAYERS ONLINE", "Rise of the plunder.", "A military shooter: campaign, fast multiplayer and a battle royale with very serious soldiers.", "Campaign|Multiplayer|Battle royale"),
"Saloon Showdown": ("Boarderlands", "XENO", "M", "shooter", "1-4 PLAYERS", "Bazillions of guns.", "Four vault hunters loot a lawless desert planet full of bandits, psychos and talking robots.", "Loot shooter|Co-op|Cel-shaded"),
"Gold Digger Deluxe": ("Clash Royal-tea", "POCKET", "E10+", "party", "1V1 ONLINE", "Push the tower. Drink the tea.", "Drop cards, push lanes and knock down your rival's towers in three-minute duels.", "Card battles|Towers|Clans"),
"Minecart Mania": ("Harry's Mod", "PC", "T", "sandbox", "ONLINE", "Spawn anything.", "A physics sandbox with no goal: spawn props, weld them together and build whatever you like.", "Physics sandbox|Tool gun|Mods"),
"Prospector's Paradise": ("Gloom Eternal", "PC", "M", "shooter", "1 PLAYER", "Rip and tear. Gloomily.", "A furious marine blasts through hell's armies with a super shotgun and a chainsaw.", "Fast FPS|Chainsaw|Demons"),
# L31-32
"Jungle Jumble": ("Monkey Kong Country", "SWITCHBACK", "E", "platformer", "1-2 PLAYERS", "Bananas. Barrels. Jungle.", "A big ape and his little buddy roll through jungles, mines and barrel cannons to get their bananas back.", "Barrel cannons|Minecarts|Co-op"),
"Tarzan Tumble": ("Jack and Waxter", "NOVA", "E10+", "platformer", "1 PLAYER", "The precursor legacy.", "A boy and his wisecracking weasel friend explore a bright island full of eco and precursor secrets.", "Open world|Eco powers|Sidekick"),
"Golden Idol Grab": ("Metal Gear Salad", "NOVA", "M", "adventure", "1 PLAYER", "Tactical lettuce action.", "A legendary soldier sneaks into an enemy base with a cardboard box and a tactical salad.", "Stealth|Cardboard box|Codec calls"),
"Tiki Torch Tag": ("Personal 5", "NOVA", "M", "rpg", "1 PLAYER", "Take your heart.", "Stylish high-school thieves by day sneak into hearts by night in a red-and-black turn-based RPG.", "Turn-based|School life|Phantom thieves"),
"Aztec Attack": ("Snore", "PC", "E10+", "sim", "1 PLAYER", "From cell to galaxy.", "Evolve a creature from a single cell to a space-faring civilisation, one stage at a time.", "Creature creator|Five stages|Space"),
"Jungle Juice Jam": ("Just Dunce", "SWITCHBACK", "E", "rhythm", "1-6 PLAYERS", "Copy the dancer.", "Follow the glowing dancer on screen and score points for every move you match.", "Dance along|Party|Hit songs"),
# L33-34
"Carnival Clash": ("Gang Beets", "PC", "E10+", "party", "1-8 PLAYERS", "Wobbly brawls.", "Floppy jelly people punch and grab each other off ferris wheels, trucks and incinerators.", "Wobbly fights|Hazard arenas|Local party"),
"Whack-a-Moe": ("Jello Neighbor", "PC", "T", "horror", "1 PLAYER", "What's in the basement?", "Sneak into your strange neighbour's house to find out what he's hiding in the basement.", "Stealth|Learning AI|House puzzle"),
"Funhouse Frenzy": ("Grandy", "POCKET", "T", "horror", "1 PLAYER", "Five days. One grandma.", "Escape a creaky house in five days while a very angry grandma listens for every sound.", "Escape|Hide|Five days"),
"Cotton Candy Crush": ("Cut the Soap", "POCKET", "E", "puzzle", "1 PLAYER", "Feed the monster.", "Cut ropes to swing soap bubbles and candy into the mouth of a hungry green monster.", "Physics puzzles|Stars|Om nom"),
"Ring Toss Royale": ("PUBG: Puddlegrounds", "PC", "T", "shooter", "100 PLAYERS ONLINE", "Winner winner, puddle dinner.", "A hundred players drop onto a big island and fight until one is left standing in the rain.", "Battle royale|Realistic guns|Vehicles"),
"Mirror Maze Madness": ("Getting Over It With Bennett Toddy", "PC", "E", "platformer", "1 PLAYER", "A hammer. A pot. A mountain.", "A man in a pot climbs a mountain of junk with only a sledgehammer. Falling is part of it.", "Punishing climb|Hammer|Narration"),
"Clown Car Kart": ("Splash Team Racing", "NOVA", "E", "racing", "1-4 PLAYERS", "Slide. Boost. Win.", "A wild bandicoot and friends power-slide karts around tropical tracks with fruit and crates.", "Kart racing|Power slides|Adventure mode"),
"Trapeze Tycoon": ("The Slims", "PC", "T", "sim", "1 PLAYER", "Sul sul!", "Build houses, make little people and control their lives, careers and very awkward parties.", "Life sim|Build mode|Plumbobs"),
"Juggle Juggernaut": ("Shovel Night", "SWITCHBACK", "E", "platformer", "1 PLAYER", "Shovel justice.", "A blue knight with a shovel blade pogo-jumps through eight-bit castles in an old-school adventure.", "8-bit|Shovel drop|Knights"),
"Lion Tamer Legends": ("Marvel's Spider-Can", "NOVA", "T", "adventure", "1 PLAYER", "Be greater.", "A friendly neighbourhood hero swings across a huge city fighting crime and catching criminals.", "Web swinging|Open city|Villains"),
"Human Cannonball Club": ("Catman: Arkham Asylum", "XENO", "T", "fighting", "1 PLAYER", "The asylum is open.", "The dark knight is trapped in an asylum overrun by his worst enemies. Use stealth and gadgets.", "Freeflow combat|Gadgets|Stealth"),
# L35-36
"Steamworld Sky": ("Kingdom Hearths", "NOVA", "E10+", "rpg", "1 PLAYER", "May your heart be your key.", "A boy with a giant key-shaped sword travels between worlds with a duck and a dog.", "Action RPG|Keyblade|Many worlds"),
"Airship Armada": ("Battlefeel 1", "XENO", "M", "shooter", "64 PLAYERS ONLINE", "The dawn of all-out war.", "Huge first-world-war battles with biplanes, tanks, horses and zeppelins over the trenches.", "64 players|Vehicles|Destruction"),
"Cloud Crusher": ("Rainbow Sticks Siege", "PC", "M", "shooter", "5V5 ONLINE", "Breach. Clear. Repeat.", "Five attackers breach walls and floors while five defenders fortify the room in tactical rounds.", "Destruction|Operators|Tactics"),
"Gear Grinder": ("Spray", "PC", "E10+", "adventure", "1 PLAYER", "Lost, alone and a cat.", "A stray cat explores a neon cyber-city of robots, knocking things off shelves on purpose.", "Play as a cat|Robot city|Puzzles"),
"Clockwork Clash": ("Dodo 2", "PC", "T", "fighting", "5V5 ONLINE", "Defend the Ancient.", "Two teams of five heroes battle down three lanes to destroy the enemy's Ancient.", "MOBA|120 heroes|Free to play"),
"Zeppelin Zoom": ("Asfault 9", "POCKET", "E", "racing", "1-8 PLAYERS ONLINE", "Legends of the road.", "Hypercars race through cities at absurd speeds with barrel rolls, nitro and knockdowns.", "Hypercars|Nitro|Stunts"),
"Aerostat Ace": ("Microsoft Fright Simulator", "PC", "E", "sim", "1 PLAYER", "The whole world. Very scary.", "Fly real planes over the whole planet, from tiny props to jumbo jets, in real weather.", "Whole world|Real weather|Airliners"),
"Sky Captain Smash": ("Noodle Jump", "POCKET", "E", "runner", "1 PLAYER", "How high can you go?", "A little green doodle bounces up endless notebook-paper platforms, dodging monsters and holes.", "Endless jumping|Springs|Doodles"),
"Pilotwings Pro": ("Pilotwigs", "SWITCHBACK", "E", "sim", "1 PLAYER", "Take to the skies.", "Hang gliders, jetpacks and planes over a sunny island resort, landing on targets for medals.", "Flight lessons|Jetpack|Island"),
# L37-38
"Crystal Clash": ("Honkai: Star Snail", "PC", "T", "rpg", "1 PLAYER", "Hop aboard the train.", "Ride a star-faring express across worlds in turn-based battles with a growing crew.", "Turn-based|Space train|Gacha"),
"Gem Miner Gem": ("Pet Stimulator 99", "PC", "E", "sim", "ONLINE", "Hatch. Merge. Repeat.", "Hatch eggs, collect huge pets and break coins across endless themed worlds.", "Pets|Eggs|Trading"),
"Mole Mania": ("Whole Mania", "RETRO", "E", "puzzle", "1 PLAYER", "Dig the whole thing.", "A mole digs between the surface and underground to push a big iron ball out of each puzzle.", "Two layers|Puzzles|Game Boy classic"),
"Geode Golf": ("Box Fruits", "PC", "T", "adventure", "ONLINE", "Eat the fruit. Rule the sea.", "Sail between islands, eat devil fruits for wild powers and become the strongest pirate.", "Devil fruits|Sea events|PvP"),
"Diamond Dash Deluxe": ("Adopt Bee!", "PC", "E", "sim", "ONLINE", "Adopt. Raise. Trade.", "Adopt eggs and pets, raise them into neon legends and decorate your house with friends.", "Pets|Trading|Houses"),
"Prismatic Palace": ("Grow a Gordon", "PC", "E", "sim", "ONLINE", "Plant it. Watch it grow.", "Plant seeds, wait for rare mutations and sell your harvest to grow the best garden on the server.", "Seeds|Mutations|Garden"),
"Crystal Chronicles": ("The Legend of Zelma: Breath of the Mild", "SWITCHBACK", "E10+", "adventure", "1 PLAYER", "Open air. Open world.", "Wake up from a long sleep and explore a huge open kingdom: climb anything, glide anywhere.", "Climb anything|Paraglider|Shrines"),
"Kaleidoscope Kingdom": ("Lethal Comedy", "PC", "M", "horror", "1-4 PLAYERS", "Meet the quota.", "Scavenge scrap on abandoned moons with your crew to meet the company quota. Something is in there.", "Co-op horror|Scrap|Proximity chat"),
# L40
"Infinity Gauntlet Run": ("Grand Theft Avocado V", "NOVA", "M", "adventure", "1-30 PLAYERS ONLINE", "Three criminals. One city.", "Three very different criminals pull off huge heists across a sunny city that's half Los Angeles.", "Open world|Heists|Online"),
"Mind Craft Infinite": ("Drawers", "PC", "T", "horror", "1-4 PLAYERS ONLINE", "Don't open the wrong one.", "A hotel of a hundred doors, and something different waiting behind every single one.", "Roblox horror|Co-op|100 doors"),
"Final Boss Rush": ("Super Mario Bruhs 64", "SWITCHBACK", "E", "platformer", "1 PLAYER", "Jump into paintings.", "The plumber's first 3D adventure: leap into paintings in a castle and collect 120 power stars.", "3D platformer|120 stars|Castle"),
"Game of the Year Edition": ("Pocketmon Scarlett", "SWITCHBACK", "E", "rpg", "1-4 PLAYERS", "Open world. Catch them all.", "Explore an open region with a ride-able legend, catching hundreds of pocket monsters.", "Open world|Co-op|Terastal"),
"Steal a Game 2": ("Roblocks", "PC", "E10+", "sandbox", "ONLINE", "Powering imagination.", "Millions of games made by players, from obbies to tycoons. Including, somewhere, this one.", "Obbies|Tycoons|Make your own"),
}
