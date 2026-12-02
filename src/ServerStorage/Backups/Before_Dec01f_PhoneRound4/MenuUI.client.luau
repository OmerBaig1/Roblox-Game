--[[
	MenuUI
	Left menu: SHOP, INDEX, DAILY and the PLAYTIME gift. Small help button top right.
	Also the reward pop-ups. (The first-time tutorial lives in its own script, Tutorial.)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local UI = require(ReplicatedStorage:WaitForChild("UIKit"))
local GamePoster = require(ReplicatedStorage:WaitForChild("GamePoster"))
local CasePackaging = require(ReplicatedStorage:WaitForChild("CasePackaging"))
local GameArt = require(ReplicatedStorage:WaitForChild("GameArt"))
local GameViewer = require(ReplicatedStorage:WaitForChild("GameViewer"))
local RewardFx = require(ReplicatedStorage:WaitForChild("RewardFx"))
local remotes = ReplicatedStorage:WaitForChild("StealAGameRemotes")
local player = Players.LocalPlayer
local new, label, fmt = UI.new, UI.label, UI.fmt

local function decode(name)
	return HttpService:JSONDecode(ReplicatedStorage:WaitForChild(name).Value)
end
local function decodeAttr(name, default)
	local ok, t = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute(name) or default)
	end)
	return ok and t or HttpService:JSONDecode(default)
end
local index = decode("GameIndexData")
local rarities = decode("RarityData")
local daily = decode("DailyData")
local robux = decode("RobuxShopData")
local playtime = decode("PlaytimeData")

local gui = new("ScreenGui", {Name = "MenuUI", ResetOnSpawn = false, DisplayOrder = 5, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui")})
local popGui = new("ScreenGui", {Name = "PopupUI", ResetOnSpawn = false, DisplayOrder = 20, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player.PlayerGui})
-- both drawn on the 1440p design canvas, scaled to the screen (UIKit.canvas)
UI.canvas(gui)
UI.canvas(popGui)

------------------------------------------------------------------
-- MENU BUTTONS
------------------------------------------------------------------
-- phones get tighter gaps (the column has to fit a 338-tall screen without shrinking its buttons out of reach)
local MENU_GAP = UI.phone() and 8 or 22
local MENU_H = 352 + 3 * MENU_GAP -- SHOP 84 + INDEX 84 + DAILY/GIFT 112 + SLOW DOWN 72, and three gaps
local menu = new("Frame", {
	Name = "Menu", Position = UDim2.fromOffset(14, 400),
	Size = UDim2.fromOffset(248, MENU_H), BackgroundTransparency = 1, Parent = gui,
}, {new("UIListLayout", {Padding = UDim.new(0, MENU_GAP), SortOrder = Enum.SortOrder.LayoutOrder})}) -- the gap clears the hero buttons' pictures and bases, which reach past their frames
local menuScale = new("UIScale", {Parent = menu})

local shopButton, shopRefs = UI.heroButton({Name = "SHOP", Parent = menu, LayoutOrder = 1, Size = UDim2.fromOffset(244, 84), Image = GameArt.HudShop, Text = "SHOP", Top = Color3.fromRGB(255, 120, 196), Low = Color3.fromRGB(214, 36, 124), Ink = Color3.fromRGB(96, 12, 66)})
do
	local hot = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0, 6), Size = UDim2.fromOffset(54, 24), Rotation = 14, BackgroundColor3 = UI.WHITE, ZIndex = 12, Parent = shopRefs.Face}, {UI.corner(8), UI.stroke(UI.BLACK, 2.5)})
	UI.gradient(hot, Color3.fromRGB(255, 90, 80), Color3.fromRGB(210, 20, 40), 90)
	label({Position = UDim2.fromScale(0.08, 0.1), Size = UDim2.fromScale(0.84, 0.8), Text = "HOT!", Outline = 2, ZIndex = 13, Parent = hot})
	local s = new("UIScale", {Parent = hot})
	task.spawn(function()
		while hot.Parent do
			TweenService:Create(s, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {Scale = 1.15}):Play()
			task.wait(0.5)
			TweenService:Create(s, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {Scale = 1}):Play()
			task.wait(0.5)
		end
	end)
end
local indexButton, indexRefs = UI.heroButton({Name = "INDEX", Parent = menu, LayoutOrder = 2, Size = UDim2.fromOffset(244, 84), Image = GameArt.HudIndex, Text = "INDEX", Top = Color3.fromRGB(80, 170, 255), Low = Color3.fromRGB(38, 76, 214), Ink = Color3.fromRGB(16, 30, 110), TextLow = Color3.fromRGB(180, 230, 255)})
-- DAILY and GIFT are smaller square buttons, lined up with the left edge of the wide ones, each with a countdown underneath
local row = new("Frame", {LayoutOrder = 3, Size = UDim2.fromOffset(244, 112), BackgroundTransparency = 1, Parent = menu})
local dailyButton, dailyRefs = UI.fancyButton({Name = "DAILY", Parent = row, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(80, 80), Color = UI.PINK, IconImage = GameArt.Icon.Calendar, Text = "DAILY", Radius = 16})
local dailyTimer = label({Position = UDim2.fromOffset(-8, 84), Size = UDim2.fromOffset(96, 24), Text = "", TextColor3 = Color3.fromRGB(255, 170, 230), Outline = 3, Parent = row})
-- PLAYTIME GIFTS: no box, border or background - just the gift itself, a 3D present turning slowly in mid-air
-- (built further down). The whole square stays the button, an invisible hit area as big as DAILY's.
local giftButton = new("TextButton", {Name = "GIFT", Parent = row, Position = UDim2.fromOffset(104, 0), Size = UDim2.fromOffset(80, 80), BackgroundTransparency = 1, Text = "", AutoButtonColor = false})
local giftRefs = {
	Icon = label({Size = UDim2.fromScale(1, 1), Text = "", Outline = false, Parent = giftButton}),
	Badge = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = UI.RED, Visible = false, ZIndex = 10, Parent = giftButton},
		{UI.corner(1, true), new("UIStroke", {Color = UI.WHITE, Thickness = 2})}),
}
giftRefs.BadgeText = label({Size = UDim2.fromScale(1, 1), Text = "", Outline = 1.5, ZIndex = 11, Parent = giftRefs.Badge})
-- the gift turns round and round (it "opens" when you click it, further down)
local giftIcon = giftRefs.Icon
giftIcon.AnchorPoint = Vector2.new(0.5, 0.5)
giftIcon.Position = UDim2.fromScale(0.5, 0.5)
giftIcon.Size = UDim2.fromScale(0.84, 0.86)
giftIcon.Text = "" -- the 3D present below takes this spot
local giftTimer = label({Position = UDim2.fromOffset(96, 84), Size = UDim2.fromOffset(96, 24), Text = "10:00", TextColor3 = Color3.fromRGB(140, 240, 255), Outline = 3, Parent = row})
for _, refs in ipairs({dailyRefs, giftRefs}) do
	refs.Badge.Size = UDim2.fromOffset(24, 24)
end

-- Small help button, top right, next to the player list (bigger on phones: 46 units drew it 27 px, too small to tap)
local TOP_BTN = UI.phone() and 58 or 46
local infoButton = UI.fancyButton({Name = "INFO", Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -UI.topRightInset(), 0, 8), Size = UDim2.fromOffset(TOP_BTN, TOP_BTN), Color = UI.BLUE, Icon = "", Text = "", Radius = 12, Border = 3})
label({Size = UDim2.fromScale(1, 1), Text = "?", Outline = 3, ZIndex = 5, Parent = infoButton})
-- on a phone these step aside while a menu window is open (UI.hudLayer)
UI.hudLayer(menu)
UI.hudLayer(infoButton)
-- HIDE: every HUD button (cash and speed, the menus, the side tiles, the top buttons) disappears for a clear view, and on a
-- phone for the joystick and jump button; SHOW brings them back. UIKit's HUD layers do the hiding (player attribute
-- MenusHidden), so this button stays outside them. It sits left of the music button; the admin button is left of it.
do
	local hideButton = UI.fancyButton({Name = "HIDEMENUS", Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -UI.topRightInset() - 2 * (TOP_BTN + 8), 0, 8), Size = UDim2.fromOffset(TOP_BTN, TOP_BTN), Color = UI.PINK, Icon = "", Text = "", Radius = 12, Border = 3})
	local hideLabel = label({Position = UDim2.fromScale(0.08, 0.2), Size = UDim2.fromScale(0.84, 0.6), Text = "HIDE", Outline = 2.5, ZIndex = 5, Parent = hideButton})
	hideButton.Activated:Connect(function()
		player:SetAttribute("MenusHidden", not player:GetAttribute("MenusHidden"))
	end)
	player:GetAttributeChangedSignal("MenusHidden"):Connect(function()
		hideLabel.Text = player:GetAttribute("MenusHidden") and "SHOW" or "HIDE"
	end)
end

------------------------------------------------------------------
-- PANELS (one at a time)
------------------------------------------------------------------
local panels = {}
local function openPanel(name, onOpen)
	local target = panels[name]
	local wasOpen = target.Frame.Visible
	for _, p in pairs(panels) do
		if p ~= target then
			if p.Hide then
				p.Hide(true)
			else
				p.Frame.Visible = false
			end
		end
	end
	if wasOpen then
		-- the button toggles its menu
		if target.Hide then
			target.Hide()
		else
			target.Frame.Visible = false
		end
		return
	end
	if onOpen then
		onOpen()
	end
	if target.Open then
		target.Open()
	else
		UI.open(target)
	end
end

local scroller = UI.scroller

-- Reward pop-ups from the server (spins, gifts, area rewards)
remotes:WaitForChild("RewardPopup").OnClientEvent:Connect(function(data)
	local opts = {Title = data.Title, Sub = data.Sub, Color = Color3.fromHex(data.Color or "ffcd32"), Icon = data.Icon, Kind = data.Kind, Amount = data.Amount, Tier = data.Tier, Badge = data.Badge}
	if data.Game then
		opts.Rarity = data.Game.Rarity
		-- a mystery game: the ? cracks open to show the real cover
		local color = Color3.fromHex(data.Game.Color)
		opts.Poster = CasePackaging.Cover({Name = data.Game.Name, Rarity = data.Game.Rarity, Color = color})
		opts.Reveal = true
		opts.RevealTitle = string.upper(data.Game.Rarity) .. " GAME!"
		opts.RevealColor = color
	end
	UI.popup(popGui, opts)
end)

------------------------------------------------------------------
-- INDEX: a collection journal. The areas run down the left, each with its progress; the chosen area's page is on the
-- right: its preview, progress bar and prize, then every game in it (found ones in colour, the rest as silhouettes).
------------------------------------------------------------------
local K = require(ReplicatedStorage:WaitForChild("MenuKit"))
local C = K.C
local RGB = Color3.fromRGB
local WHITE, BLACK = UI.WHITE, UI.BLACK
-- light text on a bright card stays readable with a thin dark edge
local function ink(lbl, color)
	new("UIStroke", {Color = color or RGB(40, 20, 50), Thickness = lbl.TextSize >= 24 and 1.8 or 1.2, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = lbl})
	return lbl
end
-- a little burst of stars out of a frame (a claim, a reward)
local function stars(parent, color, count)
	for _ = 1, count do
		local st = K.text({Text = "\u{2726}", FontFace = K.TITLE, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(24, 24), TextColor3 = math.random() < 0.5 and WHITE or color, ZIndex = 30, Parent = parent})
		local ang = math.random() * math.pi * 2
		local d = math.random(50, 110)
		TweenService:Create(st, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {Position = UDim2.new(0.5, math.cos(ang) * d, 0.5, math.sin(ang) * d), Rotation = math.random(-160, 160), TextTransparency = 1}):Play()
		task.delay(0.65, st.Destroy, st)
	end
end

local IW, IH = 1080, 680
local indexPanel = K.window(gui, {Name = "Index", W = IW, H = IH, Title = "Game Index", IconImage = GameArt.HudIndex, Accent = RGB(255, 194, 60), Accent2 = RGB(40, 170, 150),
	Motion = "book", Sounds = {{"page"}}})
panels.Index = indexPanel
indexPanel.Frame:GetPropertyChangedSignal("Visible"):Connect(function()
	indexRefs.SetActive(indexPanel.Frame.Visible)
end)
local ib = indexPanel.Body
local foundLabel = K.text({Text = "", FontFace = K.TITLE, TextSize = 24, Position = UDim2.fromOffset(22, 10), Size = UDim2.fromOffset(420, 30), ZIndex = 3, Parent = ib})
local setFound = K.bar({Position = UDim2.fromOffset(22, 44), Size = UDim2.fromOffset(420, 14), Color = RGB(255, 200, 70), ZIndex = 3, Parent = ib})
local indexMsg = K.text({Text = "", TextSize = 16, TextColor3 = C.Green, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -258, 0, 22), Size = UDim2.fromOffset(340, 24), ZIndex = 3, Parent = ib})
local claimAll = K.button({Text = "Claim all", Kind = "primary", TextSize = 19, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 10), Size = UDim2.fromOffset(222, 48), ZIndex = 3, Parent = ib})
claimAll.Holder.Name = "ClaimAll" -- the tutorial's pointer finds it by this name

local cards, areas, grids = {}, {}, {}
local built = false
local totalGames = 0
local currentArea = 1
local previews = ReplicatedStorage:WaitForChild("AreaPreviews", 15)
local claimFunction = remotes:WaitForChild("ClaimIndex")
local areaFunction = remotes:WaitForChild("ClaimArea")

