--[[
	Tutorial
	A first-time walkthrough for brand-new players:
	  1. A flowing path of glowing chevrons leads from where you stand to the Game Vault
	  2. ...then to a game to steal
	  3. Once you're holding it, the path leads back to YOUR base (found by its owner id, never someone else's)
	  4. Then: the download, the Index, collecting cash and the treadmill
	  5. Last, it leads to a bot's base next door (the server fills one free plot with a game) to steal from it and
	     bring it home, then tells you to get fast, steal games and get rich
	The goal always has a marker (name + distance) over it, a light pillar on it, and an arrow at the edge of the
	screen whenever it's off-screen. The card steps aside into a small objective pill while a menu is open.
	Finishing (or skipping) tells the server, so it only ever runs once.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")

local UI = require(ReplicatedStorage:WaitForChild("UIKit"))
local GameArt = require(ReplicatedStorage:WaitForChild("GameArt"))
local K = require(ReplicatedStorage:WaitForChild("MenuKit"))
local C = K.C
local remotes = ReplicatedStorage:WaitForChild("StealAGameRemotes")
local player = Players.LocalPlayer
local new = UI.new
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD = Color3.fromRGB(255, 212, 92)
local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Wait for the save to load; only players who haven't done it yet get the tutorial
while player:GetAttribute("TutorialDone") == nil do
	player:GetAttributeChangedSignal("TutorialDone"):Wait()
end
-- Testing in Studio only: workspace attribute TestTutorial = "full" replays it from the start, "hand" from step 4 (no steal)
local TEST_MODE = RunService:IsStudio() and workspace:GetAttribute("TestTutorial") or nil
if player:GetAttribute("TutorialDone") and not TEST_MODE then
	return
end

local map = workspace:WaitForChild("StealAGameMap")
local ENTRANCE = map:GetAttribute("VaultEntrance") or Vector3.new(0, 0, 20)
local HALL_HALF = (map:GetAttribute("HallWidth") or 120) / 2
local gamesFolder = map:WaitForChild("VaultGames")
local bases = map:WaitForChild("Bases")
local playerGui = player:WaitForChild("PlayerGui")
local menuGui = playerGui:WaitForChild("MenuUI")
local baseGui = playerGui:WaitForChild("BaseUI")

local function getRoot()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- Your base: its front barrier carries your UserId once you own it
local function myPlot()
	for _, plot in ipairs(bases:GetChildren()) do
		local b = plot:FindFirstChild("LaserBarrier")
		if b and b:GetAttribute("OwnerId") == player.UserId then
			return plot, b
		end
	end
end
local function insideMyBase(pos)
	local _, barrier = myPlot()
	if not barrier then return false end
	local lp = barrier.CFrame:PointToObjectSpace(pos)
	return lp.Z > -1 and math.abs(lp.X) < 40
end
local function inVault(pos)
	return math.abs(pos.X) < HALL_HALF and pos.Z > ENTRANCE.Z + 2
end
-- is a menu window (Shop, Index, Pets, Hatchery...) open?
local function menuOpen()
	for _, w in ipairs(UI.Windows or {}) do
		if w.Frame and w.Frame.Visible then
			return true
		end
	end
	return false
end

------------------------------------------------------------------
-- GUIDE CARD: bottom centre, clear of the HUD; fades/slides in, and the text types itself out
------------------------------------------------------------------
local TOTAL = 9
local CARD_W, CARD_H = 600, 204
local gui = new("ScreenGui", {Name = "TutorialUI", ResetOnSpawn = false, DisplayOrder = 15, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui})
local holder = new("Frame", {Name = "Guide", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(CARD_W, CARD_H), BackgroundTransparency = 1, Visible = false, Parent = gui})
local fitScale = new("UIScale", {Parent = holder})
local mover = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder})
new("Frame", {Name = "Shadow", Position = UDim2.fromOffset(0, 8), Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Parent = mover}, {K.corner(24)})
local card = new("CanvasGroup", {Name = "Card", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = mover}, {K.corner(24)})
-- the background is its own frame: a UIGradient on the CanvasGroup itself would tint everything inside it
new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = card}, {K.corner(24),
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(C.Panel:Lerp(Color3.fromRGB(110, 70, 200), 0.18), C.PanelLow)})})
-- a lit rim drawn just inside the edge (a CanvasGroup would clip an outside stroke)
new("Frame", {Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1, Parent = card}, {K.corner(23), K.stroke(WHITE, 1.5, 0.78)})
local strip = new("Frame", {Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = card})
new("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 120, 190)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 170, 255))}), Parent = strip})

-- the guide's face
local avatar = new("Frame", {Position = UDim2.fromOffset(20, 22), Size = UDim2.fromOffset(66, 66), BackgroundColor3 = WHITE, Parent = card}, {K.corner(), K.stroke(WHITE, 2.5, 0.35)})
new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 146, 50)), Parent = avatar})
local avatarFace = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68), BackgroundTransparency = 1, Text = "", TextScaled = true, Parent = avatar})

K.text({Text = "HOW TO STEAL", FontFace = K.TITLE, TextSize = 19, TextColor3 = GOLD, Position = UDim2.fromOffset(102, 16), Size = UDim2.fromOffset(240, 24), Parent = card})
-- progress: one dot per step (done = filled, current = a longer bar)
local dotRow = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 23), Size = UDim2.fromOffset(160, 10), BackgroundTransparency = 1, Parent = card},
	{new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder})})
local dots = {}
for i = 1, TOTAL do
	dots[i] = new("Frame", {Size = UDim2.fromOffset(8, 8), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, LayoutOrder = i, Parent = dotRow}, {K.corner()})
end
-- the current objective, always in view
local objective = new("Frame", {Position = UDim2.fromOffset(102, 46), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = GOLD, BackgroundTransparency = 0.84, Parent = card},
	{K.corner(), K.stroke(GOLD, 1.25, 0.45), new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14)})})
local objectiveText = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Heavy), TextSize = 16, TextColor3 = GOLD:Lerp(WHITE, 0.45), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = objective})
local body = K.text({Text = "", FontFace = K.font(Enum.FontWeight.SemiBold), TextSize = 18, TextColor3 = C.Text2, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromOffset(102, 84), Size = UDim2.fromOffset(CARD_W - 102 - 24, 46), Parent = card})
local skipButton = new("TextButton", {Name = "Skip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -12), Size = UDim2.fromOffset(110, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = card}, {K.corner()})
local skipText = K.text({Text = "Skip tutorial", FontFace = K.font(Enum.FontWeight.Bold), TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = skipButton})
skipButton.MouseEnter:Connect(function()
	tween(skipButton, 0.12, {BackgroundTransparency = 0.9})
	tween(skipText, 0.12, {TextColor3 = WHITE})
end)
skipButton.MouseLeave:Connect(function()
	tween(skipButton, 0.12, {BackgroundTransparency = 1})
	tween(skipText, 0.12, {TextColor3 = C.Muted})
end)
-- footer right: NEXT for reading steps, how far away the goal is for walking steps
local nextButton = K.button({Text = "Next", Kind = "primary", TextSize = 19, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -16), Size = UDim2.fromOffset(150, 40), ZIndex = 2, Parent = card, Sfx = "press"})
local distText = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Bold), TextSize = 15, TextColor3 = C.Text2, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -14), Size = UDim2.fromOffset(240, 30), Parent = card})

