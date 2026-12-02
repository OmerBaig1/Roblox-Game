--[[
	GameArt: the game's own drawn images (art/ui_art.py in the project folder), in one place, so the Shop, the gifts and the
	reward reveals all show the same picture of the same thing.
]]
local function id(n)
	return "rbxassetid://" .. n
end
local Art = {
	Starter = id(132469528350677), Money2 = id(94338274258521), Speed2 = id(98810325061016), Steal2 = id(93734116033725), Treadmill = id(120697822309767), Spin = id(116727093951796),
	SpeedS = id(80053541213183), SpeedM = id(103003411223800), SpeedL = id(117922721743964), SpeedXL = id(105969043771031), SpeedXXL = id(71362868350167),
	Cash5 = id(120964100993168), CashS = id(70462964176547), CashL = id(88722430842154), CashXL = id(119371175714915), CashXXL = id(138130633944708),
	Mystery = id(71703662705307), HudShop = id(116653349031037), HudIndex = id(76709464275335), HudFuse = id(93496904053742), HudPlus = id(93349033495929),
	TortoiseBody = id(103265432156831), TortoiseHead = id(106799663697102),
	Gift = id(136848799969109), -- hud_gift: a wrapped present (daily CLAIM button)
}
-- small icons that stand in for every emoji the UI used to show (art/icon_art.py, ids in art/icons_uploaded.json)
Art.Icon = {
	Trophy = id(79034070919851), Medal1 = id(109262218517424), Medal2 = id(86893459735104), Medal3 = id(89002102542750),
	Fire = id(126948906934826), Calendar = id(130484856377928), Lock = id(96479531339751), Pause = id(119804433805522),
	Question = id(125059705576663), Runner = id(82671852578836), Shopkeeper = id(84006281908815), Shoe = id(136440888508348),
	Bolt = id(139620251855879), House = id(84957087863307), Hand = id(71709010762900), Controller = id(119010679219032),
	Sparkles = id(81191602617269), Trader = id(85232515972612), Target = id(85191075931625), Magnifier = id(75289821572176),
	Egg = id(121881233193271), Siren = id(109586500253464), Friends = id(109222661693184), Download = id(118035046693028),
	Skull = id(115878128474981), Radiation = id(124472395226770), Biohazard = id(132631478317949), Paw = id(108397441151708),
	Gift = Art.Gift, Book = Art.HudIndex, Cash = Art.Cash5, MoneyBag = Art.CashS, Money2 = Art.Money2,
}
-- the Index's areas, by a word in the area's name (anything new gets the game pad)
Art.Area = {
	Basement = id(140031183764608), Arcade = id(108170622463634), Toy = id(108531386691776), Pirate = id(131122779557838),
	Haunted = id(117132387291385), Cyber = id(85702420801403), Ninja = id(102177236761130), Robot = id(87965859262747),
	Dragon = id(104615126592890), Space = id(114905350582195), Atlantis = id(120792498960635), Pyramids = id(81293648244398),
	Candy = id(138153607489494), Frozen = id(126715654224634), West = id(131716664291902), Jungle = id(108656023266405),
	Carnival = id(127178965976096), Skyway = id(138488973062656), Crystal = id(90205787868677), Cosmic = id(102800011070428),
}
-- by Shop item key
Art.Shop = {
	Starter = Art.Starter, DoubleMoney = Art.Money2, DoubleSpeed = Art.Speed2, DoubleSteal = Art.Steal2, Treadmill = Art.Treadmill, Spin = Art.Spin,
	SpeedS = Art.SpeedS, SpeedM = Art.SpeedM, SpeedL = Art.SpeedL, SpeedXL = Art.SpeedXL, SpeedXXL = Art.SpeedXXL,
	Cash5 = Art.Cash5, CashS = Art.CashS, CashL = Art.CashL, CashXL = Art.CashXL, CashXXL = Art.CashXXL,
}
-- the server names a reward's picture with an emoji; these are the drawings that replace them
local BY_ICON = {
	["\u{1F45F}"] = Art.SpeedM, ["\u{1F680}"] = Art.SpeedL, ["\u{26A1}"] = Art.SpeedL, ["\u{1F4B0}"] = Art.CashS, ["\u{1F4B5}"] = Art.Cash5, ["\u{1F911}"] = Art.Money2,
	["\u{2753}"] = Art.Mystery, ["\u{1F3AE}"] = Art.Mystery, ["\u{1F451}"] = Art.Mystery, ["\u{1F381}"] = Art.Starter, ["\u{2728}"] = Art.Icon.Sparkles,
}
local BY_KIND = {trail = Art.Icon.Sparkles, cash = Art.CashS, speed = Art.SpeedM, boost = Art.SpeedL, game = Art.Mystery, pack = Art.Starter, spin = Art.Spin, area = Art.CashXL, index = Art.HudIndex, daily = Art.CashS}
function Art.forReward(o)
	-- never an emoji: anything without its own drawing shows the gift
	return o.Image or BY_ICON[o.Icon] or BY_KIND[o.Kind] or Art.Gift
end
function Art.forIcon(icon)
	return BY_ICON[icon]
end
return Art
