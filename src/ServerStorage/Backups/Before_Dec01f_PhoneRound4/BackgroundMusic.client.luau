--[[
	BackgroundMusic
	"Quiet Hours", an original piece made for this game (its source is music/quiet_hours.py in the project folder).

	How it loops: the file is LOOP_SECONDS of music followed by the last notes and reverb ringing out. The next pass
	starts at LOOP_SECONDS on top of that tail, the way a musician would come back in, so there is no hard loop point to
	click or leave a gap. A late frame only delays the next downbeat by a few ms under the tail.

	The volume is one slider in the HUD, kept in the player's save (0 = off). Everything plays through the "Music"
	SoundGroup, so nothing else's level changes. During a chase the music steps back.
]]
local MUSIC_ID = "110614368592341"
local LOOP_SECONDS = 224
local DEFAULT_VOLUME = 0.3 -- at about the level of the soft menu sounds, so it never covers them
local CHASE_DUCK = 0.5
local FADE_IN = 4

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

if MUSIC_ID == "" then
	return
end

local UI = require(ReplicatedStorage:WaitForChild("UIKit"))
local K = require(ReplicatedStorage:WaitForChild("MenuKit"))
local remotes = ReplicatedStorage:WaitForChild("StealAGameRemotes")
local player = Players.LocalPlayer
local new, C = UI.new, K.C
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 212, 92)

------------------------------------------------------------------
-- THE VOLUME
------------------------------------------------------------------
local group = SoundService:FindFirstChild("Music") or new("SoundGroup", {Name = "Music", Volume = 0, Parent = SoundService})
while player:GetAttribute("MusicVolume") == nil do
	player:GetAttributeChangedSignal("MusicVolume"):Wait()
end
local saved = player:GetAttribute("MusicVolume")
local volume = saved >= 0 and saved or DEFAULT_VOLUME
local lastOn = volume > 0 and volume or DEFAULT_VOLUME
-- ears hear volume on a curve: this keeps the slider's middle sounding like the middle
local function loudness(v)
	return v * v * 1.4
end

------------------------------------------------------------------
-- THE PLAYER: two copies of the track, taking turns
------------------------------------------------------------------
local function track(name)
	return new("Sound", {Name = name, SoundId = "rbxassetid://" .. MUSIC_ID, Volume = 1, Looped = false, SoundGroup = group, Parent = group})
end
local current, nextUp = track("MusicA"), track("MusicB")
local firstPlay, started = os.clock(), os.clock()
current:Play()
RunService.Heartbeat:Connect(function(dt)
	if current.TimePosition >= LOOP_SECONDS or (current.IsLoaded and not current.IsPlaying and current.TimePosition == 0 and os.clock() - started > 1) then
		-- (the second case: the track ended or was stopped from outside, so come back in rather than fall silent)
		nextUp.TimePosition = 0
		nextUp:Play()
		current, nextUp = nextUp, current
		started = os.clock()
	end
	local want = loudness(volume) * ((SoundService:GetAttribute("Chasing") or SoundService:GetAttribute("Cinematic")) and CHASE_DUCK or 1) * math.clamp((os.clock() - firstPlay) / FADE_IN, 0, 1)
	-- glides there, so nothing about the level ever jumps
	group.Volume += (want - group.Volume) * (1 - math.exp(-dt * 4))
end)

------------------------------------------------------------------
-- THE CONTROL: a note button beside the ? button, opening a small slider
------------------------------------------------------------------
local gui = new("ScreenGui", {Name = "MusicUI", ResetOnSpawn = false, DisplayOrder = 7, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui")})
-- left of the ? button (at -340); both are bigger on phones so they can be tapped
local TOP_BTN = UI.phone() and 58 or 46
local button = UI.fancyButton({Name = "MUSIC", Parent = gui, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -UI.topRightInset() - (TOP_BTN + 8), 0, 8), Size = UDim2.fromOffset(TOP_BTN, TOP_BTN), Color = UI.BLUE, Icon = "", Text = "", Radius = 12, Border = 3})
UI.hudLayer(button) -- steps aside on a phone while a menu window is open
local note = UI.label({Size = UDim2.fromScale(1, 1), Text = "\u{266A}", Outline = 3, ZIndex = 5, Parent = button})
local slash = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.74, 0, 0, 5), Rotation = -45, BackgroundColor3 = Color3.fromRGB(255, 80, 80), Visible = false, ZIndex = 6, Parent = button},
	{K.corner(), K.stroke(UI.BLACK, 1.5, 0)})