-- the small pill that stands in for the card while a menu is open (in the top bar, clear of every window)
local pill = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.PanelLow, BackgroundTransparency = 0.08, Visible = false, Parent = gui},
	{K.corner(), K.stroke(GOLD, 1.5, 0.35), new("UIPadding", {PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16)})})
local pillText = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Heavy), TextSize = 16, TextColor3 = GOLD:Lerp(WHITE, 0.4), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = pill})

-- STEP DONE: a cheer and a big green word that pops in high on the screen and fades
local praise = K.text({Text = "", FontFace = K.TITLE, TextSize = 64, TextColor3 = Color3.fromRGB(110, 255, 140), TextXAlignment = Enum.TextXAlignment.Center,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(700, 80), Visible = false, ZIndex = 30, Parent = gui})
local praiseStroke = new("UIStroke", {Color = BLACK, Thickness = 5, Parent = praise})
local praiseScale = new("UIScale", {Parent = praise})
local PRAISE = {"NICE!", "GREAT JOB!", "AWESOME!", "WELL DONE!", "PERFECT!"}
local praiseToken = 0
local function stepDone()
	praiseToken += 1
	local my = praiseToken
	UI.sfx("claim")
	UI.sfx("sparkle")
	praise.Text = PRAISE[math.random(#PRAISE)]
	praise.TextTransparency, praiseStroke.Transparency, praise.Visible = 0, 0, true
	praiseScale.Scale = 0.4
	tween(praiseScale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
	task.delay(1.2, function()
		if my ~= praiseToken then return end
		tween(praise, 0.35, {TextTransparency = 1})
		tween(praiseStroke, 0.35, {Transparency = 1})
	end)
end

-- SIMPLE ON-SCREEN STYLE (Nov 29): no guide character or message card. Just the instruction in big bold outlined text
-- in the middle of the screen, a short hint under it, the step dots, and Next / Skip. Everything below restyles the
-- card built above, so the rest of the script (steps, pill, pointer, path) works unchanged.
for _, d in ipairs(card:GetChildren()) do
	if d:IsA("Frame") and d ~= objective and d ~= dotRow and d ~= avatar and d ~= nextButton.Holder then
		d.Visible = false -- background, rim and colour strip
	end
end
mover.Shadow.Visible = false
avatar.Visible = false
for _, d in ipairs(card:GetChildren()) do
	if d:IsA("TextLabel") and d.Text == "HOW TO STEAL" then
		d.Visible = false
	end
end
card.ClipsDescendants = false
-- the instruction: big, white, black outline, centred
objective.BackgroundTransparency = 1
objective.AutomaticSize = Enum.AutomaticSize.None
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0, 22)
objective.Size = UDim2.new(1, 0, 0, 60)
for _, d in ipairs(objective:GetChildren()) do
	if d:IsA("UIStroke") or d:IsA("UIPadding") then
		d:Destroy()
	end
end
objectiveText.AutomaticSize = Enum.AutomaticSize.None
objectiveText.Size = UDim2.fromScale(1, 1)
objectiveText.TextSize = 52
-- a long instruction shrinks to fit the card's width instead of being cut off at both ends
objectiveText.TextScaled = true
new("UITextSizeConstraint", {MaxTextSize = 52, MinTextSize = 24, Parent = objectiveText})
objectiveText.TextColor3 = WHITE
objectiveText.TextXAlignment = Enum.TextXAlignment.Center
objectiveText.FontFace = K.TITLE
new("UIStroke", {Color = BLACK, Thickness = 4, Parent = objectiveText})
-- the hint: one short line under it
body.AnchorPoint = Vector2.new(0.5, 0)
body.Size = UDim2.new(1, 0, 0, 50)
body.TextSize = 30
body.FontFace = K.font(Enum.FontWeight.Heavy)
body.TextColor3 = WHITE
body.TextXAlignment = Enum.TextXAlignment.Center
-- the hint and the distance each sit on a soft dark pill sized to their words, so name tags and signs in the world
-- behind them can't run into the letters
-- (plain white letters on a nearly solid pill read best: no outline round the letters, a coloured rim round the pill)
local function backing(lbl, padX, rimColor)
	lbl.TextWrapped = false
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.Size = UDim2.fromOffset(0, lbl.Size.Y.Offset)
	lbl.BackgroundColor3 = Color3.fromRGB(24, 16, 52)
	local rim = new("UIStroke", {Color = rimColor, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = lbl})
	local function fit()
		local empty = lbl.Text == ""
		lbl.BackgroundTransparency = empty and 1 or 0.08 -- no empty pill when there's nothing to say
		rim.Transparency = empty and 1 or 0.1
	end
	fit()
	lbl:GetPropertyChangedSignal("Text"):Connect(fit)
	new("UICorner", {CornerRadius = UDim.new(1, 0), Parent = lbl})
	new("UIPadding", {PaddingLeft = UDim.new(0, padX), PaddingRight = UDim.new(0, padX), Parent = lbl})
end
backing(body, 20, GOLD)
-- dots centred above the instruction
dotRow.AnchorPoint = Vector2.new(0.5, 0)
dotRow.Position = UDim2.new(0.5, 0, 0, 4)
dotRow:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
-- Next centred under the hint; distance text centred where Next would be; Skip small at the far left
nextButton.Holder.AnchorPoint = Vector2.new(0.5, 1)
nextButton.Holder.Position = UDim2.new(0.5, 0, 1, -6)
distText.AnchorPoint = Vector2.new(0.5, 1)
distText.Position = UDim2.new(0.5, 0, 1, -10)
distText.TextXAlignment = Enum.TextXAlignment.Center
distText.TextSize = 25
distText.FontFace = K.font(Enum.FontWeight.Heavy)
distText.TextColor3 = GOLD:Lerp(WHITE, 0.35)
distText.Size = UDim2.fromOffset(240, 42)
distText.Position = UDim2.new(0.5, 0, 1, -4)
backing(distText, 16, Color3.fromRGB(150, 140, 210))
skipText.TextColor3 = Color3.fromRGB(220, 220, 230)
new("UIStroke", {Color = BLACK, Thickness = 1.5, Parent = skipText})
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.Position = UDim2.new(1, -4, 1, -10)

-- fit to the screen: full size beside the Slow Down switch, or a little smaller and lifted above it on narrow screens
local cardTop, cardY -- where the card sits at rest, and where it is now (canvas pixels)
local function refit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local inset = GuiService:GetGuiInset()
	-- the card is on the design canvas (UIKit.canvas), so fit it in canvas pixels, not screen pixels
	local k = UI.hudScale()
	vp = vp / k
	local s = math.min(1.1, (vp.X - 2 * 262) / CARD_W, vp.Y / 720)
	if s < 0.8 then
		s = math.clamp((vp.X - 24) / CARD_W, 0.5, 0.9)
	end
	-- top centre, just under the top bar: easier to read than down by the feet (user, Nov 30)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	cardTop = UI.hudTop() + 24 -- the frame loop moves it lower while a banner holds this spot
	holder.Position = UDim2.new(0.5, 0, 0, cardY or cardTop)
	fitScale.Scale = s
	pill.Position = UDim2.new(0.5, 0, 0, math.max(30, inset.Y / 2))
end
refit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
end

local currentStep, typing, typeToken = 0, false, 0
local shown = false -- the card is up (not hidden behind a menu)
local finished = false
local function paintDots(n)
	for i, d in ipairs(dots) do
		local on = i == n
		tween(d, 0.25, {Size = UDim2.fromOffset(on and 22 or 8, 8), BackgroundColor3 = i <= n and GOLD or WHITE, BackgroundTransparency = i < n and 0.15 or (on and 0 or 0.8)}, Enum.EasingStyle.Back)
	end
end
local function showCard(on)
	if on == shown or finished then
		return
	end
	shown = on
	if on then
		holder.Visible = true
		card.GroupTransparency = 1
		mover.Position = UDim2.fromOffset(0, 26)
		tween(card, 0.25, {GroupTransparency = 0})
		tween(mover, 0.35, {Position = UDim2.new()}, Enum.EasingStyle.Back)
	else
		tween(card, 0.18, {GroupTransparency = 1})
		local tw = tween(mover, 0.18, {Position = UDim2.fromOffset(0, 26)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Connect(function()
			if not shown then
				holder.Visible = false
			end
		end)
	end
end

-- n = step (1..TOTAL), objectiveLine = what to do right now, buttonText = NEXT label (nil on walking steps)
local function say(text, n, objectiveLine, buttonText)
	typeToken += 1
	local my = typeToken
	if n ~= currentStep then
		currentStep = n
		paintDots(n)
	end
	-- a rising note for each new instruction, a little higher every step
	if objectiveText.Text ~= objectiveLine then
		UI.sfx("open", 1 + (n - 1) * 0.03)
	end
	objectiveText.Text = objectiveLine
	pillText.Text = objectiveLine
	nextButton.Holder.Visible = buttonText ~= nil
	distText.Visible = buttonText == nil
	nextButton.setText(buttonText or "")
	-- the new instruction pops in; the hint is shown whole (no typing)
	body.Text = text
	body.MaxVisibleGraphemes = -1
	body.Position = UDim2.new(0.5, 0, 0, 90)
	local popIn = new("UIScale", {Scale = 0.85, Parent = objective})
	tween(popIn, 0.3, {Scale = 1}, Enum.EasingStyle.Back).Completed:Connect(function()
		popIn:Destroy()
	end)
	typing = false
	if false then task.spawn(function()
		-- ~110 letters a second, timed by the clock (one letter per frame was capping it at 30-60), with a soft tick
		-- at most every 0.07s while the card is on screen so the speed never turns into a buzz
		local count = utf8.len(text) or #text
		local startAt, lastTick, i = os.clock(), 0, 0
		while i < count do
			if typeToken ~= my or finished then return end
			local now = os.clock()
			i = math.min(count, math.floor((now - startAt) * 110) + 1)
			body.MaxVisibleGraphemes = i
			if shown and now - lastTick > 0.07 then
				lastTick = now
				UI.sfx("type", 0.92 + math.random() * 0.2)
			end
			RunService.Heartbeat:Wait()
		end
		if typeToken == my then
			body.MaxVisibleGraphemes = -1
			typing = false
		end
	end) end
end

------------------------------------------------------------------
-- POINTER: an inked cartoon glove and a glowing ring around a button on screen. The image points up; every
-- frame its fingertip is placed from the target's own rectangle, so it can't drift away from what it points at.
------------------------------------------------------------------
local HAND_IMAGE = "rbxassetid://104085046607365"
local HAND_TIP = 0.484 -- fingertip's distance above the image's centre, as a fraction of its height (it sits on the centre line)
local function handImage(props)
	props.BackgroundTransparency, props.Image, props.AnchorPoint = 1, HAND_IMAGE, Vector2.new(0.5, 0.5)
	return new("ImageLabel", props)
end
local hand = handImage({Name = "Hand", Visible = false, ZIndex = 20, Parent = gui})
local handShadow = handImage({Name = "HandShadow", ImageColor3 = BLACK, ImageTransparency = 0.72, Visible = false, ZIndex = 18, Parent = gui})
local ring = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 19, Parent = gui}, {UI.corner(20)})
local ringStroke = UI.stroke(GOLD, 5)
ringStroke.Parent = ring
-- the ripple each tap sends out of the target
local ripple = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 17, Parent = gui}, {UI.corner(24)})
local rippleStroke = UI.stroke(WHITE, 3)
rippleStroke.Parent = ripple
-- BIG pointing (the download step): a soft golden glow breathing behind the button, and a tag beside the hand
local halo = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = GOLD, BackgroundTransparency = 1, Visible = false, ZIndex = 16, Parent = gui}, {UI.corner(1, true)})
local pointTag = new("TextLabel", {AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(24, 16, 52),
	BackgroundTransparency = 0.05, FontFace = K.font(Enum.FontWeight.Heavy), TextSize = 22, TextColor3 = WHITE, Text = "", Visible = false, ZIndex = 21, Parent = gui},
	{UI.corner(1, true), new("UIStroke", {Color = GOLD, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}), new("UIPadding", {PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16)})})
