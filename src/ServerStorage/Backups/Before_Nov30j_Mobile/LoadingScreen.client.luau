--[[
	LoadingScreen (ReplicatedFirst runs before anything else replicates)
	Covers the game from the first frame until it's ready: the place has loaded, your save is in (the server sets
	TutorialDone once it has read it), you have a body, and the menu art is downloaded. A bar fills one step at a time,
	then it fades away. It never waits longer than MAX_WAIT, so a slow asset can't trap anyone.
]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local MAX_WAIT = 30
local player = Players.LocalPlayer
local TITLE = Font.new("rbxasset://fonts/families/FredokaOne.json")
local BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
local GOLD = Color3.fromRGB(255, 212, 92)
local ART_ID = "rbxassetid://83064887409648" -- art/loading_preview/loading_clean_1024.png; empty = gradient only
-- what the game is about, in three steps (icons from GameArt.Icon)
local STEPS = {
	{"Hand", "Steal a game from the Vault"},
	{"Runner", "Run it home before the shopkeeper catches you"},
	{"House", "Install it in your base and earn cash"},
}

local function new(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	o.Parent = props.Parent
	return o
end

local gui = new("ScreenGui", {Name = "LoadingScreen", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
local bg = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = gui})
new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 44, 140), Color3.fromRGB(20, 14, 44)), Parent = bg})
-- the picture fills the screen and drifts in slowly. Visible from the start: a fully transparent image was never
-- downloaded while the loading screen was up, so it never showed
local art = new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = ART_ID, Parent = bg})
-- dark at the top and bottom so the title and bar read on top of the picture
local shade = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = bg})
new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.18, 1), NumberSequenceKeypoint.new(0.68, 1), NumberSequenceKeypoint.new(1, 0.1)}), Parent = shade})
-- title top-left (the picture's own "Game Vault" sign is top-middle), a compact info column at the bottom so the
-- thief and the yeti stay in view; both scale with the screen
local top = new("Frame", {Position = UDim2.fromOffset(24, 12), Size = UDim2.fromOffset(520, 96), BackgroundTransparency = 1, Parent = bg})
local mid = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(780, 176), BackgroundTransparency = 1, Parent = bg})
local scaleTop = new("UIScale", {Parent = top})
local scale = new("UIScale", {Parent = mid})
local title = new("TextLabel", {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, FontFace = TITLE, Text = "STEAL A GAME", TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Parent = top})
new("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 5, Parent = title})
local icons = {}
for i, s in ipairs(STEPS) do
	local card = new("Frame", {Position = UDim2.fromOffset((i - 1) * 264, 0), Size = UDim2.fromOffset(252, 62), BackgroundColor3 = Color3.fromRGB(20, 14, 44), BackgroundTransparency = 0.2, Parent = mid})
	new("UICorner", {CornerRadius = UDim.new(0, 14), Parent = card})
	new("UIStroke", {Color = GOLD, Thickness = 2, Transparency = 0.3, Parent = card})
	icons[s[1]] = new("ImageLabel", {Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, ImageTransparency = 1, Parent = card})
	new("TextLabel", {Position = UDim2.fromOffset(58, 4), Size = UDim2.new(1, -64, 1, -8), BackgroundTransparency = 1, FontFace = BODY, Text = i .. ". " .. s[2], TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), Parent = card})
end
new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), GOLD), Parent = title})
local barBack = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(520, 24), BackgroundColor3 = Color3.fromRGB(12, 8, 28), Parent = mid})
new("UICorner", {CornerRadius = UDim.new(1, 0), Parent = barBack})
new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 2.5, Transparency = 0.6, Parent = barBack})
local fill = new("Frame", {Size = UDim2.fromScale(0.03, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = barBack})
new("UICorner", {CornerRadius = UDim.new(1, 0), Parent = fill})
new("UIGradient", {Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 140, 60)), Parent = fill})
local status = new("TextLabel", {Position = UDim2.fromOffset(0, 102), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, FontFace = BODY, Text = "Loading...", TextSize = 24, TextColor3 = Color3.fromRGB(230, 225, 255), Parent = mid})
local tip = new("TextLabel", {Position = UDim2.fromOffset(0, 134), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, FontFace = BODY, Text = "", TextSize = 19, TextWrapped = true, TextColor3 = Color3.fromRGB(170, 160, 210), Parent = mid})

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function refit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 840, vp.Y / 600), 0.45, 1.6)
	scaleTop.Scale = scale.Scale