local panel = new("Frame", {Name = "MusicPanel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -UI.topRightInset(), 0, 62), Size = UDim2.fromOffset(300, 124), BackgroundColor3 = WHITE, Visible = false, ZIndex = 10, Parent = gui}, {K.corner(18), K.stroke(WHITE, 1.5, 0.7)})
new("UIGradient", {Rotation = 90, Color = ColorSequence.new(C.Surface2, C.PanelLow), Parent = panel})
K.text({Text = "Music", FontFace = K.TITLE, TextSize = 24, Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(120, 30), ZIndex = 11, Parent = panel})
local percent = K.text({Text = "", FontFace = K.font(Enum.FontWeight.Heavy), TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 12), Size = UDim2.fromOffset(100, 26), ZIndex = 11, Parent = panel})
-- the slider: a bar with a generous invisible grab area, so it's easy on a phone too
local TRACK_W = 264
local hit = new("TextButton", {Name = "Slider", Position = UDim2.fromOffset(18, 44), Size = UDim2.fromOffset(TRACK_W, 34), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 11, Parent = panel})
local bar = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = C.PanelLow, ZIndex = 12, Parent = hit}, {K.corner(), K.stroke(WHITE, 1, 0.8)})
local fill = new("Frame", {Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = GOLD, ZIndex = 13, Parent = bar}, {K.corner()})
local knob = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = WHITE, ZIndex = 14, Parent = bar}, {K.corner(), K.stroke(UI.BLACK, 2, 0.35)})

local function paint()
	fill.Size = UDim2.fromScale(volume, 1)
	knob.Position = UDim2.fromScale(volume, 0.5)
	percent.Text = volume <= 0 and "Off" or (math.floor(volume * 100 + 0.5) .. "%")
	slash.Visible = volume <= 0
	note.TextTransparency = volume <= 0 and 0.45 or 0
end
local function save()
	remotes:WaitForChild("SetMusicVolume"):FireServer(volume)
end
local onOff = K.button({Text = "Turn off", Kind = "secondary", TextSize = 16, Position = UDim2.fromOffset(18, 80), Size = UDim2.fromOffset(TRACK_W, 34), Radius = 10, ZIndex = 11, Parent = panel})
local function setVolume(v)
	volume = math.clamp(v, 0, 1)
	if volume > 0 then
		lastOn = volume
	end
	onOff.setText(volume > 0 and "Turn off" or "Turn on")
	paint()
end
setVolume(volume)
UI.canvas(gui)

onOff.Activated:Connect(function()
	setVolume(volume > 0 and 0 or lastOn)
	save()
end)
local dragging = false
local function fromPointer(x)
	-- AbsolutePosition and Size are on screen, so it works whatever the HUD's scale is
	setVolume((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1))
end
hit.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		fromPointer(input.Position.X)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		fromPointer(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		dragging = false
		save() -- saved once, when you let go
	end
end)
button.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
-- tapping anywhere else closes it
UserInputService.InputBegan:Connect(function(input)
	if not panel.Visible or dragging then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local p, a, s = Vector2.new(input.Position.X, input.Position.Y), panel.AbsolutePosition, panel.AbsoluteSize
		local b, bs = button.AbsolutePosition, button.AbsoluteSize
		local inPanel = p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
		local inButton = p.X >= b.X and p.X <= b.X + bs.X and p.Y >= b.Y and p.Y <= b.Y + bs.Y
		if not inPanel and not inButton then
			panel.Visible = false
		end
	end
end)