local tagScale = new("UIScale", {Parent = pointTag})
-- which way the finger points (toward the target), the image's rotation for it, and whether it's mirrored (pointing
-- left keeps the thumb on top instead of turning the hand upside down), by the side the hand sits on
local HAND_WAYS = {left = {Vector2.new(1, 0), 90, false}, right = {Vector2.new(-1, 0), -90, true}, below = {Vector2.new(0, -1), 0, false}}
local function mirror(image, on)
	image.ImageRectOffset = on and Vector2.new(512, 0) or Vector2.zero
	image.ImageRectSize = on and Vector2.new(-512, 512) or Vector2.new(512, 512)
end
local pointTarget, pointDir -- a GuiObject, and which side the hand sits on ("left", "right" or "below")
local pointBig, pointLabel -- bigger hand with a glow and a tap sound, and the words on the tag beside it (nil: no tag)
local lastTap = -1
local travelFrom, travelRot, travelT -- moving to a new target: glide from where it was
local function pointAt(target, dir, opts)
	if target ~= pointTarget and target and hand.Visible then
		travelFrom = Vector2.new(hand.Position.X.Offset, hand.Position.Y.Offset)
		travelRot, travelT = hand.Rotation, 0
	end
	if target ~= pointTarget and target then
		UI.sfx("pop") -- the hand moving to something new
		if opts and opts.Big then
			tagScale.Scale = 0.3
			tween(tagScale, 0.4, {Scale = 1}, Enum.EasingStyle.Back)
		end
	end
	pointTarget, pointDir = target, dir
	pointBig = opts ~= nil and opts.Big == true
	pointLabel = opts and opts.Label or nil