-- the page for the chosen area
local PX = 288
local PW = IW - PX - 20
local page = new("Frame", {Position = UDim2.fromOffset(PX, 74), Size = UDim2.fromOffset(PW, 518), BackgroundTransparency = 1, ZIndex = 3, Parent = ib})
local head = new("Frame", {Size = UDim2.fromOffset(PW, 122), BackgroundColor3 = WHITE, ZIndex = 3, Parent = page}, {K.corner(18), K.stroke(WHITE, 1.5, 0.86)})
local headGrad = new("UIGradient", {Color = ColorSequence.new(C.Surface2:Lerp(RGB(40, 170, 150), 0.18), C.Surface), Parent = head}) -- tinted with the area's colour in showArea
local previewHolder = new("Frame", {Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(186, 104), BackgroundTransparency = 1, ZIndex = 4, Parent = head})
local areaName = K.text({Text = "", FontFace = K.TITLE, TextSize = 28, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(212, 10), Size = UDim2.fromOffset(330, 36), ZIndex = 4, Parent = head})
local setArea = K.bar({Position = UDim2.fromOffset(212, 52), Size = UDim2.fromOffset(330, 24), Color = C.Green, ZIndex = 4, Parent = head})
local areaCount = ink(K.text({Text = "", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(212, 52), Size = UDim2.fromOffset(330, 24), ZIndex = 7, Parent = head}))
local areaHint = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Medium), TextSize = 15, TextColor3 = C.Text2, Position = UDim2.fromOffset(212, 84), Size = UDim2.fromOffset(330, 22), ZIndex = 4, Parent = head})
local prize = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9), Size = UDim2.fromOffset(204, 104), BackgroundColor3 = WHITE, ZIndex = 4, Parent = head}, {K.corner(14), K.stroke(WHITE, 1.5, 0.55)})
new("UIGradient", {Rotation = 90, Color = ColorSequence.new(RGB(255, 224, 112), RGB(240, 148, 40)), Parent = prize})
new("ImageLabel", {Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Image = GameArt.Icon.Trophy, ScaleType = Enum.ScaleType.Fit, ZIndex = 5, Parent = prize})
ink(K.text({Text = "Area prize", FontFace = K.TITLE, TextSize = 20, Position = UDim2.fromOffset(56, 8), Size = UDim2.fromOffset(140, 24), ZIndex = 5, Parent = prize}), RGB(120, 60, 0))
K.text({Text = "Big cash + speed", TextSize = 14, TextColor3 = RGB(110, 56, 8), Position = UDim2.fromOffset(56, 30), Size = UDim2.fromOffset(140, 18), ZIndex = 5, Parent = prize})
local prizeBtn = K.button({Text = "Locked", Kind = "ghost", TextSize = 17, Position = UDim2.fromOffset(10, 56), Size = UDim2.fromOffset(184, 40), ZIndex = 5, Parent = prize})
local prizeDot = UI.dot(prize, {Size = 14, Position = UDim2.new(1, -7, 0, 7), ZIndex = 9})
-- DROP CHANCES: one chip per rarity this area can drop, with its chance, and the next rarity still locked
local oddsStrip = new("Frame", {Position = UDim2.fromOffset(0, 130), Size = UDim2.fromOffset(PW, 56), BackgroundColor3 = WHITE, ZIndex = 3, Parent = page}, {K.corner(14), K.stroke(WHITE, 1.5, 0.86),
	new("UIGradient", {Color = ColorSequence.new(C.Surface2, C.Surface)})})
K.text({Text = "Drop<br/>chances", FontFace = K.TITLE, TextSize = 17, TextColor3 = C.Gold, Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(84, 48), ZIndex = 4, Parent = oddsStrip})
local ODDS_W = PW - 108 - 8
local oddsRow = new("Frame", {Position = UDim2.fromOffset(104, 6), Size = UDim2.fromOffset(ODDS_W, 44), BackgroundTransparency = 1, ZIndex = 4, Parent = oddsStrip},
	{new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center})})

-- 62% / 8.4% / 1 in 4,800: small chances read better as "1 in N"
local function fmtChance(p)
	if p >= 0.1 then
		return string.format("%d%%", math.floor(p * 100 + 0.5))
	elseif p >= 0.01 then
		return string.format("%.1f%%", p * 100)
	end
	return "1 in " .. fmt(math.floor(1 / p + 0.5))
end

local function fitText(lbl, max)
	lbl.TextScaled = true
	new("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 9, Parent = lbl})
	return lbl
end

local function showOdds(zi)
	for _, c in ipairs(oddsRow:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local odds = index[zi].Odds or {}
	local chips = {}
	for r, p in ipairs(odds) do
		if p > 0 then
			table.insert(chips, {R = r, Text = fmtChance(p)})
		end
	end
	-- the next rarity that isn't in this area yet, so players know where to head
	for r, info in ipairs(rarities) do
		if (odds[r] or 0) <= 0 and (info.MinArea or 1) > zi then
			table.insert(chips, {R = r, Text = "Area " .. info.MinArea .. "+", Locked = true})
			break
		end
	end
	local w = math.min(112, (ODDS_W - 6 * (#chips - 1)) / math.max(1, #chips))
	for i, chip in ipairs(chips) do
		local info = rarities[chip.R]
		local color = Color3.fromHex(info.Color)
		local f = new("Frame", {LayoutOrder = i, Size = UDim2.fromOffset(w, 44), BackgroundColor3 = chip.Locked and C.PanelLow or color:Lerp(C.PanelLow, 0.72), BackgroundTransparency = chip.Locked and 0.3 or 0, ZIndex = 5, Parent = oddsRow},
			{K.corner(10), K.stroke(chip.Locked and C.Muted or color, 1.5, chip.Locked and 0.6 or 0.2)})
		fitText(K.text({Text = info.Name, FontFace = K.font(Enum.FontWeight.Heavy), TextColor3 = chip.Locked and C.Muted or color:Lerp(WHITE, 0.3), TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 17), ZIndex = 6, Parent = f}), 14)
		fitText(K.text({Text = chip.Text, FontFace = K.TITLE, TextColor3 = chip.Locked and C.Muted or WHITE, TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(4, 20), Size = UDim2.new(1, -8, 0, 21), ZIndex = 6, Parent = f}), 18)
	end
end

local gridHost = new("Frame", {Position = UDim2.fromOffset(0, 194), Size = UDim2.fromOffset(PW, 324), BackgroundTransparency = 1, ZIndex = 3, Parent = page})

local function makePreview(parent, zoneIndex)
	local vp = new("ViewportFrame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = RGB(150, 200, 255), Ambient = RGB(200, 200, 205), LightColor = WHITE, LightDirection = Vector3.new(-0.3, -1, 0.5), ZIndex = 4, Parent = parent},
		{K.corner(12), K.stroke(WHITE, 1.5, 0.7)})
	local model = previews and previews:FindFirstChild(tostring(zoneIndex))
	if model then
		local copy = model:Clone()
		copy.Parent = vp
		local z0 = copy:GetAttribute("Z0") or 0
		local len = copy:GetAttribute("SegLen") or 200
		local cam = Instance.new("Camera")
		cam.FieldOfView = 60
		cam.CFrame = CFrame.lookAt(Vector3.new(28, 34, z0 - 12), Vector3.new(-4, 8, z0 + len * 0.55))
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	return vp
end

-- a short message by the Claim all button that fades by itself
local msgId = 0
local function flashMsg(text, color)
	msgId += 1
	local my = msgId
	indexMsg.Text = text or ""
	indexMsg.TextColor3 = color or WHITE
	indexMsg.TextTransparency = 0
	task.delay(2.5, function()
		if msgId == my then
			TweenService:Create(indexMsg, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
		end
	end)
end

local function claim(name, card)
	local ok, msg, cash, speed = claimFunction:InvokeServer(name)
	flashMsg(msg, ok and C.Green or C.Red)
	if ok then
		UI.claimSfx()
		if card then
			stars(card.Frame, RGB(255, 220, 110), 10)
		end
		-- the cash and speed fly from where you clicked into the CASH and SPEED boxes (no big pop-up)
		local tier = name == "all" and 3 or 2
		RewardFx.collect("cash", cash, tier)
		RewardFx.collect("speed", speed, tier)
	else
		UI.sfx("deny")
	end
end
claimAll.Activated:Connect(function()
	claim("all")
end)
prizeBtn.Activated:Connect(function()
	local ok, msg, cash, speed = areaFunction:InvokeServer(currentArea)
	if not ok then
		UI.sfx("deny")
		prizeBtn.shake()
		flashMsg(msg, RGB(255, 170, 120))
	else
		UI.claimSfx()
		stars(prize, RGB(255, 230, 120), 12)
		flashMsg(msg, C.Green)
		RewardFx.collect("cash", cash, 5)
		RewardFx.collect("speed", speed, 5)
	end
end)

local function setCard(card, info)
	card.Poster:ClearAllChildren()
	K.corner(8).Parent = card.Poster
	if info then
		local r = rarities[info.R] or rarities[1]
		local color = Color3.fromHex(r.Color)
		-- the rarer the game, the more its card glows with its colour and the bolder its edge
		local tier = info.R or 1
		card.Grad.Color = ColorSequence.new(color:Lerp(C.Surface, math.max(0.15, 0.6 - tier * 0.05)), C.Surface)
		card.Stroke.Color = color
		card.Stroke.Thickness = tier >= 5 and 3 or (tier >= 3 and 2 or 1.5)
		card.Stroke.Transparency = tier >= 5 and 0.05 or 0.35
		card.Rec = {Name = card.Name, Rarity = r.Name, Color = color}
		CasePackaging.Cover(card.Rec).Parent = card.Poster
		card.Title.Text = card.Name
		card.Title.TextColor3 = WHITE
		card.Claim.Holder.Visible = true
		if info.C then
			-- found games show how often they drop (hidden ones keep their secret)
			card.Line.Text = string.upper(r.Name) .. (card.Pct and (" \u{2022} " .. fmtChance(card.Pct) .. " drop") or "")
			card.Line.TextColor3 = color:Lerp(WHITE, 0.35)
			card.Claim.setText("Claimed")
			card.Claim.setEnabled(false)
		else
			card.Line.Text = "+$" .. fmt(info.Cash) .. "  +" .. fmt(info.Speed) .. " speed"
			card.Line.TextColor3 = RGB(140, 255, 160)
			card.Claim.setText("Claim")
			card.Claim.setEnabled(true)
		end
	else
		card.Rec = nil
		card.Grad.Color = ColorSequence.new(C.Surface2, C.Surface)
		card.Stroke.Color = WHITE
		card.Stroke.Thickness = 1.5
		card.Stroke.Transparency = 0.9
		CasePackaging.Silhouette(card.Name).Parent = card.Poster
		K.text({Text = "?", FontFace = K.TITLE, TextSize = 56, TextColor3 = RGB(196, 188, 236), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = card.Poster})
		card.Title.Text = "???"
		card.Title.TextColor3 = C.Muted
		card.Line.Text = "Not found yet"
		card.Line.TextColor3 = C.Muted
		card.Claim.Holder.Visible = false
	end
end

-- Covers are only drawn for the page you're on, a couple a frame, so opening the Index or changing area never stutters
local drawQueue, drawing = {}, false
local function drawSoon(card)
	if table.find(drawQueue, card) then
		return
	end
	table.insert(drawQueue, card)
	if drawing then
		return
	end
	drawing = true
	task.spawn(function()
		while #drawQueue > 0 do
			table.sort(drawQueue, function(x, y)
				return x.Order < y.Order
			end)
			for _ = 1, 2 do
				local c = table.remove(drawQueue, 1)
				if c then
					setCard(c, decodeAttr("IndexState", "{}")[c.Name])
				end
			end
			task.wait()
		end
		drawing = false
	end)
end

local refreshIndex -- below
local areaTabs
-- Only the page you're looking at is inside the window. The others stay built (cards and previews are reused, never
-- rebuilt) but sit outside it, so opening the Index lays out one page instead of all ten (about 6,500 UI objects).
local previewCache = {}
local function showArea(zi)
	currentArea = zi
	local zone = index[zi]
	if not zone then
		return
	end
	for k, vp in pairs(previewCache) do
		if k ~= zi then
			vp.Parent = nil
		end
	end
	if not previewCache[zi] then
		previewCache[zi] = makePreview(nil, zi)
	end
	previewCache[zi].Parent = previewHolder
	areaName.Text = zone.Area
	areaHint.Text = "Find all " .. #zone.Games .. " games for the area prize!"
	local zoneColor = zone.Color and Color3.fromHex(zone.Color) or RGB(40, 170, 150)
	headGrad.Color = ColorSequence.new(C.Surface2:Lerp(zoneColor, 0.3), C.Surface)
	showOdds(zi)
	for k, g in pairs(grids) do
		g.Parent = k == zi and gridHost or nil
	end
	if grids[zi] then
		grids[zi].CanvasPosition = Vector2.zero
	end
	refreshIndex()
end

-- the areas down the left (scrolls if there are many)
local sideScroll = new("ScrollingFrame", {Position = UDim2.fromOffset(20, 74), Size = UDim2.fromOffset(252, 518), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Parent = ib})
do
	-- each area's own icon (by a word in its name); anything new falls back to a game pad
	local items = {}
	for zi, zone in ipairs(index) do
		local icon = GameArt.Icon.Controller
		for word, image in pairs(GameArt.Area) do
			if zone.Area:find(word, 1, true) then
				icon = image
			end
		end
		items[zi] = {Image = icon, Text = zone.Area}
	end
	areaTabs = K.sideTabs({Parent = sideScroll, Position = UDim2.new(), Size = UDim2.new(1, -10, 0, 0), Items = items, Height = 50, Gap = 6, Accent = RGB(255, 194, 60), TextSize = 16, ZIndex = 4, Sfx = "page",
		OnSelect = function(zi)
			showArea(zi)
		end})
	areaTabs.Frame.AutomaticSize = Enum.AutomaticSize.Y
end

refreshIndex = function()
	local state = decodeAttr("IndexState", "{}")
	local claimedAreas = {}
	for _, zi in ipairs(decodeAttr("AreaClaimed", "[]")) do
		claimedAreas[tonumber(zi)] = true
	end
	local found, unclaimed = 0, 0
	for _, info in pairs(state) do
		found += 1
		if not info.C then
			unclaimed += 1
		end
	end
	-- Red dots come straight from the saved reward state (IndexState: found games, C = claimed; AreaClaimed: area
	-- prizes), so they change the moment the server records a find or a claim. A game's own dot = its reward is
	-- waiting; an area's tab counts everything waiting in it (its games plus its prize, once every game is found).
	local prizesReady = 0
	local total = 0
	for zi, zone in ipairs(index) do
		local have, waiting = 0, 0
		for _, g in ipairs(zone.Games) do
			total += 1
			local info = state[g.Name]
			if info then
				have += 1
				if not info.C then
					waiting += 1
				end
			end
		end
		local n = #zone.Games
		local done = have >= n
		if done and not claimedAreas[zi] then
			waiting += 1
			prizesReady += 1
		end
		areaTabs.dot(zi, waiting)
		if zi == currentArea then
			prizeDot.set(done and not claimedAreas[zi])
		end
		areaTabs.note(zi, have .. "/" .. n, claimedAreas[zi] and C.Gold or (done and C.Green or C.Muted))
		if zi == currentArea then
			setArea(have / n, true)
			areaCount.Text = have .. " / " .. n .. " found"
			if claimedAreas[zi] then
				prizeBtn.setText("Claimed")
				prizeBtn.setKind("ghost")
				prizeBtn.setEnabled(false)
			elseif done then
				prizeBtn.setText("Claim!")
				prizeBtn.setKind("primary")
				prizeBtn.setEnabled(true)
			else
				prizeBtn.setText("Locked")
				prizeBtn.setKind("ghost")
				prizeBtn.setEnabled(false)
			end
		end
	end
	indexRefs.Badge.Visible = unclaimed + prizesReady > 0
	indexRefs.BadgeText.Text = tostring(unclaimed + prizesReady)
	foundLabel.Text = string.format("Found %d <font color=\"#c8c0ec\">of %d games</font>", found, total)
	setFound(found / math.max(total, 1), true)
	claimAll.setText(unclaimed > 0 and ("Claim all (" .. unclaimed .. ")") or "Claim all")
	claimAll.setEnabled(unclaimed > 0)
	if not built then
		return
	end
	for name, card in pairs(cards) do
		local info = state[name]
		card.Dot.set(info ~= nil and not info.C)
		local key = info and (info.R .. tostring(info.C)) or "none"
		if card.Key ~= key and card.Zone == currentArea then
			card.Key = key
			drawSoon(card)
		end
	end
end

-- every area's games, built a few at a time while the Index is hidden so opening it never stutters
local CARD_W, CARD_H, CARD_GAP = 176, 284, 12
local function buildIndex()
	if built then
		return
	end
	built = true
	task.spawn(function()
		for zi, zone in ipairs(index) do
			-- built outside the window; showArea puts the current page in
			local grid = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.5,
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3},
				{new("UIGridLayout", {CellSize = UDim2.fromOffset(CARD_W, CARD_H), CellPadding = UDim2.fromOffset(CARD_GAP, CARD_GAP), SortOrder = Enum.SortOrder.LayoutOrder}),
				new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 1), PaddingBottom = UDim.new(0, 8)})})
			grids[zi] = grid
			if zi == currentArea then
				grid.Parent = gridHost
			end
			for gi, g in ipairs(zone.Games) do
				totalGames += 1
				local frame = new("Frame", {LayoutOrder = gi, BackgroundColor3 = WHITE, ZIndex = 4, Parent = grid}, {K.corner(14)})
				local grad = new("UIGradient", {Rotation = 90, Parent = frame})
				local stroke = K.stroke(WHITE, 1.5, 0.9)
				stroke.Parent = frame
				local poster = new("Frame", {Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(CARD_W - 20, 196), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 5, Parent = frame})
				local inspect = new("TextButton", {Name = "Inspect", Position = poster.Position, Size = poster.Size, BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = frame})
				local title = K.text({Text = "", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(6, 208), Size = UDim2.fromOffset(CARD_W - 12, 18), ZIndex = 5, Parent = frame})
				local line = K.text({Text = "", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(6, 226), Size = UDim2.fromOffset(CARD_W - 12, 16), ZIndex = 5, Parent = frame})
				local claimB = K.button({Text = "Claim", Kind = "primary", TextSize = 15, Position = UDim2.fromOffset(12, 246), Size = UDim2.fromOffset(CARD_W - 24, 30), Radius = 10, ZIndex = 5, Parent = frame})
				-- this game's own reward waiting: a small plain dot in the card's corner (areas show a count instead)
				local dot = UI.dot(frame, {Size = 14, Position = UDim2.new(1, -7, 0, 7), ZIndex = 9})
				local card = {Name = g.Name, Frame = frame, Grad = grad, Stroke = stroke, Poster = poster, Title = title, Line = line, Claim = claimB, Key = "", Dot = dot, Zone = zi, Order = gi, Pct = g.Pct}
				inspect.Activated:Connect(function()
					if card.Rec then
						UI.sfx("tap")
						GameViewer.open(ib, card.Rec)
					end
				end)
				claimB.Activated:Connect(function()
					local info = decodeAttr("IndexState", "{}")[g.Name]
					if info and not info.C then
						claim(g.Name, card)
					end
				end)
				cards[g.Name] = card
				if gi % 3 == 0 then
					task.wait()
				end
			end
			refreshIndex()
			task.wait()
		end
	end)
