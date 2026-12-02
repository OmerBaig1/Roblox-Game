--[[
	AdminUI
	A small admin panel that only shows for accounts the server marks as admins
	(C.ADMIN_USER_IDS in Config). The server checks every action again, so this
	panel can't be used by anyone else.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- Wait until the server says whether we're an admin
local waited = 0
while player:GetAttribute("IsAdmin") == nil and waited < 30 do
	task.wait(0.5)
	waited += 0.5
end
if player:GetAttribute("IsAdmin") ~= true then
	return
end

local UI = require(ReplicatedStorage:WaitForChild("UIKit"))
local GameArt = require(ReplicatedStorage:WaitForChild("GameArt"))
local remotes = ReplicatedStorage:WaitForChild("StealAGameRemotes")
local adminRemote = remotes:WaitForChild("AdminAction")
local new, label = UI.new, UI.label

local gui = new("ScreenGui", {Name = "AdminUI", ResetOnSpawn = false, DisplayOrder = 30, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui")})
-- the same design canvas as the other menus, so it scales with them and lines up with the top-right buttons
UI.canvas(gui)

-- top right, just left of the music button (? at -340, MUSIC one button further left; bigger on phones)
local TOP_BTN = UI.phone() and 58 or 46
local openButton = UI.fancyButton({Name = "ADMIN", Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -UI.topRightInset() - 2 * (TOP_BTN + 8), 0, 8), Size = UDim2.fromOffset(TOP_BTN, TOP_BTN), Color = UI.RED, Icon = "", Text = "", Radius = 12, Border = 3})
new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), BackgroundTransparency = 1, Image = GameArt.Icon.Bolt, ScaleType = Enum.ScaleType.Fit, ZIndex = 5, Parent = openButton})

UI.hudLayer(openButton) -- steps aside on a phone while a menu window is open
-- a fixed-size window on the canvas: rows top to bottom, everything centred, no empty space at the bottom
local panel = UI.panel(gui, {Name = "Admin", Title = "ADMIN PANEL", IconImage = GameArt.Icon.Bolt, Color = UI.RED, MaxSize = Vector2.new(9999, 9999), Size = UDim2.fromOffset(580, 556)})
local body = panel.Body
local PAD = 24
local function caption(y, text)
	return label({Position = UDim2.fromOffset(PAD, y), Size = UDim2.new(1, -2 * PAD, 0, 22), Text = text, TextColor3 = Color3.fromRGB(215, 205, 245), Outline = 2, Parent = body})
end

-- Who to apply it to (cycles through everyone in this server)
caption(8, "PLAYER")
local prevB = UI.actionButton({Position = UDim2.fromOffset(PAD, 34), Size = UDim2.fromOffset(48, 44), Text = "<", Parent = body}, UI.PURPLE)
local targetBox = new("Frame", {Position = UDim2.fromOffset(PAD + 58, 34), Size = UDim2.new(1, -2 * (PAD + 58), 0, 44), BackgroundColor3 = Color3.fromRGB(30, 26, 50), Parent = body}, {UI.corner(10), UI.stroke(Color3.new(0, 0, 0), 3)})
local targetLabel = label({Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 1, -10), Text = "", TextColor3 = UI.GOLD, Outline = 2.5, Parent = targetBox})
local nextB = UI.actionButton({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -PAD, 0, 34), Size = UDim2.fromOffset(48, 44), Text = ">", Parent = body}, UI.PURPLE)

local targetIndex = 1
local function targets()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		if a == player then return true end
		if b == player then return false end
		return a.Name < b.Name
	end)
	return list
