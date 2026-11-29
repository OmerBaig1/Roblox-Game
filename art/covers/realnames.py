"""Name audit (Nov 29): every game -> the real released game it parodies, plus renames so each is obvious at a glance."""
REAL = {
"Abzoo":"ABZU","Ace Combat Wombat":"Ace Combat","Adopt Bee!":"Adopt Me!","Age of Mythologee":"Age of Mythology","Amnesiac":"Amnesia: The Dark Descent",
"Among Bus":"Among Us","Angry Parrots":"Angry Birds","Animal Bossing":"Animal Crossing","Apex Legendz":"Apex Legends","Armored Chore":"Armored Core",
"Asfault 9":"Asphalt 9","Assassin's Greed: Black Flag":"Assassin's Creed IV: Black Flag","Assassin's Greed: Odd-yssey":"Assassin's Creed Odyssey","Assassin's Greed: Oranges":"Assassin's Creed Origins",
"Bald Dude's Gate 3":"Baldur's Gate 3","Banjo-Kazoomie":"Banjo-Kazooie","Battlefeel 1":"Battlefield 1","Battleshrimp":"Battleship","Bayblade Burst":"Beyblade Burst",
"Bed Space":"Dead Space","Beet Saber":"Beat Saber","Bendy and the Pink Machine":"Bendy and the Ink Machine","Bioshocked":"BioShock","Blocko Galaxy Wars":"LEGO Star Wars",
"Boarderlands":"Borderlands","Bomber Gran":"Bomberman","Box Fruits":"Blox Fruits","Braid Braid":"Braid","Brawl Stairs":"Brawl Stars","Call of Booty":"Call of Duty",
"Candy Crash Saga":"Candy Crush Saga","Castlevanilla":"Castlevania","Catman: Arkham Asylum":"Batman: Arkham Asylum","Celestay":"Celeste","Chill Climb Racing":"Hill Climb Racing",
"Chrono Trigger Happy":"Chrono Trigger","Circus Charlie Horse":"Circus Charlie","Clash Royal-tea":"Clash Royale","Clash of Clams":"Clash of Clans","Club Pengwin":"Club Penguin",
"Cod of War":"God of War","Cookie Crunch Run":"Cookie Run","Cookie Klicker":"Cookie Clicker","Cooking Mamma":"Cooking Mama","Counter-Stroke":"Counter-Strike",
"Crash Bandicoop":"Crash Bandicoot","Crossy Toad":"Crossy Road","Crust":"Rust","Cup Hat":"Cuphead","Cut the Soap":"Cut the Rope","Cyberpunk 2078":"Cyberpunk 2077",
"Daft Raft":"Raft","Dark Soles":"Dark Souls","Dead by Midnight":"Dead by Daylight","Deep Rock Garlic":"Deep Rock Galactic","Dentistry":"Destiny","Desert Strife":"Desert Strike",
"Detroit: Become Toaster":"Detroit: Become Human","Deus Next":"Deus Ex","Devil May Nubs V":"Devil May Cry 5","Diablow":"Diablo","Dig Dug Deeper":"Dig Dug","Dodo 2":"Dota 2",
"Donut Countee":"Donut County","Dragon Quest-ion":"Dragon Quest","Dragon's Dog-ma":"Dragon's Dogma","Drawers":"Doors","Dying Lite":"Dying Light","Ecco the Dolphone":"Ecco the Dolphin",
"Elden Ding":"Elden Ring","Elite Dangerless":"Elite Dangerous","FIFO Soccer 98":"FIFA 98","Fall Toys":"Fall Guys","Fallout: New Vegans":"Fallout: New Vegas","Far Cry Baby":"Far Cry",
"Feeding Frenzy Fries":"Feeding Frenzy","Final Fanta-sea":"Final Fantasy","Finding Nemoji":"Finding Nemo","Five Nights at Teddy's":"Five Nights at Freddy's","Flappy Bard":"Flappy Bird",
"Floodborne":"Bloodborne","Fortnut":"Fortnite","Forza Horizontal":"Forza Horizon","Fractorio":"Factorio","Froggo":"Frogger","Frostpunch":"Frostpunk",
"Frozen Throne Wars":"Warcraft III: The Frozen Throne","Galagoo":"Galaga","Gang Beets":"Gang Beasts","Gemshin Impact":"Genshin Impact","Geometry Splash":"Geometry Dash",
"Getting Over It With Bennett Toddy":"Getting Over It with Bennett Foddy","Ghost of Sushima":"Ghost of Tsushima","Ghostdusters":"Ghostbusters","Ghostjogger":"Ghostrunner",
"Gloom Eternal":"Doom Eternal","Goat Stimulator":"Goat Simulator","Golf With Your Foes":"Golf With Your Friends","Grand Theft Avocado V":"Grand Theft Auto V","Grand Theft Avocado VI":"Grand Theft Auto VI",
"Grandy":"Granny","Grow a Gordon":"Grow a Garden","Guitar Zero":"Guitar Hero","Gundumb Breaker":"Gundam Breaker","Half-Lite":"Half-Life","Half-Lite: Alex":"Half-Life: Alyx",
"Hallo":"Halo","Hallo Infinite":"Halo Infinite","Harry's Mod":"Garry's Mod","Hatman":"Hitman","Herbal Space Program":"Kerbal Space Program","Hollow Knite":"Hollow Knight",
"Honkai: Star Snail":"Honkai: Star Rail","Horizon Zero Yawn":"Horizon Zero Dawn","Hotline Maimi":"Hotline Miami","How to Drain Your Dragon":"How to Train Your Dragon","Human: Fell Flat":"Human: Fall Flat",
"Hungry Shark Evilution":"Hungry Shark Evolution","Ice Slippers":"Ice Climber","Indiana Bones":"Indiana Jones and the Great Circle","It Takes Glue":"It Takes Two","Jack and Waxter":"Jak and Daxter",
"Jello Neighbor":"Hello Neighbor","Jetpack Toyride":"Jetpack Joyride","Just Dunce":"Just Dance","Katamari Dramacy":"Katamari Damacy","Kingdom Hearths":"Kingdom Hearts",
"Kirbo's Dream Land":"Kirby's Dream Land","League of Leggings":"League of Legends","Left 4 Bread":"Left 4 Dead","Lethal Comedy":"Lethal Company","Life is Strange-r":"Life is Strange",
"Little Big Plant":"LittleBigPlanet","Little Nightmarez":"Little Nightmares","Lollipop Chainsoar":"Lollipop Chainsaw","Luigo's Mansion":"Luigi's Mansion","Marco Kart":"Mario Kart",
"Marco Party":"Mario Party","Marvel's Spider-Can":"Marvel's Spider-Man","Mass Defect":"Mass Effect","Mechworrier":"MechWarrior","Mega Dan":"Mega Man","Metal Gear Salad":"Metal Gear Solid",
"Metro-Void":"Metroid","Metro-Void Prime":"Metroid Prime","Microsoft Fright Simulator":"Microsoft Flight Simulator","Minecrate":"Minecraft","Monkey Kong":"Donkey Kong",
"Monkey Kong Country":"Donkey Kong Country","Monopawly":"Monopoly","Monster Hunger":"Monster Hunter","Monument Valet":"Monument Valley","Mortal Wombat":"Mortal Kombat",
"Naru-toe Storm":"Naruto: Ultimate Ninja Storm","Nearly: Automata":"NieR: Automata","Need for Seed":"Need for Speed","Ni-Oh No":"Nioh","Ninja Garden":"Ninja Gaiden","No Man's Pie":"No Man's Sky",
"Noodle Jump":"Doodle Jump","Okamee":"Okami","One Peace":"One Piece: Pirate Warriors","Only Uphill":"Only Up!","Oregon Trail Mix":"The Oregon Trail","Ori and the Bland Forest":"Ori and the Blind Forest",
"Outer Mild":"Outer Wilds","Outpast":"Outlast","Overbaked":"Overcooked","Overwash":"Overwatch","PUBG: Puddlegrounds":"PUBG: Battlegrounds","Pac-Can":"Pac-Man",
"Pacific Rimm":"Pacific Rim","Pang":"Pong","Pants vs. Zombies":"Plants vs. Zombies","Personal 5":"Persona 5","Pet Stimulator 99":"Pet Simulator 99","Phasmophonia":"Phasmophobia",
"Pilotwigs":"Pilotwings","Pirate 102":"Pirate101","Pirates of the Carrot-bean":"Pirates of the Caribbean: At World's End","Pitfall Panic":"Pitfall!","Plushmon Go":"Pokemon Go",
"Pocketmon Red":"Pokemon Red","Pocketmon Scarlett":"Pokemon Scarlet","Port Royalty":"Port Royale","Portul":"Portal","Prance Prance Revolution":"Dance Dance Revolution",
"Prince of Pursia":"Prince of Persia","Puppy Playtime":"Poppy Playtime","Quantum Breaker":"Quantum Break","Rainbow Sticks Siege":"Rainbow Six Siege","Ratchet & Crank":"Ratchet & Clank",
"Red Dead Redemp-chin":"Red Dead Redemption","Resident Weevil":"Resident Evil","Roblocks":"Roblox","Root Ninja":"Fruit Ninja","Rusty League":"Rocket League","SSX Tacky":"SSX Tricky",
"Saleway Surfers":"Subway Surfers","Samurai Slowdown":"Samurai Shodown","Sanic the Hedgehog":"Sonic the Hedgehog","Satisfactoree":"Satisfactory","Sea Hogs":"Sea Dogs","Sea of Robbers":"Sea of Thieves",
"Sekiwo: Shadows Die Thrice":"Sekiro: Shadows Die Twice","Shades":"Hades","Shadow Bite 2":"Shadow Fight 2","Shadow of the Tomb Rater":"Shadow of the Tomb Raider","Shovel Night":"Shovel Knight",
"Sid Meier's Parrots!":"Sid Meier's Pirates!","Silent Bill":"Silent Hill","Skull and Phones":"Skull and Bones","Sky Pirates of Arcadia":"Skies of Arcadia","Snake Pass-word":"Snake Pass",
"Snore":"Spore","Space Raiders":"Space Invaders","Spelunky Spunk":"Spelunky","Splash Team Racing":"Crash Team Racing","Splatune":"Splatoon","Spray":"Stray","Spyrow":"Spyro the Dragon",
"Star Bores":"Star Wars Battlefront","Star Fax":"Star Fox","Stardew Volley":"Stardew Valley","Starfeld":"Starfield","Steal a Brainrut":"Steal a Brainrot","Steam Fortress 2":"Team Fortress 2",
"Steamworld Digg":"SteamWorld Dig","Steep Slopes":"Steep","Subnaughtica":"Subnautica","Super Donkey Ball":"Super Monkey Ball","Super Marco Galaxy":"Super Mario Galaxy",
"Super Mario Bruhs":"Super Mario Bros.","Super Mario Bruhs 64":"Super Mario 64","Super Smush Bros":"Super Smash Bros.","Superhot Sauce":"Superhot","Sweet Fighter II":"Street Fighter II",
"Tekkon 8":"Tekken 8","Temple Ruin":"Temple Run","Terrarium":"Terraria","Tetrus":"Tetris","The Elder Trolls: Skyrim":"The Elder Scrolls V: Skyrim","The Last of Uz":"The Last of Us",
"The Legend of Zelma":"The Legend of Zelda","The Legend of Zelma: Breath of the Mild":"The Legend of Zelda: Breath of the Wild","The Long Darkish":"The Long Dark","The Mattress":"The Matrix: Path of Neo",
"The Secret of Donkey Island":"The Secret of Monkey Island","The Slims":"The Sims","The Taco Principle":"The Talos Principle","The Twitcher 3":"The Witcher 3","Timesplitters Splat":"TimeSplitters",
"Titanfail":"Titanfall","Tomb Rater":"Tomb Raider","Total Bore: Shogun":"Total War: Shogun","Transforkers":"Transformers: War for Cybertron","Trident Turismo":"Gran Turismo",
"Trollercoaster Tycoon":"RollerCoaster Tycoon","Twisted Medal":"Twisted Metal","Uncharred":"Uncharted","Undertail":"Undertale","Untitled Moose Game":"Untitled Goose Game",
"Valorent":"Valorant","Vampire Thrivers":"Vampire Survivors","Vampurr":"Vampyr","Watch Hogs":"Watch Dogs","Wayman Legends":"Rayman Legends","Webkins Whirl":"Webkinz World",
"Wee Sports Bowling":"Wii Sports","Whole Mania":"Mole Mania","World of Warcrafts":"World of Warcraft",
}
# Current name -> clearer name (one letter or sound off the real title). Everything else already reads clearly.
# Super Mario Bruhs / 64 keep the exact "Mario" from before; flagged to the user.
RENAME = {
"Amnesiac":"Amnesia: The Dark Dissent","Angry Parrots":"Angry Birbs","Assassin's Greed: Oranges":"Assassin's Greed: Origins",
"Bald Dude's Gate 3":"Baldur's Gait 3","Blocko Galaxy Wars":"LEGGO Star Warz","Bomber Gran":"Bomberdan","Braid Braid":"Braided",
"Cup Hat":"Cuphed","Dead by Midnight":"Dead by Daylite","Dentistry":"Dentiny","Desert Strife":"Dessert Strike",
"Devil May Nubs V":"Devil May Cri V","Dodo 2":"Doda 2","Drawers":"Doorz","Feeding Frenzy Fries":"Feeding Frenzie",
"Froggo":"Froggerz","Frozen Throne Wars":"Wartcraft III: The Frozen Throne","Ghostjogger":"Ghostrunna","Grandy":"Grannie",
"Hatman":"Hitmann","Ice Slippers":"Ice Slimber","Microsoft Fright Simulator":"Microsofa Flight Simulator","Pang":"Pongg",
"Pitfall Panic":"Pitfail!","Samurai Slowdown":"Samurai Showdown","Sea Hogs":"Sea Dawgs","Shades":"Haydes",
"Sky Pirates of Arcadia":"Skies of Arcadio","Spelunky Spunk":"Spelunkey","Trident Turismo":"Grand Turismo","Whole Mania":"Mole Manya",
}

if __name__ == "__main__":
    from briefs import B
    RENAME.update({"Marco Kart": "Mario Kartz", "Marco Party": "Mario Partee", "Super Marco Galaxy": "Super Mario Galaxee"})
    # REAL is keyed by the pre-Nov-29 names; briefs.py now uses the new ones
    assert {RENAME.get(n, n) for n in REAL} == set(B)
    names = sorted(REAL)
    assert len(names) == 271 and set(REAL) == set(names), (len(names), set(names) ^ set(REAL))
    assert set(RENAME) <= set(names)
    final = [RENAME.get(n, n) for n in names]
    assert len(set(final)) == 271 and not set(RENAME.values()) & set(names), "duplicate name"
    with open("name_audit.md", "w", encoding="utf8") as f:
        f.write("| # | Real game | Current name | New name |\n|---|---|---|---|\n")
        for i, n in enumerate(sorted(names, key=lambda n: REAL[n].lower()), 1):
            f.write(f"| {i} | {REAL[n]} | {n} | {('**' + RENAME[n] + '**') if n in RENAME else 'keep'} |\n")
    print("ok", len(RENAME), "renames")