end
-- how much a tap has pressed in right now: 0 to 1 and back, one quick press every 1.7 s
local TAP_EVERY, TAP_LEN = 1.7, 0.34
local function tapAmount(t)
	local c = t % TAP_EVERY
	return c < TAP_LEN and math.sin(c / TAP_LEN * math.pi) ^ 2 or 0
end

------------------------------------------------------------------
-- THE PATH: bold arrows that stream out of your chest and float toward the goal at chest height. Each is a
-- bright chevron laid on a bigger black one (a thick black outline on any background), tilted up to face the
-- camera behind you and bobbing gently. A light tether joins your chest to the first arrow.
------------------------------------------------------------------
local arrowFolder = new("Folder", {Name = "TutorialArrows", Parent = workspace})
local MAX_ARROWS, SPACING = 26, 5
local HIDDEN = CFrame.new(0, -1e4, 0)
local ARROW_YELLOW = Color3.fromRGB(255, 220, 40)
local function arrowPart(color, material, size)
	return new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = material, Color = color,
		Size = size, Transparency = 1, CFrame = HIDDEN, Parent = arrowFolder})
end
local arrows = {}
for i = 1, MAX_ARROWS do
	-- 1, 2: the black outline arms; 3, 4: the bright fill arms
	arrows[i] = {
		arrowPart(BLACK, Enum.Material.SmoothPlastic, Vector3.new(1.3, 0.26, 2.8)),
		arrowPart(BLACK, Enum.Material.SmoothPlastic, Vector3.new(1.3, 0.26, 2.8)),
		arrowPart(ARROW_YELLOW, Enum.Material.Neon, Vector3.new(0.8, 0.34, 2.3)),
		arrowPart(ARROW_YELLOW, Enum.Material.Neon, Vector3.new(0.8, 0.34, 2.3)),
	}
end
-- arms run back from the tip at the origin (the arrow points along -z); each fill sits inside its black shell,
-- poking out of both faces, so the black shows as a rim all round from any side
local ARMS = {
	CFrame.Angles(0, math.rad(40), 0) * CFrame.new(0, 0, 1.2), CFrame.Angles(0, -math.rad(40), 0) * CFrame.new(0, 0, 1.2),
	CFrame.Angles(0, math.rad(40), 0) * CFrame.new(0, 0, 1.25), CFrame.Angles(0, -math.rad(40), 0) * CFrame.new(0, 0, 1.25),
}
local TILT = CFrame.Angles(math.rad(35), 0, 0) -- tip up, so the face turns toward the camera behind you
local function setArrow(pair, cf, transparency, color)
	for k = 1, 4 do
		pair[k].CFrame = cf * ARMS[k]
		pair[k].Transparency = transparency
	end
	pair[3].Color, pair[4].Color = color, color
end
local function hideArrow(pair)
	for k = 1, 4 do
		pair[k].Transparency = 1
		pair[k].CFrame = HIDDEN
	end
end
-- the tether: a beam from your chest out to where the first arrow floats
local tetherPart = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Parent = arrowFolder})
local tether0 = new("Attachment", {Parent = tetherPart})
local tether1 = new("Attachment", {Parent = tetherPart})
local tether = new("Beam", {Attachment0 = tether0, Attachment1 = tether1, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Width0 = 0.5, Width1 = 0.9, Segments = 1,
	Color = ColorSequence.new(ARROW_YELLOW), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.05)}), Enabled = false, Parent = tetherPart})

-- THE GOAL: a light pillar and a pulsing ring on the spot, and a marker (name + distance) over it, seen through walls
local beacon = new("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.one, Parent = arrowFolder})
local a0 = new("Attachment", {Parent = beacon})
local a1 = new("Attachment", {Position = Vector3.new(0, 34, 0), Parent = beacon})
local pillar = new("Beam", {Attachment0 = a0, Attachment1 = a1, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Width0 = 3.2, Width1 = 1.2, Segments = 1, Color = ColorSequence.new(GOLD),
	Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 0.85), NumberSequenceKeypoint.new(1, 1)}), Enabled = false, Parent = beacon})
local goalRing = new("Part", {Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = GOLD, Size = Vector3.new(0.15, 7, 7), Transparency = 1, Parent = arrowFolder})

local marker = new("BillboardGui", {Size = UDim2.fromOffset(240, 136), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 2000, Enabled = false, Adornee = beacon, Parent = arrowFolder})
local tag = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.PanelLow, BackgroundTransparency = 0.1, Parent = marker},
	{K.corner(), K.stroke(GOLD, 2, 0.1), new("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14)}),
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder})})
local tagTitle = K.text({Text = "", FontFace = K.TITLE, TextSize = 19, TextColor3 = GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), LayoutOrder = 1, Parent = tag})
local tagDist = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Bold), TextSize = 15, TextColor3 = C.Text2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), LayoutOrder = 2, Parent = tag})
-- the same glove over the goal, pointing straight down at it, with a soft glow behind it
local pointer = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 46), Size = UDim2.fromOffset(84, 84), BackgroundTransparency = 1, Parent = marker})
new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = GOLD, BackgroundTransparency = 0.8, Parent = pointer}, {K.corner()})
local pointerHand = handImage({Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = 180, Parent = pointer})

-- OFF-SCREEN ARROW: at the edge of the screen, pointing at the goal, with how far it is
-- a bright yellow disc with a thick black rim and a black chevron: the highest-contrast thing on screen
local edgeArrow = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = WHITE, Visible = false, ZIndex = 5, Parent = gui},
	{K.corner(), K.stroke(BLACK, 4, 0), new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 245, 150), ARROW_YELLOW)})})
-- The guide card and the objective pill sit on the 1440p design canvas (UIKit.canvas), scaled to the screen; the
-- pointer hand, its ring and the edge arrow are placed in screen pixels, so they stay where they are
for _, f in ipairs({hand, handShadow, ring, ripple, edgeArrow, halo, pointTag}) do
	f:SetAttribute("SelfFit", true)
end
UI.canvas(gui)
local edgeTurn = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6, Parent = edgeArrow})
local edgeIcon = K.icon(edgeTurn, "right", 26, BLACK, 7)
edgeIcon.Position = UDim2.new(0.5, 3, 0.5, 0) -- the chevron's point sits toward the goal
local edgeDist = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Heavy), TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4), Size = UDim2.fromOffset(90, 18), ZIndex = 6, Parent = edgeArrow})
new("UIStroke", {Color = BLACK, Thickness = 2, Transparency = 0.3, Parent = edgeDist})

local route, goal -- list of points the path leads through, and the goal (nil hides everything)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = {map}
local function groundY(x, z, fromY)
	local origin = Vector3.new(x, fromY, z)
	for _ = 1, 4 do
		local hit = workspace:Raycast(origin, Vector3.new(0, -30, 0), rayParams)
		if not hit then return nil end
		if hit.Instance.Transparency < 0.95 then
			return hit.Position.Y
		end
		origin = hit.Position - Vector3.new(0, 0.05, 0) -- skip invisible parts
	end
	return nil