end

player:GetAttributeChangedSignal("IndexState"):Connect(refreshIndex)
player:GetAttributeChangedSignal("AreaClaimed"):Connect(refreshIndex)
areaTabs.select(1, true)
-- Build the Index quietly while it's hidden, so opening it is as smooth as the Shop
task.delay(4, buildIndex)

indexButton.Activated:Connect(function()
	openPanel("Index", function()
		indexMsg.Text = ""
		GameViewer.close()
		buildIndex()
		refreshIndex()
	end)
end)

------------------------------------------------------------------
-- SHOP (Robux): categories down the left; the list on the right scrolls through them (the tabs follow it).
-- The pictures breathe and wiggle on hover, driven by one per-frame loop that only runs while the shop is open.
------------------------------------------------------------------
local shopPanel = K.window(gui, {Name = "Shop", W = 1080, H = 620, Title = "Shop", IconImage = GameArt.HudShop, Accent = RGB(255, 84, 170), Accent2 = RGB(255, 168, 48),
	Motion = "rise", Sounds = {{"coin"}}})
panels.Shop = shopPanel
shopPanel.Frame:GetPropertyChangedSignal("Visible"):Connect(function()
	shopRefs.SetActive(shopPanel.Frame.Visible)
end)
-- THE TOP EDGE IS ALIVE: a soft band of light sweeps along it, little lights travel across, and now and then one
-- sparkles. A handful of frames moved by the shop's own per-frame loop, only while it's open; all of it inside the
-- header's first few pixels, so it never covers anything.
local edgeLights = {}
local edgeStrip = new("Frame", {Name = "LiveEdge", Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -48, 0, 7), BackgroundTransparency = 1, ZIndex = 6, Parent = shopPanel.Card})
local edgeSweep = new("Frame", {Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 6, Parent = edgeStrip})
local edgeSweepGrad = new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1)}), Parent = edgeSweep})
do
	local tints = {RGB(255, 245, 170), RGB(255, 190, 240), RGB(190, 240, 255)}
	for i = 1, 6 do
		local dot = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0, 2), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = tints[i % 3 + 1], BorderSizePixel = 0, ZIndex = 7, Parent = edgeStrip}, {K.corner()})
		local halo = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = dot.BackgroundColor3, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 6, Parent = dot}, {K.corner()})
		edgeLights[i] = {Dot = dot, Halo = halo, Phase = i / 6, Speed = 0.045 + (i % 3) * 0.012, Dir = i % 2 == 0 and -1 or 1}
	end
end
local edgeNextSparkle = 0
local function stepShopEdge()
	local t = os.clock()
	edgeSweepGrad.Offset = Vector2.new((t * 0.16) % 2 - 1, 0)
	for _, l in ipairs(edgeLights) do
		local x = (l.Phase + t * l.Speed * l.Dir) % 1
		-- they fade at both ends, so they never pop in or out at the corners
		local fade = math.clamp(math.min(x, 1 - x) * 12, 0, 1)
		l.Dot.Position = UDim2.new(x, 0, 0, 2)
		l.Dot.BackgroundTransparency = 1 - fade * (0.65 + 0.35 * math.sin(t * 5 + l.Phase * 9) ^ 2)
		l.Halo.BackgroundTransparency = 1 - fade * 0.28
	end
	if t >= edgeNextSparkle then
		edgeNextSparkle = t + 0.5 + math.random() * 0.9
		local st = K.text({Text = "\u{2726}", FontFace = K.TITLE, TextSize = 14, TextColor3 = RGB(255, 245, 190), TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(math.random(), 0, 0, 2), Size = UDim2.fromOffset(16, 16), ZIndex = 8, Parent = edgeStrip})
		TweenService:Create(st, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {Rotation = 120, TextTransparency = 1, Position = st.Position + UDim2.fromOffset(0, 4)}):Play()
		task.delay(0.72, st.Destroy, st)
	end
end
local sb = shopPanel.Body
local CATS = {
	{Key = "featured", Image = GameArt.Starter, Text = "Featured", Color = RGB(255, 190, 60)},
	{Key = "passes", Image = GameArt.Steal2, Text = "Game Passes", Color = RGB(255, 90, 170)},
	{Key = "boosts", Image = GameArt.Treadmill, Text = "Boosts", Color = RGB(90, 170, 255)},
	{Key = "speed", Image = GameArt.SpeedM, Text = "Speed Packs", Color = RGB(70, 210, 200)},
	{Key = "cash", Image = GameArt.CashS, Text = "Cash Packs", Color = RGB(110, 220, 90)},
}
local LX = 256
local shopList = new("ScrollingFrame", {Position = UDim2.fromOffset(LX, 14), Size = UDim2.fromOffset(1080 - LX - 14, 524), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
	ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.45, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Parent = sb},
	{new("UIListLayout", {Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder}), new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 18)})})
local CW = 1080 - LX - 14 - 14 -- content width beside the scroll bar
local shopButtons = {}
local shopSections = {}
local syncing = false
-- A tab scrolls the list to its section. CanvasPosition is in on-screen pixels (the window's UIScale included), so the
-- goal is worked out in pixels and re-aimed every frame: it stays right while the opening animation changes the scale.
-- The tab-follows-scroll sync waits until this scroll ends, so it can't flip the highlight back mid-way.
local autoScroll
local function scrollToSection(key)
	local target = shopSections[key]
	if not target then
		return
	end
	if autoScroll then
		autoScroll:Disconnect()
	end
	local from, t0 = shopList.CanvasPosition.Y, os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local s = shopList.AbsoluteSize.Y / shopList.Size.Y.Offset
		local maxY = math.max(0, shopList.AbsoluteCanvasSize.Y - shopList.AbsoluteWindowSize.Y)
		local goal = math.clamp(target.AbsolutePosition.Y - shopList.AbsolutePosition.Y + shopList.CanvasPosition.Y - 2 * s, 0, maxY)
		local k = math.min(1, (os.clock() - t0) / 0.35)
		shopList.CanvasPosition = Vector2.new(0, from + (goal - from) * TweenService:GetValue(k, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
		if k >= 1 then
			conn:Disconnect()
			if autoScroll == conn then
				autoScroll = nil
			end
		end
	end)
	autoScroll = conn
end
local catTabs = K.sideTabs({Parent = sb, Position = UDim2.fromOffset(20, 14), Size = UDim2.fromOffset(218, 0), Items = CATS, Height = 56, Gap = 8, Accent = RGB(255, 84, 170), TextSize = 17, ZIndex = 4, Reselect = true,
	OnSelect = function(i)
		if not syncing then
			scrollToSection(CATS[i].Key)
		end
	end})
-- a little "you're supporting the game" note under the tabs
K.text({Text = "Every purchase helps us make the game bigger. Thank you!", TextSize = 14, TextColor3 = C.Muted, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromOffset(24, 340), Size = UDim2.fromOffset(210, 60), ZIndex = 3, Parent = sb})

-- SHOP ICONS: a big picture with a glowing aura and slowly turning light rays behind it. It breathes gently on its own;
-- hover the card and it wiggles, the aura spins faster and stars burst out.
local shopIcons = {}
local function shopIcon(card, key, look, size, pos)
	local holder = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 5, Parent = card})
	local glow = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), BackgroundColor3 = look.B:Lerp(WHITE, 0.7), BackgroundTransparency = 0.5, ZIndex = 5, Parent = holder}, {K.corner()})
	local aura = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3), BackgroundTransparency = 1, ZIndex = 5, Parent = holder})
	for i = 0, 5 do
		local ray = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.13, 0, 1, 0), Rotation = i * 30, BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 5, Parent = aura}, {K.corner()})
		new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1)}), Parent = ray})
	end
	local pic = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6, Parent = holder})
	local scale = new("UIScale", {Parent = pic})
	new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = GameArt.Shop[key] or GameArt.Mystery, ScaleType = Enum.ScaleType.Fit, ZIndex = 6, Parent = pic})
	local a = {Pic = pic, Scale = scale, Aura = aura, Glow = glow, Phase = #shopIcons * 0.9, Hover = false, H = 0, Wiggle = #shopIcons * 0.9}
	table.insert(shopIcons, a)
	card.MouseEnter:Connect(function()
		a.Hover = true
		stars(holder, RGB(255, 240, 150), 6)
	end)
	card.MouseLeave:Connect(function()
		a.Hover = false
		a.H = 0
	end)
	return holder
end

-- a colourful card: the look's two colours, a soft shine across the top, one light outline
local function shopCard(parent, look, order, size)
	local card = new("Frame", {LayoutOrder = order or 0, Size = size or UDim2.new(), BackgroundColor3 = WHITE, ZIndex = 4, Parent = parent}, {K.corner(20), K.stroke(WHITE, 2, 0.55)})
	new("UIGradient", {Rotation = 115, Color = ColorSequence.new(look.A, look.B), Parent = card})
	new("Frame", {Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0.38, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.84, ZIndex = 4, Parent = card}, {K.corner(16)})
	return card
end

local ROBUX = UI.ROBUX
-- the Treadmill Upgrade can't be bought on the top treadmill (it took 149 Robux and unlocked nothing)
local function treadMaxed()
	return (player:GetAttribute("TreadLevel") or 0) >= (ReplicatedStorage:GetAttribute("TreadMaxLevel") or 14)
end
local function priceButton(parent, item, kind, pos, size, anchor, textSize)
	local b = K.button({Text = "", Kind = "primary", TextSize = textSize or 22, AnchorPoint = anchor, Position = pos, Size = size, ZIndex = 6, Parent = parent})
	shopButtons[item.Key] = {Btn = b, Item = item, Kind = kind}
	b.Activated:Connect(function()
		if item.Id == 0 then
			return
		end
		if kind == "pass" then
			if player:GetAttribute("Pass_" .. item.Key) then return end
			MarketplaceService:PromptGamePassPurchase(player, item.Id)
		else
			if item.OneTime and player:GetAttribute("StarterBought") then return end
			if item.Key == "Treadmill" and treadMaxed() then return end
			MarketplaceService:PromptProductPurchase(player, item.Id)
		end
	end)
end

local function sectionTitle(order, cat)
	local f = new("Frame", {LayoutOrder = order, Size = UDim2.fromOffset(CW, 40), BackgroundTransparency = 1, ZIndex = 4, Parent = shopList})
	shopSections[cat.Key] = f
	new("ImageLabel", {Position = UDim2.fromOffset(-2, 0), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Image = cat.Image, ScaleType = Enum.ScaleType.Fit, ZIndex = 4, Parent = f})
	local t = K.text({Text = cat.Text, FontFace = K.TITLE, TextSize = 26, Position = UDim2.fromOffset(42, 0), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 4, Parent = f})
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(WHITE, cat.Color:Lerp(WHITE, 0.4)), Parent = t})
	new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(1, -260, 0, 2), BackgroundColor3 = cat.Color, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 4, Parent = f})
