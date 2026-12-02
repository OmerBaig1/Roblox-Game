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
local remotes = ReplicatedStorage:WaitForChild("StealAGameRemotes")
local adminRemote = remotes:WaitForChild("AdminAction")
local new, label = UI.new, UI.label

local gui = new("ScreenGui", {Name = "AdminUI", ResetOnSpawn = false, DisplayOrder = 30, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui")})

-- Small wrench button at the top right (left of the ? button)
local openButton = UI.fancyButton({Name = "ADMIN", Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -396, 0, 8), Size = UDim2.fromOffset(46, 46), Color = UI.RED, Icon = "", Text = "", Radius = 12, Border = 3})
label({Size = UDim2.fromScale(1, 1), Text = "\u{1F6E0}", Outline = false, ZIndex = 5, Parent = openButton})

local panel = UI.panel(gui, {Name = "Admin", Title = "ADMIN PANEL", Icon = "\u{1F6E0}", Color = UI.RED, MaxSize = Vector2.new(560, 560), Size = UDim2.fromScale(0.5, 0.75)})
local body = panel.Body

-- Who to apply it to (cycles through everyone in this server)
label({Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(100, 34), TextXAlignment = Enum.TextXAlignment.Left, Text = "Player:", Outline = 2.5, Parent = body})
local prevB = UI.actionButton({Position = UDim2.fromOffset(120, 8), Size = UDim2.fromOffset(44, 40), Text = "\u{25C0}", Parent = body}, UI.PURPLE)
local targetLabel = label({Position = UDim2.fromOffset(170, 10), Size = UDim2.new(1, -290, 0, 36), Text = "", TextColor3 = UI.GOLD, Outline = 2.5, Parent = body})
local nextB = UI.actionButton({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 8), Size = UDim2.fromOffset(44, 40), Text = "\u{25B6}", Parent = body}, UI.PURPLE)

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
label({Position = UDim2.fromOffset(20, 60), Size = UDim2.fromOffset(100, 34), TextXAlignment = Enum.TextXAlignment.Left, Text = "Amount:", Outline = 2.5, Parent = body})
local box = new("TextBox", {
	Position = UDim2.fromOffset(120, 58), Size = UDim2.new(1, -140, 0, 40), BackgroundColor3 = Color3.fromRGB(30, 26, 50),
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

local status = label({AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -40, 0, 26), Font = Enum.Font.GothamBold, Text = "", Outline = 2, Parent = body})

-- Action buttons
local grid = new("Frame", {Position = UDim2.fromOffset(20, 112), Size = UDim2.new(1, -40, 1, -160), BackgroundTransparency = 1, Parent = body},
	{new("UIGridLayout", {CellSize = UDim2.new(0.485, 0, 0, 54), CellPadding = UDim2.new(0.03, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder})})
local ACTIONS = {
	{"giveCash", "\u{1F4B5} Give Cash", UI.GREEN, true},
	{"setCash", "\u{1F4B5} Set Cash", Color3.fromRGB(40, 150, 70), true},
	{"giveSpeed", "\u{1F45F} Give Speed", UI.BLUE, true},
	{"setSpeed", "\u{1F45F} Set Speed", Color3.fromRGB(40, 100, 200), true},
	{"completeIndex", "\u{1F4D6} Complete Index", UI.GOLD, false},
	{"installAll", "\u{26A1} Install All", UI.PURPLE, false},
	{"maxBase", "\u{1F3DB} Max Base", Color3.fromRGB(255, 140, 40), false},
	{"allTrails", "\u{2728} All Trails", UI.PINK, false},
}
local busy = false
for i, a in ipairs(ACTIONS) do
	local b = UI.actionButton({LayoutOrder = i, Size = UDim2.fromScale(1, 1), Text = a[2], Parent = grid}, a[3])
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
