--[[
	STEAL A GAME - CONFIG
	Every balance number lives here. Change these to tune the game.
]]

local C = {}
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local M = Enum.Material

------------------------------------------------------------------
-- GENERAL
------------------------------------------------------------------
C.START_CASH = 0
C.ROTATE_TIME = 420             -- every 7 minutes every vault level gets brand-new random games on its pedestals
C.LOCK_TIME = 90                -- seconds a base stays locked (the timer pauses while you're being chased)
C.SELL_MULTIPLIER = 30          -- an installed game sells for (income per second x this)
C.UNINSTALLED_SELL = 10         -- a game that isn't installed yet sells for (its level's base income x this)
C.MAX_HELD = 1                  -- games a player can hold at once
C.MAX_HELD_PASS = 2             -- ...with the 2x Steal game pass
-- Can a thief at this offset from a case really reach it? The prompt's own limit runs on their screen, which an exploit can
-- skip, so the server checks too. Generous sideways (the server sees a fast runner late), strict on height: the next floor up
-- or down is out of reach.
function C.inStealReach(offset, speed)
	local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
	return math.abs(offset.Y) <= 14 and flat <= 24 + speed * 0.3
end
C.SAVE_STORE = "StealAGameSave_v3" -- v3: full reset Oct 28 (v2 still holds everyone's old saves)
C.AUTOSAVE_TIME = 60

------------------------------------------------------------------
-- GAME INCOME (fixed bands: hidden until installed, but never random)
------------------------------------------------------------------
-- A copy earns INCOME_BASE x AREA_STEP^(area-1) x SUB_STEP^(sublevel-1) x RARITY_MULT[rarity] per second.
-- The bands are set so a deeper area always earns more, with two narrow exceptions (checked by EconomyTest):
--   * a Legendary may earn slightly more (<= 10%) than a Common from the very next area
--   * a premium rarity (Mythic and up) may beat the next area's Common and Uncommon, but nothing better
C.INCOME_BASE = 3
C.AREA_STEP = 2.2
C.SUB_STEP = 1.2
C.RARITY_MULT = {1, 1.15, 1.35, 1.6, 1.925, 2.0, 2.1, 2.2, 2.3, 2.4}
C.PEDESTALS = 6                 -- game slots in every vault level (the level's other games rotate through them)
-- where they stand: {x as a fraction of the half-width, z as a fraction of the level's length}. Two outer columns and
-- an inner pair, clear of the runner down the middle (the main running lane). All in the entrance half of the level, with the
-- guard and its counter behind them (GUARD_POST_Z): the way out is never past the guard, so no game is unfairer than another.
C.PEDESTAL_LAYOUT = {{-0.62, 0.14}, {0.62, 0.14}, {-0.36, 0.26}, {0.36, 0.26}, {-0.62, 0.38}, {0.62, 0.38}}
C.GUARD_POST_Z = 0.74

------------------------------------------------------------------
-- RARITY (rolled for every copy of a game)
------------------------------------------------------------------
-- Common to Legendary can show up at ANY level, but the rarer ones are much,
-- much harder to get at low levels. The top rarities only appear deep in the vault.
C.RARITIES = {
	{Name = "Common",    Color = rgb(190, 190, 190)},
	{Name = "Uncommon",  Color = rgb(85, 200, 90)},
	{Name = "Rare",      Color = rgb(60, 130, 255)},
	{Name = "Epic",      Color = rgb(170, 70, 255)},
	{Name = "Legendary", Color = rgb(255, 170, 0)},
	-- the premium rarities unlock one by one as you go deeper (MinArea = the first area they can drop in)
	{Name = "Mythic",    Color = rgb(255, 50, 90),   MinArea = 4},
	{Name = "Godly",     Color = rgb(255, 230, 80),  MinArea = 7},
	{Name = "Secret",    Color = rgb(20, 255, 220),  MinArea = 10},
	{Name = "Celestial", Color = rgb(255, 150, 255), MinArea = 14},
	{Name = "Infinity",  Color = rgb(255, 255, 255), MinArea = 18},
}
C.RARITY_INSTALL_MULT = 1.25    -- each rarity step takes this much longer to install
-- HIDDEN (never shown or told to players): a secret game that finishes installing when the owner has gone this long
-- without an Epic-or-better install is raised to EPIC_GUARANTEE_R before it is revealed
C.EPIC_GUARANTEE_TIME = 15 * 60
C.EPIC_GUARANTEE_R = 4
-- also hidden: the Nth game a player ever gets from the Vault is at least this rarity (2nd Rare, 3rd Epic)
C.FIRST_GAMES_RARITY = {[2] = 3, [3] = 4}
-- no game takes longer than this to install while you're online (install seconds; ONLINE_INSTALL_RATE is 1 a second)
C.MAX_INSTALL_TIME = 8 * 60
function C.rarityMult(r)
	return C.RARITY_MULT[r] or 1
end
-- What a copy of rarity r from this level earns per second: the ONE place income is decided (saves don't store it).
-- Each rarity earns at least $1 more than the one below: rounding alone would tie the cheapest games ($3.00 and $3.45).
function C.gameIncome(level, r)
	local base, income = C.LEVELS[level].IncomeBase, 0
	for step = 1, r do
		income = math.max(income + 1, math.floor(base * C.rarityMult(step) + 0.5))
	end
	return income
end
function C.rarityAllowed(level, r)
	return C.LEVELS[level].ZoneIndex >= (C.RARITIES[r].MinArea or 1)
end
-- THE FUSING MACHINE: C.FUSE_COPIES of the same game at the same rarity make one at the next rarity, as far as that
-- game's own area allows (the same limit the Vault drops by). Returns the next rarity, or nil at the top.
C.FUSE_COPIES = 3
C.FUSE_REACH = 60 -- how close to the machine you must stand, in studs (the server checks)
function C.fuseNext(level, r)
	local nextR = r + 1
	if C.RARITIES[nextR] and C.rarityAllowed(level, nextR) then
		return nextR
	end
	return nil
end
-- How likely each step up in rarity is, from level 1 (tiny) to level 50 (much better)
C.RARITY_RATIO_LOW = 0.12
C.RARITY_RATIO_HIGH = 0.6

function C.rarityWeights(level)
	local t = (level - 1) / math.max(1, C.NUM_LEVELS - 1)
	local ratio = C.RARITY_RATIO_LOW + (C.RARITY_RATIO_HIGH - C.RARITY_RATIO_LOW) * t
	local weights = {}
	for r in ipairs(C.RARITIES) do
		weights[r] = C.rarityAllowed(level, r) and ratio ^ (r - 1) or 0
	end
	return weights
end

------------------------------------------------------------------
-- INDEX REWARDS (claim each game the first time you find it)
------------------------------------------------------------------
function C.indexReward(level, r)
	local L = C.LEVELS[level]
	return {
		Cash = math.floor(L.IncomeBase * 50 * C.rarityMult(r) ^ 2),
		Speed = math.floor(C.guardPoints(level) * 0.04 * (1 + (r - 1) * 0.25)),
	}
end

------------------------------------------------------------------
-- DAILY LOGIN (7-day streak; missing a day starts it over)
------------------------------------------------------------------
-- Cash rewards pay Percent of the cash you hold when you claim, never less than Amount (or Cash).
C.DAILY = {
	{Kind = "cash", Percent = 5, Amount = 500, Text = "5% of your cash"},
	{Kind = "game", Rarity = 4, Levels = {3, 7}, Text = "Epic Game"},
	{Kind = "cash", Percent = 10, Amount = 2500, Text = "10% of your cash"},
	{Kind = "speed", Amount = 1500, Text = "+1,500 Speed"},
	{Kind = "cash", Percent = 20, Amount = 15000, Text = "20% of your cash"},
	{Kind = "speed", Amount = 5000, Text = "+5,000 Speed"},
	{Kind = "game", Rarity = 5, Levels = {6, 11}, Percent = 25, Cash = 50000, Text = "Legendary Game + 25% cash"},
}

------------------------------------------------------------------
-- ROBUX SHOP
-- Create these in the Creator Hub (your experience > Monetization), then paste
-- each ID below. Items with Id = 0 show in the shop as "Coming soon".
------------------------------------------------------------------
C.GAMEPASSES = {
	{Key = "VIP", Id = 2104600308, Name = "VIP", Desc = "+15% money, +15% speed, a VIP title, a crown and a golden base", Price = 499, Featured = true},
	{Key = "DoubleMoney", Id = 2107156291, Name = "2x Money", Desc = "Every game in your base earns double!", Price = 199},
	{Key = "DoubleSpeed", Id = 2105716296, Name = "2x Speed", Desc = "Run twice as fast as everyone else!", Price = 149},
	{Key = "DoubleSteal", Id = 2105098308, Name = "2x Steal", Desc = "Carry 2 games at once, forever!", Price = 250},
}
-- Spin the Lucky Wheel again without waiting a day
C.SPIN_PRODUCT = {Key = "Spin", Id = 3737949890, Name = "Extra Spin", Price = 25}
-- Reset your base lock to full (C.LOCK_TIME). Click the lock timer on your HUD to buy it.
-- Create a 9 Robux developer product named "Reset Base Lock" and paste its ID here; 0 = not on sale yet.
C.LOCK_RESET_PRODUCT = {Key = "LockReset", Id = 3737949901, Name = "Reset Base Lock", Price = 9}
-- Collect every playtime reward right now
C.PLAYTIME_SKIP_PRODUCT = {Key = "SkipPlaytime", Id = 3737949910, Name = "Skip All", Price = 150}
-- Install a game instantly: 9 Robux for every 30 minutes it still needs.
-- Make one developer product per price below (Steps x 9 Robux) and paste its ID.
C.SKIP_SECONDS_PER_STEP = 1800
-- These accounts (and anyone testing in Studio) install instantly for free
C.ADMIN_USER_IDS = {560259012, 214421154} -- FaZeghostcamox, OverlordX102
C.SKIP_ROBUX_PER_STEP = 9
C.SKIP_PRODUCTS = {
	{Steps = 1, Id = 3737949921}, {Steps = 2, Id = 3737949987}, {Steps = 3, Id = 3737949995}, {Steps = 4, Id = 3737950004},
	{Steps = 6, Id = 3737950014}, {Steps = 8, Id = 3737950066}, {Steps = 12, Id = 3737950072}, {Steps = 16, Id = 3737950077},
	{Steps = 24, Id = 3737950084}, {Steps = 48, Id = 3737950092},
}

C.PRODUCTS = {
	-- Section decides where it shows in the shop: "featured", "boost", "speed" or "cash"
	{Key = "Starter", Section = "featured", Id = 3737949646, Name = "Starter Pack", Desc = "$25K, +5,000 speed and an Epic game (once per player)", Price = 99, OneTime = true},
	{Key = "Treadmill", Section = "boost", Id = 3737949659, Name = "Treadmill Upgrade", Desc = "Unlock your next treadmill instantly", Price = 149},
	-- SPEED PACKS: a fixed amount of speed (same units as the speed counter)
	{Key = "SpeedS", Section = "speed", Id = 3737949667, Name = "Speed Snack", Amount = 10000, Price = 9},
	{Key = "SpeedM", Section = "speed", Id = 3737949673, Name = "Speed Boost", Amount = 100000, Price = 29},
	{Key = "SpeedL", Section = "speed", Id = 3737949716, Name = "Speed Surge", Amount = 1000000, Price = 79},
	{Key = "SpeedXL", Section = "speed", Id = 3737949723, Name = "Speed Storm", Amount = 10000000, Price = 199},
	{Key = "SpeedXXL", Section = "speed", Id = 3737949728, Name = "Speed Supernova", Amount = 100000000, Price = 449},
	-- CASH PACKS: minutes of your base's income (the shop shows the exact amount you'd get), never less than Min.
	-- Sized against what upgrades cost: the next case/floor costs ~5-70 minutes of income at every stage, so even the
	-- Handful buys an upgrade or two. Costs grow x1.55 per case, so a pack buys only a handful of steps however big
	-- your base is. Bigger packs give more cash per Robux (3.3 -> 10 minutes per Robux).
	{Key = "Cash5", Section = "cash", Id = 3737949736, Name = "Cash Handful", Minutes = 30, Min = 5000, Price = 9},
	{Key = "CashS", Section = "cash", Id = 3737949804, Name = "Cash Stack", Minutes = 120, Min = 25000, Price = 25},
	{Key = "CashL", Section = "cash", Id = 3737949813, Name = "Cash Vault", Minutes = 480, Min = 150000, Price = 79},
	{Key = "CashXL", Section = "cash", Id = 3737949823, Name = "Cash Mountain", Minutes = 2160, Min = 1000000, Price = 249},
	{Key = "CashXXL", Section = "cash", Id = 3737949833, Name = "Cash Planet", Minutes = 7200, Min = 5000000, Price = 699},
}

------------------------------------------------------------------
-- LUCKY SPIN (free once a day, at the booth beside the vault entrance)
------------------------------------------------------------------
C.SPIN_COOLDOWN = 86400
-- Wheel order (clockwise from the top): warm and cool colours alternate so neighbouring slices never look alike.
-- Weight is the chance (out of the total, 100); the order doesn't change the odds.
C.SPIN_REWARDS = {
	{Text = "Cash",           Kind = "cash",  Minutes = 5,  Min = 1000,  Weight = 28, Color = rgb(30, 165, 70),   Icon = "\u{1F4B5}"},
	{Text = "Money x2",       Kind = "boost", Stat = "Money", Mult = 2, Minutes = 10, Weight = 9,  Color = rgb(230, 40, 120), Icon = "\u{1F911}"},
	{Text = "+5% Speed",      Kind = "speed", Percent = 5,  Min = 300,   Weight = 24, Color = rgb(30, 100, 235),  Icon = "\u{1F45F}"},
	{Text = "Big Cash",       Kind = "cash",  Minutes = 25, Min = 6000,  Weight = 12, Color = rgb(250, 185, 20),  Icon = "\u{1F4B0}"},
	{Text = "Epic Game",      Kind = "game",  Rarity = 4,                Weight = 5,  Color = rgb(125, 40, 215),  Icon = "\u{1F3AE}"},
	{Text = "Speed x1.5",     Kind = "boost", Stat = "Speed", Mult = 1.5, Minutes = 10, Weight = 14, Color = rgb(0, 165, 170), Icon = "\u{26A1}"},
	{Text = "Legendary Game", Kind = "game",  Rarity = 5,                Weight = 1,  Color = rgb(235, 80, 10),  Icon = "\u{1F451}"},
	{Text = "+15% Speed",     Kind = "speed", Percent = 15, Min = 1000,  Weight = 7,  Color = rgb(70, 45, 190),  Icon = "\u{1F680}"},
}

------------------------------------------------------------------
-- PLAYTIME REWARDS (every 10 minutes you play, each session)
-- Text is what the gift card says, so it must match what the reward really gives. A cash gift is worth `Minutes`
-- of your income (at least `Min`): its card shows the real amount for you instead of this text.
------------------------------------------------------------------
C.PLAYTIME = {
	{Minute = 10, Text = "+3% Speed",   Kind = "speed", Percent = 3,  Min = 200,  Icon = "\u{1F45F}", Color = rgb(80, 170, 255)},
	{Minute = 20, Text = "8 minutes of income",     Kind = "cash",  Minutes = 8,  Min = 2000, Icon = "\u{1F4B0}", Color = rgb(255, 210, 60)},
	{Minute = 30, Text = "2\u{00D7} Speed for 10 minutes", Kind = "boost", Stat = "Speed", Mult = 2, Minutes = 10, Icon = "\u{26A1}", Color = rgb(0, 200, 255)},
	{Minute = 40, Text = "20 minutes of income",    Kind = "cash",  Minutes = 20, Min = 6000, Icon = "\u{1F4B5}", Color = rgb(90, 220, 90)},
	{Minute = 50, Text = "2\u{00D7} Money for 10 minutes", Kind = "boost", Stat = "Money", Mult = 2, Minutes = 10, Icon = "\u{1F911}", Color = rgb(255, 150, 40)},
	{Minute = 60, Text = "1 Epic or Legendary game", Kind = "game",  Rarity = 4, Mystery = true, Icon = "\u{2753}", Color = rgb(190, 90, 255)},
}

------------------------------------------------------------------
-- AREA COMPLETION (find every game in an area for a big reward)
------------------------------------------------------------------
function C.areaReward(zi)
	local last = C.ZONES[zi].LastLevel
	local L = C.LEVELS[last]
	return {
		Cash = math.floor(L.IncomeBase * 3000),
		Speed = math.floor(C.guardPoints(last) * 0.25),
	}
end

------------------------------------------------------------------
-- INSTALLING (downloads)
------------------------------------------------------------------
-- Level N's typical install time = INSTALL_BASE x INSTALL_GROWTH^(N-1) seconds.
-- Rarer games (lower spawn chance) and higher-earning copies take longer.
C.INSTALL_BASE = 20
C.INSTALL_GROWTH = 1.09
C.ONLINE_INSTALL_RATE = 1       -- install seconds gained per real second while you're in the game
C.OFFLINE_INSTALL_RATE = 0.5    -- ...and while you're offline
C.OFFLINE_CASH_RATE = 0.5       -- share of your games' income earned while you're offline (time away is capped at 30 days)

------------------------------------------------------------------
-- SPEED  (the number on screen is "speed points")
------------------------------------------------------------------
-- Players start at START_SPEED points. Your real walk speed grows with the
-- points, but more slowly, so millions of points are still playable:
-- real speed = REAL_BASE_SPEED x (points / START_SPEED) ^ REAL_SPEED_POWER
C.START_SPEED = 1000
C.REAL_BASE_SPEED = 32
C.REAL_SPEED_POWER = 0.165      -- tuned so the deepest level's recommended speed (~7.7B, depth 50) lands just under MAX_REAL_SPEED
C.MAX_REAL_SPEED = 450
C.CARRY_MULTIPLIER = 1          -- speed while carrying a stolen game (1 = no slowdown, so your speed number vs the shopkeeper's decides who wins)

function C.realSpeed(points)
	points = math.max(points or C.START_SPEED, 1)
	return math.min(C.MAX_REAL_SPEED, C.REAL_BASE_SPEED * (points / C.START_SPEED) ^ C.REAL_SPEED_POWER)
end

-- Treadmills: 15 machines, level 0 (free) to level 14. TREAD_GAINS is the speed each gives per second, about 2.6x the one
-- before, ending near the old 41-level ladder's 700k/s so the time needed to train for each vault level hasn't changed
-- (4 to 17 minutes per step, measured against C.recommendedSpeed).
-- TREAD_COSTS[n] buys level n. Nov 30 (user: far too expensive, it put players off): each costs about 3 minutes (first)
-- to 8 minutes (last) of the income a player has when they want it: the deepest vault level the previous machine trains
-- for in about 5 minutes a step, with a base of Common/Uncommon games from there. The old prices ran from 3 minutes to
-- about 147 hours (treadmill 14 was $6T). Smoothed so each machine costs ~19% more per point of speed it adds than the
-- one before (TreadModels_Test), from $1,250 to $11,500 per point.
C.TREAD_GAINS = {1, 3, 8, 20, 50, 130, 350, 900, 2500, 6500, 17000, 45000, 120000, 320000, 800000}
C.TREAD_COSTS = {2500, 7500, 21e3, 62e3, 200e3, 650e3, 1.9e6, 6.6e6, 20e6, 61e6, 193e6, 612e6, 1.94e9, 5.5e9}
C.TREAD_MAX_LEVEL = #C.TREAD_COSTS
C.TREAD_SAVE_VERSION = 2 -- saves without this hold a level on the old 0-40 ladder

-- the price of going from `level` to the next one
function C.treadCost(level)
	return C.TREAD_COSTS[level + 1]
end
-- The exact amount the treadmill gives every second
function C.treadGain(level)
	return C.TREAD_GAINS[math.clamp(level, 0, C.TREAD_MAX_LEVEL) + 1]
end
-- An old 0-40 level becomes the first new treadmill that's at least as fast, so nobody trains slower after the change
function C.treadLevelFromOld(old)
	local rate = 1.4 ^ old
	for level = 0, C.TREAD_MAX_LEVEL do
		if C.TREAD_GAINS[level + 1] >= rate then
			return level
		end
	end
	return C.TREAD_MAX_LEVEL
end

-- Shopkeepers (speed points, same scale as players)
-- Difficulty is measured on the original 50-level scale ("depth"): the 40 levels spread evenly over depths 1-50, so
-- the treadmill and speed tuning still lands the deepest level just under MAX_REAL_SPEED.
C.GUARD_START_POINTS = 700
C.GUARD_POINT_GROWTH = 1.32     -- each depth step deeper is this much faster
C.GUARD_ZONE_JUMP = 1.25        -- ...plus this much every 5 depth steps (depth 50 is about 7 billion)
C.GUARD_IDLE_REAL_SPEED = 20
-- Walking home after a chase: a deliberate pace from the guard's own speed (times its roster Pace: heavy ones lumber,
-- nimble ones hurry), only quicker when it's far outside its own level, so it is never gone for long
C.GUARD_RETURN_FACTOR = 1.0     -- return speed = chase speed x this, kept between MIN and MAX
C.GUARD_RETURN_MIN = 80
C.GUARD_RETURN_MAX = 260
C.GUARD_FAR_DIST = 120          -- further than this from its post, it hurries: the rest of the way in about FAR_TIME s
C.GUARD_FAR_TIME = 2.5
-- Recovery for a guard that can't get home (the only time one ever teleports): stuck in place for STUCK_TIME
-- (after one jump to get free), out for longer than RETURN_TIMEOUT, or far from home with no player within
-- UNSEEN_DIST to see it. It vanishes in a puff of smoke and reappears at its post.
C.GUARD_STUCK_TIME = 2.5
C.GUARD_RETURN_TIMEOUT = 40
C.GUARD_UNSEEN_DIST = 200
-- Catching (GuardCatch): a guard must physically reach you. Its reach is the front of its body plus an arm's grab
-- (never more than REACH_MAX), measured where you are now AND where your own screen shows you both (your ping plus
-- the time the guard's movement takes to reach your screen). In reach = caught on that server tick; the grab and
-- laugh are only played afterwards (GRAB_TIME is just the length of the grab pose, it never delays the catch).
C.GUARD_GRAB_MARGIN = 2.5
C.GUARD_CHARGE_TIME = 2.6       -- the Minotaur: how long one charge lasts
C.GUARD_CHARGE_BOOST = 1.6      -- and how much faster than its normal speed
C.GUARD_REACH_MAX = 13
C.GUARD_REACH_PER_SCALE = 1.9   -- a giant's hands reach about this many times its scale (an arm is about 2.2)
C.GUARD_GRAB_TIME = 0.3
C.GUARD_GRAB_SLACK = 1.15
C.GUARD_LUNGE_BOOST = 1.15     -- the lunge: a burst of speed while the hands go out
C.GUARD_WHIFF_TIME = 0.5
C.GUARD_LAUGH_TIME = 1.2        -- stands laughing this long after a catch, then walks home
C.GUARD_INTERP_DELAY = 0.18     -- how long behind the server a guard appears on a player's screen, on top of ping (measured)
C.PLAYER_INTERP_DELAY = 0.16    -- how long behind the player's own screen the server sees them, on top of ping (measured)
C.GUARD_LAG_MAX = 0.3           -- pings above this count as this (a huge ping never stretches a reach)
C.GUARD_ACCEL_TIME = 0.35       -- from standing to full chase speed
C.GUARD_TURN_RATE = 6           -- radians a second when turning on the spot (no snapping round)
C.GUARD_REACTION = 0.6
C.GUARD_GIVE_UP = 120
-- THE RULE: at or above a level's recommended speed you can always get away. Against such a runner a guard never moves faster
-- than this share of their real speed, whatever its own speed or ability says. (The speed curve is so flat that the recommended
-- speed alone is only 2% faster than the guard, which lag can use up.) Below it, guards still out-run you.
C.GUARD_BEATEN_SHARE = 0.93
C.GUARD_CATCHUP = 30 -- below the recommended speed: this much on top, so the games being near the door doesn't make slow runners safe
C.GUARD_BEATEN_HOLD = 0.3 -- ...and it must stay in reach this long (seconds) to catch them
C.GUARD_LATE_LEVEL = 25         -- past this level shopkeepers get an extra speed-up
C.GUARD_LATE_GROWTH = 1.02
-- Shopkeepers are giants: this many times a player's size (level 1 up to level 50). Max fits under the level signs.
C.GUARD_SCALE_MIN = 4.2
C.GUARD_SCALE_MAX = 5.6
function C.guardScale(level)
	return C.GUARD_SCALE_MIN + (C.GUARD_SCALE_MAX - C.GUARD_SCALE_MIN) * (level - 1) / math.max(1, C.NUM_LEVELS - 1)
end
function C.guardPoints(level)
	local d = C.LEVELS[level].Depth
	local late = math.max(0, d - C.GUARD_LATE_LEVEL)
	return C.GUARD_START_POINTS * C.GUARD_POINT_GROWTH ^ (d - 1) * C.GUARD_ZONE_JUMP ^ math.floor((d - 1) / 5 + 1e-6) * C.GUARD_LATE_GROWTH ^ late
end

-- The speed shown on each level's hanging sign: a little faster than its shopkeeper,
-- rounded up to 2 significant digits so it reads cleanly (e.g. 1,234 -> 1,300)
C.RECOMMENDED_MARGIN = 1.1
function C.recommendedSpeed(level)
	local v = C.guardPoints(level) * C.RECOMMENDED_MARGIN
	local step = 10 ^ math.max(0, math.floor(math.log10(v)) - 1)
	return math.ceil(v / step) * step
end

C.SLAP_COOLDOWN = 0.8
C.SLAP_HIT_DELAY = 0.14        -- the slap lands as the arm sweeps across in front (the swing's strike frame)
C.STEAL_LEVEL_GRACE = 2         -- stolen games earn fully up to (deepest vault level you've stolen from + this)
C.ESCAPE_CONFIRM_TIME = 0.3     -- seconds you must stay out of the vault before the chase ends
C.FALL_RETURN_Y = -40           -- falling below this height returns any stolen games
-- Friends in the same server boost your cash: the first friend +10%, every friend after that +2.5% more.
-- It follows who is here right now, so a friend leaving and rejoining can never stack it twice.
C.VIP_BONUS = 1.15 -- the VIP game pass: this much more money and speed
C.FRIEND_FIRST_BOOST = 0.1
C.FRIEND_EXTRA_BOOST = 0.025
function C.friendBoost(n)
	return n > 0 and C.FRIEND_FIRST_BOOST + C.FRIEND_EXTRA_BOOST * (n - 1) or 0
end
C.SLAP_RANGE = 8

------------------------------------------------------------------
-- BASES
------------------------------------------------------------------
C.PLOT_W = 80                   -- fence to fence (bases are open, one-floor yards since Nov 29)
C.PLOT_D = 84                   -- only sets where the front gate is (FRONT = -PLOT_D / 2); each tier sets its own depth
C.FLOOR_H = 20
C.GROUND_H = 28
C.CASES_PER_ROW = 4             -- two either side of the middle aisle
C.BASE_ROW0 = 24                -- the first row of cases, this far behind the gate
C.BASE_ROW_GAP = 15             -- between rows (9 studs of floor between cases)
-- how deep a base with this many rows is, gate to back fence (the TOP 3 showcase takes the last 26)
function C.baseDepth(rows)
	return C.BASE_ROW0 + (rows - 1) * C.BASE_ROW_GAP + 26
end
C.START_CASES = 4
C.MAX_FLOORS = 1
-- PRICES (Nov 30): each step costs minutes of the income a player has by then, not seconds or hours.
-- Starter cases 5-8: $1.5K, $2.4K, $3.8K, $6.1K. A later tier's own cases start at TIER_CASE_SHARE of that tier's
-- price and each one after costs TIER_CASE_GROWTH times more (Deluxe: $20K, $26K ... Galaxy: $125M, $162M).
C.CASE_COST_BASE = 1500         -- price of case #5, each Starter case after costs CASE_COST_GROWTH times more (Nov 30b: was 2500 x 1.8)
C.CASE_COST_GROWTH = 1.6
C.TIER_CASE_SHARE = 0.5
C.TIER_CASE_GROWTH = 1.3

-- BASE TIERS: when every case of a tier is bought, the next upgrade rebuilds the base: room for more cases, and its
-- own fence, gate, case and showcase design (Base). A fully upgraded base holds 20 games.
C.BASE_TIERS = {
	{Name = "Starter Base", Cases = 8, Cost = 0,
		Wall = rgb(255, 246, 228), WallMat = M.SmoothPlastic, Wainscot = rgb(150, 105, 70), WainscotMat = M.WoodPlanks,
		Trim = rgb(255, 255, 255), TrimMat = M.SmoothPlastic, Floor = rgb(215, 190, 150), FloorMat = M.WoodPlanks, Tile = rgb(195, 165, 125),
		Pillar = rgb(255, 255, 255), PillarMat = M.Marble, Pedestal = rgb(70, 70, 85)},
	{Name = "Deluxe Base", Cases = 10, Cost = 40e3, -- Nov 30b: ~5 min of the income expected by then (L5); was 250K, before that 5M
		Wall = rgb(225, 238, 255), WallMat = M.SmoothPlastic, Wainscot = rgb(60, 95, 180), WainscotMat = M.SmoothPlastic,
		Trim = rgb(255, 205, 60), TrimMat = M.Metal, Floor = rgb(235, 235, 245), FloorMat = M.Marble, Tile = rgb(195, 205, 230),
		Pillar = rgb(245, 245, 250), PillarMat = M.Marble, Pedestal = rgb(50, 70, 140), Windows = true, Banners = true},
	{Name = "Mega Base", Cases = 12, Cost = 300e3, -- ~L9; was 5e6, before that 2e8
		Wall = rgb(240, 225, 255), WallMat = M.SmoothPlastic, Wainscot = rgb(120, 60, 200), WainscotMat = M.SmoothPlastic,
		Trim = rgb(255, 255, 255), TrimMat = M.Marble, Floor = rgb(245, 240, 255), FloorMat = M.Marble, Tile = rgb(215, 195, 250),
		Pillar = rgb(170, 110, 255), PillarMat = M.SmoothPlastic, Pedestal = rgb(90, 50, 160), Windows = true, Banners = true, Glow = true},
	{Name = "Ultimate Base", Cases = 15, Cost = 2e6, -- ~L13; was 75e6, before that 5e9
		Wall = rgb(255, 255, 255), WallMat = M.Marble, Wainscot = rgb(255, 200, 50), WainscotMat = M.Metal,
		Trim = rgb(255, 215, 80), TrimMat = M.Metal, Floor = rgb(255, 250, 235), FloorMat = M.Marble, Tile = rgb(255, 225, 140),
		Pillar = rgb(255, 215, 80), PillarMat = M.Metal, Pedestal = rgb(40, 40, 50), Windows = true, Banners = true, Glow = true, Statues = true},
	{Name = "Legendary Base", Cases = 18, Cost = 25e6, -- ~L19; was 1.5e9, before that 2e11
		Wall = rgb(255, 245, 225), WallMat = M.Marble, Wainscot = rgb(255, 150, 40), WainscotMat = M.Metal,
		Trim = rgb(255, 215, 80), TrimMat = M.Metal, Floor = rgb(255, 248, 235), FloorMat = M.Marble, Tile = rgb(255, 200, 120),
		Pillar = rgb(255, 170, 40), PillarMat = M.Metal, Pedestal = rgb(60, 40, 30), Windows = true, Banners = true, Glow = true, Statues = true},
	{Name = "Galaxy Base", Cases = 20, Cost = 250e6, -- ~L25; was 30e9, before that 8e12
		Wall = rgb(235, 230, 255), WallMat = M.SmoothPlastic, Wainscot = rgb(80, 50, 200), WainscotMat = M.SmoothPlastic,
		Trim = rgb(170, 230, 255), TrimMat = M.SmoothPlastic, Floor = rgb(240, 238, 255), FloorMat = M.Marble, Tile = rgb(190, 170, 255),
		Pillar = rgb(130, 90, 255), PillarMat = M.SmoothPlastic, Pedestal = rgb(30, 25, 60), Windows = true, Banners = true, Glow = true, Statues = true},
}
for _, tier in ipairs(C.BASE_TIERS) do
	tier.Rows = math.ceil(tier.Cases / C.CASES_PER_ROW)
end

-- the price of case number n while the base is at this tier
local function caseCost(n, tier)
	if tier <= 1 then
		return math.floor(C.CASE_COST_BASE * C.CASE_COST_GROWTH ^ (n - 5))
	end
	local k = n - C.BASE_TIERS[tier - 1].Cases -- 1 for the tier's first case
	return math.floor(C.BASE_TIERS[tier].Cost * C.TIER_CASE_SHARE * C.TIER_CASE_GROWTH ^ (k - 1))
end
-- old saves are refunded for removed case slots at the prices they were bought at (before Nov 30), never the new ones
local function legacyCaseCost(n)
	local cost = 150 * 1.55 ^ (n - 5)
	if n > 8 then
		cost *= 25
	end
	return math.floor(cost)
end

function C.tierCapacity(tier)
	return C.BASE_TIERS[tier].Cases
end

-- Turn a number of bought upgrades into floors (always 1), cases and base tier.
-- Upgrades go: cases until the tier is full, then the next tier, more cases...
function C.baseLayout(upgrades)
	local cases, tier = C.START_CASES, 1
	for _ = 1, upgrades or 0 do
		if cases < C.tierCapacity(tier) then
			cases += 1
		elseif tier < #C.BASE_TIERS then
			tier += 1
		else
			break
		end
	end
	return 1, cases, tier
end

-- What the next upgrade is: "case" or "tier" and its price (nil when maxed)
function C.nextUpgrade(floors, cases, tier)
	tier = tier or 1
	if cases < C.tierCapacity(tier) then
		return "case", caseCost(cases + 1, tier)
	elseif tier < #C.BASE_TIERS then
		return "tier", C.BASE_TIERS[tier + 1].Cost
	end
	return nil, nil
end

-- OLDER SAVES counted upgrades under other rules: no BaseV = the two-floor bases (cases, a floor, cases, a tier...),
-- BaseV 2 = one floor with rows of 6 (18/30/42/54/78/102 cases, a Studio test build). BaseV 3 is now (max 20).
-- An old count keeps its tier and its cases up to the tier's new limit; each case slot over it is refunded at the
-- price it cost. (Games that no longer fit go into the owner's hands on load: nothing is deleted.)
C.BASE_VERSION = 3
local V2_CAPS = {18, 30, 42, 54, 78, 102}
local function v2Layout(upgrades)
	local cases, tier = C.START_CASES, 1
	for _ = 1, upgrades or 0 do
		if cases < V2_CAPS[tier] then
			cases += 1
		elseif tier < #V2_CAPS then
			tier += 1
		else
			break
		end
	end
	return 1, cases, tier
end
local OLD_TIERS = {{4, 2}, {6, 2}, {8, 2}, {10, 2}, {12, 3}, {12, 4}} -- rows a floor, floors
function C.oldBaseLayout(upgrades)
	local floors, cases, tier = 1, C.START_CASES, 1
	for _ = 1, upgrades or 0 do
		local per = OLD_TIERS[tier][1] * 2
		if cases < floors * per then
			cases += 1
		elseif floors < OLD_TIERS[tier][2] then
			floors += 1
		elseif tier < #OLD_TIERS then
			tier += 1
		else
			break
		end
	end
	return floors, cases, tier
end
-- returns the new upgrade count and the cash refund for case slots that no longer exist
function C.migrateUpgrades(old, version)
	local _, oldCases, tier = (version == 2 and v2Layout or C.oldBaseLayout)(old)
	local cases = oldCases
	if tier > 1 then
		cases = math.max(cases, C.tierCapacity(tier - 1))
	end
	cases = math.clamp(cases, C.START_CASES, C.tierCapacity(tier))
	local refund = 0
	for n = cases + 1, oldCases do
		refund += legacyCaseCost(n)
	end
	local n = 0
	while true do
		local _, c, t = C.baseLayout(n)
		if (t == tier and c >= cases) or t > tier then
			return n, refund
		end
		n += 1
	end
end

do
	local n = 0
	while true do
		local f, c, t = C.baseLayout(n)
		if not C.nextUpgrade(f, c, t) then break end
		n += 1
	end
	C.MAX_UPGRADES = n
end

------------------------------------------------------------------
-- WORLD LAYOUT
------------------------------------------------------------------
C.ROOM_W = 120                  -- widest the vault hallway gets (each level sets its own Width, never more)
C.LEVEL_LEN_SCALE = 0.7         -- every level's playable length is its design Len x this (Oct 29: 30% less running)
C.OLD_SEG_LEN = 200             -- length of one level in the old 50-level vault (the new lengths are measured against it)
C.WALL_H = 63                   -- 70% of the old 90, so the sky shows from everywhere inside
C.ENTRANCE_W = 80
C.ENTRANCE_H = 60
C.HALL_START_Z = 20             -- the vault entrance
C.BASE_RING_RADIUS = 250        -- distance from the entrance to the bases (was 297, then a cramped 214)
C.BASE_YARD = 26                -- open front yard between the walkway loop and each base (the treadmill stands here)
C.LOOP_R = C.BASE_RING_RADIUS - C.PLOT_D / 2 - 7 - C.BASE_YARD -- radius of the walkway loop
C.TREAD_OFFSET_X = 20           -- treadmill sits in the front yard, this far to the right of the base's centre
C.TREAD_OFFSET_Z = 4           -- and this far out from the base's open front, leaving room to walk by
C.BASE_ARC = 170
C.FENCE_R = 420                 -- the island's outer fence (bases are at most 110 deep, from 208 out)
C.ISLAND_R = 600
C.NUM_PLOTS = 8
C.INVITE_SCALE = 1.5            -- size of the character on the Invite Friend pad

------------------------------------------------------------------
-- TRAILS (cosmetic, sold at the Trail Shop by the vault entrance)
------------------------------------------------------------------
C.TRAILS = {
	-- Speed = multiplies your speed while equipped.  Fx = extra effects on higher trails.
	{Name = "Dust",      Rarity = "Common",    Speed = 1.1,  Price = 500,       Colors = {rgb(220, 220, 220), rgb(130, 130, 130)}, Width = 1.0, Life = 0.4},
	{Name = "Bubblegum", Rarity = "Common",    Speed = 1.2,  Price = 5000,      Colors = {rgb(255, 150, 210), rgb(255, 210, 235)}, Width = 1.2, Life = 0.5},
	{Name = "Ocean",     Rarity = "Uncommon",  Speed = 1.3,  Price = 25000,     Colors = {rgb(30, 120, 255), rgb(90, 230, 255)}, Width = 1.4, Life = 0.6, Light = 0.3},
	{Name = "Sunset",    Rarity = "Uncommon",  Speed = 1.4,  Price = 100000,    Colors = {rgb(255, 170, 60), rgb(255, 80, 120), rgb(150, 60, 220)}, Width = 1.6, Life = 0.7, Light = 0.5},
	{Name = "Toxic",     Rarity = "Rare",      Speed = 1.5,  Price = 500000,    Colors = {rgb(140, 255, 60), rgb(30, 160, 40)}, Width = 1.8, Life = 0.8, Light = 0.8, Particles = rgb(160, 255, 80)},
	{Name = "Lava",      Rarity = "Rare",      Speed = 1.65, Price = 2500000,   Colors = {rgb(255, 240, 120), rgb(255, 120, 20), rgb(180, 20, 10)}, Width = 2.0, Life = 0.9, Light = 1, Particles = rgb(255, 140, 30), Fx = "fire"},
	{Name = "Galaxy",    Rarity = "Epic",      Speed = 1.8,  Price = 15000000,  Colors = {rgb(255, 120, 230), rgb(120, 60, 255), rgb(20, 20, 90)}, Width = 2.4, Life = 1.0, Light = 1, Particles = rgb(255, 255, 255), Fx = "stars"},
	{Name = "Rainbow",   Rarity = "Epic",      Speed = 2.0,  Price = 100000000, Colors = {rgb(255, 60, 60), rgb(255, 200, 40), rgb(60, 230, 90), rgb(50, 150, 255), rgb(190, 80, 255)}, Width = 2.8, Life = 1.2, Light = 1, Particles = rgb(255, 255, 200), Fx = "stars"},
	{Name = "Aurora",    Rarity = "Legendary", Speed = 2.25, Price = 1e9,       Colors = {rgb(80, 255, 170), rgb(60, 200, 255), rgb(170, 90, 255)}, Width = 3.2, Life = 1.5, Light = 1, Particles = rgb(150, 255, 230), Fx = "glow"},
	{Name = "Lightning", Rarity = "Legendary", Speed = 2.5,  Price = 3e9,       Colors = {rgb(255, 250, 200), rgb(255, 200, 60), rgb(255, 140, 20)}, Width = 3.0, Life = 1.2, Light = 1, Particles = rgb(255, 230, 120), Fx = "lightning"},
	{Name = "Plasma",    Rarity = "Mythic",    Speed = 2.75, Price = 8e9,       Colors = {rgb(120, 255, 255), rgb(40, 140, 255), rgb(150, 60, 255)}, Width = 3.4, Life = 1.3, Light = 1, Particles = rgb(140, 240, 255), Fx = "lightning"},
	{Name = "Inferno",   Rarity = "Mythic",    Speed = 3.0,  Price = 2e10,      Colors = {rgb(255, 255, 150), rgb(255, 90, 20), rgb(120, 0, 0)}, Width = 3.6, Life = 1.4, Light = 1, Particles = rgb(255, 120, 30), Fx = "fire"},
	{Name = "Frost",     Rarity = "Godly",     Speed = 3.25, Price = 5e10,      Colors = {rgb(255, 255, 255), rgb(170, 230, 255), rgb(80, 160, 255)}, Width = 3.6, Life = 1.5, Light = 1, Particles = rgb(220, 245, 255), Fx = "snow"},
	{Name = "Void",      Rarity = "Godly",     Speed = 3.5,  Price = 1.25e11,   Colors = {rgb(170, 60, 255), rgb(60, 0, 120), rgb(10, 0, 20)}, Width = 3.8, Life = 1.6, Light = 0.6, Particles = rgb(200, 120, 255), Fx = "void"},
	{Name = "Celestial", Rarity = "Celestial", Speed = 3.75, Price = 3e11,      Colors = {rgb(255, 200, 255), rgb(255, 240, 180), rgb(180, 220, 255)}, Width = 4.0, Life = 1.7, Light = 1, Particles = rgb(255, 240, 255), Fx = "stars"},
	{Name = "Infinity",  Rarity = "Infinity",  Speed = 4.0,  Price = 1e12,      Colors = {rgb(255, 255, 255), rgb(255, 215, 80), rgb(255, 255, 255)}, Width = 4.2, Life = 1.8, Light = 1, Particles = rgb(255, 230, 120), Animated = true, Fx = "lightning"},
}

-- TRAILS FOR ROBUX: trail number -> its Developer Product ID (Creator Dashboard > your experience > Monetization >
-- Developer Products). 0 = not made yet: that trail has no Robux button. The button shows the product's real price
-- from Roblox, so set the price there. Buying one works exactly like buying it with cash.
-- Dec 1: created over Open Cloud at 9 Robux for the first, then +9 each (Dust 9 ... Infinity 144)
C.TRAIL_PRODUCTS = {
	[1] = 3737951204,  -- Dust, 9
	[2] = 3737951209,  -- Bubblegum, 18
	[3] = 3737951214,  -- Ocean, 27
	[4] = 3737951222,  -- Sunset, 36
	[5] = 3737951265,  -- Toxic, 45
	[6] = 3737951270,  -- Lava, 54
	[7] = 3737951276,  -- Galaxy, 63
	[8] = 3737951282,  -- Rainbow, 72
	[9] = 3737951327,  -- Aurora, 81
	[10] = 3737951333, -- Lightning, 90
	[11] = 3737951336, -- Plasma, 99
	[12] = 3737951340, -- Inferno, 108
	[13] = 3737951366, -- Frost, 117
	[14] = 3737951373, -- Void, 126
	[15] = 3737951377, -- Celestial, 135
	[16] = 3737951382, -- Infinity, 144
}

------------------------------------------------------------------
-- AREAS: 20 themes x 2 sublevels = 40 vault levels
-- Areas 1-10 are the original ten. Each kept all 15 of its games (Outer Space: 16), now split over two sublevels.
-- Their old 5 stores live on in Stores, which is how saves made before the expansion are read.
-- Areas 11-20 are new. Every level has its own look (Theme: materials and colours, read by World) and its own
-- shopkeeper (Guards.ROSTER, by level number). Len is the level's length in studs, Width its hallway width.
-- Old vault: 5 x 200 studs per area. New: two sublevels of 350 = 700 studs, 3.5 old sublevels' worth.
------------------------------------------------------------------
C.ZONES = {
	{
		Name = "Bargain Basement", Rarity = "Common", Color = rgb(190, 190, 190), Accent = rgb(255, 210, 60), Wall = rgb(255, 190, 110),
		Stores = {
			{"Bargain Bin", {"Pongg", "Wee Sports Bowling", "Mario Kartz"}},
			{"Dollar Disc Depot", {"Flappy Bard", "Cookie Klicker", "Temple Ruin"}},
			{"Thrift Game Shack", {"FIFO Soccer 98", "Golf With Your Foes", "Rusty League"}},
			{"Clearance Corner", {"Saleway Surfers", "Pac-Can", "Tetrus"}},
			{"Pawn and Play", {"Monopawly", "Trollercoaster Tycoon", "Animal Bossing"}},
		},
		Levels = {
			{Name = "Bargain Bin Warehouse", Len = 350, Width = 120, Theme = {Floor = M.Concrete, FloorColor = rgb(214, 204, 186), Wall = M.Cardboard, WallColor = rgb(205, 160, 105), Trim = rgb(255, 210, 60), Accent = rgb(230, 50, 50), Light = rgb(255, 245, 220), Props = {"pricetag", "boxpile", "crate"}, Panel = M.CorrodedMetal}},
			{Name = "Pawn and Play", Len = 350, Width = 116, Theme = {Floor = M.WoodPlanks, FloorColor = rgb(150, 100, 62), Wall = M.Brick, WallColor = rgb(170, 84, 62), Trim = rgb(210, 170, 80), Accent = rgb(60, 220, 120), Light = rgb(255, 210, 150), Props = {"barrel", "chest", "lamp"}, Panel = M.Wood}},
		},
	},
	{
		Name = "Retro Arcade", Rarity = "Uncommon", Color = rgb(85, 200, 90), Accent = rgb(255, 60, 200), Wall = rgb(150, 120, 255),
		Stores = {
			{"Retro Pixel Shop", {"Super Mario Bruhs", "The Legend of Zelma", "Pocketmon Red"}},
			{"Joystick Junction", {"Sweet Fighter II", "Monkey Kong", "Galagoo"}},
			{"Cartridge Castle", {"Sanic the Hedgehog", "Castlevanilla", "Metro-Void"}},
			{"High Score Hall", {"Space Raiders", "Froggerz", "Mega Dan"}},
			{"Neon Arcade Alley", {"Prance Prance Revolution", "Mortal Wombat", "Crash Bandicoop"}},
		},
		Levels = {
			{Name = "Retro Pixel Shop", Len = 350, Width = 120, Theme = {Floor = M.CeramicTiles, FloorColor = rgb(70, 64, 110), Wall = M.SmoothPlastic, WallColor = rgb(112, 84, 224), Trim = rgb(0, 230, 255), Accent = rgb(255, 60, 200), Light = rgb(200, 170, 255), Props = {"arcade", "joystick"}, Panel = M.Plastic, Pixel = true}},
			{Name = "Neon Arcade Alley", Len = 350, Width = 112, Theme = {Floor = M.Carpet, FloorColor = rgb(44, 34, 86), Wall = M.Asphalt, WallColor = rgb(40, 34, 58), Trim = rgb(255, 60, 200), Accent = rgb(0, 230, 255), Light = rgb(120, 220, 255), Props = {"arcade", "screen", "lamp"}, Panel = M.Neon}},
		},
	},
	{
		Name = "Toy Town", Rarity = "Rare", Color = rgb(60, 130, 255), Accent = rgb(255, 90, 90), Wall = rgb(255, 225, 90),
		Stores = {
			{"Toy Box Arcade", {"Fall Toys", "Puppy Playtime", "Kirbo's Dream Land"}},
			{"Brick Builder Bazaar", {"Minecrate", "LEGGO Star Warz", "Fortnut"}},
			{"Marble Run Mart", {"Bayblade Burst", "Super Donkey Ball", "Katamari Dramacy"}},
			{"Plushie Palace", {"Five Nights at Teddy's", "Plushmon Go", "Webkins Whirl"}},
			{"Wind-Up Workshop", {"Cuphed", "Wayman Legends", "Little Big Plant"}},
		},
		Levels = {
			{Name = "Toy Box Playroom", Len = 350, Width = 120, Theme = {Floor = M.Rubber, FloorColor = rgb(96, 196, 124), Wall = M.Plastic, WallColor = rgb(255, 222, 92), Trim = rgb(80, 160, 255), Accent = rgb(255, 90, 90), Light = rgb(255, 245, 225), Props = {"teddy", "toyblock", "bigball"}, Panel = M.Plastic}},
			{Name = "Wind-Up Workshop", Len = 350, Width = 116, Theme = {Floor = M.WoodPlanks, FloorColor = rgb(222, 182, 122), Wall = M.Wood, WallColor = rgb(176, 118, 78), Trim = rgb(220, 175, 80), Accent = rgb(80, 160, 255), Light = rgb(255, 225, 170), Props = {"toyblock", "gear", "cone"}, Panel = M.Metal}},
		},
	},
	{
		Name = "Pirate Cove", Rarity = "Epic", Color = rgb(170, 70, 255), Accent = rgb(60, 170, 220), Wall = rgb(90, 200, 255),
		Stores = {
			{"Pirate Cove Games", {"Sea of Robbers", "Assassin's Greed: Black Flag", "Pirates of the Carrot-bean"}},
			{"Treasure Map Traders", {"Uncharred", "Skull and Phones", "One Peace"}},
			{"Shipwreck Shop", {"Subnaughtica", "Daft Raft", "Battleshrimp"}},
			{"Parrot's Perch", {"Angry Birbs", "The Secret of Donkey Island", "Sid Meier's Parrots!"}},
			{"Black Flag Bazaar", {"Pirate 102", "Port Royalty", "Sea Dawgs"}},
		},
		Levels = {
			{Name = "Treasure Beach", Len = 350, Width = 120, Theme = {Floor = M.Sand, FloorColor = rgb(240, 214, 150), Wall = M.WoodPlanks, WallColor = rgb(122, 82, 50), Trim = rgb(255, 205, 60), Accent = rgb(60, 170, 220), Light = rgb(255, 240, 200), Props = {"palm", "barrel", "chest"}, Panel = M.Wood}},
			{Name = "Black Flag Fortress", Len = 350, Width = 112, Theme = {Floor = M.WoodPlanks, FloorColor = rgb(108, 74, 46), Wall = M.Cobblestone, WallColor = rgb(124, 118, 108), Trim = rgb(40, 36, 34), Accent = rgb(200, 40, 40), Light = rgb(255, 190, 120), Props = {"anchor", "barrel", "cannon"}, Panel = M.Slate, Flooded = true}},
		},
	},
	{
		Name = "Haunted Crypt", Rarity = "Legendary", Color = rgb(255, 170, 0), Accent = rgb(120, 255, 120), Wall = rgb(175, 135, 235),
		Stores = {
			{"Haunted Game Crypt", {"Resident Weevil", "Ghostdusters", "Luigo's Mansion"}},
			{"Spooky Swap Shop", {"Phasmophonia", "Dead by Daylite", "Little Nightmarez"}},
			{"Graveyard Games", {"Left 4 Bread", "Pants vs. Zombies", "Dying Lite"}},
			{"Phantom Pixels", {"Silent Bill", "Outpast", "Amnesia: The Dark Dissent"}},
			{"Vampire Vault", {"Vampire Thrivers", "Floodborne", "Vampurr"}},
		},
		Levels = {
			{Name = "Haunted Game Crypt", Len = 350, Width = 116, Theme = {Floor = M.Slate, FloorColor = rgb(58, 56, 66), Wall = M.Granite, WallColor = rgb(66, 62, 74), Trim = rgb(92, 88, 96), Accent = rgb(120, 255, 150), Light = rgb(150, 230, 170), Props = {"tombstone", "candelabra", "urn"}, Panel = M.Cobblestone, Gothic = true}},
			{Name = "Vampire Vault", Len = 350, Width = 120, Theme = {Floor = M.Marble, FloorColor = rgb(70, 24, 34), Wall = M.Fabric, WallColor = rgb(118, 22, 42), Trim = rgb(220, 180, 80), Accent = rgb(230, 40, 70), Light = rgb(255, 120, 120), Props = {"candelabra", "column", "urn"}, Panel = M.Wood, Gothic = true}},
		},
	},
	{
		Name = "Cyber City", Rarity = "Mythic", Color = rgb(255, 50, 90), Accent = rgb(150, 120, 255), Wall = rgb(80, 115, 200),
		Stores = {
			{"Neon Cyber Mart", {"Cyberpunk 2078", "Ghostrunna", "Deus Next"}},
			{"Circuit City Games", {"Overwash", "Valorent", "Apex Legendz"}},
			{"Hologram House", {"Portul", "Half-Lite", "Hallo"}},
			{"Data Stream Depot", {"Watch Hogs", "Counter-Stroke", "Dentiny"}},
			{"Synthwave Store", {"Hotline Maimi", "Beet Saber", "Geometry Splash"}},
		},
		Levels = {
			{Name = "Neon Cyber Mart", Len = 350, Width = 120, Theme = {Floor = M.DiamondPlate, FloorColor = rgb(72, 82, 104), Wall = M.Metal, WallColor = rgb(58, 78, 138), Trim = rgb(20, 24, 34), Accent = rgb(60, 230, 255), Light = rgb(120, 230, 255), Props = {"holo", "screen", "neonpillar"}, Panel = M.Neon}},
			{Name = "Synthwave Boulevard", Len = 350, Width = 116, Theme = {Floor = M.Marble, FloorColor = rgb(26, 18, 44), Wall = M.SmoothPlastic, WallColor = rgb(232, 86, 170), Trim = rgb(255, 170, 60), Accent = rgb(255, 120, 40), Light = rgb(255, 140, 210), Props = {"neonpillar", "palm", "holo"}, Panel = M.Glass, Grid = true}},
		},
	},
	{
		Name = "Ninja Dojo", Rarity = "Godly", Color = rgb(255, 230, 80), Accent = rgb(255, 120, 150), Wall = rgb(255, 130, 130),
		Stores = {
			{"Ninja Dojo Games", {"Ghost of Sushima", "Ninja Garden", "Root Ninja"}},
			{"Bamboo Blade Shop", {"Sekiwo: Shadows Die Thrice", "Shadow Bite 2", "Naru-toe Storm"}},
			{"Lantern Lane Games", {"Okamee", "Gemshin Impact", "Cooking Mamma"}},
			{"Shogun Supply", {"Total Bore: Shogun", "Samurai Showdown", "Ni-Oh No"}},
			{"Cherry Blossom Shop", {"Tekkon 8", "Super Smush Bros", "Splatune"}},
		},
		Levels = {
			{Name = "Ninja Dojo Hall", Len = 350, Width = 116, Theme = {Floor = M.Fabric, FloorColor = rgb(204, 192, 132), Wall = M.Wood, WallColor = rgb(88, 50, 34), Trim = rgb(30, 26, 24), Accent = rgb(220, 40, 40), Light = rgb(255, 220, 170), Props = {"lantern", "torii", "bamboo"}, Panel = M.Plaster, Shoji = true}},
			{Name = "Cherry Blossom Garden", Len = 350, Width = 120, Theme = {Floor = M.Pebble, FloorColor = rgb(206, 200, 190), Wall = M.Plaster, WallColor = rgb(246, 226, 222), Trim = rgb(160, 50, 50), Accent = rgb(255, 150, 190), Light = rgb(255, 225, 235), Props = {"blossom", "lantern", "bamboo"}, Panel = M.ClayRoofTiles}},
		},
	},
	{
		Name = "Robot Factory", Rarity = "Secret", Color = rgb(20, 255, 220), Accent = rgb(255, 170, 0), Wall = rgb(185, 200, 220),
		Stores = {
			{"Robo Factory Store", {"Titanfail", "Armored Chore", "Mechworrier"}},
			{"Gearworks Games", {"Fractorio", "Satisfactoree", "Bioshocked"}},
			{"Mech Bay Market", {"Transforkers", "Gundumb Breaker", "Pacific Rimm"}},
			{"Circuit Assembly", {"Detroit: Become Toaster", "Nearly: Automata", "The Taco Principle"}},
			{"AI Arcade", {"Mass Defect", "Horizon Zero Yawn", "The Mattress"}},
		},
		Levels = {
			{Name = "Assembly Line", Len = 350, Width = 120, Theme = {Floor = M.Metal, FloorColor = rgb(128, 134, 146), Wall = M.CorrodedMetal, WallColor = rgb(150, 140, 128), Trim = rgb(30, 30, 34), Accent = rgb(255, 170, 0), Light = rgb(255, 230, 190), Props = {"gear", "crate", "robot"}, Panel = M.DiamondPlate, Hazard = true}},
			{Name = "AI Clean Room", Len = 350, Width = 112, Theme = {Floor = M.Pavement, FloorColor = rgb(214, 222, 234), Wall = M.SmoothPlastic, WallColor = rgb(232, 236, 246), Trim = rgb(150, 160, 180), Accent = rgb(60, 140, 255), Light = rgb(210, 230, 255), Props = {"holo", "robot", "screen"}, Panel = M.Glass}},
		},
	},
	{
		Name = "Dragon's Lair", Rarity = "Celestial", Color = rgb(255, 150, 255), Accent = rgb(255, 100, 20), Wall = rgb(255, 145, 80),
		Stores = {
			{"Dragon's Hoard", {"The Elder Trolls: Skyrim", "Spyrow", "Dragon Quest-ion"}},
			{"Lava Lair Games", {"Dark Soles", "Elden Ding", "Cod of War"}},
			{"Wyvern Wares", {"Monster Hunger", "How to Drain Your Dragon", "Dragon's Dog-ma"}},
			{"Ember Emporium", {"Diablow", "Haydes", "Baldur's Gait 3"}},
			{"Hoard Keeper's Haven", {"World of Warcrafts", "Final Fanta-sea", "The Twitcher 3"}},
		},
		Levels = {
			{Name = "Dragon's Hoard", Len = 350, Width = 120, Theme = {Floor = M.Rock, FloorColor = rgb(112, 92, 76), Wall = M.Basalt, WallColor = rgb(72, 62, 62), Trim = rgb(255, 200, 40), Accent = rgb(255, 200, 40), Light = rgb(255, 210, 120), Props = {"gold", "egg", "rock"}, Panel = M.Slate}},
			{Name = "Ember Forge", Len = 350, Width = 116, Theme = {Floor = M.CrackedLava, FloorColor = rgb(236, 120, 64), Wall = M.Rock, WallColor = rgb(84, 40, 32), Trim = rgb(40, 20, 16), Accent = rgb(255, 100, 20), Light = rgb(255, 140, 70), Props = {"rock", "brazier", "egg"}, Panel = M.Basalt}},
		},
	},
	{
		Name = "Outer Space", Rarity = "Infinity", Color = rgb(255, 255, 255), Accent = rgb(170, 90, 255), Wall = rgb(115, 125, 255),
		Stores = {
			{"Galactic Game Station", {"No Man's Pie", "Starfeld", "Star Bores"}},
			{"Nebula Nook", {"Among Bus", "Outer Mild", "Herbal Space Program"}},
			{"Black Hole Bazaar", {"Bed Space", "Hallo Infinite", "Elite Dangerless"}},
			{"Starlight Archive", {"Super Mario Galaxee", "Ratchet & Crank", "Metro-Void Prime"}},
			-- the 4th game is the rarest of the original vault
			{"The Forbidden Archive", {"Grand Theft Avocado VI", "Half-Lite: Alex", "Steal a Brainrut", "Devil May Cri V"}},
		},
		Levels = {
			{Name = "Galactic Space Station", Len = 350, Width = 116, Theme = {Floor = M.Metal, FloorColor = rgb(182, 188, 204), Wall = M.SmoothPlastic, WallColor = rgb(222, 226, 240), Trim = rgb(60, 70, 96), Accent = rgb(90, 170, 255), Light = rgb(200, 225, 255), Props = {"rocket", "planet", "holo"}, Panel = M.DiamondPlate, Portholes = true}},
			{Name = "The Forbidden Archive", Len = 350, Width = 120, Theme = {Floor = M.Basalt, FloorColor = rgb(42, 40, 74), Wall = M.Slate, WallColor = rgb(44, 32, 86), Trim = rgb(255, 215, 120), Accent = rgb(170, 90, 255), Light = rgb(190, 140, 255), Props = {"crystal", "planet", "column"}, Panel = M.Glass, Stars = true},
				-- the original vault's four rarest games stay the rarest here
				Chances = {[5] = 6, [6] = 4, [7] = 3, [8] = 1}},
		},
	},

	-- THE EXPANSION: ten new areas, deeper than Outer Space
	{
		Name = "Sunken Atlantis", Rarity = "Mythic", Color = rgb(255, 50, 90), Accent = rgb(60, 220, 230), Wall = rgb(60, 180, 210),
		Levels = {
			{Name = "Coral Reef Arcade", Len = 320, Width = 120, Theme = {Floor = M.Sand, FloorColor = rgb(232, 222, 182), Wall = M.Limestone, WallColor = rgb(118, 200, 208), Trim = rgb(255, 240, 210), Accent = rgb(255, 120, 100), Light = rgb(150, 230, 255), Props = {"coral", "shell", "coral"}, Panel = M.Pebble, Bubbles = true},
				Games = {"Finding Nemoji", "Jetpack Toyride", "Hungry Shark Evilution", "Abzoo", "Ecco the Dolphone", "Feeding Frenzie"}},
			{Name = "Poseidon's Throne Room", Len = 380, Width = 120, Theme = {Floor = M.Marble, FloorColor = rgb(240, 246, 255), Wall = M.Marble, WallColor = rgb(50, 186, 208), Trim = rgb(255, 200, 60), Accent = rgb(255, 200, 60), Light = rgb(170, 245, 255), Props = {"column", "urn", "coral"}, Panel = M.Glacier, Throne = true},
				Games = {"Undertail", "Grand Turismo", "Crossy Toad", "Assassin's Greed: Odd-yssey", "League of Legendz", "Chill Climb Racing"}},
		},
	},
	{
		Name = "Desert Pyramids", Rarity = "Mythic", Color = rgb(255, 50, 90), Accent = rgb(40, 170, 160), Wall = rgb(220, 180, 120),
		Levels = {
			{Name = "Oasis Bazaar", Len = 300, Width = 116, Theme = {Floor = M.Sand, FloorColor = rgb(240, 212, 152), Wall = M.Sandstone, WallColor = rgb(220, 180, 122), Trim = rgb(40, 170, 160), Accent = rgb(40, 170, 160), Light = rgb(255, 230, 180), Props = {"palm", "urn", "crate"}, Panel = M.Fabric, Awnings = true},
				Games = {"Prince of Pursia", "Tomb Rater", "Mario Partee", "Dessert Strike", "Fallout: New Vegans", "Assassin's Greed: Origins"}},
			{Name = "Tomb of Ra", Len = 360, Width = 112, Theme = {Floor = M.Limestone, FloorColor = rgb(212, 182, 132), Wall = M.Sandstone, WallColor = rgb(180, 122, 72), Trim = rgb(40, 70, 180), Accent = rgb(230, 90, 40), Light = rgb(255, 190, 110), Props = {"obelisk", "urn", "statue"}, Panel = M.Limestone, Glyphs = true},
				Games = {"Bendy and the Pink Machine", "Clash of Clams", "Hitmann", "Age of Mythologee", "Brawl Stairs", "Guitar Zero"}},
		},
	},
	{
		Name = "Candy Kingdom", Rarity = "Godly", Color = rgb(255, 230, 80), Accent = rgb(255, 90, 160), Wall = rgb(150, 240, 200),
		Levels = {
			{Name = "Gumdrop Galleria", Len = 300, Width = 120, Theme = {Floor = M.CeramicTiles, FloorColor = rgb(255, 200, 222), Wall = M.SmoothPlastic, WallColor = rgb(150, 240, 204), Trim = rgb(255, 255, 255), Accent = rgb(255, 90, 160), Light = rgb(255, 225, 240), Props = {"lollipop", "gumdrop", "candycane"}, Panel = M.Plastic, Sprinkles = true},
				Games = {"Candy Crash Saga", "Cookie Crunch Run", "Need for Seed", "Goat Stimulator", "Lollipop Chainsoar", "Stardew Volley"}},
			{Name = "Chocolate Factory", Len = 340, Width = 116, Theme = {Floor = M.Brick, FloorColor = rgb(118, 70, 44), Wall = M.Leather, WallColor = rgb(104, 62, 38), Trim = rgb(255, 190, 80), Accent = rgb(255, 190, 80), Light = rgb(255, 210, 160), Props = {"pipe", "candycane", "gumdrop"}, Panel = M.Metal},
				Games = {"Forza Horizontal", "Overbaked", "Bomberdan", "Human: Fell Flat", "Twisted Medal", "Donut Countee"}},
		},
	},
	{
		Name = "Frozen Tundra", Rarity = "Godly", Color = rgb(255, 230, 80), Accent = rgb(90, 200, 255), Wall = rgb(150, 200, 240),
		Levels = {
			{Name = "Ice Cave Outlet", Len = 330, Width = 112, Theme = {Floor = M.Ice, FloorColor = rgb(200, 230, 255), Wall = M.Glacier, WallColor = rgb(150, 202, 240), Trim = rgb(240, 250, 255), Accent = rgb(90, 200, 255), Light = rgb(190, 235, 255), Props = {"icicle", "snowman", "crystal"}, Panel = M.Ice},
				Games = {"Frostpunch", "Ice Slimber", "The Long Darkish", "SSX Tacky", "Club Pengwin", "Untitled Moose Game"}},
			{Name = "Yeti Peak Lodge", Len = 300, Width = 120, Theme = {Floor = M.Snow, FloorColor = rgb(245, 248, 255), Wall = M.WoodPlanks, WallColor = rgb(132, 86, 56), Trim = rgb(230, 60, 60), Accent = rgb(230, 60, 60), Light = rgb(255, 214, 160), Props = {"pine", "snowman", "lamp"}, Panel = M.Wood, Plaid = true},
				Games = {"Celestay", "Steep Slopes", "It Takes Glue", "Wartcraft III: The Frozen Throne", "Only Uphill", "Terrarium"}},
		},
	},
	{
		Name = "Wild West", Rarity = "Secret", Color = rgb(20, 255, 220), Accent = rgb(255, 200, 80), Wall = rgb(150, 95, 55),
		Levels = {
			{Name = "Dusty Saloon", Len = 310, Width = 116, Theme = {Floor = M.WoodPlanks, FloorColor = rgb(172, 122, 76), Wall = M.Wood, WallColor = rgb(150, 96, 56), Trim = rgb(60, 36, 22), Accent = rgb(255, 200, 80), Light = rgb(255, 210, 140), Props = {"barrel", "cactus", "wagonwheel"}, Panel = M.WoodPlanks},
				Games = {"Red Dead Redemp-chin", "Steam Fortress 2", "Oregon Trail Mix", "Crust", "Call of Booty", "Boarderlands"}},
			{Name = "Gold Rush Mine", Len = 350, Width = 112, Theme = {Floor = M.Ground, FloorColor = rgb(120, 92, 62), Wall = M.Rock, WallColor = rgb(132, 102, 76), Trim = rgb(96, 64, 38), Accent = rgb(255, 200, 40), Light = rgb(255, 190, 100), Props = {"minecart", "lantern", "gold"}, Panel = M.Wood, Beams = true},
				Games = {"Clash Royal-tea", "Harry's Mod", "Dig Dug Deeper", "Deep Rock Garlic", "Steamworld Digg", "Gloom Eternal"}},
		},
	},
	{
		Name = "Jungle Temple", Rarity = "Secret", Color = rgb(20, 255, 220), Accent = rgb(40, 200, 120), Wall = rgb(100, 120, 90),
		Levels = {
			{Name = "Vine Vault", Len = 340, Width = 120, Theme = {Floor = M.LeafyGrass, FloorColor = rgb(82, 150, 62), Wall = M.Cobblestone, WallColor = rgb(104, 122, 92), Trim = rgb(70, 120, 50), Accent = rgb(255, 200, 60), Light = rgb(220, 255, 190), Props = {"fern", "rock", "tiki"}, Panel = M.Grass, Vines = true},
				Games = {"Monkey Kong Country", "Pitfail!", "Far Cry Baby", "Snake Pass-word", "Banjo-Kazoomie", "Jack and Waxter"}},
			{Name = "Idol Sanctum", Len = 320, Width = 116, Theme = {Floor = M.Pebble, FloorColor = rgb(152, 142, 112), Wall = M.Limestone, WallColor = rgb(172, 152, 112), Trim = rgb(40, 200, 120), Accent = rgb(40, 200, 120), Light = rgb(255, 200, 120), Props = {"idol", "torch", "tiki"}, Panel = M.Slate, Glyphs = true},
				Games = {"Indiana Bones", "Metal Gear Salad", "Personal 5", "Shadow of the Tomb Rater", "Snore", "Just Dunce"}},
		},
	},
	{
		Name = "Midnight Carnival", Rarity = "Celestial", Color = rgb(255, 150, 255), Accent = rgb(255, 220, 60), Wall = rgb(220, 60, 80),
		Levels = {
			{Name = "Funhouse Midway", Len = 290, Width = 120, Theme = {Floor = M.CeramicTiles, FloorColor = rgb(226, 64, 68), Wall = M.Fabric, WallColor = rgb(244, 240, 236), Trim = rgb(255, 220, 60), Accent = rgb(255, 220, 60), Light = rgb(255, 230, 170), Props = {"balloon", "bigball", "ticketbooth"}, Panel = M.Fabric, Stripes = rgb(220, 40, 60)},
				Games = {"Gang Beets", "Jello Neighbor", "Grannie", "Cut the Soap", "PUBG: Puddlegrounds", "Getting Over It With Bennett Toddy"}},
			{Name = "Big Top Circus", Len = 360, Width = 120, Theme = {Floor = M.Sand, FloorColor = rgb(222, 182, 122), Wall = M.Fabric, WallColor = rgb(64, 42, 150), Trim = rgb(255, 210, 70), Accent = rgb(255, 80, 120), Light = rgb(255, 200, 230), Props = {"drum", "balloon", "cannon"}, Panel = M.Fabric, Stripes = rgb(255, 210, 70)},
				Games = {"Circus Charlie Horse", "Splash Team Racing", "The Slims", "Shovel Night", "Marvel's Spider-Can", "Catman: Arkham Asylum"}},
		},
	},
	{
		Name = "Steampunk Skyway", Rarity = "Celestial", Color = rgb(255, 150, 255), Accent = rgb(255, 190, 80), Wall = rgb(180, 110, 70),
		Levels = {
			{Name = "Brass Gearworks Deck", Len = 330, Width = 116, Theme = {Floor = M.DiamondPlate, FloorColor = rgb(192, 152, 82), Wall = M.Metal, WallColor = rgb(178, 110, 70), Trim = rgb(70, 50, 36), Accent = rgb(255, 190, 80), Light = rgb(255, 210, 150), Props = {"gear", "pipe", "barrel"}, Panel = M.CorrodedMetal, Rivets = true},
				Games = {"Skies of Arcadio", "Kingdom Hearths", "Battlefeel 1", "Rainbow Sticks Siege", "Spray", "Doda 2"}},
			{Name = "Captain's Sky Bridge", Len = 300, Width = 120, Theme = {Floor = M.WoodPlanks, FloorColor = rgb(142, 72, 42), Wall = M.Leather, WallColor = rgb(112, 62, 40), Trim = rgb(220, 180, 90), Accent = rgb(90, 200, 255), Light = rgb(255, 225, 180), Props = {"globe", "telescope", "anchor"}, Panel = M.Glass, Windows = true},
				Games = {"Asfault 9", "Microsofa Flight Simulator", "Noodle Jump", "Pilotwigs", "Star Fax", "Ace Combat Wombat"}},
		},
	},
	{
		Name = "Crystal Caverns", Rarity = "Infinity", Color = rgb(255, 255, 255), Accent = rgb(180, 90, 255), Wall = rgb(70, 60, 90),
		Levels = {
			{Name = "Geode Gallery", Len = 340, Width = 112, Theme = {Floor = M.Rock, FloorColor = rgb(92, 82, 112), Wall = M.Slate, WallColor = rgb(72, 62, 92), Trim = rgb(40, 34, 52), Accent = rgb(180, 90, 255), Light = rgb(200, 150, 255), Props = {"crystal", "rock", "minecart"}, Panel = M.Basalt},
				Games = {"Honkai: Star Snail", "Pet Stimulator 99", "Spelunkey", "Mole Manya", "Box Fruits", "Adopt Bee!"}},
			{Name = "Prism Throne", Len = 330, Width = 120, Theme = {Floor = M.Glass, FloorColor = rgb(206, 232, 255), Wall = M.Marble, WallColor = rgb(232, 222, 255), Trim = rgb(255, 255, 255), Accent = rgb(255, 120, 220), Light = rgb(255, 210, 250), Props = {"prism", "crystal", "column"}, Panel = M.Glass},
				Games = {"Grow a Gordon", "Hollow Knite", "Ori and the Bland Forest", "The Legend of Zelma: Breath of the Mild", "Monument Valet", "Lethal Comedy"}},
		},
	},
	{
		Name = "Cosmic Nexus", Rarity = "Infinity", Color = rgb(255, 255, 255), Accent = rgb(255, 220, 100), Wall = rgb(240, 235, 220),
		Levels = {
			{Name = "Time Warp Terminal", Len = 340, Width = 116, Theme = {Floor = M.Metal, FloorColor = rgb(42, 48, 64), Wall = M.DiamondPlate, WallColor = rgb(62, 72, 94), Trim = rgb(80, 255, 200), Accent = rgb(80, 255, 200), Light = rgb(150, 255, 220), Props = {"clock", "holo", "neonpillar"}, Panel = M.Neon},
				Games = {"Chrono Trigger Happy", "Braided", "Superhot Sauce", "Life is Strange-r", "Quantum Breaker", "Timesplitters Splat"}},
			{Name = "Throne of Infinity", Len = 380, Width = 120, Theme = {Floor = M.Marble, FloorColor = rgb(26, 22, 32), Wall = M.Marble, WallColor = rgb(240, 236, 222), Trim = rgb(255, 215, 90), Accent = rgb(255, 220, 100), Light = rgb(255, 240, 200), Props = {"column", "planet", "crystal"}, Panel = M.Foil, Throne = true, Stars = true},
				-- the rarest games in the whole vault
				Games = {"Grand Theft Avocado V", "The Last of Uz", "Doorz", "Super Mario Bruhs 64", "Pocketmon Scarlett", "Roblocks"},
				Chances = {[5] = 4, [6] = 2}},
		},
	},
}

------------------------------------------------------------------
-- BUILD THE LEVEL LIST
------------------------------------------------------------------
-- The original areas' 15 games: the first 8 go to sublevel 1, the rest to sublevel 2
for _, zone in ipairs(C.ZONES) do
	if zone.Stores then
		local all = {}
		for _, store in ipairs(zone.Stores) do
			for _, name in ipairs(store[2]) do
				table.insert(all, name)
			end
		end
		zone.Levels[1].Games = table.move(all, 1, 8, 1, {})
		zone.Levels[2].Games = table.move(all, 9, #all, 1, {})
	end
end

C.LEVELS = {}
local totalLevels = 0
for _, zone in ipairs(C.ZONES) do
	totalLevels += #zone.Levels
end
for zi, zone in ipairs(C.ZONES) do
	for si, lv in ipairs(zone.Levels) do
		local i = #C.LEVELS + 1
		-- how deep this level is on the original 50-level scale (drives guard speed and install times)
		local depth = 1 + (i - 1) * 49 / math.max(1, totalLevels - 1)
		local games = {}
		for gi, name in ipairs(lv.Games) do
			-- earlier games in the list turn up more often; Chances overrides single games (the rare ones)
			local chance = (lv.Chances and lv.Chances[gi]) or (10 + (#lv.Games - gi) * 3)
			table.insert(games, {Name = name, Rarity = zone.Rarity, Color = zone.Color, Chance = chance, GI = gi})
		end
		table.insert(C.LEVELS, {
			Index = i, Zone = zone, ZoneIndex = zi, Sub = si, Store = lv.Name, Games = games, Depth = depth,
			Len = math.floor(lv.Len * C.LEVEL_LEN_SCALE + 0.5), Width = math.min(lv.Width, C.ROOM_W), Theme = lv.Theme,
			IncomeBase = C.INCOME_BASE * C.AREA_STEP ^ (zi - 1) * C.SUB_STEP ^ (si - 1),
			InstallBase = C.INSTALL_BASE * C.INSTALL_GROWTH ^ (depth - 1),
			Accent = lv.Theme.Accent,
			Wall = lv.Theme.WallColor,
		})
	end
	zone.FirstLevel = #C.LEVELS - #zone.Levels + 1
	zone.LastLevel = #C.LEVELS
end
C.NUM_LEVELS = #C.LEVELS

-- the level whose depth (original 50-level scale) is nearest d
function C.levelAtDepth(d)
	return math.clamp(math.floor(1 + (d - 1) * (C.NUM_LEVELS - 1) / 49 + 0.5), 1, C.NUM_LEVELS)
end

-- Nov 21: made-up games were replaced by parodies of real games, each in the same slot (level, game number, chance,
-- rarity), so owned copies and income carry over by themselves. Saves keep the Index by name: old name -> new name.
C.RENAMED = {
	-- Nov 30: closer to the real name
	["League of Leggings"] = "League of Legendz",
	-- Nov 29b: Mario games keep Mario
	["Marco Kart"] = "Mario Kartz",
	["Marco Party"] = "Mario Partee",
	["Super Marco Bruhs 64"] = "Super Mario Bruhs 64",
	["Super Marco Bruhs"] = "Super Mario Bruhs",
	["Super Marco Galaxy"] = "Super Mario Galaxee",
	-- Nov 29: clearer real-game names
	["Amnesiac"] = "Amnesia: The Dark Dissent",
	["Angry Parrots"] = "Angry Birbs",
	["Assassin's Greed: Oranges"] = "Assassin's Greed: Origins",
	["Bald Dude's Gate 3"] = "Baldur's Gait 3",
	["Blocko Galaxy Wars"] = "LEGGO Star Warz",
	["Bomber Gran"] = "Bomberdan",
	["Braid Braid"] = "Braided",
	["Cup Hat"] = "Cuphed",
	["Dead by Midnight"] = "Dead by Daylite",
	["Dentistry"] = "Dentiny",
	["Desert Strife"] = "Dessert Strike",
	["Devil May Nubs V"] = "Devil May Cri V",
	["Dodo 2"] = "Doda 2",
	["Drawers"] = "Doorz",
	["Feeding Frenzy Fries"] = "Feeding Frenzie",
	["Froggo"] = "Froggerz",
	["Frozen Throne Wars"] = "Wartcraft III: The Frozen Throne",
	["Ghostjogger"] = "Ghostrunna",
	["Grandy"] = "Grannie",
	["Hatman"] = "Hitmann",
	["Ice Slippers"] = "Ice Slimber",
	["Microsoft Fright Simulator"] = "Microsofa Flight Simulator",
	["Pang"] = "Pongg",
	["Pitfall Panic"] = "Pitfail!",
	["Samurai Slowdown"] = "Samurai Showdown",
	["Sea Hogs"] = "Sea Dawgs",
	["Shades"] = "Haydes",
	["Sky Pirates of Arcadia"] = "Skies of Arcadio",
	["Spelunky Spunk"] = "Spelunkey",
	["Trident Turismo"] = "Grand Turismo",
	["Whole Mania"] = "Mole Manya",
	["Half-Lite 3"] = "Half-Lite: Alex", ["Subway Sharks"] = "Jetpack Toyride", ["Bioshark Infinite"] = "Hungry Shark Evilution",
	["God of Water"] = "Undertail", ["Kraken Krossing"] = "Crossy Toad", ["Tide Hunter Online"] = "League of Legendz",
	["Tsunami Dash"] = "Chill Climb Racing", ["Camel Kart"] = "Mario Partee", ["Oasis Odyssey"] = "Fallout: New Vegans",
	["The Mummy's Cursor"] = "Bendy and the Pink Machine", ["Pharaoh Phone"] = "Clash of Clams", ["Pyramid Head Start"] = "Hitmann",
	["Scarab Smash"] = "Brawl Stairs", ["Sunsinger of Ra"] = "Guitar Zero", ["Sugar Rush Racers"] = "Need for Seed",
	["Gummy Bear Grylls"] = "Goat Stimulator", ["Kirbo's Snack Land"] = "Stardew Volley", ["Willy's Wonka Kart"] = "Forza Horizontal",
	["Choco Bombo"] = "Bomberdan", ["Marshmallow Mayhem"] = "Human: Fell Flat", ["Sweet Tooth Twisted"] = "Twisted Medal",
	["Snowboard Dudes"] = "SSX Tacky", ["Glacier Glide"] = "Untitled Moose Game", ["Yeti Spaghetti"] = "It Takes Glue",
	["Avalanche Ave"] = "Only Uphill", ["Abominable Snowball"] = "Terrarium", ["Gun Slinger Slinky"] = "Steam Fortress 2",
	["Tumbleweed Tycoon"] = "Crust", ["Wild Gun Fun"] = "Call of Booty", ["Saloon Showdown"] = "Boarderlands",
	["Gold Digger Deluxe"] = "Clash Royal-tea", ["Minecart Mania"] = "Harry's Mod", ["Prospector's Paradise"] = "Gloom Eternal",
	["Jungle Jumble"] = "Monkey Kong Country", ["Tarzan Tumble"] = "Jack and Waxter", ["Golden Idol Grab"] = "Metal Gear Salad",
	["Tiki Torch Tag"] = "Personal 5", ["Aztec Attack"] = "Snore", ["Jungle Juice Jam"] = "Just Dunce",
	["Carnival Clash"] = "Gang Beets", ["Whack-a-Moe"] = "Jello Neighbor", ["Funhouse Frenzy"] = "Grannie",
	["Cotton Candy Crush"] = "Cut the Soap", ["Ring Toss Royale"] = "PUBG: Puddlegrounds", ["Mirror Maze Madness"] = "Getting Over It With Bennett Toddy",
	["Clown Car Kart"] = "Splash Team Racing", ["Trapeze Tycoon"] = "The Slims", ["Juggle Juggernaut"] = "Shovel Night",
	["Lion Tamer Legends"] = "Marvel's Spider-Can", ["Human Cannonball Club"] = "Catman: Arkham Asylum", ["Steamworld Sky"] = "Kingdom Hearths",
	["Airship Armada"] = "Battlefeel 1", ["Cloud Crusher"] = "Rainbow Sticks Siege", ["Gear Grinder"] = "Spray",
	["Clockwork Clash"] = "Doda 2", ["Zeppelin Zoom"] = "Asfault 9", ["Aerostat Ace"] = "Microsofa Flight Simulator",
	["Sky Captain Smash"] = "Noodle Jump", ["Pilotwings Pro"] = "Pilotwigs", ["Crystal Clash"] = "Honkai: Star Snail",
	["Gem Miner Gem"] = "Pet Stimulator 99", ["Mole Mania"] = "Mole Manya", ["Geode Golf"] = "Box Fruits",
	["Diamond Dash Deluxe"] = "Adopt Bee!", ["Prismatic Palace"] = "Grow a Gordon", ["Crystal Chronicles"] = "The Legend of Zelma: Breath of the Mild",
	["Kaleidoscope Kingdom"] = "Lethal Comedy", ["Infinity Gauntlet Run"] = "Grand Theft Avocado V", ["Mind Craft Infinite"] = "Doorz",
	["Final Boss Rush"] = "Super Mario Bruhs 64", ["Game of the Year Edition"] = "Pocketmon Scarlett", ["Steal a Game 2"] = "Roblocks",
}

-- Which level each game name comes from (for the Index)
C.GAME_LEVEL = {}
for _, L in ipairs(C.LEVELS) do
	for _, g in ipairs(L.Games) do
		assert(not C.GAME_LEVEL[g.Name], "duplicate game name: " .. g.Name)
		C.GAME_LEVEL[g.Name] = L.Index
	end
end

-- SAVES FROM BEFORE THE EXPANSION stored games as (old level 1-50, game 1-4). LEGACY[oldLevel][gi] = the game's name.
-- Their BestLevel maps to the sublevel that now holds that old store (stores 1-2 -> sublevel 1, stores 3-5 -> 2).
C.SAVE_VERSION = 2
C.LEGACY = {}
C.LEGACY_BEST = {}
for zi, zone in ipairs(C.ZONES) do
	for si, store in ipairs(zone.Stores or {}) do
		local old = (zi - 1) * 5 + si
		C.LEGACY[old] = store[2]
		C.LEGACY_BEST[old] = zone.FirstLevel + (si <= 2 and 0 or 1)
	end
end

return C