end

local function findItem(list, key)
	for _, it in ipairs(list) do
		if it.Key == key then
			return it
		end
	end
end
local function grid(order, cellW, cellH, cols)
	-- a short last row sits in the middle instead of leaving a gap on the right
	return new("Frame", {LayoutOrder = order, Size = UDim2.fromOffset(CW, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 4, Parent = shopList},
		{new("UIGridLayout", {CellSize = UDim2.fromOffset(cellW, cellH), CellPadding = UDim2.fromOffset((CW - cols * cellW) / math.max(1, cols - 1), 14), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})})
end

-- Featured: VIP, the big one, in dark and gold with its crown turning in a little stage
sectionTitle(-1, CATS[1])
do
	local vip = findItem(robux.Passes, "VIP")
	local gold, deep = RGB(255, 205, 70), RGB(96, 56, 190)
	local card = shopCard(shopList, {A = RGB(66, 34, 128), B = RGB(24, 12, 58)}, 0, UDim2.fromOffset(CW, 290))
	local edge = card:FindFirstChildOfClass("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency = gold, 3, 0
	-- the crown
	local stage = new("ViewportFrame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(150, 145), Size = UDim2.fromOffset(250, 250), BackgroundTransparency = 1, Ambient = RGB(220, 200, 170), LightColor = RGB(255, 245, 220), LightDirection = Vector3.new(-1, -1.4, -1), ZIndex = 6, Parent = card})
	local cam = new("Camera", {FieldOfView = 34, Parent = stage})
	stage.CurrentCamera = cam
	local crown = ReplicatedStorage:WaitForChild("VipCrown"):Clone()
	crown.Anchored = true
	crown.CFrame = CFrame.new()
	crown.Parent = stage
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({crown}) -- its texture, or it can show grey until the first look
		end)
	end)
	cam.CFrame = CFrame.lookAt(Vector3.new(0, crown.Size.Y * 0.85, crown.Size.X * 2.55), Vector3.zero)
	-- the name, in gold
	local title = K.text({Text = "VIP", FontFace = K.TITLE, TextSize = 76, Position = UDim2.fromOffset(290, 12), Size = UDim2.fromOffset(180, 84), ZIndex = 6, Parent = card})
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(RGB(255, 246, 190), RGB(244, 164, 30)), Parent = title})
	new("UIStroke", {Color = RGB(70, 32, 0), Thickness = 3, Parent = title})
	K.chip({Text = "BEST VALUE", Color = RGB(255, 70, 110), Style = "solid", TextSize = 15, Height = 28, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 22), ZIndex = 6, Parent = card})
	-- what it gets you
	-- kept short: the column stops where the price button starts
	for i, line in ipairs({"+15% money", "+15% speed", "VIP title by your name", "Golden crown + shimmer", "Golden base entrance"}) do
		local tick = K.text({Text = "\u{2713}", FontFace = K.TITLE, TextSize = 22, TextColor3 = gold, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(292, 94 + (i - 1) * 36), Size = UDim2.fromOffset(26, 32), ZIndex = 6, Parent = card})
		new("UIStroke", {Color = RGB(70, 32, 0), Thickness = 1.5, Parent = tick})
		ink(K.text({Text = line, FontFace = K.font(Enum.FontWeight.Bold), TextSize = 21, TextColor3 = RGB(255, 246, 225), Position = UDim2.fromOffset(322, 94 + (i - 1) * 36), Size = UDim2.new(1, -570, 0, 32), ZIndex = 6, Parent = card}), RGB(20, 8, 44))
	end
	UI.shine(card, 3.5)
	if vip then
		priceButton(card, vip, "pass", UDim2.new(1, -22, 1, -22), UDim2.fromOffset(210, 78), Vector2.new(1, 1), 28)
	end
	-- only turns while it can be seen
	RunService.RenderStepped:Connect(function(dt)
		if UI.shown(stage) then
			crown.CFrame = crown.CFrame * CFrame.Angles(0, dt * 0.8, 0)
		end
	end)
end
-- and the Starter Pack
do
	local starter = findItem(robux.Products, "Starter")
	local card = shopCard(shopList, {A = RGB(255, 226, 92), B = RGB(255, 128, 40)}, 2, UDim2.fromOffset(CW, 196))
	shopIcon(card, "Starter", {B = RGB(255, 160, 40)}, 168, UDim2.fromOffset(104, 98))
	ink(K.text({Text = "Starter Pack", FontFace = K.TITLE, TextSize = 40, Position = UDim2.fromOffset(200, 18), Size = UDim2.fromOffset(340, 46), ZIndex = 6, Parent = card}), RGB(130, 50, 0))
	for i, line in ipairs({"$25,000 Cash", "+5,000 Speed", "A free Epic Game"}) do
		ink(K.text({Text = "\u{2713}  " .. line, TextSize = 20, Position = UDim2.fromOffset(204, 66 + (i - 1) * 32), Size = UDim2.fromOffset(330, 28), ZIndex = 6, Parent = card}), RGB(130, 50, 0))
	end
	K.chip({Text = "ONE TIME ONLY", Color = RGB(255, 70, 90), Style = "solid", TextSize = 14, Height = 26, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 22), ZIndex = 6, Parent = card})
	if starter then
		priceButton(card, starter, "product", UDim2.new(1, -22, 1, -22), UDim2.fromOffset(210, 72), Vector2.new(1, 1), 26)
	end
end

-- Game passes: two to a row
sectionTitle(3, CATS[2])
local PASS_LOOK = {
	DoubleMoney = {A = RGB(255, 236, 140), B = RGB(248, 176, 40)},
	DoubleSpeed = {A = RGB(170, 255, 200), B = RGB(50, 196, 120)},
	DoubleSteal = {A = RGB(255, 180, 200), B = RGB(226, 56, 116)},
}
do
	local g = grid(4, (CW - 14) / 2, 210, 2)
	local shown = 0
	for _, pass in ipairs(robux.Passes) do
		if pass.Featured then
			continue -- it has its own card up in Featured
		end
		shown += 1
		local i = shown
		local look = PASS_LOOK[pass.Key] or PASS_LOOK.DoubleMoney
		local card = shopCard(g, look, i)
		shopIcon(card, pass.Key, look, 142, UDim2.fromOffset(84, 92))
		local two = ink(K.text({Text = "2X", FontFace = K.TITLE, TextSize = 46, TextXAlignment = Enum.TextXAlignment.Center, Rotation = -12, Position = UDim2.fromOffset(84, 118), Size = UDim2.fromOffset(84, 56), ZIndex = 8, Parent = card}), RGB(120, 50, 0))
		new("UIGradient", {Rotation = 90, Color = ColorSequence.new(RGB(255, 248, 170), RGB(255, 170, 30)), Parent = two})
		ink(K.text({Text = pass.Name, FontFace = K.TITLE, TextSize = 28, TextWrapped = true, Position = UDim2.fromOffset(162, 16), Size = UDim2.new(1, -176, 0, 64), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6, Parent = card}), look.B:Lerp(BLACK, 0.6))
		ink(K.text({Text = pass.Desc, TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(164, 80), Size = UDim2.new(1, -180, 0, 54), ZIndex = 6, Parent = card}), look.B:Lerp(BLACK, 0.6))
		priceButton(card, pass, "pass", UDim2.new(1, -16, 1, -16), UDim2.fromOffset(176, 56), Vector2.new(1, 1))
	end
end

-- Boosts and the two packs: three to a row
local BOOST_LOOK = {
	Treadmill = {A = RGB(160, 225, 255), B = RGB(60, 140, 240)},
	CashS = {A = RGB(200, 255, 180), B = RGB(60, 190, 80)},
	CashL = {A = RGB(255, 232, 150), B = RGB(240, 160, 40)},
	Spin = {A = RGB(255, 196, 240), B = RGB(220, 80, 200)},
	SpeedS = {A = RGB(176, 222, 255), B = RGB(60, 140, 240)},
	SpeedM = {A = RGB(160, 242, 255), B = RGB(30, 160, 230)},
	SpeedL = {A = RGB(196, 178, 255), B = RGB(100, 60, 230)},
	CashXL = {A = RGB(255, 240, 160), B = RGB(230, 150, 20)},
	SpeedXL = {A = RGB(176, 204, 255), B = RGB(60, 80, 220)},
	SpeedXXL = {A = RGB(255, 204, 255), B = RGB(160, 60, 230)},
	Cash5 = {A = RGB(220, 255, 200), B = RGB(90, 200, 90)},
	CashXXL = {A = RGB(255, 228, 140), B = RGB(220, 120, 20)},
}
local THIRD = math.floor((CW - 28) / 3)
sectionTitle(5, CATS[3])
do
	local boosts = {}
	for _, p in ipairs(robux.Products) do
		if p.Section == "boost" then
			table.insert(boosts, p)
		end
	end
	if robux.Spin then
		table.insert(boosts, {Key = robux.Spin.Key, Id = robux.Spin.Id, Name = robux.Spin.Name, Desc = "Spin the Lucky Wheel again right now", Price = robux.Spin.Price})
	end
	local g = grid(6, THIRD, 236, 3)
	for i, p in ipairs(boosts) do
		local look = BOOST_LOOK[p.Key] or BOOST_LOOK.CashS
		local card = shopCard(g, look, i)
		shopIcon(card, p.Key, look, 92, UDim2.new(0.5, 0, 0, 52))
		ink(K.text({Text = p.Name, FontFace = K.TITLE, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 8, 0, 98), Size = UDim2.new(1, -16, 0, 28), ZIndex = 6, Parent = card}), look.B:Lerp(BLACK, 0.6))
		ink(K.text({Text = p.Desc, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 12, 0, 128), Size = UDim2.new(1, -24, 0, 40), ZIndex = 6, Parent = card}), look.B:Lerp(BLACK, 0.6))
		priceButton(card, p, "product", UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -28, 0, 50), Vector2.new(0.5, 1))
	end
end

-- SPEED PACKS and CASH PACKS (the + buttons by your cash and speed jump here)
local cashAmountLabels = {}
local function cashPackAmount(p)
	local perSec = player:GetAttribute("IncomePerSec") or 0
	return math.floor(math.max(p.Min or 0, perSec * 60 * (p.Minutes or 0)))
end
local function refreshCashAmounts()
	for lbl, p in pairs(cashAmountLabels) do
		lbl.Text = "+$" .. fmt(cashPackAmount(p))
	end
end
player:GetAttributeChangedSignal("IncomePerSec"):Connect(refreshCashAmounts)
local function packSection(order, cat, section)
	sectionTitle(order, cat)
	local g = grid(order + 1, THIRD, 250, 3)
	local list = {}
	for _, p in ipairs(robux.Products) do
		if p.Section == section then
			table.insert(list, p)
		end
	end
	for i, p in ipairs(list) do
		local look = BOOST_LOOK[p.Key] or BOOST_LOOK.CashS
		local card = shopCard(g, look, i)
		shopIcon(card, p.Key, look, 92, UDim2.new(0.5, 0, 0, 52))
		local dark = look.B:Lerp(BLACK, 0.6)
		ink(K.text({Text = p.Name, FontFace = K.TITLE, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 8, 0, 98), Size = UDim2.new(1, -16, 0, 26), ZIndex = 6, Parent = card}), dark)
		-- the amount, big and clear
		local amount = ink(K.text({Text = "", FontFace = K.TITLE, TextSize = 34, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = RGB(255, 255, 196), Position = UDim2.new(0, 8, 0, 124), Size = UDim2.new(1, -16, 0, 40), ZIndex = 6, Parent = card}), dark)
		if p.Amount then
			amount.Text = "+" .. fmt(p.Amount) .. " speed"
		else
			cashAmountLabels[amount] = p
			local span = p.Minutes >= 2880 and (p.Minutes / 1440 .. " days") or p.Minutes >= 60 and (p.Minutes / 60 .. " hour" .. (p.Minutes > 60 and "s" or "")) or (p.Minutes .. " min")
			ink(K.text({Text = span .. " of your income", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.new(0, 8, 0, 164), Size = UDim2.new(1, -16, 0, 18), ZIndex = 6, Parent = card}), dark)
		end
		if i == #list then
			local ribbon = K.chip({Text = "BEST VALUE", Color = RGB(255, 70, 90), Style = "solid", TextSize = 13, Height = 26, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), ZIndex = 8, Parent = card})
			ribbon.Rotation = 8
		end
		priceButton(card, p, "product", UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -28, 0, 50), Vector2.new(0.5, 1))
	end
	refreshCashAmounts()
end
packSection(10, CATS[4], "speed")
packSection(20, CATS[5], "cash")

local function refreshShop()
	for key, sbtn in pairs(shopButtons) do
		local owned = (sbtn.Kind == "pass" and player:GetAttribute("Pass_" .. key)) or (sbtn.Item.OneTime and player:GetAttribute("StarterBought"))
		if sbtn.Item.Id == 0 then
			sbtn.Btn.setText("Soon")
			sbtn.Btn.setEnabled(false)
		elseif owned then
			sbtn.Btn.setText("Owned")
			sbtn.Btn.setEnabled(false)
		elseif key == "Treadmill" and treadMaxed() then
			sbtn.Btn.setText("Max")
			sbtn.Btn.setEnabled(false)
		else
			sbtn.Btn.setText(ROBUX .. " " .. sbtn.Item.Price)
			sbtn.Btn.setEnabled(true)
		end
	end
