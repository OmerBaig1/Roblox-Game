--[[
	BASE ENTRY NOTICE: stepping into your own base drops a card from the top of the screen saying what's downloading right now. Uses
	the game's toast card (RewardFx), which queues behind any other card, so they never overlap. It reads the list as it
	shows, so it's never out of date, and says nothing if nothing is downloading.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RewardFx = require(ReplicatedStorage:WaitForChild("RewardFx"))
local remotes = ReplicatedStorage:WaitForChild("StealAGameRemotes")
local player = Players.LocalPlayer

local AWAY_FIRST = 1.5 -- must have been outside this long, so walking along the doorway can't set it off
local COOLDOWN = 15 -- at most one card in this many seconds
local MAX_NAMES = 2
local BLUE = Color3.fromRGB(80, 170, 255)
-- a download arrow over a tray, drawn from shapes so it stays crisp at any size
local function drawArrow(face)
	local function bar(x, y, w, h, deg)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		f.Rotation = deg or 0
		f.BackgroundColor3 = Color3.fromRGB(150, 215, 255)
		f.BorderSizePixel = 0
		f.ZIndex = 8
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		f.Parent = face
	end
	bar(0.5, 0.38, 0.13, 0.42)
	bar(0.38, 0.5, 0.13, 0.32, -45)
	bar(0.62, 0.5, 0.13, 0.32, 45)
	bar(0.5, 0.76, 0.58, 0.11)
end

local downloading = {}
remotes:WaitForChild("Library").OnClientEvent:Connect(function(data)
	-- a game in your hands isn't downloading: it's waiting for a case
	local list = {}
	for _, g in ipairs(data.Installing or {}) do
		if not g.Carrying then
			table.insert(list, g)
		end
	end
	downloading = list
end)

local function fillIn(card)
	local n = #downloading
	if n == 0 then
		return false
	end
	card.Title = n == 1 and "Downloading" or "Downloading " .. n .. " games"
	card.Name = downloading[1].Name
	if n == 1 then
		card.Sub = string.format("%d%% installed", math.floor(downloading[1].Progress / math.max(downloading[1].InstallTime, 1) * 100))
	else
		card.Sub = n > MAX_NAMES and string.format("and %s, plus %d more", downloading[2].Name, n - MAX_NAMES) or ("and " .. downloading[2].Name)
	end
	return true
end

local function inMyBase()
	local cf, root = player:GetAttribute("BaseCF"), player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not cf or not root then
		return nil
	end
	local p = cf:PointToObjectSpace(root.Position)
	return math.abs(p.X) <= (player:GetAttribute("BaseHalfW") or 0) and p.Z >= (player:GetAttribute("BaseFront") or 0) and p.Z <= (player:GetAttribute("BaseBack") or 0) and p.Y > -5 and p.Y < 120
end

local inside, leftAt, lastCard = nil, 0, -math.huge
while true do
	task.wait(0.25)
	local now = inMyBase()
	if now ~= nil then
		local t = os.clock()
		if now and inside == false and t - leftAt >= AWAY_FIRST and t - lastCard >= COOLDOWN and #downloading > 0 then
			lastCard = t
			RewardFx.toast({Prepare = fillIn, Accent = BLUE, Draw = drawArrow, Duration = 2, Sfx = "tap"})
		end
		if inside and not now then
			leftAt = t
		end
		inside = now
	end
end