end
-- turn the camera (around your character) to face a new goal over about a second; you can still look around
local function turnCamera(toPos)
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then return end
	local started = os.clock()
	RunService:UnbindFromRenderStep("TutorialTurn")
	RunService:BindToRenderStep("TutorialTurn", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local focus = cam.Focus.Position
		local want = (toPos - focus) * Vector3.new(1, 0, 1)
		if os.clock() - started > 1.2 or want.Magnitude < 8 or cam.CameraType ~= Enum.CameraType.Custom then
			RunService:UnbindFromRenderStep("TutorialTurn")
			return
		end
		local look = cam.CFrame.LookVector
		local d = math.atan2(-want.X, -want.Z) - math.atan2(-look.X, -look.Z)
		d = (d + math.pi) % (2 * math.pi) - math.pi
		local turn = d * (1 - math.exp(-dt * 5))
		cam.CFrame = CFrame.new(focus) * CFrame.Angles(0, turn, 0) * CFrame.new(-focus) * cam.CFrame
	end)
end
local lastGoalText
local function setRoute(points, goalPos, goalText)
	route, goal = points, points and goalPos or nil
	if goal and goalText ~= lastGoalText then
		turnCamera(goal)
		UI.sfx("page") -- a new place to go
	end
	lastGoalText = goal and goalText or nil
	if goal then
		-- the pillar and ring stand on the ground under the goal
		local y = groundY(goal.X, goal.Z, goal.Y + 6) or (goal.Y - 4)
		beacon.Position = Vector3.new(goal.X, y + 0.1, goal.Z)
		goalRing.CFrame = CFrame.new(goal.X, y + 0.12, goal.Z) * CFrame.Angles(0, 0, math.pi / 2)
		tagTitle.Text = goalText or ""
	end
	marker.Enabled = goal ~= nil
	pillar.Enabled = goal ~= nil
	if not goal then
		goalRing.Transparency = 1
	end
end
local function studs(d)
	return string.format("%d studs", math.floor(d / 5 + 0.5) * 5)
end

-- are you running on your treadmill right now (its run prompt says Running)?
function runningNow()
	local plot = myPlot()
	local anchor = plot and plot:FindFirstChild("TreadmillAnchor")
	if not anchor then return false end
	for _, pr in ipairs(anchor:GetChildren()) do
		if pr:IsA("ProximityPrompt") and pr:GetAttribute("Kind") == "run" and pr:GetAttribute("Running") then
			return true
		end
	end
	return false
end

-- installs: the server's library list (what's installing and how long is left) and the INSTALLED event
local installing, installedOnce = {}, false
remotes:WaitForChild("Library").OnClientEvent:Connect(function(lib)
	installing = type(lib) == "table" and lib.Installing or {}
	if type(lib) == "table" and lib.Installed and #lib.Installed > 0 and installing and #installing == 0 then
		installedOnce = installedOnce or currentStep == 4
	end
end)
remotes:WaitForChild("Installed").OnClientEvent:Connect(function()
	installedOnce = true
end)
remotes:WaitForChild("Reveal").OnClientEvent:Connect(function()
	installedOnce = true
end)
local function installSecondsLeft()
	local best
	for _, g in ipairs(installing) do
		if g.InstallTime and g.Progress then
			local left = math.max(0, g.InstallTime - g.Progress)
			best = best and math.min(best, left) or left
		end
	end
	return best
end

-- the HUD's banners that share the top centre with the card (looked up again now and then until both exist)
local banners, bannersAt = {}, -10
function topBanners()
	if #banners < 3 and os.clock() - bannersAt > 1 then
		bannersAt = os.clock()
		banners = {}
		for _, name in ipairs({"ChaseBanner", "LevelNotice", "Notice"}) do
			local b = playerGui:FindFirstChild(name, true)
			if b then
				table.insert(banners, b)
			end
		end
	end
	return banners
end