end
for _, attr in ipairs({"Pass_VIP", "Pass_DoubleMoney", "Pass_DoubleSpeed", "Pass_DoubleSteal", "StarterBought", "TreadLevel"}) do
	player:GetAttributeChangedSignal(attr):Connect(refreshShop)
end
refreshShop()

-- the tab follows the list as you scroll
shopList:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	if autoScroll then
		return
	end
	local s = shopList.AbsoluteSize.Y / shopList.Size.Y.Offset
	local top = shopList.AbsolutePosition.Y + 60 * s
	local pick = 1
	for i, cat in ipairs(CATS) do
		local f = shopSections[cat.Key]
		if f and f.AbsolutePosition.Y <= top then
			pick = i
		end
	end
	syncing = true
	catTabs.select(pick, true)
	syncing = false
end)
catTabs.select(1, true)

-- one smooth per-frame loop drives the shop pictures (only while the shop is open, and only the ones scrolled into
-- view: the rest are clipped away, and moving them every frame is what made the cursor feel heavy)
RunService.RenderStepped:Connect(function(dt)
	if not shopPanel.Frame.Visible then return end
	stepShopEdge()
	local t = os.clock()
	local top = shopList.AbsolutePosition.Y
	local bottom = top + shopList.AbsoluteSize.Y
	for _, a in ipairs(shopIcons) do
		local holder = a.Pic.Parent
		local y, h = holder.AbsolutePosition.Y, holder.AbsoluteSize.Y
		if y + h * 1.3 < top or y - h * 0.3 > bottom then
			continue -- off screen (with room for its aura): nothing to see
		end
		if a.Hover then
			a.H += (1 - a.H) * math.min(1, dt * 8)
		end
		local h = a.H
		a.Wiggle += dt * (1.8 + 2.6 * h)
		a.Pic.Position = UDim2.fromScale(0.5, 0.5 + math.sin(t * 2 + a.Phase) * (0.03 + 0.015 * h))
		a.Pic.Rotation = math.sin(a.Wiggle) * (2 + 8 * h)
		a.Scale.Scale = 1 + 0.035 * math.sin(t * 2.6 + a.Phase) + 0.12 * h
		a.Aura.Rotation = (a.Aura.Rotation + dt * (18 + 45 * h)) % 360
		a.Glow.BackgroundTransparency = 0.5 - 0.2 * h + 0.08 * math.sin(t * 2.4 + a.Phase)
	end
end)
shopButton.Activated:Connect(function()
	openPanel("Shop", function()
		refreshShop()
		shopList.CanvasPosition = Vector2.zero
	end)
end)

-- Open the shop at a section (used by the + buttons next to cash and speed)
local openSection = new("BindableEvent", {Name = "OpenShopSection", Parent = gui})
openSection.Event:Connect(function(section)
	if not shopPanel.Frame.Visible then
		openPanel("Shop", refreshShop)
	end
	for i, cat in ipairs(CATS) do
		if cat.Key == section then
			catTabs.select(i)
		end
	end
end)

------------------------------------------------------------------
-- DAILY REWARDS: a 7-day streak on one big board. When it opens, the cards
-- pop in one by one, the streak track fills up to today, and today's card is
-- raised, glowing and bouncing with a TODAY! tag so you can't miss it.
------------------------------------------------------------------
local dailyPanel = UI.panel(gui, {Name = "Daily", Title = "DAILY REWARDS", IconImage = GameArt.Icon.Calendar, Color = UI.PINK, MaxSize = Vector2.new(1180, 680), Size = UDim2.fromScale(0.92, 0.88)})
panels.Daily = dailyPanel
-- Everything sits on a fixed-size board that scales down to fit smaller screens
local BOARD_W, BOARD_H = 1080, 560
local board = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(BOARD_W, BOARD_H), BackgroundTransparency = 1, Parent = dailyPanel.Body})
local boardScale = new("UIScale", {Parent = board})
local function fitBoard()
	local s = dailyPanel.Body.AbsoluteSize / math.max(0.01, dailyPanel.Scale.Scale * UI.canvasScale(dailyPanel.Frame))
	boardScale.Scale = math.clamp(math.min((s.X - 24) / BOARD_W, (s.Y - 8) / BOARD_H), 0.4, 1)
end
dailyPanel.Body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBoard)

local streakLabel = label({Position = UDim2.fromOffset(64, 2), Size = UDim2.fromOffset(514, 44), TextXAlignment = Enum.TextXAlignment.Left, Text = "", Outline = 3.5, Parent = board})
-- the flame (or the trophy once all 7 days are done) in front of the streak line
local streakIcon = new("ImageLabel", {Position = UDim2.fromOffset(18, 2), Size = UDim2.fromOffset(42, 42), BackgroundTransparency = 1, Image = GameArt.Icon.Fire, ScaleType = Enum.ScaleType.Fit, Parent = board})
UI.gradient(streakLabel, Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 160, 50), 90)
label({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 12), Size = UDim2.fromOffset(470, 24), Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, Text = "Come back every day! Missing a day starts the streak over.", TextColor3 = Color3.fromRGB(235, 220, 255), Outline = 2, Parent = board})

-- Card layout: six cards and a bigger one for the Day 7 mega prize
local CARD_W, BIG_W, GAP, CARD_TOP, TRACK_Y = 132, 176, 14, 100, 70
local cardX = {}
do
	local x = (BOARD_W - (CARD_W * (#daily - 1) + BIG_W + GAP * (#daily - 1))) / 2
	for i = 1, #daily do
		local w = i == #daily and BIG_W or CARD_W
		cardX[i] = {X = x, W = w, Center = x + w / 2}
		x += w + GAP
	end
end

-- Streak track: a bar through a numbered node above every card
local GREEN_SEQ = ColorSequence.new(Color3.fromRGB(130, 255, 150), Color3.fromRGB(40, 180, 80))
local GOLD_SEQ = ColorSequence.new(Color3.fromRGB(255, 240, 140), Color3.fromRGB(255, 150, 30))
local GREY_SEQ = ColorSequence.new(Color3.fromRGB(120, 115, 150), Color3.fromRGB(70, 65, 95))
local track = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(cardX[1].Center, TRACK_Y), Size = UDim2.fromOffset(cardX[#daily].Center - cardX[1].Center, 14), BackgroundColor3 = Color3.fromRGB(20, 16, 36), Parent = board}, {UI.corner(7), UI.stroke(UI.BLACK, 3)})
local trackFill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.WHITE, Parent = track}, {UI.corner(7)})
UI.gradient(trackFill, Color3.fromRGB(255, 235, 120), Color3.fromRGB(255, 140, 40), 0)
local nodes = {}
for i, cx in ipairs(cardX) do
	local node = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx.Center, TRACK_Y), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = UI.WHITE, Parent = board}, {UI.corner(1, true), UI.stroke(UI.BLACK, 3)})
	nodes[i] = {Grad = UI.gradient(node, Color3.new(1, 1, 1), Color3.new(1, 1, 1), 90), Text = label({Size = UDim2.fromScale(1, 1), Text = tostring(i), Outline = 2.5, Parent = node}), Scale = new("UIScale", {Parent = node})}
end

local KIND_LOOK = {
	cash = {A = Color3.fromRGB(130, 235, 140), B = Color3.fromRGB(35, 150, 70)},
	speed = {A = Color3.fromRGB(140, 205, 255), B = Color3.fromRGB(40, 105, 220)},
	game = {A = Color3.fromRGB(210, 150, 255), B = Color3.fromRGB(110, 40, 200)},
	mega = {A = Color3.fromRGB(255, 235, 130), B = Color3.fromRGB(240, 130, 20)},
}
local function lookFor(i)
	return i == #daily and KIND_LOOK.mega or KIND_LOOK[daily[i].Kind] or KIND_LOOK.cash
end

-- the Shop's own drawings, sized to how big the prize is
local function dailyImage(i, d)
	if i == #daily then
		return GameArt.Starter -- the mega prize: a box of goodies with a game and cash in it
	elseif d.Kind == "game" then
		return GameArt.Mystery
	elseif d.Kind == "speed" then
		return d.Amount >= 5000 and GameArt.SpeedL or GameArt.SpeedM
	end
	return d.Amount >= 15000 and GameArt.CashL or d.Amount >= 2500 and GameArt.CashS or GameArt.Cash5
end

local dayCards = {}
for i, d in ipairs(daily) do
	local big = i == #daily
	local look = lookFor(i)
	local w, h = cardX[i].W, big and 300 or 268
	local slot = new("Frame", {Position = UDim2.fromOffset(cardX[i].X, CARD_TOP), Size = UDim2.fromOffset(w, 300), BackgroundTransparency = 1, Parent = board})
	local card = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(w, h), BackgroundColor3 = UI.WHITE, Parent = slot}, {UI.corner(18)})
	local stroke = UI.stroke(UI.BLACK, 4)
	stroke.Parent = card
	UI.gradient(card, look.A, look.B, 90)
	new("Frame", {Position = UDim2.fromOffset(5, 44), Size = UDim2.new(1, -10, 0.34, 0), BackgroundColor3 = UI.WHITE, BackgroundTransparency = 0.82, Parent = card}, {UI.corner(14)})
	-- ribbon with the day number
	local ribbonColor = look.B:Lerp(UI.BLACK, 0.35)
	local ribbon = new("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = ribbonColor, Parent = card}, {UI.corner(18)})
	new("Frame", {Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = ribbonColor, BorderSizePixel = 0, Parent = ribbon})
	label({Position = UDim2.fromOffset(6, 5), Size = UDim2.new(1, -12, 1, -10), Text = big and "DAY 7 \u{2022} MEGA" or ("DAY " .. i), Outline = 3, Parent = ribbon})
	-- the reward picture in a glowing bubble (light rays turn behind it on today's card)
	local iconSize = big and 120 or 92
	local iconPos = UDim2.new(0.5, 0, 0, 52 + iconSize / 2)
	local rays = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = iconPos, Size = UDim2.fromOffset(iconSize * 1.6, iconSize * 1.6), BackgroundTransparency = 1, Visible = false, Parent = card})
	for r = 0, 5 do
		new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 16, 1, 0), Rotation = r * 30, BackgroundColor3 = Color3.fromRGB(255, 250, 200), BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = rays}, {UI.corner(1, true)})
	end
	local bubble = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = iconPos, Size = UDim2.fromOffset(iconSize, iconSize), BackgroundColor3 = UI.WHITE, BackgroundTransparency = 0.7, Parent = card}, {UI.corner(1, true)})
	new("ImageLabel", {Name = "RewardIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92), BackgroundTransparency = 1, Image = dailyImage(i, d), ScaleType = Enum.ScaleType.Fit, Parent = bubble})
	local rewardLabel = label({Position = UDim2.new(0, 8, 0, 60 + iconSize), Size = UDim2.new(1, -16, 0, big and 60 or 52), TextWrapped = true, Text = d.Text, Outline = 3, Parent = card})
	-- status pill
	local pill = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -18, 0, 34), BackgroundColor3 = UI.BLACK, BackgroundTransparency = 0.55, Parent = card}, {UI.corner(12)})
	local state = label({Position = UDim2.fromScale(0.05, 0.12), Size = UDim2.fromScale(0.9, 0.76), Text = "", Outline = 2.5, Parent = pill})
	if big then
		UI.sparkles(card, 0.35)
		UI.shine(card, 2.5)
	end
	-- dim cover + check stamp for claimed days, a lock for days to come, and a tilted TODAY! tag
	local cover = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 8, 20), BackgroundTransparency = 1, ZIndex = 6, Parent = card}, {UI.corner(18)})
	-- the tick sits on the corner of the picture, so a claimed day still shows what it gave
	local stamp = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, iconSize * 0.36, 0, 52 + iconSize * 0.86), Size = UDim2.fromOffset(46, 46), Rotation = -14, BackgroundColor3 = Color3.fromRGB(60, 210, 90), Visible = false, ZIndex = 7, Parent = card}, {UI.corner(1, true), UI.stroke(UI.WHITE, 4)})
	label({Size = UDim2.fromScale(1, 1), Text = "\u{2713}", Outline = 3, ZIndex = 8, Parent = stamp})
	local lock = label({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 46), Size = UDim2.fromOffset(28, 28), Text = "", Outline = false, Visible = false, ZIndex = 7, Parent = card})
	UI.art(lock, GameArt.Icon.Lock)
	local tag = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(92, 30), Rotation = 12, BackgroundColor3 = UI.WHITE, Visible = false, ZIndex = 9, Parent = card}, {UI.corner(10), UI.stroke(UI.BLACK, 3)})
	UI.gradient(tag, Color3.fromRGB(255, 90, 80), Color3.fromRGB(210, 20, 50), 90)
	label({Position = UDim2.fromScale(0.08, 0.1), Size = UDim2.fromScale(0.84, 0.8), Text = "TODAY!", Outline = 2.5, ZIndex = 10, Parent = tag})
	dayCards[i] = {
		Card = card, Scale = new("UIScale", {Parent = card}), Stroke = stroke, Rays = rays, BubbleScale = new("UIScale", {Parent = bubble}),
		State = state, Cover = cover, Stamp = stamp, StampScale = new("UIScale", {Parent = stamp}), Lock = lock, Tag = tag, Reward = rewardLabel,
		Rest = UDim2.new(0.5, 0, 1, 0), Popped = true,
	}
end

local dailyClaim, dailyClaimText, setDailyColor = UI.actionButton({AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 420), Size = UDim2.fromOffset(440, 80), Text = "CLAIM", Parent = board, Radius = 22}, UI.GREEN)
-- the gift drawing pokes out of the button's left end (no emoji); the text moves right to make room while it shows
local dailyGift = new("ImageLabel", {Name = "Gift", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 52, 0.5, -4), Size = UDim2.fromOffset(96, 96), Rotation = -8,
	BackgroundTransparency = 1, Image = GameArt.Gift, ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = dailyClaim})