end
refit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
end

-- tips change every few seconds while you wait
local TIPS = {
	"Steal games from the Vault and run them home before the shopkeeper catches you.",
	"The deeper the level, the rarer the games.",
	"Run on your treadmill to get faster. Faster runners reach rarer games.",
	"Lock your base with the red pad so nobody can steal from you.",
	"Claim new games in the Index for free cash and speed.",
	"Pets make your games install faster.",
}
local done = false
TweenService:Create(art, TweenInfo.new(40, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1.12, 1.12)}):Play()
-- step icons come from GameArt as soon as ReplicatedStorage has it
task.spawn(function()
	local ok, GA = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("GameArt", MAX_WAIT))
	end)
	if not ok or type(GA) ~= "table" or done then
		return
	end
	for key, img in pairs(icons) do
		img.Image = GA.Icon[key] or ""
		TweenService:Create(img, TweenInfo.new(0.3), {ImageTransparency = 0}):Play()
	end
end)
task.spawn(function()
	local i = math.random(#TIPS)
	while not done do
		tip.Text = "TIP: " .. TIPS[i]
		i = i % #TIPS + 1
		task.wait(4)
	end
end)
-- the title breathes a little so it never looks frozen
task.spawn(function()
	local t = 0
	while not done do
		t += task.wait()
		title.Rotation = math.sin(t * 1.6) * 2
	end
end)

local started = os.clock()
local function timeLeft()
	return MAX_WAIT - (os.clock() - started)
end
local function step(text, upTo)
	status.Text = text
	TweenService:Create(fill, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {Size = UDim2.fromScale(upTo, 1)}):Play()
end
-- waits until check() is true, or the overall time runs out
local function waitFor(check)
	while not check() and timeLeft() > 0 do
		task.wait(0.1)
	end
end

step("Loading the game...", 0.15)
if not game:IsLoaded() then
	game.Loaded:Wait()
end
step("Loading your save...", 0.4)
waitFor(function()
	return player:GetAttribute("TutorialDone") ~= nil
end)
step("Finding your base...", 0.6)
waitFor(function()
	local char = player.Character
	return char ~= nil and char:FindFirstChild("HumanoidRootPart") ~= nil
end)
-- the menu pictures (GameArt) download now, so menus don't pop in blank
step("Loading pictures...", 0.7)
local ok, GameArt = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("GameArt", math.max(1, timeLeft())))
end)
if ok and type(GameArt) == "table" then
	local ids = {}
	local function collect(t)
		for _, v in pairs(t) do
			if type(v) == "string" and v:find("rbxassetid://") then
				local img = Instance.new("ImageLabel")
				img.Image = v
				table.insert(ids, img)
			elseif type(v) == "table" then
				collect(v)
			end
		end
	end
	collect(GameArt)
	local loaded, total = 0, math.max(1, #ids)
	local finished = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(ids, function()
				loaded += 1
				step("Loading pictures...", 0.7 + 0.28 * math.min(1, loaded / total))
			end)
		end)
		finished = true
	end)
	waitFor(function()
		return finished
	end)
end
step("Ready!", 1)
task.wait(0.4)

-- fade out, then remove
done = true
local fade = TweenInfo.new(0.5, Enum.EasingStyle.Quad)
TweenService:Create(bg, fade, {BackgroundTransparency = 1}):Play()
for _, d in ipairs(bg:GetDescendants()) do
	if d:IsA("TextLabel") then
		TweenService:Create(d, fade, {TextTransparency = 1}):Play()
	elseif d:IsA("ImageLabel") then
		TweenService:Create(d, fade, {ImageTransparency = 1}):Play()
	elseif d:IsA("Frame") then
		TweenService:Create(d, fade, {BackgroundTransparency = 1}):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, fade, {Transparency = 1}):Play()
	end
end
task.wait(0.55)
gui:Destroy()