local clock = 0
local arrowsShown = false
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	local t = clock
	-- the card makes room for any menu: a small objective pill takes its place
	if currentStep > 0 and not finished then
		local menu = menuOpen()
		showCard(not menu)
		pill.Visible = menu
	end
	-- the chase banner and the recommended-speed card drop in at the top centre too: the card slides down under
	-- whichever is up, so their text never overlaps
	if cardTop then
		local want = cardTop
		local k = UI.hudScale()
		-- banner edges are screen pixels; the card's canvas starts above the screen's top, so measure from the canvas
		local originY = holder.Parent and holder.Parent:IsA("GuiObject") and holder.Parent.AbsolutePosition.Y or 0
		for _, b in ipairs(topBanners()) do
			-- (the notification line fades out but stays Visible: faded counts as gone)
			if b.Visible and b.AbsoluteSize.Y > 0 and not (b:IsA("TextLabel") and b.TextTransparency > 0.9) then
				want = math.max(want, (b.AbsolutePosition.Y + b.AbsoluteSize.Y - originY) / k + 12)
			end
		end
		cardY = cardY and cardY + (want - cardY) * math.min(1, dt * 12) or want
		holder.Position = UDim2.new(0.5, 0, 0, cardY)
	end
	avatarFace.Rotation = math.sin(t * 2.2) * 6

	-- on-screen pointer
	local target = pointTarget
	if target and UI.shown(target) then
		local inset = GuiService:GetGuiInset()
		local pos, size = target.AbsolutePosition + inset, target.AbsoluteSize
		local center = pos + size / 2
		local way = HAND_WAYS[pointDir] or HAND_WAYS.below
		local dir, rot = way[1], way[2]
		local px = math.clamp(120 * UI.hudScale(), 88, 160) * (pointBig and 1.45 or 1)
		-- it floats a little off the target along its own line (never sideways), and each tap presses toward it and squashes
		local tap = tapAmount(t)
		local float = (math.sin(t * 2.4) + 1) / 2
		local gap = px * (0.1 + 0.09 * float - 0.14 * tap)
		local w, h = px * (1 + 0.06 * tap), px * (1 - 0.08 * tap) -- squashed along the finger
		local reach = (dir.X ~= 0 and size.X or size.Y) / 2 + gap
		local at = center - dir * (reach + h * HAND_TIP)
		mirror(hand, way[3])
		mirror(handShadow, way[3])
		if travelT then
			travelT += dt / 0.35
			if travelT >= 1 then
				travelT = nil
			else
				local e = 1 - (1 - travelT) ^ 3
				at = travelFrom:Lerp(at, e)
				rot = travelRot + (rot - travelRot) * e
			end
		end
		hand.Size, hand.Rotation, hand.Position = UDim2.fromOffset(w, h), rot, UDim2.fromOffset(at.X, at.Y)
		handShadow.Size, handShadow.Rotation, handShadow.Position = hand.Size, rot, UDim2.fromOffset(at.X + 3, at.Y + 5)
		ring.Position = UDim2.fromOffset(center.X, center.Y)
		ring.Size = UDim2.fromOffset(size.X + 14, size.Y + 14)
		ringStroke.Transparency = 0.1 + (math.sin(t * 2.4) + 1) * 0.2
		ringStroke.Thickness = pointBig and 7 or 5
		-- big pointing: the glow breathes behind the button, the tag rides beside the hand, and each tap clicks softly
		halo.Visible = pointBig
		pointTag.Visible = pointLabel ~= nil
		if pointBig then
			local pulse = (math.sin(t * 4) + 1) / 2
			local d = math.max(size.X, size.Y) + 36 + pulse * 26
			halo.Position = ring.Position
			halo.Size = UDim2.fromOffset(d, d)
			halo.BackgroundTransparency = 0.3 + pulse * 0.4
			local cycle = math.floor(t / TAP_EVERY)
			if cycle ~= lastTap then
				lastTap = cycle
				UI.sfx("tap", 1.15)
			end
		end
		if pointLabel then
			pointTag.Text = pointLabel
			pointTag.TextSize = math.floor(27 * math.max(UI.hudScale(), 0.8))
			pointTag.Size = UDim2.fromOffset(0, math.floor(pointTag.TextSize * 1.8))
			-- on the far side of the hand from the button
			local tagAt = at - dir * (h * 0.55 + 10)
			pointTag.AnchorPoint = dir.X > 0 and Vector2.new(1, 0.5) or dir.X < 0 and Vector2.new(0, 0.5) or Vector2.new(0.5, 0)
			pointTag.Position = UDim2.fromOffset(tagAt.X, tagAt.Y)
		end
		-- the ripple leaves the target as the tap lands
		local age = ((t - TAP_LEN / 2) % TAP_EVERY) / 0.6
		ripple.Visible = age < 1
		if age < 1 then
			ripple.Position = ring.Position
			ripple.Size = UDim2.fromOffset(size.X + 14 + age * 34, size.Y + 14 + age * 34)
			rippleStroke.Transparency = 0.25 + age * 0.75
		end
		hand.Visible, handShadow.Visible, ring.Visible = true, true, true
	else
		hand.Visible, handShadow.Visible, ring.Visible, ripple.Visible = false, false, false, false
		halo.Visible, pointTag.Visible = false, false
		travelT = nil
	end

	local root = getRoot()
	local cam = workspace.CurrentCamera
	if not route or not root or not cam then
		edgeArrow.Visible = false
		if arrowsShown then
			arrowsShown = false
			tether.Enabled = false
			for _, pair in ipairs(arrows) do
				hideArrow(pair)
			end
		end
		return
	end
	arrowsShown = true

	-- the goal: bobbing marker, breathing ring, live distance
	local flat = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
	local dist = flat.Magnitude
	marker.StudsOffset = Vector3.new(0, 7 + math.sin(t * 3) * 0.6, 0)
	local press = tapAmount(t)
	pointer.Position = UDim2.new(0.5, 0, 0, 44 + (math.sin(t * 2.4) + 1) * 3 + press * 7)
	pointerHand.Size = UDim2.fromScale(1 + 0.06 * press, 1 - 0.08 * press)
	tagDist.Text = studs(dist)
	distText.Text = dist > 6 and (studs(dist) .. " away") or "You're here!"
	local pulse = (math.sin(t * 3) + 1) / 2
	goalRing.Transparency = 0.25 + pulse * 0.4
	goalRing.Size = Vector3.new(0.15, 6.5 + pulse * 1.5, 6.5 + pulse * 1.5)

	-- off-screen: an arrow on the screen's edge points the way
	local sp, onScreen = cam:WorldToViewportPoint(beacon.Position + Vector3.new(0, 7, 0))
	local vp = cam.ViewportSize
	if onScreen and sp.X > 40 and sp.X < vp.X - 40 and sp.Y > 40 and sp.Y < vp.Y - 40 then
		edgeArrow.Visible = false
	else
		local d = Vector2.new(sp.X, sp.Y) - vp / 2
		if sp.Z < 0 then
			d = -d -- behind you: flip so it points the way you need to turn
		end
		if d.Magnitude < 1 then
			d = Vector2.new(0, -1)
		end
		-- it rides a rectangle between the top bar and the guide card, so it never covers either
		local top = shown and (holder.AbsolutePosition.Y + GuiService:GetGuiInset().Y + holder.AbsoluteSize.Y + 40) or (GuiService:GetGuiInset().Y + 50)
		local bottom = vp.Y - 70
		-- ...and between the HUD's button columns on the left and right
		local left, right = math.min(340, vp.X * 0.25), vp.X - math.min(180, vp.X * 0.14)
		local c = Vector2.new((left + right) / 2, (top + bottom) / 2)
		local hx, hy = (right - left) / 2, math.max(20, (bottom - top) / 2)
		local k = math.min(hx / math.max(math.abs(d.X), 1e-3), hy / math.max(math.abs(d.Y), 1e-3))
		local p = c + d * k
		edgeArrow.Position = UDim2.fromOffset(p.X, p.Y)
		edgeTurn.Rotation = math.deg(math.atan2(d.Y, d.X))
		edgeDist.Text = studs(dist)
		edgeArrow.Visible = true
	end

	-- the path from your chest to the goal (R15's UpperTorso or R6's Torso)
	local char = root.Parent
	local chest = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
	local start = chest.Position + Vector3.new(0, 0.3, 0)
	local fromY = root.Position.Y + 2
	local underYou = groundY(start.X, start.Z, fromY)
	local lift = underYou and math.clamp(start.Y - underYou, 1.5, 6) or 3 -- your chest's height over the ground
	local pts = {Vector3.new(start.X, 0, start.Z)}
	for _, p in ipairs(route) do
		table.insert(pts, Vector3.new(p.X, 0, p.Z))
	end
	local lengths, total = {}, 0
	for i = 1, #pts - 1 do
		lengths[i] = (pts[i + 1] - pts[i]).Magnitude
		total += lengths[i]
	end
	-- where along the path (dd studs from your chest) an arrow floats, and which way the path runs there
	local function along(dd)
		local seg, d = 1, dd
		while seg < #lengths and d > lengths[seg] do
			d -= lengths[seg]
			seg += 1
		end
		local a, b = pts[seg], pts[seg + 1]
		local dir = (b - a).Magnitude > 0.01 and (b - a).Unit or Vector3.new(0, 0, -1)
		local p = a + dir * d
		local y = groundY(p.X, p.Z, fromY)
		-- the first few studs ease out of your chest; after that they ride at chest height over the ground
		local k = math.clamp(dd / 6, 0, 1)
		return y and Vector3.new(p.X, start.Y + (y + lift - start.Y) * k, p.Z), dir, k
	end
	local phase = (t * 6) % SPACING -- the arrows stream forward toward the goal
	local firstPos
	for i, pair in ipairs(arrows) do
		local dd = 1.5 + phase + (i - 1) * SPACING
		local pos, dir, k = nil, nil, 0
		if dd <= total - 3 then
			pos, dir, k = along(dd)
		end
		if not pos then
			hideArrow(pair)
		else
			pos += Vector3.new(0, math.sin(t * 3 - i * 0.8) * 0.3 * k, 0)
			firstPos = firstPos or pos
			-- fade in as they leave you and out near the goal, with a bright wave running toward the goal
			local edge = math.clamp((dd - 1.5) / 2.5, 0, 1) * math.clamp((total - 3 - dd) / 6, 0, 1)
			local wave = (math.sin(t * 5 - i * 0.7) + 1) / 2
			setArrow(pair, CFrame.lookAt(pos, pos + dir) * TILT, 1 - edge * (0.8 + wave * 0.2), ARROW_YELLOW:Lerp(WHITE, wave * 0.35))
		end
	end
	tether.Enabled = firstPos ~= nil
	if firstPos then
		tether0.WorldPosition, tether1.WorldPosition = start, firstPos
	end