local claimStroke = dailyClaim:FindFirstChildOfClass("UIStroke")
UI.sparkles(dailyClaim, 0.4)
local dailyMsg = label({AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 512), Size = UDim2.new(1, -40, 0, 26), Font = Enum.Font.GothamBold, TextColor3 = UI.GOLD, Text = "", Outline = 2, Parent = board})

local todayIndex, todayReady, trackProgress, animating = 1, false, 0, false
local function dailyTimeLeft()
	local now = workspace:GetServerTimeNow()
	return (math.floor(now / 86400) + 1) * 86400 - now
end

local function refreshDaily()
	local nextDay = player:GetAttribute("DailyNext") or 1
	local ready = player:GetAttribute("DailyReady") == true
	todayIndex, todayReady = nextDay, ready
	-- when not ready, DailyNext is the day already claimed today
	local claimedUpTo = ready and nextDay - 1 or nextDay
	local tomorrow = not ready and (nextDay % #daily + 1) or nil
	for i, c in ipairs(dayCards) do
		local claimed = i <= claimedUpTo
		local isToday = ready and i == nextDay
		c.Stamp.Visible = claimed
		c.Cover.BackgroundTransparency = claimed and 0.45 or (isToday and 1 or 0.3)
		c.Lock.Visible = not claimed and not isToday
		c.Tag.Visible = isToday
		c.Rays.Visible = isToday
		c.Stroke.Color = UI.BLACK
		c.Stroke.Thickness = isToday and 5 or 4
		c.BubbleScale.Scale = 1
		c.Rest = UDim2.new(0.5, 0, 1, isToday and -18 or 0)
		if c.Popped then
			c.Card.Position = c.Rest
		end
		if claimed then
			c.State.Text, c.State.TextColor3 = "CLAIMED", Color3.fromRGB(150, 255, 160)
		elseif isToday then
			c.State.Text, c.State.TextColor3 = "CLAIM NOW!", UI.GOLD
		elseif i == tomorrow then
			c.State.Text, c.State.TextColor3 = "TOMORROW", UI.WHITE
		else
			c.State.Text, c.State.TextColor3 = "LOCKED", Color3.fromRGB(200, 195, 220)
		end
		local n = nodes[i]
		n.Grad.Color = claimed and GREEN_SEQ or (isToday and GOLD_SEQ or GREY_SEQ)
		n.Text.Text = claimed and "\u{2713}" or tostring(i)
		n.Scale.Scale = 1
	end
	trackProgress = math.clamp(((ready and nextDay or claimedUpTo) - 1) / (#daily - 1), 0, 1)
	if not animating then
		trackFill.Size = UDim2.fromScale(trackProgress, 1)
	end
	if not ready and claimedUpTo >= #daily then
		streakLabel.Text = "7-DAY STREAK COMPLETE!"
	elseif ready and claimedUpTo == 0 then
		streakLabel.Text = "START YOUR STREAK!"
	elseif ready then
		streakLabel.Text = claimedUpTo .. "-DAY STREAK \u{2022} DAY " .. nextDay .. " IS READY!"
	else
		streakLabel.Text = claimedUpTo .. "-DAY STREAK"
	end
	streakIcon.Image = (not ready and claimedUpTo >= #daily) and GameArt.Icon.Trophy or GameArt.Icon.Fire
	dailyClaimText.Text = ready and ("CLAIM DAY " .. nextDay) or ("NEXT REWARD IN " .. UI.fmtTime(dailyTimeLeft()))
	dailyGift.Visible = ready
	dailyClaimText.Position = ready and UDim2.fromScale(0.22, 0.14) or UDim2.fromScale(0.06, 0.14)
	dailyClaimText.Size = ready and UDim2.fromScale(0.72, 0.72) or UDim2.fromScale(0.88, 0.72)
	setDailyColor(ready and UI.GREEN or Color3.fromRGB(110, 100, 140))
	claimStroke.Color = UI.BLACK
	dailyRefs.Badge.Visible = ready
end
player:GetAttributeChangedSignal("DailyNext"):Connect(refreshDaily)
player:GetAttributeChangedSignal("DailyReady"):Connect(refreshDaily)
refreshDaily()

-- Countdowns tick once a second
task.spawn(function()
	while true do
		local ready = player:GetAttribute("DailyReady") == true
		local left = dailyTimeLeft()
		dailyTimer.Text = ready and "READY!" or UI.fmtTime(left)
		if not ready and dailyPanel.Frame.Visible then
			dailyClaimText.Text = "NEXT REWARD IN " .. UI.fmtTime(left)
		end
		task.wait(1)
	end
end)

-- While the menu is open, today's card glows, bobs and turns its light rays
local pulseConn
local function startPulse()
	if pulseConn then return end
	pulseConn = RunService.RenderStepped:Connect(function()
		if not dailyPanel.Frame.Visible then
			pulseConn:Disconnect()
			pulseConn = nil
			return
		end
		local c = todayReady and dayCards[todayIndex]
		if not c then return end
		local t = os.clock()
		local glow = (math.sin(t * 5) + 1) / 2
		c.Rays.Rotation = (t * 35) % 360
		c.BubbleScale.Scale = 1 + math.sin(t * 4) * 0.06
		c.Stroke.Color = UI.GOLD:Lerp(UI.WHITE, glow)
		if c.Popped then
			c.Card.Position = c.Rest + UDim2.fromOffset(0, math.sin(t * 3) * 3)
		end
		nodes[todayIndex].Scale.Scale = 1 + glow * 0.15
		claimStroke.Color = UI.GOLD:Lerp(UI.WHITE, glow)
	end)
end

-- A burst of stars flying out of a card
local function starBurst(card)
	for k = 1, 10 do
		local ang = k / 10 * math.pi * 2
		local star = label({AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(26, 26), Text = "\u{2726}", TextColor3 = k % 2 == 0 and UI.GOLD or UI.WHITE, Outline = false, ZIndex = 11, Parent = card})
		local tw = TweenService:Create(star, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(ang) * 110, 0.4, math.sin(ang) * 110), TextTransparency = 1, Rotation = 180,
		})
		tw:Play()
		tw.Completed:Once(function()
			star:Destroy()
		end)
	end
end

-- Opening animation: cards drop in one after another, then the track fills, then today's card bursts
local function animateDaily()
	animating = true
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	for i, c in ipairs(dayCards) do
		c.Popped = false
		c.Scale.Scale = 0.2
		c.Card.Position = c.Rest + UDim2.fromOffset(0, -70)
		c.Card.Rotation = i % 2 == 0 and 8 or -8
		task.delay(0.1 + (i - 1) * 0.07, function()
			TweenService:Create(c.Scale, info, {Scale = 1}):Play()
			local tw = TweenService:Create(c.Card, info, {Position = c.Rest, Rotation = 0})
			tw:Play()
			tw.Completed:Once(function()
				c.Popped = true
			end)
		end)
	end
	trackFill.Size = UDim2.fromScale(0, 1)
	task.delay(0.65, function()
		local tw = TweenService:Create(trackFill, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {Size = UDim2.fromScale(trackProgress, 1)})
		tw:Play()
		tw.Completed:Once(function()
			animating = false
		end)
	end)
	task.delay(1.2, function()
		local c = todayReady and dayCards[todayIndex]
		if c and dailyPanel.Frame.Visible then
			starBurst(c.Card)
		end
	end)
	startPulse()
end

-- Cash rewards are a share of the cash you hold (at least a fixed floor): show what that is for you right now,
-- worked out the same way as the server's claim does
local function refreshDailyAmounts()
	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash") and stats.Cash.Value or 0
	for i, d in ipairs(daily) do
		if d.Percent and dayCards[i] then
			local amount = "$" .. fmt(math.max(d.Amount or d.Cash or 0, math.floor(cash * d.Percent / 100)))
			dayCards[i].Reward.Text = d.Kind == "cash" and amount or (d.Rarity == 5 and "Legendary" or "Epic") .. " Game + " .. amount
		end
	end
end

local function onDailyOpen()
	refreshDailyAmounts()
	dailyMsg.Text = ""
	refreshDaily()
	fitBoard()
	animateDaily()
end

local dailyFunction = remotes:WaitForChild("ClaimDaily")
dailyClaim.Activated:Connect(function()
	local day = player:GetAttribute("DailyNext") or 1
	local ok, msg = dailyFunction:InvokeServer()
	if ok then
		dailyMsg.Text = ""
		local c = dayCards[day]
		if c then
			-- stamp the card
			c.Stamp.Visible = true
			c.StampScale.Scale = 3
			TweenService:Create(c.StampScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			starBurst(c.Card)
		end
		local look = lookFor(day)
		local d = daily[day] or {}
		-- the streak builds up: later days get bigger reveals, a game's matches its rarity, day 7 is the big one
		local tier = day >= #daily and 5 or d.Kind == "game" and math.clamp(d.Rarity or 4, 1, 5) or math.clamp(math.ceil(day / 2), 1, 3)
		UI.popup(popGui, {Kind = d.Kind, Amount = d.Amount, Tier = tier, Badge = "DAY " .. day .. " STREAK", Title = "DAY " .. day .. " REWARD!", Sub = ((msg or ""):gsub("^Day %d+ reward: ", "")), Color = look.A, Icon = look.Icon})
		-- claimed: the window closes by itself once the stamp has landed (the reward card stays up on its own)
		task.delay(0.7, function()
			if dailyPanel.Frame.Visible then
				dailyPanel.Frame.Visible = false
			end
		end)
	else
		dailyMsg.Text = msg or ""
	end
	refreshDaily()
end)
dailyButton.Activated:Connect(function()
	openPanel("Daily", onDailyOpen)
end)
-- Pop the menu open by itself when a reward is waiting at join
task.spawn(function()
	local waited = 0
	while player:GetAttribute("DailyReady") == nil and waited < 20 do
		task.wait(0.5)
		waited += 0.5
	end
	task.wait(2)
	if player:GetAttribute("DailyReady") == true and not dailyPanel.Frame.Visible then
		openPanel("Daily", onDailyOpen)
	end
end)

------------------------------------------------------------------
-- PLAYTIME GIFTS
------------------------------------------------------------------
local playPanel = UI.panel(gui, {Name = "Playtime", Title = "PLAYTIME GIFTS", IconImage = GameArt.Gift, Color = Color3.fromRGB(70, 200, 230), MaxSize = Vector2.new(1060, 540), Size = UDim2.fromScale(0.86, 0.72)})
panels.Playtime = playPanel
label({Position = UDim2.fromOffset(24, 8), Size = UDim2.new(1, -48, 0, 26), Font = Enum.Font.GothamBold, Text = "A new gift every 10 minutes you play!", TextColor3 = Color3.fromRGB(220, 245, 255), Outline = 2, Parent = playPanel.Body})
-- progress bar
local pBar = new("Frame", {Position = UDim2.fromOffset(30, 44), Size = UDim2.new(1, -330, 0, 34), BackgroundColor3 = Color3.fromRGB(20, 18, 32), Parent = playPanel.Body}, {UI.corner(17), UI.stroke(UI.BLACK, 3)})
local pFill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.WHITE, Parent = pBar}, {UI.corner(17)})
UI.gradient(pFill, Color3.fromRGB(140, 240, 255), Color3.fromRGB(40, 160, 220), 90)
local pText = label({Size = UDim2.fromScale(1, 1), Text = "", Outline = 2.5, ZIndex = 3, Parent = pBar})
local playAll, playAllText = UI.actionButton({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -170, 0, 40), Size = UDim2.fromOffset(130, 42), Text = "CLAIM ALL", Parent = playPanel.Body}, UI.GREEN)
local skipAll, skipAllText = UI.actionButton({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 40), Size = UDim2.fromOffset(136, 42), Text = "SKIP ALL", Parent = playPanel.Body}, UI.PURPLE)
local giftRow = new("Frame", {Position = UDim2.fromOffset(16, 96), Size = UDim2.new(1, -32, 0, 290), BackgroundTransparency = 1, Parent = playPanel.Body},
	{new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})})