end
local function currentTarget()
	local list = targets()
	targetIndex = math.clamp(targetIndex, 1, #list)
	return list[targetIndex]
end
local function showTarget()
	local t = currentTarget()
	targetLabel.Text = t and (t == player and (t.DisplayName .. " (you)") or t.DisplayName) or "-"
end
prevB.Activated:Connect(function()
	targetIndex -= 1
	if targetIndex < 1 then targetIndex = #targets() end
	showTarget()
end)
nextB.Activated:Connect(function()
	targetIndex += 1
	if targetIndex > #targets() then targetIndex = 1 end
	showTarget()
end)
Players.PlayerAdded:Connect(showTarget)
Players.PlayerRemoving:Connect(function()
	task.defer(showTarget)
end)

-- Amount box: accepts 500, 2.5K, 10M, 1B, 1T, 1Qa ... or 1e12
caption(90, "AMOUNT (for cash and speed)")
local box = new("TextBox", {
	Position = UDim2.fromOffset(PAD, 116), Size = UDim2.new(1, -2 * PAD, 0, 44), TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = Color3.fromRGB(30, 26, 50),
	TextColor3 = Color3.new(1, 1, 1), PlaceholderText = "e.g. 1T, 500M, 2.5B, 1e12", PlaceholderColor3 = Color3.fromRGB(150, 145, 180),
	Font = Enum.Font.GothamBold, TextScaled = true, ClearTextOnFocus = false, Text = "", Parent = body,
}, {UI.corner(10), UI.stroke(Color3.new(0, 0, 0), 3), new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6)})})

local SUFFIX = {k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24, oc = 1e27, no = 1e30, dc = 1e33}
local function parseAmount(text)
	text = (text or ""):gsub("[%s,$]", ""):lower()
	local direct = tonumber(text)
	if direct then
		return direct
	end
	local num, suf = text:match("^([%d%.]+)(%a+)$")
	if num and SUFFIX[suf] and tonumber(num) then
		return tonumber(num) * SUFFIX[suf]
	end
	return nil
end

-- Action buttons: two columns, a drawn icon on the left of each, the words centred in the rest
local grid = new("Frame", {Position = UDim2.fromOffset(PAD, 178), Size = UDim2.new(1, -2 * PAD, 0, 4 * 54 + 3 * 10), BackgroundTransparency = 1, Parent = body},
	{new("UIGridLayout", {CellSize = UDim2.new(0.5, -6, 0, 54), CellPadding = UDim2.fromOffset(12, 10), SortOrder = Enum.SortOrder.LayoutOrder})})
local status = label({Position = UDim2.fromOffset(PAD, 178 + 4 * 54 + 3 * 10 + 12), Size = UDim2.new(1, -2 * PAD, 0, 26), Font = Enum.Font.GothamBold, Text = "", Outline = 2, Parent = body})
local ACTIONS = {
	{"giveCash", "Give Cash", UI.GREEN, true, "Cash"},
	{"setCash", "Set Cash", Color3.fromRGB(40, 150, 70), true, "Cash"},
	{"giveSpeed", "Give Speed", UI.BLUE, true, "Shoe"},
	{"setSpeed", "Set Speed", Color3.fromRGB(40, 100, 200), true, "Shoe"},
	{"completeIndex", "Complete Index", UI.GOLD, false, "Book"},
	{"installAll", "Install All", UI.PURPLE, false, "Bolt"},
	{"maxBase", "Max Base", Color3.fromRGB(255, 140, 40), false, "House"},
	{"allTrails", "All Trails", UI.PINK, false, "Sparkles"},
}
local busy = false
for i, a in ipairs(ACTIONS) do
	local b, words = UI.actionButton({LayoutOrder = i, Size = UDim2.fromScale(1, 1), Text = a[2], Parent = grid}, a[3])
	new("ImageLabel", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = GameArt.Icon[a[5]], ScaleType = Enum.ScaleType.Fit, ZIndex = words.ZIndex, Parent = b})
	words.Position = UDim2.new(0, 50, 0.14, 0)
	words.Size = UDim2.new(1, -60, 0.72, 0)
	b.Activated:Connect(function()
		if busy then return end
		local amount
		if a[4] then
			amount = parseAmount(box.Text)
			if not amount then
				status.TextColor3 = Color3.fromRGB(255, 120, 120)
				status.Text = "Type an amount first (like 1T or 500M)"
				return
			end
		end
		local t = currentTarget()
		busy = true
		status.TextColor3 = Color3.fromRGB(220, 220, 240)
		status.Text = "Working..."
		local ok, msg = adminRemote:InvokeServer(a[1], t and t.UserId, amount)
		busy = false
		status.TextColor3 = ok and UI.GREEN or Color3.fromRGB(255, 120, 120)
		status.Text = msg or ""
	end)
end

openButton.Activated:Connect(function()
	if panel.Frame.Visible then
		panel.Frame.Visible = false
		return
	end
	showTarget()
	status.Text = ""
	UI.open(panel)
end)