end)

------------------------------------------------------------------
-- THE STEPS
------------------------------------------------------------------
local advance = Instance.new("BindableEvent")

local function finish(celebrate)
	if finished then return end
	typeToken += 1
	setRoute(nil)
	pointAt(nil)
	pill.Visible = false
	-- (finishing: the server's reward card shows TUTORIAL COMPLETE! and the $1,500 in the middle of the screen)
	showCard(false)
	finished = true
	remotes:WaitForChild("TutorialDone"):FireServer(celebrate == true) -- true pays the reward; skipping doesn't
	task.delay(0.3, function()
		gui:Destroy()
		arrowFolder:Destroy()
	end)
	advance:Fire()
end
skipButton.Activated:Connect(function()
	UI.sfx("tap")
	task.spawn(finish)
end)
nextButton.Activated:Connect(function()
	if typing then
		-- first tap finishes the sentence, the next one moves on
		typeToken += 1
		body.MaxVisibleGraphemes = -1
		typing = false
	else
		advance:Fire()
	end
end)

-- Show a line with a NEXT button and wait for it (or for `doneWhen` to come true)
local function textStep(text, n, objectiveLine, buttonText, doneWhen)
	if finished then return end
	say(text, n, objectiveLine, buttonText or "Next")
	local done = false
	local conn = advance.Event:Connect(function()
		done = true
	end)
	while not done and not finished do
		if doneWhen and doneWhen() then
			break
		end
		task.wait(0.1)
	end
	conn:Disconnect()
	if not finished then
		stepDone()
	end
end

-- A walking step: no NEXT button (the card shows how far away the goal is); done once `doneWhen` comes true
local function walkStep(text, n, objectiveLine, doneWhen)
	if finished then return end
	say(text, n, objectiveLine)
	while not finished and not doneWhen() do
		task.wait(0.1)
	end
	if not finished then
		stepDone()
	end
end

local function held()
	return (player:GetAttribute("Held") or 0) > 0
end

-- The server can say "delivered" (Held drops) a moment before your position here shows you inside the base: give it
-- a second before deciding you were caught instead
local function arrivedHome()
	local t0 = os.clock()
	repeat
		local r = getRoot()
		if r and insideMyBase(r.Position) then
			return true
		end
		task.wait(0.1)
	until os.clock() - t0 > 1
	return false
end

-- The nearest game still sitting on a pedestal in the first level
local function nearestVaultGame(from)
	local best, bestD
	for _, item in ipairs(gamesFolder:GetChildren()) do
		if item:IsA("BasePart") and item.Position.Z < ENTRANCE.Z + 200 then
			local d = (item.Position - from).Magnitude
			if not bestD or d < bestD then
				best, bestD = item, d
			end
		end
	end
	return best
end

local VAULT_OUTSIDE = ENTRANCE + Vector3.new(0, 0, -8)
local VAULT_INSIDE = ENTRANCE + Vector3.new(0, 0, 14)

local function runTutorial()
	-- wait until you have a base and a body
	while not (myPlot() and getRoot()) do
		task.wait(0.5)
	end
	-- The daily reward screen goes first: it pops up by itself when a reward is waiting,
	-- so wait for it to appear and then to be closed before starting
	local dailyPanel = menuGui:FindFirstChild("Daily", true) -- on MenuUI's design canvas
	local waited = 0
	while player:GetAttribute("DailyReady") == nil and waited < 20 do
		task.wait(0.25)
		waited += 0.25
	end
	if dailyPanel and player:GetAttribute("DailyReady") == true then
		local t0 = os.clock()
		while not dailyPanel.Visible and os.clock() - t0 < 8 do
			task.wait(0.2)
		end
		while dailyPanel.Visible do
			task.wait(0.2)
		end
	end
	task.wait(0.3)

	-- 1-3: vault, steal, home (repeats if a shopkeeper takes the game back)
	local stage = TEST_MODE == "hand" and "home done" or "vault"
	local said
	local function sayOnce(key, ...)
		if said ~= key then
			said = key
			say(...)
		end
	end
	while not finished and stage ~= "home done" do
		local root = getRoot()
		if root then
			local pos = root.Position
			if stage == "vault" then
				if inVault(pos) then
					stage = "steal"
					stepDone()
				elseif held() then
					stage = "home"
					stepDone()
				else
					setRoute({VAULT_OUTSIDE, VAULT_INSIDE}, ENTRANCE + Vector3.new(0, 4, 0), "GAME VAULT")
					sayOnce("vault", "", 1, "Go to the Game Vault")
				end
			elseif stage == "steal" then
				if held() then
					stage = "home"
					stepDone()
				else
					local item = nearestVaultGame(pos)
					if item then
						local pts = inVault(pos) and {item.Position} or {VAULT_OUTSIDE, VAULT_INSIDE, item.Position}
						setRoute(pts, item.Position, "STEAL ME!")
					else
						setRoute(nil)
					end
					-- (after "the shopkeeper took it back!" that message stays until you grab another one)
					if said ~= "lost" then
						sayOnce("steal", "Walk up to a game and hold E", 2, "Steal a game")
					end
				end
			elseif stage == "home" then
				local _, barrier = myPlot()
				if not held() then
					if arrivedHome() then
						stage = "home done"
						stepDone()
					else
						stage = "steal"
						said = "lost"
						say("You were caught! Grab another one", 2, "Steal another game")
					end
				elseif barrier then
					local home = (barrier.CFrame * CFrame.new(0, -7, 6)).Position
					local pts = inVault(pos) and {ENTRANCE + Vector3.new(0, 0, -6), home} or {home}
					setRoute(pts, home + Vector3.new(0, 4, 0), "YOUR BASE")
					sayOnce("home", "Don't get caught!", 3, "Run back to your base")
				end
			end
		end
		task.wait(0.15)
	end
	setRoute(nil)

	-- 4: installing
	pointAt(baseGui:FindFirstChild("DOWNLOADS", true), "left", {Big = true, Label = "Your new game!"})
	-- waits for the game to finish installing (no Next): the countdown shows how long is left
	installedOnce = false
	local lastSecond
	walkStep("Please wait for the download to finish!", 4, "Your game is downloading...", function()
		local left = installSecondsLeft()
		distText.Text = left and ("Download: " .. math.ceil(left) .. "s left") or "Almost done..."
		pointLabel = left and ("Downloading... " .. math.ceil(left) .. "s") or "Almost done!"
		-- a soft tick every second of the countdown
		if left and math.ceil(left) ~= lastSecond then
			lastSecond = math.ceil(left)
			UI.sfx("type", 1.25)
		end
		return installedOnce or (left == nil and #installing == 0 and clock > 0 and installedOnce)
	end)
	pointAt(nil)

	-- 5: the Index (moves on by itself once you claim)
	local indexButton = menuGui:FindFirstChild("INDEX", true)
	local indexPanel = menuGui:FindFirstChild("Index")
	local claimAll = indexPanel and indexPanel:FindFirstChild("ClaimAll", true)
	-- inside the Index: the green Claim on the new game's own card (found once per opening), else Claim all
	local cardClaim
	local function findCardClaim()
		for _, d in ipairs(indexPanel:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text == "Claim" and d.Parent:IsA("GuiButton") and UI.shown(d.Parent) then
				return d.Parent
			end
		end
	end
	-- is the whole button inside its scrolling list's window (not scrolled out of sight)?
	local function inView(button, list)
		local top, bottom = list.AbsolutePosition.Y, list.AbsolutePosition.Y + list.AbsoluteWindowSize.Y
		return button.AbsolutePosition.Y >= top - 1 and button.AbsolutePosition.Y + button.AbsoluteSize.Y <= bottom + 1
	end
	local scrolledTo
	local function claimedSomething()
		if indexPanel and indexPanel.Visible then
			if not (cardClaim and UI.shown(cardClaim)) then
				cardClaim = findCardClaim()
				scrolledTo = nil
			end
			-- the new game's card can be further down the list: scroll it into the middle of the view once, and point at
			-- Claim all (always on screen) until it's there, or if the player scrolls it away again
			local target = claimAll
			local list = cardClaim and cardClaim:FindFirstAncestorWhichIsA("ScrollingFrame")
			if cardClaim and list then
				if inView(cardClaim, list) then
					target = cardClaim
				elseif scrolledTo ~= cardClaim then
					scrolledTo = cardClaim
					-- CanvasPosition is in screen pixels, the same as AbsolutePosition
					local y = list.CanvasPosition.Y + (cardClaim.AbsolutePosition.Y - list.AbsolutePosition.Y) - (list.AbsoluteWindowSize.Y - cardClaim.AbsoluteSize.Y) / 2
					local maxY = math.max(0, list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y)
					tween(list, 0.45, {CanvasPosition = Vector2.new(list.CanvasPosition.X, math.clamp(y, 0, maxY))})
				end
			elseif cardClaim then
				target = cardClaim
			end
			pointAt(target, "below")
		else
			scrolledTo = nil -- the next opening scrolls to the card again
			pointAt(indexButton, "right")
		end
		local ok, state = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("IndexState") or "{}")
		if ok then
			for _, info in pairs(state) do
				if info.C then
					return true
				end
			end
		end
		return false
	end
	textStep("New games give free rewards", 5, "Open the INDEX and claim", "Next", claimedSomething)

	-- 6: collecting money (path to the cash pad)
	pointAt(nil)
	local plot = myPlot()
	local pad = plot and plot:FindFirstChild("CollectPad")
	if pad then
		setRoute({pad.Position}, pad.Position + Vector3.new(0, 3, 0), "COLLECT CASH")
	end
	walkStep("Step on the green pad in your base", 6, "Collect your cash", function()
		local root = getRoot()
		return pad ~= nil and root ~= nil and ((root.Position - pad.Position) * Vector3.new(1, 0, 1)).Magnitude < 5.5
	end)

	-- 7: the treadmill (path to it)
	local tread = plot and plot:FindFirstChild("TreadmillAnchor")
	if tread then
		setRoute({tread.Position}, tread.Position + Vector3.new(0, 4, 0), "TREADMILL")
	end
	walkStep("Faster runners reach rarer games", 7, "Run on your treadmill", runningNow)
	setRoute(nil)
	-- let them run a moment before the next step (the text stays hidden while they run)
	local t0 = os.clock()
	while runningNow() and os.clock() - t0 < 1.5 and not finished do
		task.wait(0.2)
	end

	-- 8-9: steal from a bot's base and bring it home. The server fills the free plot nearest yours with one game (none
	-- free: the lesson is skipped). Asking again every few seconds refills the case if the game went back or was taken.
	local botFunction = remotes:FindFirstChild("TutorialBot")
	local function askBot()
		local ok, pos, name = pcall(function()
			return botFunction:InvokeServer()
		end)
		if ok and typeof(pos) == "Vector3" then
			return pos, name
		end
	end
	local botPos, botGame
	if botFunction then
		botPos, botGame = askBot()
	end
	if botPos then
		-- holding the bot's game (by name, so a game of your own in your hands doesn't count)
		local function holdingBotGame()
			return botGame ~= nil and table.find(string.split(player:GetAttribute("HeldNames") or "", "|"), botGame) ~= nil
		end
		local stage, said8, askedAt = "steal", nil, os.clock()
		while not finished and stage ~= "done" do
			local root = getRoot()
			if root then
				if stage == "steal" then
					if holdingBotGame() then
						stage = "home"
						stepDone()
					else
						if os.clock() - askedAt > 3 then
							askedAt = os.clock()
							local p, name = askBot()
							botPos, botGame = p or botPos, name or botGame
						end
						setRoute({botPos}, botPos + Vector3.new(0, 3, 0), "BOT'S BASE")
						if said8 ~= "steal" then
							said8 = "steal"
							say("Walk up to its game and hold E", 8, "Steal from a bot's base")
						end
					end
				else
					local _, barrier = myPlot()
					if insideMyBase(root.Position) then
						stage = "done"
						stepDone()
					elseif not holdingBotGame() then
						if arrivedHome() then
							stage = "done"
							stepDone()
						else
							stage, said8 = "steal", nil -- dropped it: it went back to the bot
						end
					elseif barrier then
						local home = (barrier.CFrame * CFrame.new(0, -7, 6)).Position
						setRoute({home}, home + Vector3.new(0, 4, 0), "YOUR BASE")
						if said8 ~= "home" then
							said8 = "home"
							say("Stolen games make you money", 9, "Bring it back to your base")
						end
					end
				end
			end
			task.wait(0.15)
		end
		setRoute(nil)
	end

	-- the send-off: what the game is about, then the reward card
	if not finished then
		say("Run on your treadmill, steal rarer games and become rich!", TOTAL, "Get fast. Steal games. Get rich!")
		distText.Text = ""
		UI.sfx("reward")
		local shownAt = os.clock()
		while not finished and os.clock() - shownAt < 4.5 do
			task.wait(0.1)
		end
	end
	finish(true)
end

task.spawn(runTutorial)