local playMsg = label({AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 396), Size = UDim2.new(1, -40, 0, 24), Font = Enum.Font.GothamBold, TextColor3 = UI.GOLD, Text = "", Outline = 2, Parent = playPanel.Body})
local giftCards = {}
for i, g in ipairs(playtime) do
	local mystery = g.Mystery
	local color = Color3.fromHex(g.Color)
	local card = new("Frame", {LayoutOrder = i, Size = UDim2.fromOffset(mystery and 176 or 140, mystery and 286 or 252), BackgroundColor3 = UI.WHITE, Parent = giftRow}, {UI.corner(16), UI.stroke(UI.BLACK, 4)})
	local grad = UI.gradient(card, color:Lerp(UI.WHITE, 0.35), color:Lerp(UI.BLACK, 0.3), 90)
	local edge = card:FindFirstChildOfClass("UIStroke")
	local title = label({Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 0, 28), Text = g.Minute .. " MIN", Outline = 3, Parent = card})
	if mystery then
		UI.sparkles(card, 0.3)
		UI.shine(card, 2.5)
	end
	-- the gift's own picture (it stays visible once claimed, so you can see what you got)
	local artSize = mystery and 128 or 92
	local artImage = new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, mystery and 40 or 40), Size = UDim2.fromOffset(artSize, artSize), BackgroundTransparency = 1, Image = GameArt.forIcon(g.Icon) or GameArt.Mystery, ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = card})
	local artScale = new("UIScale", {Parent = artImage})
	local desc = label({Position = UDim2.new(0, 6, 0, mystery and 178 or 138), Size = UDim2.new(1, -12, 0, 50), TextWrapped = true, Text = g.Text, Outline = 3, Parent = card})
	local claimB, claimT, setColor = UI.actionButton({AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -18, 0, 44), Text = "", Parent = card}, UI.GREEN)
	local cardScale = new("UIScale", {Parent = card})
	-- LOCKED: a padlock on the picture's corner (drawn: a body and a shackle). This and the tick stay inside the card, under its
	-- title: anything past the edge gets covered by the next card.
	local lock = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 38), Size = UDim2.fromOffset(38, 44), BackgroundTransparency = 1, ZIndex = 8, Parent = card})
	new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(24, 30), BackgroundTransparency = 1, ZIndex = 8, Parent = lock}, {UI.corner(12), new("UIStroke", {Color = RGB(205, 200, 225), Thickness = 5})})
	local lockBody = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(36, 28), BackgroundColor3 = UI.WHITE, ZIndex = 9, Parent = lock}, {UI.corner(8), new("UIStroke", {Color = UI.BLACK, Thickness = 3})})
	UI.gradient(lockBody, RGB(250, 215, 110), RGB(205, 135, 40), 90)
	new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(8, 10), BackgroundColor3 = RGB(70, 40, 20), ZIndex = 10, Parent = lockBody}, {UI.corner(4)})
	-- CLAIMED: a green stamp with a tick on the corner, and a plate where the button was
	local stamp = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 40), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = UI.WHITE, Visible = false, ZIndex = 9, Parent = card}, {UI.corner(26), new("UIStroke", {Color = UI.WHITE, Thickness = 3.5})})
	UI.gradient(stamp, RGB(120, 240, 150), RGB(24, 160, 90), 90)
	label({Size = UDim2.fromScale(1, 1), Text = "\u{2713}", Outline = 3, ZIndex = 10, Parent = stamp})
	local stampScale = new("UIScale", {Parent = stamp})
	local plate = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -18, 0, 44), BackgroundColor3 = RGB(16, 46, 42), Visible = false, ZIndex = 4, Parent = card}, {UI.corner(14), new("UIStroke", {Color = RGB(90, 230, 150), Thickness = 2, Transparency = 0.25})})
	label({Position = UDim2.fromScale(0.05, 0.16), Size = UDim2.fromScale(0.9, 0.68), Text = "CLAIMED", TextColor3 = RGB(140, 255, 180), Outline = 2, ZIndex = 5, Parent = plate})
	claimB.Activated:Connect(function()
		local ok, msg = remotes.ClaimPlaytime:InvokeServer(i)
		if ok then
			-- the gift bursts open
			starBurst(card)
			cardScale.Scale = 1.15
			TweenService:Create(cardScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		else
			playMsg.Text = msg or ""
		end
	end)
	giftCards[i] = {Text = claimT, SetColor = setColor, Card = card, Scale = cardScale, Desc = desc, Grad = grad, Edge = edge, Color = color, Art = artImage, ArtScale = artScale,
		Lock = lock, Stamp = stamp, StampScale = stampScale, Plate = plate, Button = claimB, Title = title, State = nil}
end

-- The three states of a gift. LOCKED is dim and cool with a padlock; AVAILABLE is full colour with a breathing gold edge
-- and its picture bobbing; CLAIMED turns a calm deep green with a tick stamp, a CLAIMED plate and a quietened picture.
local function setGiftState(c, state)
	if c.State == state then
		return
	end
	local was = c.State
	c.State = state
	c.Lock.Visible = state == "locked"
	c.Stamp.Visible = state == "claimed"
	c.Plate.Visible = state == "claimed"
	c.Button.Visible = state ~= "claimed"
	c.ArtScale.Scale = 1
	if state == "locked" then
		c.Grad.Color = ColorSequence.new(c.Color:Lerp(RGB(70, 64, 110), 0.72), RGB(30, 26, 54))
		c.Edge.Color, c.Edge.Thickness = UI.BLACK, 4
		c.Art.ImageColor3, c.Art.ImageTransparency = RGB(150, 150, 178), 0.2
		c.Desc.TextColor3, c.Title.TextColor3 = RGB(190, 186, 215), RGB(190, 186, 215)
	elseif state == "available" then
		c.Grad.Color = ColorSequence.new(c.Color:Lerp(UI.WHITE, 0.4), c.Color:Lerp(UI.BLACK, 0.18))
		c.Edge.Color, c.Edge.Thickness = RGB(255, 225, 90), 5
		c.Art.ImageColor3, c.Art.ImageTransparency = UI.WHITE, 0
		c.Desc.TextColor3, c.Title.TextColor3 = UI.WHITE, UI.WHITE
	else
		c.Grad.Color = ColorSequence.new(RGB(46, 104, 88), RGB(20, 46, 48))
		c.Edge.Color, c.Edge.Thickness = RGB(90, 230, 150), 3
		c.Art.ImageColor3, c.Art.ImageTransparency = RGB(190, 215, 200), 0.4
		c.Desc.TextColor3, c.Title.TextColor3 = RGB(170, 215, 195), RGB(170, 215, 195)
		if was then
			-- just claimed: the stamp lands
			c.StampScale.Scale = 2.2
			TweenService:Create(c.StampScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end
	end
end
-- the available gifts breathe (only while the window is open)
RunService.RenderStepped:Connect(function()
	if not playPanel.Frame.Visible then
		return
	end
	local t = os.clock()
	local k = (math.sin(t * 3.2) + 1) / 2
	for _, c in ipairs(giftCards) do
		if c.State == "available" then
			c.Edge.Color = RGB(255, 205, 60):Lerp(RGB(255, 255, 210), k)
			c.ArtScale.Scale = 1 + k * 0.06
		end
	end
end)
playAll.Activated:Connect(function()
	local ok, msg = remotes:WaitForChild("ClaimPlaytime"):InvokeServer("all")
	playMsg.Text = ok and "" or (msg or "")
end)
skipAll.Activated:Connect(function()
	local p = robux.SkipPlaytime
	if p and p.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, p.Id)
	else
		playMsg.Text = "Skipping isn't set up yet"
	end
end)
skipAllText.Text = UI.ROBUX .. " " .. ((robux.SkipPlaytime and robux.SkipPlaytime.Price) or 150) .. " SKIP"

local function now()
	return workspace:GetServerTimeNow()
end

local playFillAnimating = false -- the opening animation fills the bar itself
local function updatePlaytime()
	local start = player:GetAttribute("PlayStart")
	if not start then return end
	local played = now() - start
	local claimed = {}
	for _, i in ipairs(decodeAttr("PlayClaimed", "[]")) do
		claimed[tonumber(i)] = true
	end
	local ready, nextIn = 0, nil
	for i, g in ipairs(playtime) do
		local left = g.Minute * 60 - played
		local card = giftCards[i]
		if g.CashMinutes then
			-- exactly what the server will pay: CashMinutes of your income right now, never under CashMin
			local amount = math.max(g.CashMin or 0, (player:GetAttribute("IncomePerSec") or 0) * 60 * g.CashMinutes)
			card.Desc.Text = "Collect $" .. UI.fmt(math.floor(amount))
		end
		if claimed[i] then
			setGiftState(card, "claimed")
		elseif left <= 0 then
			ready += 1
			card.Text.Text = "CLAIM!"
			card.SetColor(UI.GREEN)
			setGiftState(card, "available")
		else
			card.Text.Text = UI.fmtTime(left)
			card.SetColor(Color3.fromRGB(70, 66, 100))
			setGiftState(card, "locked")
			nextIn = nextIn and math.min(nextIn, left) or left
		end
	end
	local total = playtime[#playtime].Minute * 60
	if not playFillAnimating then
		pFill.Size = UDim2.fromScale(math.clamp(played / total, 0, 1), 1)
	end
	pText.Text = played >= total and "ALL GIFTS UNLOCKED!" or (math.floor(played / 60) .. " / " .. playtime[#playtime].Minute .. " minutes")
	giftRefs.Badge.Visible = ready > 0
	giftRefs.BadgeText.Text = tostring(ready)
	if ready > 0 then
		giftTimer.Text = "CLAIM!"
		giftTimer.TextColor3 = Color3.fromRGB(140, 255, 150)
	elseif nextIn then
		giftTimer.Text = UI.fmtTime(nextIn)
		giftTimer.TextColor3 = Color3.fromRGB(140, 240, 255)
	else
		giftTimer.Text = "DONE!"
		giftTimer.TextColor3 = Color3.fromRGB(200, 200, 220)
	end
	playAllText.Text = ready > 0 and ("CLAIM ALL (" .. ready .. ")") or "CLAIM ALL"
end
task.spawn(function()
	while true do
		updatePlaytime()
		task.wait(0.5)
	end
end)
-- Opening the playtime menu: the cards tumble in one after another, the bar fills up,
-- and the gifts you can claim give a little wiggle
local function animatePlaytime()
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	for i, c in ipairs(giftCards) do
		c.Scale.Scale = 0
		c.Card.Rotation = i % 2 == 0 and 14 or -14
		task.delay(0.08 + (i - 1) * 0.07, function()
			TweenService:Create(c.Scale, info, {Scale = 1}):Play()
			TweenService:Create(c.Card, info, {Rotation = 0}):Play()
		end)
	end
	local full = pFill.Size
	playFillAnimating = true
	pFill.Size = UDim2.fromScale(0, 1)
	task.delay(0.35, function()
		local tw = TweenService:Create(pFill, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {Size = full})
		tw:Play()
		tw.Completed:Once(function()
			playFillAnimating = false
		end)
	end)
	task.delay(0.1 + #giftCards * 0.07 + 0.4, function()
		for _, c in ipairs(giftCards) do
			if c.Text.Text == "CLAIM!" then
				local wiggle = TweenService:Create(c.Card, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 5, true), {Rotation = 6})
				wiggle:Play()
				wiggle.Completed:Once(function()
					c.Card.Rotation = 0
				end)
			end
		end
	end)
end

-- The menu gift is a real 3D box that slowly turns in place (no bouncing around)
giftIcon.Text = ""
local giftView = new("ViewportFrame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 210), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.4, -1, -0.5),
	ZIndex = giftButton.ZIndex + 1, Parent = giftButton,
})
-- hover lifts the gift a little and it turns faster; a press squeezes it; with a gift ready to claim it hops now and
-- then. All on the gift itself (nothing appears behind it), and always inside the button's square.
local giftPop = new("UIScale", {Parent = giftView})
local giftHover, giftDown = false, false
local function giftLook()
	TweenService:Create(giftPop, TweenInfo.new(giftDown and 0.06 or 0.2, Enum.EasingStyle.Back), {Scale = giftDown and 0.88 or (giftHover and 1.08 or 1)}):Play()
end
giftButton.MouseEnter:Connect(function() giftHover = true giftLook() end)
giftButton.MouseLeave:Connect(function() giftHover = false giftDown = false giftLook() end)
giftButton.MouseButton1Down:Connect(function() giftDown = true giftLook() end)
giftButton.MouseButton1Up:Connect(function() giftDown = false giftLook() end)
local giftModel = new("Model", {Parent = giftView})
local function giftPart(props)
	local p = new("Part", {Anchored = true, Material = Enum.Material.SmoothPlastic, Parent = giftModel})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end
local RED, GOLDC = Color3.fromRGB(235, 55, 75), Color3.fromRGB(255, 205, 60)
giftPart({Size = Vector3.new(2.4, 2, 2.4), CFrame = CFrame.new(0, -0.3, 0), Color = RED})
giftPart({Size = Vector3.new(2.7, 0.55, 2.7), CFrame = CFrame.new(0, 0.95, 0), Color = RED:Lerp(Color3.new(1, 1, 1), 0.1)})
giftPart({Size = Vector3.new(0.5, 2.62, 2.74), CFrame = CFrame.new(0, 0.05, 0), Color = GOLDC})
giftPart({Size = Vector3.new(2.74, 2.62, 0.5), CFrame = CFrame.new(0, 0.05, 0), Color = GOLDC})
for _, sx in ipairs({-1, 1}) do
	giftPart({Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.7, 0.7), CFrame = CFrame.new(sx * 0.45, 1.5, 0) * CFrame.Angles(0, 0, sx * 0.5), Color = GOLDC})
end
giftPart({Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = CFrame.new(0, 1.45, 0), Color = GOLDC})
local giftCam = new("Camera", {FieldOfView = 40, Parent = giftView})
giftCam.CFrame = CFrame.lookAt(Vector3.new(0, 2.6, 6.2), Vector3.new(0, 0.25, 0))
giftView.CurrentCamera = giftCam
local giftParts = {}
for _, p in ipairs(giftModel:GetChildren()) do
	giftParts[p] = p.CFrame
end
local giftAngle = 0
local giftWait = 0
RunService.RenderStepped:Connect(function(dt)
	if not UI.shown(giftButton) then return end
	giftWait += dt
	if not giftHover and giftWait < 1 / 30 then return end -- each move redraws its little 3D scene
	dt, giftWait = giftWait, 0
	-- slow, steady turn (a little quicker under the mouse); with a gift ready, a small hop every two seconds
	giftAngle += dt * (giftHover and 1.6 or 0.8)
	local hop = 0
	if giftRefs.Badge.Visible then
		local k = (os.clock() % 2) / 0.45
		hop = k < 1 and math.sin(k * math.pi) * 0.35 or 0
	end
	local spin = CFrame.new(0, hop, 0) * CFrame.Angles(0, giftAngle, 0)
	for p, cf in pairs(giftParts) do
		p.CFrame = spin * cf
	end
end)

-- A big burst of confetti out of the gift the moment you click it, and the gift itself pops
local function confetti()
	local at = giftButton.AbsolutePosition + giftButton.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset()
	RewardFx.confetti(at, {Count = 44})
	giftPop.Scale = 1.4
	TweenService:Create(giftPop, TweenInfo.new(0.42, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Scale = giftHover and 1.08 or 1}):Play()
end
giftButton.Activated:Connect(function()
	if playPanel.Frame.Visible then
		openPanel("Playtime") -- already open: this closes it
		return
	end
	confetti()
	openPanel("Playtime", function()
		playMsg.Text = ""
		updatePlaytime()
		animatePlaytime()
	end)
end)

------------------------------------------------------------------
-- HOW TO PLAY
------------------------------------------------------------------
local infoPanel = UI.panel(gui, {Name = "Info", Title = "HOW TO PLAY", IconImage = GameArt.Icon.Question, Color = UI.BLUE, MaxSize = Vector2.new(760, 620)})
panels.Info = infoPanel
local infoList = scroller(infoPanel.Body, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 1, -16))
new("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = infoList})
new("UIPadding", {PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = infoList})
local INFO = {
	{GameArt.Icon.Runner, "Steal games", "Run into the Game Vault, hold E on a game to grab it, and run it home. The deeper you go, the rarer the games. You won't know a game's rarity until it's in your base! Every level gets 3 new games every 7 minutes."},
	{GameArt.Icon.Shopkeeper, "Shopkeepers", "The shopkeeper of the level you stole from chases you until you leave the Vault. A small sign hangs under every level's name with the recommended speed. If you're faster, you can escape!"},
	{GameArt.Icon.Shoe, "Get faster", "Run on the treadmill in front of your base to raise your speed. Upgrade it to gain speed faster."},
	{GameArt.Icon.Download, "Installing", "New games need to install before they earn money. Rarer games take longer. Installing keeps going at half speed while you're offline."},
	{GameArt.Icon.MoneyBag, "Earn money", "Installed games earn money every second. Walk over the green pad in your base to collect it."},
	{GameArt.Icon.Lock, "Lock your base", "Step on the red pad to lock your base for 1:30. The lock timer PAUSES while you're being chased, so your base stays safe while you're out stealing."},
	{GameArt.Icon.House, "Upgrade your base", "Buy more cases at the glowing spots in your base. When a floor is full, you can build a new floor with stairs on the side."},
	{GameArt.Icon.Hand, "Hold, swap & drop", "Hold up to 2 games. Pick games up from your cases to swap them around, or press DROP (G). Use the Slap tool on thieves."},
	{GameArt.Icon.Book, "Index", "Every game you find shows up in the Index. Claim each one for cash and speed, and find every game in an area for a big prize."},
	{GameArt.Icon.Gift, "Gifts", "Daily rewards, playtime gifts every 10 minutes, and a free Lucky Spin every day at the booth by the Vault entrance."},
}
for i, item in ipairs(INFO) do
	local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, -8, 0, 100), BackgroundColor3 = UI.PANEL, Parent = infoList}, {UI.corner(14), UI.stroke(UI.BLACK, 3)})
	UI.art(label({Position = UDim2.fromOffset(12, 18), Size = UDim2.fromOffset(62, 62), Text = "", Outline = false, Parent = r}), item[1])
	label({Position = UDim2.fromOffset(84, 8), Size = UDim2.new(1, -96, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Text = item[2], TextColor3 = Color3.fromRGB(140, 200, 255), Outline = 3, Parent = r})
	local t = label({Position = UDim2.fromOffset(85, 40), Size = UDim2.new(1, -98, 0, 54), Font = Enum.Font.GothamBold, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(230, 230, 240), Text = item[3], Outline = false, Parent = r})
	new("UITextSizeConstraint", {MaxTextSize = 17, Parent = t})
end
infoButton.Activated:Connect(function()
	openPanel("Info")
end)

------------------------------------------------------------------
-- BASE LOCK TIMER: centred in the gap between the SPEED box and SHOP, measured from both every time it's placed. On a
-- screen too short for it the menu column moves down just enough; boost text under SPEED moves beside it meanwhile.
-- The price only shows once it's clicked. It counts down by itself from the server's LockLeft at
-- LockStamp (server time) and only redraws when the shown second changes; LockPaused freezes it ("theft"/"chase").
-- Click it to reset the lock to full for 9 Robux: the server gives the reset from the receipt and says so with
-- LockResetAt, so this only ever shows success for a reset that really happened.
------------------------------------------------------------------
local LOCK_H = 66
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(14, 10, 30)
-- not the dark glass of CASH/SPEED: a bright block, its colour telling the state at a glance
local LOCK_COLORS = {
	run = {Color3.fromRGB(80, 220, 255), Color3.fromRGB(40, 92, 236)},
	paused = {Color3.fromRGB(255, 216, 72), Color3.fromRGB(255, 132, 20)},
	urgent = {Color3.fromRGB(255, 110, 110), Color3.fromRGB(204, 28, 72)},
}
local lockPill = new("TextButton", {Name = "LockTimer", Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(244, LOCK_H), BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, Visible = false, Parent = gui},
	{K.corner(14), UI.stroke(UI.BLACK, 3)})
local lockGrad = new("UIGradient", {Rotation = 90, Parent = lockPill})
-- gloss on the top half
new("Frame", {Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0.42, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = lockPill}, {K.corner(10)})
-- the time is the star
local lockTime = K.text({Text = "", FontFace = K.TITLE, TextSize = 42, Position = UDim2.fromOffset(16, 11), Size = UDim2.new(1, -96, 0, 40), Parent = lockPill})
new("UIStroke", {Color = INK, Thickness = 3, Parent = lockTime})
local timeScale = new("UIScale", {Parent = lockTime})
-- how much of the lock is left, draining smoothly
local barTrack = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -7), Size = UDim2.new(1, -96, 0, 7), BackgroundColor3 = INK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = lockPill}, {K.corner()})
local barFill = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = barTrack}, {K.corner()})
-- a status tab notched into the top edge
local lockTab = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = INK, ZIndex = 3, Parent = lockPill},
	{K.corner(), UI.stroke(UI.BLACK, 2), new("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)})})
local lockCaption = K.text({Text = "BASE LOCKED", FontFace = K.font(Enum.FontWeight.Heavy), TextSize = 13, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), ZIndex = 4, Parent = lockTab})
-- a tilted padlock sticker hanging off the right end
local lockIcon = K.text({Text = "", TextSize = 48, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -38, 0.5, 0), Size = UDim2.fromOffset(64, 64), Rotation = 12, ZIndex = 3, Parent = lockPill})
UI.art(lockIcon, GameArt.Icon.Lock)
local lockScale = new("UIScale", {Parent = lockPill})
lockPill:SetAttribute("Sfx", "tap")
UI.hudLayer(lockPill)
UI.bounce(lockPill)
-- the full length of this lock: whatever LockLeft jumped up to when it started (or was reset)
local lockFull, lastRaw = 1, 0
local function trackFull()
	local raw = player:GetAttribute("LockLeft") or 0
	if raw > lastRaw + 0.5 then
		lockFull = raw
	end
	lastRaw = raw
end
player:GetAttributeChangedSignal("LockLeft"):Connect(trackFull)
trackFull()

local function lockSecondsLeft()
	local left = player:GetAttribute("LockLeft") or 0
	if left > 0 and not player:GetAttribute("LockPaused") then
		left -= workspace:GetServerTimeNow() - (player:GetAttribute("LockStamp") or workspace:GetServerTimeNow())
	end
	return math.max(0, left)
end
local hud = player.PlayerGui:WaitForChild("StealAGameUI")
local boostText = UI.findDeep(hud, "BoostLabel", 10)
-- THE LEFT COLUMN, top to bottom: Cash and Speed, then the lock timer or the boost text, then the menu. All in design-canvas
-- units. The menu stays near the middle of the screen, drops below whatever is above it, and shrinks if it would run off the
-- bottom, so nothing here can overlap on a short screen. Whole units keep its text sharp.
local menuY
local function placeLock()
	local top = UI.hudTop()
	local statsBottom = top + math.floor(138 * UI.statsScale()) -- (the boxes are drawn smaller on a phone)
	local H = UI.canvas(gui).AbsoluteSize.Y / UI.hudScale()
	local boosting = boostText and boostText.Text ~= ""
	local above = statsBottom + (lockPill.Visible and LOCK_H + 28 or boosting and 88 or 14) -- room for what's above, and SHOP's picture
	-- (a phone has no room to centre it: it starts right under what's above)
	local y = math.floor(UI.phone() and above or math.max(H / 2 + 40 - MENU_H / 2, above))
	-- (on a phone the column is drawn smaller: at full size it covered the joystick)
	menuScale.Scale = math.clamp((H - 12 - y) / MENU_H, 0.6, UI.phone() and 0.66 or 1)
	UI.floorText(menu) -- phones: its captions follow the new scale
	if lockPill.Visible then
		local lockY = math.floor((statsBottom + y) / 2 - LOCK_H / 2)
		lockPill.Position = UDim2.fromOffset(14, lockY)
		if boostText then
			boostText.Position = UDim2.fromOffset(14 + 244 + 14, lockY + 6)
		end
	elseif boostText then
		boostText.Position = UDim2.fromOffset(24, top + math.floor(146 * UI.statsScale()))
	end
	if y ~= menuY then
		local first = menuY == nil
		menuY = y
		K.tween(menu, first and 0 or 0.25, {Position = UDim2.fromOffset(14, y)})
	end
end
UI.watchHud(gui, placeLock)
if boostText then
	boostText:GetPropertyChangedSignal("Text"):Connect(placeLock)
end
local shownLeft, shownPaused
local function drawLock()
	local exact = lockSecondsLeft()
	local left = math.ceil(exact)
	if lockPill.Visible then
		barFill.Size = UDim2.fromScale(math.clamp(exact / lockFull, 0, 1), 1)
	end
	local paused = player:GetAttribute("LockPaused") or false
	if left == shownLeft and paused == shownPaused then
		return
	end
	local stateWas = shownPaused and "paused" or (shownLeft and shownLeft <= 10) and "urgent" or "run"
	shownLeft, shownPaused = left, paused
	local on = left > 0
	if on ~= lockPill.Visible then
		lockPill.Visible = on
		placeLock()
	end
	if on then
		lockTime.Text = string.format("%d:%02d", left // 60, left % 60)
		local state = paused and "paused" or left <= 10 and "urgent" or "run"
		local c = LOCK_COLORS[state]
		lockGrad.Color = ColorSequence.new(c[1], c[2])
		lockCaption.Text = paused == "theft" and "PAUSED \u{2022} STEALING" or paused and "PAUSED \u{2022} CHASED" or "BASE LOCKED"
		lockCaption.TextColor3 = c[1]
		UI.art(lockIcon, paused and GameArt.Icon.Pause or GameArt.Icon.Lock)
		-- the last ten seconds beat, and the block pops when its state changes
		if state == "urgent" then
			timeScale.Scale = 1.18
			K.tween(timeScale, 0.4, {Scale = 1}, Enum.EasingStyle.Back)
		end
		if state ~= stateWas then
			lockScale.Scale = 1.08
			K.tween(lockScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
		end
	end
end
RunService.Heartbeat:Connect(drawLock)

-- the confirm card
local lockModal = new("TextButton", {Name = "LockResetConfirm", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 50, Parent = popGui})
local card = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 250), BackgroundColor3 = K.C.Panel, ZIndex = 51, Parent = lockModal},
	{K.corner(22), K.stroke(K.C.Gold, 2.5, 0.1)})
local cardScale = new("UIScale", {Parent = card})
K.text({Text = "Reset Base Lock Timer", FontFace = K.TITLE, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(56, 18), Size = UDim2.new(1, -76, 0, 36), ZIndex = 52, Parent = card})
new("ImageLabel", {Position = UDim2.fromOffset(22, 14), Size = UDim2.fromOffset(42, 42), BackgroundTransparency = 1, Image = GameArt.Icon.Lock, ScaleType = Enum.ScaleType.Fit, ZIndex = 52, Parent = card})
local cardBody = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Bold), TextSize = 18, TextColor3 = K.C.Text2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromOffset(28, 64), Size = UDim2.new(1, -56, 0, 80), ZIndex = 52, Parent = card})
local buyBtn = K.button({Text = UI.ROBUX .. " " .. ((robux.LockReset and robux.LockReset.Price) or 9) .. "  RESET", Kind = "primary", Size = UDim2.fromOffset(200, 56), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 6, 1, -22), ZIndex = 52, Parent = card})
local cancelBtn = K.button({Text = "Cancel", Kind = "ghost", Size = UDim2.fromOffset(176, 56), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -6, 1, -22), ZIndex = 52, Parent = card})

local INTRO = "Your base lock goes back to full right away."
local lockState = "idle" -- idle -> open -> prompting (Roblox's buy window) -> processing (waiting for the server) -> idle
local function setCard(text, busy)
	cardBody.Text = text
	buyBtn.setBusy(busy)
	buyBtn.setEnabled(not busy)
end
local function closeCard()
	if lockState == "prompting" or lockState == "processing" then
		return -- the purchase is still going: it'll close itself
	end
	lockState = "idle"
	lockModal.Visible = false
end
local function finishCard(text, delay)
	lockState = "done"
	setCard(text, true)
	task.delay(delay or 1.6, function()
		if lockState == "done" then
			lockState = "idle"
			lockModal.Visible = false
		end
	end)
end
lockPill.Activated:Connect(function()
	if lockState ~= "idle" then
		return
	end
	lockState = "open"
	local paused = player:GetAttribute("LockPaused")
	setCard(INTRO .. (paused == "theft" and "\nIt stays paused until you bring your stolen game home." or ""), false)
	buyBtn.setText(UI.ROBUX .. " " .. ((robux.LockReset and robux.LockReset.Price) or 9) .. "  RESET")
	lockModal.Visible = true
	cardScale.Scale = 0.85
	K.tween(cardScale, 0.25, {Scale = 1}, Enum.EasingStyle.Back)
end)
lockModal.Activated:Connect(closeCard)
cancelBtn.Activated:Connect(closeCard)
buyBtn.Activated:Connect(function()
	if lockState ~= "open" then
		return
	end
	local id = robux.LockReset and robux.LockReset.Id or 0
	if id == 0 then
		UI.sfx("deny")
		buyBtn.shake()
		finishCard("Lock resets aren't on sale yet. Check back soon!", 2.2)
		return
	end
	lockState = "prompting"
	setCard("Waiting for Roblox\u{2026}", true)
	buyBtn.setText("Waiting\u{2026}")
	local ok = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, id)
	if not ok then
		finishCard("Couldn't open the purchase. Try again in a moment.", 2.2)
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
	if userId ~= player.UserId or not robux.LockReset or productId ~= robux.LockReset.Id or lockState ~= "prompting" then
		return
	end
	if not bought then
		finishCard("Purchase cancelled. You weren't charged.", 1.8)
		return
	end
	lockState = "processing"
	setCard("Resetting your lock\u{2026}", true)
	task.delay(20, function()
		if lockState == "processing" then
			finishCard("Still processing. Your reset will apply as soon as Roblox confirms it.", 3)
		end
	end)
end)
-- the server really reset it (from this purchase or one Roblox retried later)
player:GetAttributeChangedSignal("LockResetAt"):Connect(function()
	lockScale.Scale = 1.12
	K.tween(lockScale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
	UI.sfx("buy")
	if lockState == "processing" or lockState == "prompting" then
		buyBtn.setText("\u{2713} Done!")
		finishCard("Base lock reset to full!", 1.4)
	end
end)
