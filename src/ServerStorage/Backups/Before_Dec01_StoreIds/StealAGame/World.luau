--[[
	STEAL A GAME - WORLD
	Builds the floating sky island (lobby), the giant tree wall around it, the
	one long Game Vault hallway, and the Trail Shop booth.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- A plain character model (used for the shop NPC and the trail pictures)
local VaultDecor = require(script.Parent.VaultDecor)
local function makeCharacter(shirt, pants, skin)
	local model
	pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = skin
		desc.LeftArmColor = skin
		desc.RightArmColor = skin
		desc.TorsoColor = shirt
		desc.LeftLegColor = pants
		desc.RightLegColor = pants
		model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if model then
		-- Only the root is anchored. The limbs stay joined by their Motor6Ds, so the body
		-- always holds together (anchoring every part froze them where they spawned, which
		-- is what stretched the Invite Friend character's neck) and it can be animated.
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = d.Name == "HumanoidRootPart"
				d.CanCollide = false
			end
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			for _, st in ipairs({Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Dead}) do
				hum:SetStateEnabled(st, false)
			end
		end
	end
	return model
end

-- A gentle idle, plus an occasional friendly wave
local function animateNpc(model, waveEvery)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local function load(id)
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		return ok and track or nil
	end
	local idle = load("rbxassetid://507766388")
	if idle then
		idle.Looped = true
		idle.Priority = Enum.AnimationPriority.Idle
		idle:Play()
	end
	if waveEvery then
		local wave = load("rbxassetid://507770239")
		if wave then
			wave.Priority = Enum.AnimationPriority.Action
			task.spawn(function()
				while model.Parent do
					task.wait(waveEvery)
					wave:Play(0.3)
				end
			end)
		end
	end
end

local Environment = require(script.Parent.Environment)
local World = {}

function World.build(C, Kit)
	local rgb, M, rng = Kit.rgb, Kit.M, Kit.rng
	local part, cyl = Kit.part, Kit.cylinder
	local DARK = Kit.DARK

	local W = {Spots = {}, RestockLabels = {}, PlotCFrames = {}, SegModels = {}}
	local ENTRANCE = Vector3.new(0, 0, C.HALL_START_Z)
	W.Entrance = ENTRANCE

	-- Every level has its own length (C.LEVELS[i].Len), so the levels' start lines are added up once here
	local starts = {}
	local z = C.HALL_START_Z
	for i, L in ipairs(C.LEVELS) do
		starts[i] = z
		z += L.Len
	end
	local hallEnd = z
	local function segStart(level)
		return starts[level]
	end
	W.segStart = segStart
	W.HallEnd = hallEnd

	-- Which vault level is this position in? (nil = outside the vault)
	function W.roomAt(pos)
		if math.abs(pos.X) > C.ROOM_W / 2 or pos.Y > C.WALL_H or pos.Z < C.HALL_START_Z or pos.Z > hallEnd then
			return nil
		end
		for i = C.NUM_LEVELS, 1, -1 do
			if pos.Z >= starts[i] then
				return i
			end
		end
		return 1
	end

	------------------------------------------------------------------
	-- FOLDERS
	------------------------------------------------------------------
	local old = workspace:FindFirstChild("StealAGameMap")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "StealAGameMap"
	-- the client tutorial points players here
	map:SetAttribute("VaultEntrance", ENTRANCE)
	map:SetAttribute("HallWidth", C.ROOM_W)
	-- where each level starts (and the hall's end), for the client's per-level atmosphere (VaultMood)
	local startList = table.clone(starts)
	table.insert(startList, hallEnd)
	map:SetAttribute("LevelStarts", game:GetService("HttpService"):JSONEncode(startList))
	map.Parent = workspace
	W.Map = map
	local function folder(name)
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = map
		return f
	end
	W.GamesFolder = folder("VaultGames")
	W.GuardsFolder = folder("Shopkeepers")
	W.BasesFolder = folder("Bases")
	local lobby = folder("Lobby")
	local scenery = folder("Scenery")
	local vault = folder("Vault")

	------------------------------------------------------------------
	-- SKY
	------------------------------------------------------------------
	-- A bright midday: deep blue overhead fading to a pale horizon, real volumetric clouds drifting across it.
	-- The vault walls are low enough (C.WALL_H) that this sky fills the view from everywhere inside.
	Lighting.ClockTime = 13.5
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 3
	Lighting.Ambient = rgb(130, 130, 140)
	Lighting.OutdoorAmbient = rgb(175, 180, 195)
	Lighting.ExposureCompensation = 0.1
	local grade = Lighting:FindFirstChild("WorldColor") or Instance.new("ColorCorrectionEffect")
	grade.Name = "WorldColor"
	grade.Saturation = 0.2
	grade.Brightness = 0.02
	grade.Contrast = 0.06
	grade.Parent = Lighting
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	-- thin air: blue sky overhead, only a soft haze down at the horizon (a thick one washed the sky out to grey)
	atmosphere.Density = 0.22
	atmosphere.Offset = 0.05
	atmosphere.Haze = 0.6
	atmosphere.Glare = 0.15
	atmosphere.Color = rgb(200, 225, 255)
	atmosphere.Decay = rgb(92, 150, 235)
	atmosphere.Parent = Lighting
	-- Roblox's own sky (a Sky with no textures set draws the default blue sky with a sun)
	if not Lighting:FindFirstChildOfClass("Sky") then
		local sky = Instance.new("Sky")
		sky.Name = "BlueSky"
		sky.SunAngularSize = 14
		sky.Parent = Lighting
	end
	workspace.Terrain:Clear()
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = rgb(255, 255, 255)
	clouds.Parent = workspace.Terrain
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	-- Clouds drifting below and around the island
	for _ = 1, 70 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(C.ISLAND_R * 0.6, 2600)
		local center = ENTRANCE + Vector3.new(math.cos(a) * r, rng:NextNumber(-260, -70), math.sin(a) * r + 900)
		local size = rng:NextNumber(50, 110)
		for i = 0, 2 do
			part(scenery, {
				Name = "Cloud", Shape = Enum.PartType.Ball, Size = Vector3.one * size * (1 - i * 0.2),
				CFrame = CFrame.new(center + Vector3.new((i - 1) * size * 0.6, i * size * 0.12, rng:NextNumber(-10, 10))),
				Color = rgb(250, 252, 255), Material = M.SmoothPlastic, Transparency = 0.15,
				CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			})
		end
	end

	------------------------------------------------------------------
	-- THE ISLAND
	------------------------------------------------------------------
	-- the lawn itself is terrain, laid on top of this once everything else stands (Environment.ground)
	local GRASS = rgb(104, 182, 78)
	cyl(lobby, 12, C.ISLAND_R * 2, CFrame.new(ENTRANCE + Vector3.new(0, -8, 0)), {Name = "Island", Color = GRASS, Material = M.Grass})
	cyl(lobby, 10, C.ISLAND_R * 2 + 8, CFrame.new(ENTRANCE + Vector3.new(0, -11, 0)), {Name = "IslandRim", Color = rgb(120, 85, 55), Material = M.Ground})
	for i = 1, 7 do
		local r = C.ISLAND_R * (1 - i * 0.125)
		cyl(lobby, 30, r * 2, CFrame.new(ENTRANCE + Vector3.new(0, -16 - (i - 0.5) * 28, 0)), {
			Name = "IslandRock", Color = rgb(110, 90, 75):Lerp(rgb(70, 65, 70), i / 7), Material = (i % 2 == 0) and M.Rock or M.Slate,
		})
	end
	for _ = 1, 14 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(C.ISLAND_R * 0.4, C.ISLAND_R * 0.85)
		part(lobby, {
			Name = "HangingRock", Size = Vector3.new(rng:NextNumber(30, 60), rng:NextNumber(40, 90), rng:NextNumber(30, 60)),
			CFrame = CFrame.new(ENTRANCE + Vector3.new(math.cos(a) * r, -60 - rng:NextNumber(0, 60), math.sin(a) * r)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)),
			Color = rgb(95, 85, 80), Material = M.Rock,
		})
	end

	-- Stone walkways: a loop in front of the bases, a main path to the vault, a short path to each base
	-- (each base sits back from the loop behind a front yard, where its treadmill stands)
	local PATH = rgb(84, 78, 74) -- the solid walking surface: it shows as the grout between the paving blocks laid on it
	local EDGE = rgb(146, 136, 120) -- the kerb along every walkway
	local LOOP_R = C.LOOP_R
	local function inHall(pos, pad)
		return math.abs(pos.X) < C.ROOM_W / 2 + pad and pos.Z > C.HALL_START_Z - 2
	end
	do
		local pieces = 96
		local chord = 2 * LOOP_R * math.sin(math.pi / pieces)
		for i = 0, pieces - 1 do
			local a = (i + 0.5) / pieces * math.pi * 2
			local pos = ENTRANCE + Vector3.new(math.sin(a), 0, -math.cos(a)) * LOOP_R
			if not inHall(pos, 4) then
				part(lobby, {Name = "Walkway", Size = Vector3.new(chord + 0.4, 0.2, 14), CFrame = CFrame.lookAt(pos + Vector3.new(0, 0.1, 0), ENTRANCE + Vector3.new(0, 0.1, 0)), Color = PATH, Material = M.Pavement})
				part(lobby, {Name = "WalkwayEdge", Size = Vector3.new(chord + 0.4, 0.14, 15.6), CFrame = CFrame.lookAt(pos + Vector3.new(0, 0.07, 0), ENTRANCE + Vector3.new(0, 0.07, 0)), Color = EDGE, Material = M.Slate, CanCollide = false})
			end
		end
		local function path(r1, r2, angle, width)
			local dir = Vector3.new(math.sin(angle), 0, -math.cos(angle))
			local a, b = ENTRANCE + dir * r1, ENTRANCE + dir * r2
			part(lobby, {Name = "Walkway", Size = Vector3.new(width, 0.24, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.12, 0), b + Vector3.new(0, 0.12, 0)), Color = PATH, Material = M.Pavement})
			part(lobby, {Name = "WalkwayEdge", Size = Vector3.new(width + 1.6, 0.14, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.07, 0), b + Vector3.new(0, 0.07, 0)), Color = EDGE, Material = M.Slate, CanCollide = false})
		end
		path(12, LOOP_R - 7, 0, 30)
		-- VAULT PLAZA: a paved half-circle in front of the entrance, rimmed in gold
		do
			local PLAZA_R = 70
			for i = 0, 17 do
				local a0 = math.pi / 2 + (i + 0.5) / 18 * math.pi
				local mid = ENTRANCE + Vector3.new(math.sin(a0) * PLAZA_R / 2, 0, -math.abs(math.cos(a0)) * PLAZA_R / 2 - 10)
				-- smooth plastic: neighbouring slices overlap a little near the middle, and an untextured surface hides that
				part(lobby, {Name = "Plaza", Size = Vector3.new(2 * PLAZA_R * math.sin(math.pi / 36) + 2, 0.3, PLAZA_R), CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.15, 0), ENTRANCE + Vector3.new(0, 0.15, -10)), Color = rgb(96, 88, 80), Material = M.SmoothPlastic})
			end
			for i = 0, 35 do
				local a = math.pi / 2 + (i + 0.5) / 36 * math.pi
				local pos = ENTRANCE + Vector3.new(math.sin(a) * PLAZA_R, 0, math.cos(a) * PLAZA_R - 10)
				part(lobby, {Name = "PlazaRim", Size = Vector3.new(2 * PLAZA_R * math.sin(math.pi / 72) + 0.6, 0.4, 2), CFrame = CFrame.lookAt(pos + Vector3.new(0, 0.2, 0), ENTRANCE + Vector3.new(0, 0.2, -10)), Color = Kit.GOLD, Material = M.Metal})
			end
		end
		for i = 1, C.NUM_PLOTS do
			path(LOOP_R + 7, C.BASE_RING_RADIUS - C.PLOT_D / 2, math.rad(-C.BASE_ARC / 2 + (i - 1) * C.BASE_ARC / (C.NUM_PLOTS - 1)), 12)
		end
		Environment.paving(lobby, C, ENTRANCE, inHall, rng)
		-- Lamp posts along the loop
		for i = 0, 19 do
			local a = (i + 0.5) / 20 * math.pi * 2
			local pos = ENTRANCE + Vector3.new(math.sin(a), 0, -math.cos(a)) * (LOOP_R - 10)
			if not inHall(pos, 10) and math.abs(math.sin(a)) > 0.06 then
				cyl(lobby, 12, 0.7, CFrame.new(pos + Vector3.new(0, 6, 0)), {Color = rgb(40, 40, 40), Material = M.Metal})
				local bulb = part(lobby, {Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(pos + Vector3.new(0, 12.6, 0)), Color = rgb(255, 230, 170), Material = M.Neon})
				local light = Instance.new("PointLight")
				light.Color = rgb(255, 230, 170)
				light.Range = 22
				light.Shadows = false
				light.Parent = bulb
			end
		end
	end

	-- Hidden spawn pad (everyone is moved to their base right away)
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("SpawnLocation") then
			obj.CFrame = CFrame.new(ENTRANCE + Vector3.new(0, 0.5, -90))
			obj.Transparency = 1
			obj.CanCollide = false
			obj.CanQuery = false
			obj.CastShadow = false
			for _, child in ipairs(obj:GetChildren()) do
				if child:IsA("Decal") or child:IsA("Texture") then
					child:Destroy()
				end
			end
		end
	end

	------------------------------------------------------------------
	-- FENCE + INVISIBLE WALL + GIANT TREES
	------------------------------------------------------------------
	local WALL_HEIGHT = 500
	local POST, RAIL = rgb(115, 78, 48), rgb(150, 105, 64)
	local function fencePiece(cf, len)
		part(lobby, {Name = "FencePost", Size = Vector3.new(1, 7, 1), CFrame = cf * CFrame.new(-len / 2, 3.5, 0), Color = POST, Material = M.Wood})
		for _, y in ipairs({2.4, 5.2}) do
			part(lobby, {Name = "FenceRail", Size = Vector3.new(len + 0.2, 0.6, 0.4), CFrame = cf * CFrame.new(0, y, 0), Color = RAIL, Material = M.WoodPlanks})
		end
		-- thick, so even the fastest runners can't slip through between physics steps
		part(lobby, {Name = "InvisibleWall", Size = Vector3.new(len + 2, WALL_HEIGHT, 12), CFrame = cf * CFrame.new(0, WALL_HEIGHT / 2, 0), Transparency = 1, CanQuery = false, CastShadow = false})
	end
	local segs = 260
	local segLen = 2 * C.FENCE_R * math.sin(math.pi / segs)
	for i = 0, segs - 1 do
		local a = (i + 0.5) / segs * math.pi * 2
		local dir = Vector3.new(math.sin(a), 0, -math.cos(a))
		local pos = ENTRANCE + dir * C.FENCE_R
		if not inHall(pos, 3) then
			fencePiece(CFrame.lookAt(pos, pos + dir), segLen)
		end
	end
	for _, sx in ipairs({-1, 1}) do
		local x = sx * (C.ROOM_W / 2 + 8)
		fencePiece(CFrame.new(x, 0, ENTRANCE.Z + math.sqrt(C.FENCE_R ^ 2 - x ^ 2)), 14)
	end

	-- The forest. Tall trees first, then narrower ones between them, each placed only where its canopy clears every canopy so far
	-- (TREE_TOUCH lets the tips of the leaves just meet, so it reads as one wood). Last, small trees in the shade: under a broad tree's
	-- high canopy a small one stands clear of it, never through it. A fixed seed keeps every server alike.
	do
		-- always loaded, wherever you stand: the wood is the horizon, and it's only a few hundred copies of a few meshes
		local forestModel = Instance.new("Model")
		forestModel.Name = "Forest"
		forestModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		forestModel.Parent = scenery
		local placedTrees = {}
		local TREE_TOUCH = 0.72
		local CANOPY_BASE = 0.36 -- of a broad tree's height (pines branch almost to the ground, so nothing stands under those)
		local forest = Random.new(4127)
		local inner, outer = C.FENCE_R + 14, C.ISLAND_R - 2
		-- {shortest, tallest, how many, share that are pines (nil: the usual mix), may stand under a canopy}
		local BANDS = {{175, 210, 34, 0.15}, {165, 215, 150, 0.9}, {120, 165, 200, 0.7}, {80, 120, 300, 0.6}, {42, 62, 420, nil, true}}
		local function canStand(pos, reach, height, under)
			for _, t in ipairs(placedTrees) do
				local gap = (t.Pos - pos).Magnitude
				if gap < (t.Reach + reach) * TREE_TOUCH then
					local shaded = under and t.Name ~= "TreePine" and height < t.Height * CANOPY_BASE and gap > t.Height * 0.12 + reach
					if not shaded then
						return false
					end
				end
			end
			return true
		end
		for _, band in ipairs(BANDS) do
			local placedInBand = 0
			for _ = 1, band[3] * 8 do
				if placedInBand >= band[3] then
					break
				end
				local name = (band[4] and forest:NextNumber() < band[4]) and "TreePine" or Environment.pickTree(forest)
				local height = forest:NextNumber(band[1], band[2])
				local reach = Environment.treeReach(name, height)
				local a = forest:NextNumber(0, math.pi * 2)
				local r = forest:NextNumber(inner + reach * 0.75, outer)
				local pos = ENTRANCE + Vector3.new(math.sin(a), 0, -math.cos(a)) * r
				if not inHall(pos, reach + 8) and canStand(pos, reach, height, band[5]) then
					Environment.tree(forestModel, pos, forest, r < inner + 130 and height > 80, name, height)
					table.insert(placedTrees, {Pos = pos, Reach = reach, Height = height, Name = name})
					placedInBand += 1
				end
			end
		end
		W.TreeCount = #placedTrees
	end

	------------------------------------------------------------------
	-- PROPS
	------------------------------------------------------------------
	local function buildProp(parent, kind, pos, color)
		local face = CFrame.lookAt(pos, Vector3.new(0, pos.Y, pos.Z))
		if pos.X == 0 then
			face = CFrame.new(pos)
		end
		if kind == "crate" then
			part(parent, {Size = Vector3.new(6, 6, 6), CFrame = face * CFrame.new(0, 3, 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), Color = rgb(150, 105, 60), Material = M.WoodPlanks})
			part(parent, {Size = Vector3.new(4, 4, 4), CFrame = face * CFrame.new(0.5, 8, 0) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0), Color = rgb(170, 125, 75), Material = M.WoodPlanks})
		elseif kind == "barrel" then
			for i = 0, 1 do
				cyl(parent, 6, 4.5, face * CFrame.new(i * 5 - 2.5, 3, 0), {Color = rgb(115, 75, 40), Material = M.Wood})
			end
		elseif kind == "screen" then
			part(parent, {Size = Vector3.new(5, 10, 4), CFrame = face * CFrame.new(0, 5, 0), Color = rgb(30, 30, 40)})
			part(parent, {Size = Vector3.new(4, 3, 0.2), CFrame = face * CFrame.new(0, 7, -2.1), Color = color, Material = M.Neon})
		elseif kind == "lamp" then
			cyl(parent, 14, 0.8, face * CFrame.new(0, 7, 0), {Color = rgb(40, 40, 40), Material = M.Metal})
			local bulb = part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = face * CFrame.new(0, 14.5, 0), Color = color, Material = M.Neon})
			local light = Instance.new("PointLight")
			light.Color = color
			light.Range = 20
			light.Shadows = false
			light.Parent = bulb
		elseif kind == "toyblock" then
			local colors = {rgb(255, 80, 80), rgb(80, 160, 255), rgb(255, 220, 60), rgb(90, 220, 110)}
			for i = 0, 2 do
				part(parent, {Size = Vector3.new(4, 4, 4), CFrame = face * CFrame.new(0, 2 + i * 4, 0) * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0), Color = colors[rng:NextInteger(1, #colors)]})
			end
		elseif kind == "cone" then
			for i, d in ipairs({3, 2.2, 1.4}) do
				cyl(parent, 1.6, d, face * CFrame.new(0, (i - 0.5) * 1.6, 0), {Color = (i == 2) and rgb(245, 245, 245) or rgb(255, 120, 20)})
			end
		elseif kind == "palm" then
			cyl(parent, 18, 1.6, face * CFrame.new(0, 9, 0), {Color = rgb(130, 95, 55), Material = M.Wood})
			for i = 0, 4 do
				part(parent, {Size = Vector3.new(10, 0.4, 2.4), CFrame = face * CFrame.new(0, 18, 0) * CFrame.Angles(0, i * math.pi * 2 / 5, -0.35) * CFrame.new(4.5, 0, 0), Color = rgb(60, 160, 60), Material = M.Grass, CanCollide = false})
			end
		elseif kind == "tombstone" then
			part(parent, {Size = Vector3.new(4, 5, 1.2), CFrame = face * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.1, 0.1)), Color = rgb(120, 120, 125), Material = M.Slate})
			part(parent, {Size = Vector3.new(4, 5, 1.2), CFrame = face * CFrame.new(5, 2, 2) * CFrame.Angles(0, 0, 0.15), Color = rgb(100, 100, 105), Material = M.Slate})
		elseif kind == "neonpillar" then
			cyl(parent, C.WALL_H - 4, 2.4, face * CFrame.new(0, (C.WALL_H - 4) / 2, 0), {Color = color, Material = M.Neon})
		elseif kind == "bamboo" then
			for i = -1, 1 do
				cyl(parent, 18 + i * 3, 1, face * CFrame.new(i * 1.4, 9 + i * 1.5, i * 0.7), {Color = rgb(110, 170, 70), Material = M.Wood})
			end
		elseif kind == "gear" then
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 11, 11), CFrame = face * CFrame.new(0, 6, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(150, 150, 160), Material = M.Metal})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 3.5, 3.5), CFrame = face * CFrame.new(0, 6, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = color, Material = M.Neon})
		elseif kind == "gold" then
			for _ = 1, 6 do
				local s = rng:NextNumber(1.5, 3.5)
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.one * s, CFrame = face * CFrame.new(rng:NextNumber(-3, 3), s / 2, rng:NextNumber(-2, 2)), Color = rgb(255, 200, 40), Material = M.Foil})
			end
		elseif kind == "rock" then
			part(parent, {Size = Vector3.new(rng:NextNumber(5, 8), rng:NextNumber(4, 7), rng:NextNumber(5, 8)), CFrame = face * CFrame.new(0, 2.5, 0) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 3), rng:NextNumber(0, 1)), Color = color, Material = M.Basalt})
		elseif kind == "planet" then
			local planet = part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7), CFrame = face * CFrame.new(0, 16, 0), Color = color, Material = M.Neon, CanCollide = false})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 12, 12), CFrame = planet.CFrame * CFrame.Angles(0, 0, math.pi / 2 + 0.4), Color = rgb(220, 220, 255), Material = M.Glass, Transparency = 0.4, CanCollide = false})
		elseif kind == "crystal" then
			for i = 0, 2 do
				part(parent, {Size = Vector3.new(1.8, 6 + i * 2, 1.8), CFrame = face * CFrame.new(i * 1.6 - 1.6, 3 + i, 0) * CFrame.Angles(0, 0.78, (i - 1) * 0.3), Color = color, Material = M.Neon, Transparency = 0.2})
			end
		elseif kind == "pricetag" then
			part(parent, {Size = Vector3.new(0.6, 8, 0.6), CFrame = face * CFrame.new(0, 4, 0), Color = rgb(240, 240, 240)})
			local tag = part(parent, {Size = Vector3.new(7, 4.5, 0.4), CFrame = face * CFrame.new(0, 9, 0) * CFrame.Angles(0, 0, 0.12), Color = rgb(255, 225, 60)})
			local tt = Kit.surfaceText(tag, Enum.NormalId.Front, "SALE!", rgb(230, 40, 40), 30)
			tt.TextStrokeTransparency = 1
		elseif kind == "boxpile" then
			for i = 0, 4 do
				local s = rng:NextNumber(2.5, 4)
				part(parent, {Size = Vector3.new(s, s * 0.8, s), CFrame = face * CFrame.new(rng:NextNumber(-3, 3), s * 0.4 + (i >= 3 and 3 or 0), rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0), Color = rgb(200, 160, 110), Material = M.Cardboard})
			end
		elseif kind == "arcade" then
			part(parent, {Size = Vector3.new(4, 8, 3), CFrame = face * CFrame.new(0, 4, 0), Color = color:Lerp(rgb(20, 20, 30), 0.4)})
			part(parent, {Size = Vector3.new(3.2, 2.4, 0.2), CFrame = face * CFrame.new(0, 5.6, -1.55), Color = rgb(60, 220, 255), Material = M.Neon})
			part(parent, {Size = Vector3.new(4.2, 1.2, 3.2), CFrame = face * CFrame.new(0, 8.4, 0), Color = color, Material = M.Neon})
			part(parent, {Size = Vector3.new(3.6, 0.4, 1.4), CFrame = face * CFrame.new(0, 3.9, -2) * CFrame.Angles(-0.3, 0, 0), Color = rgb(30, 30, 40)})
			cyl(parent, 0.8, 0.3, face * CFrame.new(-0.8, 4.5, -2.1), {Color = rgb(30, 30, 30)})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = face * CFrame.new(-0.8, 4.9, -2.1), Color = rgb(255, 50, 50)})
			for bi = 0, 2 do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), CFrame = face * CFrame.new(0.3 + bi * 0.5, 4.2, -2.2), Color = ({rgb(255, 220, 50), rgb(80, 220, 90), rgb(70, 150, 255)})[bi + 1], Material = M.Neon})
			end
		elseif kind == "joystick" then
			part(parent, {Size = Vector3.new(6, 2, 6), CFrame = face * CFrame.new(0, 1, 0), Color = rgb(40, 40, 55)})
			cyl(parent, 6, 1, face * CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, 0.25), {Color = rgb(30, 30, 30)})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = face * CFrame.new(-0.8, 8.2, 0), Color = rgb(255, 50, 60)})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.6, 1.6), CFrame = face * CFrame.new(2, 2.2, -1.5) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(255, 220, 50)})
		elseif kind == "teddy" then
			local fur = rgb(185, 125, 75)
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), CFrame = face * CFrame.new(0, 2.5, 0), Color = fur, Material = M.Fabric})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3.6, 3.6, 3.6), CFrame = face * CFrame.new(0, 6.3, 0), Color = fur, Material = M.Fabric})
			for _, ex in ipairs({-1, 1}) do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = face * CFrame.new(ex * 1.4, 8, 0), Color = fur, Material = M.Fabric})
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = face * CFrame.new(ex * 0.6, 6.7, -1.6), Color = rgb(20, 20, 20)})
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), CFrame = face * CFrame.new(ex * 2.4, 3, -0.5), Color = fur, Material = M.Fabric})
			end
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1, 1), CFrame = face * CFrame.new(0, 5.9, -1.6), Color = rgb(235, 200, 160), Material = M.Fabric})
			part(parent, {Size = Vector3.new(2.6, 0.6, 0.4), CFrame = face * CFrame.new(0, 4.6, -1.7), Color = rgb(230, 40, 60)})
		elseif kind == "bigball" then
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(6, 6, 6), CFrame = face * CFrame.new(0, 3, 0), Color = rgb(255, 80, 80)})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 6.15, 6.15), CFrame = face * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, 0.5), Color = rgb(255, 255, 255)})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 6.2, 6.2), CFrame = face * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi / 2, 0.5), Color = rgb(60, 140, 255)})
		elseif kind == "chest" then
			part(parent, {Size = Vector3.new(6, 3.5, 4), CFrame = face * CFrame.new(0, 1.75, 0), Color = rgb(130, 80, 40), Material = M.WoodPlanks})
			part(parent, {Size = Vector3.new(6.2, 1.6, 4.2), CFrame = face * CFrame.new(0, 4.6, 1) * CFrame.Angles(-0.7, 0, 0), Color = rgb(150, 95, 50), Material = M.WoodPlanks})
			for _, bx in ipairs({-2.2, 2.2}) do
				part(parent, {Size = Vector3.new(0.5, 3.6, 4.1), CFrame = face * CFrame.new(bx, 1.8, 0), Color = rgb(255, 200, 40), Material = M.Metal})
			end
			for _ = 1, 5 do
				part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1, 1), CFrame = face * CFrame.new(rng:NextNumber(-2.5, 2.5), 3.6, rng:NextNumber(-1.5, 1)) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(255, 210, 50), Material = M.Foil})
			end
		elseif kind == "anchor" then
			local iron = rgb(70, 75, 85)
			part(parent, {Size = Vector3.new(1, 10, 1), CFrame = face * CFrame.new(0, 5.5, 0), Color = iron, Material = M.Metal})
			part(parent, {Size = Vector3.new(5, 0.8, 0.8), CFrame = face * CFrame.new(0, 9, 0), Color = iron, Material = M.Metal})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 2.6, 2.6), CFrame = face * CFrame.new(0, 11.2, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = iron, Material = M.Metal})
			for _, ax in ipairs({-1, 1}) do
				part(parent, {Size = Vector3.new(3.6, 0.9, 0.9), CFrame = face * CFrame.new(ax * 1.6, 1.6, 0) * CFrame.Angles(0, 0, ax * 0.6), Color = iron, Material = M.Metal})
			end
		elseif kind == "pumpkin" then
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(6, 4.6, 6), CFrame = face * CFrame.new(0, 2.3, 0), Color = rgb(255, 140, 30)})
			cyl(parent, 1.4, 0.7, face * CFrame.new(0, 5, 0), {Color = rgb(70, 140, 50)})
			for _, ex in ipairs({-1, 1}) do
				part(parent, {Size = Vector3.new(1, 1, 0.3), CFrame = face * CFrame.new(ex * 1.2, 3, -2.9) * CFrame.Angles(0, 0, math.pi / 4), Color = rgb(255, 230, 90), Material = M.Neon})
			end
			part(parent, {Size = Vector3.new(2.6, 0.5, 0.3), CFrame = face * CFrame.new(0, 1.6, -2.9), Color = rgb(255, 230, 90), Material = M.Neon})
		elseif kind == "ghost" then
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = face * CFrame.new(0, 9, 0), Color = rgb(245, 245, 255), Transparency = 0.15, CanCollide = false})
			cyl(parent, 4, 4, face * CFrame.new(0, 7, 0), {Color = rgb(245, 245, 255), Transparency = 0.15, CanCollide = false})
			for _, ex in ipairs({-1, 1}) do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 1, 0.5), CFrame = face * CFrame.new(ex * 0.7, 9.3, -1.8), Color = rgb(20, 20, 30), CanCollide = false})
			end
		elseif kind == "holo" then
			cyl(parent, 1, 5, face * CFrame.new(0, 0.5, 0), {Color = rgb(40, 40, 60), Material = M.Metal})
			cyl(parent, 8, 4.4, face * CFrame.new(0, 5, 0), {Color = color, Material = M.Neon, Transparency = 0.75, CanCollide = false})
			part(parent, {Size = Vector3.new(2, 2, 2), CFrame = face * CFrame.new(0, 5.5, 0) * CFrame.Angles(0.6, 0.6, 0), Color = color, Material = M.Neon, Transparency = 0.2, CanCollide = false})
		elseif kind == "lantern" then
			cyl(parent, 10, 0.5, face * CFrame.new(0, 5, 0), {Color = rgb(60, 40, 30), Material = M.Wood})
			local lan = part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3.8, 3), CFrame = face * CFrame.new(0, 10.4, 0), Color = rgb(235, 50, 40), Material = M.Neon, Transparency = 0.1})
			for _, cy in ipairs({-1.9, 1.9}) do
				cyl(parent, 0.4, 1.8, face * CFrame.new(0, 10.4 + cy, 0), {Color = rgb(30, 30, 30)})
			end
			local l = Instance.new("PointLight")
			l.Color = rgb(255, 120, 80)
			l.Range = 12
			l.Shadows = false
			l.Parent = lan
		elseif kind == "torii" then
			local red = rgb(220, 40, 40)
			for _, tx in ipairs({-3.5, 3.5}) do
				cyl(parent, 12, 1.1, face * CFrame.new(tx, 6, 0), {Color = red})
			end
			part(parent, {Size = Vector3.new(11, 1, 1.4), CFrame = face * CFrame.new(0, 12.4, 0), Color = rgb(30, 30, 30)})
			part(parent, {Size = Vector3.new(9, 0.8, 1), CFrame = face * CFrame.new(0, 10.4, 0), Color = red})
		elseif kind == "robot" then
			local steel = rgb(170, 180, 195)
			part(parent, {Size = Vector3.new(4, 5, 3), CFrame = face * CFrame.new(0, 4, 0), Color = steel, Material = M.Metal})
			part(parent, {Size = Vector3.new(3, 2.4, 2.6), CFrame = face * CFrame.new(0, 7.8, 0), Color = steel, Material = M.Metal})
			for _, ex in ipairs({-1, 1}) do
				part(parent, {Size = Vector3.new(0.7, 0.5, 0.2), CFrame = face * CFrame.new(ex * 0.7, 8, -1.35), Color = color, Material = M.Neon})
				part(parent, {Size = Vector3.new(1, 3.6, 1), CFrame = face * CFrame.new(ex * 2.6, 4.4, 0), Color = steel:Lerp(rgb(0, 0, 0), 0.2), Material = M.Metal})
				part(parent, {Size = Vector3.new(1.2, 1.6, 1.2), CFrame = face * CFrame.new(ex * 1, 0.8, 0), Color = steel:Lerp(rgb(0, 0, 0), 0.3), Material = M.Metal})
			end
			cyl(parent, 1.4, 0.2, face * CFrame.new(0, 9.7, 0), {Color = rgb(60, 60, 60)})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = face * CFrame.new(0, 10.5, 0), Color = rgb(255, 60, 60), Material = M.Neon})
		elseif kind == "egg" then
			for i = 0, 5 do
				part(parent, {Size = Vector3.new(4, 0.8, 0.8), CFrame = face * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(1.6, 0, 0), Color = rgb(120, 85, 50), Material = M.Wood})
			end
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3.6, 5, 3.6), CFrame = face * CFrame.new(0, 3.4, 0), Color = color, Material = M.Glass, Reflectance = 0.2})
			for _ = 1, 5 do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = face * CFrame.new(0, 3.4, 0) * CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(0, 6), 0) * CFrame.new(0, 0, -1.65), Color = rgb(255, 230, 120), Material = M.Neon, CanCollide = false})
			end
		elseif kind == "rocket" then
			cyl(parent, 10, 3, face * CFrame.new(0, 6, 0), {Color = rgb(240, 240, 250)})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3, 4, 3), CFrame = face * CFrame.new(0, 11.2, 0), Color = rgb(235, 50, 60)})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.4, 1.4), CFrame = face * CFrame.new(0, 8, -1.5) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(120, 200, 255), Material = M.Neon})
			for i = 0, 2 do
				Kit.wedge(parent, {Size = Vector3.new(0.4, 3, 2.4), CFrame = face * CFrame.new(0, 2, 0) * CFrame.Angles(0, i * math.pi * 2 / 3, 0) * CFrame.new(0, 0, -2.2), Color = rgb(235, 50, 60)})
			end
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 1.6, 2.4), CFrame = face * CFrame.new(0, 0.6, 0), Color = rgb(255, 170, 40), Material = M.Neon, CanCollide = false})
		elseif kind == "candelabra" then
			cyl(parent, 9, 0.6, face * CFrame.new(0, 4.5, 0), {Color = Kit.GOLD, Material = M.Metal})
			cyl(parent, 0.6, 3, face * CFrame.new(0, 0.3, 0), {Color = Kit.GOLD, Material = M.Metal})
			part(parent, {Size = Vector3.new(6, 0.5, 0.5), CFrame = face * CFrame.new(0, 8.6, 0), Color = Kit.GOLD, Material = M.Metal})
			for i = -1, 1 do
				cyl(parent, 2, 0.6, face * CFrame.new(i * 2.6, 9.9, 0), {Color = rgb(245, 240, 225)})
				local flame = part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.9, 0.5), CFrame = face * CFrame.new(i * 2.6, 11.3, 0), Color = rgb(255, 200, 90), Material = M.Neon, CanCollide = false})
				if i == 0 then
					local l = Instance.new("PointLight")
					l.Color = rgb(255, 170, 90)
					l.Range = 14
					l.Shadows = false
					l.Parent = flame
				end
			end
		elseif kind == "cannon" then
			cyl(parent, 1, 5, face * CFrame.new(0, 0.5, 0), {Color = rgb(90, 60, 35), Material = M.Wood})
			for _, wx in ipairs({-2.2, 2.2}) do
				part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 3.4, 3.4), CFrame = face * CFrame.new(wx, 1.7, 0), Color = rgb(70, 45, 25), Material = M.Wood})
			end
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 2.2, 2.2), CFrame = face * CFrame.new(0, 2.6, -1) * CFrame.Angles(0, math.pi / 2, 0.3), Color = rgb(45, 45, 50), Material = M.Metal})
			for k = 0, 2 do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = face * CFrame.new(2.8 + (k % 2) * 1.2, 0.65 + math.floor(k / 2) * 1, 2), Color = rgb(30, 30, 35), Material = M.Metal})
			end
		elseif kind == "blossom" then
			cyl(parent, 12, 1.4, face * CFrame.new(0, 6, 0), {Color = rgb(80, 50, 40), Material = M.Wood})
			part(parent, {Size = Vector3.new(0.9, 6, 0.9), CFrame = face * CFrame.new(1.6, 11, 0) * CFrame.Angles(0, 0, -0.6), Color = rgb(80, 50, 40), Material = M.Wood})
			for _ = 1, 6 do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(4, 6.5), CFrame = face * CFrame.new(rng:NextNumber(-3.5, 4), rng:NextNumber(12, 15.5), rng:NextNumber(-2.5, 2.5)), Color = rgb(255, rng:NextInteger(170, 200), rng:NextInteger(200, 220)), Material = M.Grass, CanCollide = false, CastShadow = false})
			end
		elseif kind == "brazier" then
			cyl(parent, 5, 1.2, face * CFrame.new(0, 2.5, 0), {Color = rgb(50, 40, 40), Material = M.Metal})
			local bowl = part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 6, 6), CFrame = face * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(70, 50, 40), Material = M.Metal})
			local fire = Instance.new("Fire")
			fire.Size = 7
			fire.Heat = 10
			fire.Color = rgb(255, 140, 30)
			fire.SecondaryColor = rgb(200, 40, 0)
			fire.Parent = bowl
			local l = Instance.new("PointLight")
			l.Color = rgb(255, 140, 60)
			l.Range = 18
			l.Shadows = false
			l.Parent = bowl
		elseif kind == "column" then
			cyl(parent, 1.2, 6, face * CFrame.new(0, 0.6, 0), {Color = rgb(240, 240, 235), Material = M.Marble})
			cyl(parent, 20, 3.6, face * CFrame.new(0, 11, 0), {Color = rgb(245, 245, 240), Material = M.Marble})
			for k = 0, 7 do
				part(parent, {Size = Vector3.new(0.5, 19.6, 0.5), CFrame = face * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.new(1.75, 11, 0), Color = rgb(225, 225, 220), Material = M.Marble})
			end
			part(parent, {Size = Vector3.new(6.4, 1.6, 6.4), CFrame = face * CFrame.new(0, 21.8, 0), Color = color, Material = M.Metal})
		elseif kind == "urn" then
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(4.2, 5, 4.2), CFrame = face * CFrame.new(0, 3, 0), Color = rgb(200, 110, 60), Material = M.Slate})
			cyl(parent, 1.6, 2.4, face * CFrame.new(0, 6.1, 0), {Color = rgb(200, 110, 60), Material = M.Slate})
			cyl(parent, 0.5, 3.2, face * CFrame.new(0, 7, 0), {Color = color, Material = M.Metal})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 4.3, 4.3), CFrame = face * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(30, 30, 30), Material = M.Slate})
		elseif kind == "coral" then
			local colors = {rgb(255, 110, 120), rgb(255, 160, 90), rgb(200, 90, 220), rgb(255, 210, 90)}
			for k = 1, 5 do
				local h = rng:NextNumber(3, 8)
				local c = colors[(k % #colors) + 1]
				local base = face * CFrame.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4))
				cyl(parent, h, 0.9, base * CFrame.new(0, h / 2, 0), {Color = c, Material = M.Pebble, CanCollide = false})
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = base * CFrame.new(0, h, 0), Color = c, Material = M.Pebble, CanCollide = false})
			end
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(6, 2.4, 5), CFrame = face * CFrame.new(0, 0.6, 0), Color = rgb(150, 130, 120), Material = M.Rock})
		elseif kind == "shell" then
			for k = 0, 6 do
				part(parent, {Size = Vector3.new(1.1, 0.6, 5), CFrame = face * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, (k - 3) * 0.32, 0) * CFrame.new(0, 0, -2.3) * CFrame.Angles(-0.25, 0, 0), Color = rgb(255, 225, 210):Lerp(rgb(255, 170, 160), k / 6), Material = M.SmoothPlastic})
			end
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = face * CFrame.new(0, 1.4, -1.2), Color = rgb(250, 250, 255), Material = M.Glass, Reflectance = 0.4})
		elseif kind == "obelisk" then
			part(parent, {Size = Vector3.new(5, 1.4, 5), CFrame = face * CFrame.new(0, 0.7, 0), Color = rgb(190, 150, 90), Material = M.Sandstone})
			part(parent, {Size = Vector3.new(3, 20, 3), CFrame = face * CFrame.new(0, 11.4, 0), Color = rgb(215, 180, 120), Material = M.Sandstone})
			for _, sx in ipairs({-1, 1}) do
				Kit.wedge(parent, {Size = Vector3.new(3, 3, 1.5), CFrame = face * CFrame.new(0, 22.9, sx * 0.75) * CFrame.Angles(0, sx > 0 and math.pi or 0, 0), Color = Kit.GOLD, Material = M.Metal})
			end
			for y = 4, 18, 3.5 do
				part(parent, {Size = Vector3.new(1.4, 1.4, 0.2), CFrame = face * CFrame.new(0, y, -1.55), Color = rgb(40, 70, 180)})
			end
		elseif kind == "statue" then
			-- a falcon-headed sun god on a plinth
			part(parent, {Size = Vector3.new(6, 3, 6), CFrame = face * CFrame.new(0, 1.5, 0), Color = rgb(190, 150, 90), Material = M.Sandstone})
			part(parent, {Size = Vector3.new(3.4, 7, 2.2), CFrame = face * CFrame.new(0, 6.5, 0), Color = rgb(40, 70, 180), Material = M.Sandstone})
			part(parent, {Size = Vector3.new(2.4, 2.4, 2.4), CFrame = face * CFrame.new(0, 11.2, 0), Color = rgb(215, 180, 120), Material = M.Sandstone})
			Kit.wedge(parent, {Size = Vector3.new(1, 1.2, 1.6), CFrame = face * CFrame.new(0, 10.8, -1.9) * CFrame.Angles(0, math.pi, 0), Color = rgb(60, 50, 40)})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 4, 4), CFrame = face * CFrame.new(0, 14.2, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(255, 150, 40), Material = M.Neon, CanCollide = false})
		elseif kind == "lollipop" then
			cyl(parent, 12, 0.6, face * CFrame.new(0, 6, 0), {Color = rgb(250, 250, 250)})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 7, 7), CFrame = face * CFrame.new(0, 14, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = color, Material = M.SmoothPlastic})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 4.4, 4.4), CFrame = face * CFrame.new(0, 14, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(255, 255, 255), Material = M.SmoothPlastic})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 2, 2), CFrame = face * CFrame.new(0, 14, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = color, Material = M.SmoothPlastic})
		elseif kind == "candycane" then
			for k = 0, 5 do
				cyl(parent, 2, 1.1, face * CFrame.new(0, 1 + k * 2, 0), {Color = k % 2 == 0 and rgb(230, 30, 50) or rgb(255, 255, 255)})
			end
			for k = 0, 4 do
				local a = k / 4 * math.pi
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = face * CFrame.new(-1.6 + math.cos(a) * 1.6, 12 + math.sin(a) * 1.6, 0), Color = k % 2 == 0 and rgb(230, 30, 50) or rgb(255, 255, 255)})
			end
		elseif kind == "gumdrop" then
			local colors = {rgb(255, 80, 120), rgb(120, 220, 90), rgb(255, 200, 60), rgb(120, 160, 255)}
			for k = 0, 2 do
				local c = colors[(k + rng:NextInteger(0, 3)) % #colors + 1]
				local at = face * CFrame.new((k - 1) * 3.4, 0, rng:NextNumber(-1, 1))
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3.4, 3.6, 3.4), CFrame = at * CFrame.new(0, 1.6, 0), Color = c, Material = M.Glass, Transparency = 0.1})
				cyl(parent, 1, 3.4, at * CFrame.new(0, 0.5, 0), {Color = c, Material = M.Glass, Transparency = 0.1})
			end
		elseif kind == "pipe" then
			local copper = rgb(190, 110, 60)
			cyl(parent, 16, 2.2, face * CFrame.new(0, 8, 0), {Color = copper, Material = M.Metal})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 2.2, 2.2), CFrame = face * CFrame.new(0, 16, -3) * CFrame.Angles(0, math.pi / 2, 0), Color = copper, Material = M.Metal})
			for _, y in ipairs({3, 9, 15}) do
				cyl(parent, 0.6, 2.8, face * CFrame.new(0, y, 0), {Color = rgb(90, 60, 40), Material = M.Metal})
			end
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 3, 3), CFrame = face * CFrame.new(1.4, 7, 0), Color = rgb(200, 40, 40), Material = M.Metal})
		elseif kind == "snowman" then
			for k, d in ipairs({5.5, 4.2, 3}) do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.one * d, CFrame = face * CFrame.new(0, ({2.6, 6.8, 10})[k], 0), Color = rgb(250, 252, 255), Material = M.Snow})
			end
			Kit.wedge(parent, {Size = Vector3.new(0.6, 0.6, 1.8), CFrame = face * CFrame.new(0, 10, -2.2) * CFrame.Angles(0, math.pi, 0), Color = rgb(255, 130, 30)})
			cyl(parent, 2.2, 2.4, face * CFrame.new(0, 12.4, 0), {Color = rgb(30, 30, 35)})
			cyl(parent, 0.3, 3.6, face * CFrame.new(0, 11.4, 0), {Color = rgb(30, 30, 35)})
			part(parent, {Size = Vector3.new(4.6, 0.9, 4.6), CFrame = face * CFrame.new(0, 8.4, 0), Color = color, Material = M.Fabric})
		elseif kind == "pine" then
			cyl(parent, 4, 1.2, face * CFrame.new(0, 2, 0), {Color = rgb(90, 60, 40), Material = M.Wood})
			for k = 0, 3 do
				local s = 9 - k * 2
				cyl(parent, 3, s, face * CFrame.new(0, 5 + k * 3, 0), {Color = rgb(40, 110, 70), Material = M.Grass})
				cyl(parent, 0.6, s * 0.92, face * CFrame.new(0, 6.6 + k * 3, 0), {Color = rgb(250, 252, 255), Material = M.Snow, CanCollide = false})
			end
		elseif kind == "icicle" then
			for k = 1, 4 do
				local h = rng:NextNumber(5, 11)
				part(parent, {Size = Vector3.new(1.6, h, 1.6), CFrame = face * CFrame.new(rng:NextNumber(-2, 2), h / 2, rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color = rgb(190, 235, 255), Material = M.Ice, Transparency = 0.15})
			end
		elseif kind == "cactus" then
			local green = rgb(70, 150, 70)
			cyl(parent, 11, 2.2, face * CFrame.new(0, 5.5, 0), {Color = green, Material = M.Grass})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = face * CFrame.new(0, 11, 0), Color = green, Material = M.Grass})
			for _, sx in ipairs({-1, 1}) do
				part(parent, {Size = Vector3.new(2.6, 1.6, 1.6), CFrame = face * CFrame.new(sx * 1.8, 5 + sx, 0), Color = green, Material = M.Grass})
				cyl(parent, 4, 1.6, face * CFrame.new(sx * 2.8, 7 + sx, 0), {Color = green, Material = M.Grass})
			end
		elseif kind == "wagonwheel" then
			local wheel = face * CFrame.new(0, 4.2, 0) * CFrame.Angles(0, 0, 0.12)
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 8.4, 8.4), CFrame = wheel * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(110, 70, 40), Material = M.Wood})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 7, 7), CFrame = wheel * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(170, 130, 90), Material = M.Wood})
			for k = 0, 3 do
				part(parent, {Size = Vector3.new(0.5, 7, 0.75), CFrame = wheel * CFrame.Angles(0, 0, k * math.pi / 4), Color = rgb(110, 70, 40), Material = M.Wood})
			end
		elseif kind == "minecart" then
			for _, sx in ipairs({-1, 1}) do
				part(parent, {Size = Vector3.new(0.4, 0.4, 14), CFrame = face * CFrame.new(sx * 2, 0.2, 0), Color = rgb(90, 90, 95), Material = M.Metal})
				for wz = -2, 2, 4 do
					part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.6, 1.6), CFrame = face * CFrame.new(sx * 2, 0.9, wz), Color = rgb(40, 40, 45), Material = M.Metal})
				end
			end
			part(parent, {Size = Vector3.new(4.4, 3, 6.4), CFrame = face * CFrame.new(0, 2.8, 0), Color = rgb(120, 80, 50), Material = M.WoodPlanks})
			for _ = 1, 5 do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(1, 1.8), CFrame = face * CFrame.new(rng:NextNumber(-1.4, 1.4), 4.4, rng:NextNumber(-2.4, 2.4)), Color = rgb(255, 200, 40), Material = M.Foil})
			end
		elseif kind == "fern" then
			for k = 0, 6 do
				part(parent, {Size = Vector3.new(1.4, 0.3, 7), CFrame = face * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, k * math.pi * 2 / 7, 0) * CFrame.new(0, 0, -3) * CFrame.Angles(0.5, 0, 0), Color = rgb(50, rng:NextInteger(140, 170), 60), Material = M.Grass, CanCollide = false})
			end
		elseif kind == "tiki" then
			local wood = rgb(140, 90, 50)
			part(parent, {Size = Vector3.new(4, 13, 4), CFrame = face * CFrame.new(0, 6.5, 0), Color = wood, Material = M.Wood})
			for _, y in ipairs({10, 5}) do
				for _, ex in ipairs({-0.9, 0.9}) do
					part(parent, {Size = Vector3.new(1, 1, 0.3), CFrame = face * CFrame.new(ex, y + 0.6, -2.05), Color = rgb(255, 230, 120), Material = M.Neon})
				end
				part(parent, {Size = Vector3.new(2.6, 0.7, 0.3), CFrame = face * CFrame.new(0, y - 1, -2.05), Color = rgb(40, 20, 10)})
			end
			part(parent, {Size = Vector3.new(6, 1, 1), CFrame = face * CFrame.new(0, 13.4, 0), Color = color, Material = M.Wood})
		elseif kind == "idol" then
			part(parent, {Size = Vector3.new(4, 4, 4), CFrame = face * CFrame.new(0, 2, 0), Color = rgb(150, 140, 110), Material = M.Limestone})
			local idol = part(parent, {Size = Vector3.new(1.8, 2.6, 1.6), CFrame = face * CFrame.new(0, 5.3, 0), Color = rgb(255, 200, 40), Material = M.Foil})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), CFrame = face * CFrame.new(0, 7.3, 0), Color = rgb(255, 200, 40), Material = M.Foil})
			local glow = Instance.new("PointLight")
			glow.Color = rgb(255, 210, 80)
			glow.Range = 10
			glow.Shadows = false
			glow.Parent = idol
		elseif kind == "torch" then
			cyl(parent, 10, 0.8, face * CFrame.new(0, 5, 0), {Color = rgb(90, 60, 35), Material = M.Wood})
			local cup = part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 2.4, 2.4), CFrame = face * CFrame.new(0, 10.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(60, 50, 40), Material = M.Metal})
			local fire = Instance.new("Fire")
			fire.Size = 4
			fire.Heat = 8
			fire.Parent = cup
		elseif kind == "balloon" then
			local colors = {rgb(255, 70, 90), rgb(255, 200, 50), rgb(80, 170, 255), rgb(120, 220, 100), rgb(220, 110, 255)}
			for k = 1, 6 do
				local pos = Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(12, 17), rng:NextNumber(-2.5, 2.5))
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3.6, 3), CFrame = face * CFrame.new(pos), Color = colors[k % #colors + 1], Material = M.SmoothPlastic, CanCollide = false})
				part(parent, {Size = Vector3.new(0.1, pos.Y - 1, 0.1), CFrame = face * CFrame.new(pos.X * 0.5, (pos.Y - 1) / 2, pos.Z * 0.5), Color = rgb(255, 255, 255), CanCollide = false})
			end
			part(parent, {Size = Vector3.new(2, 1.2, 2), CFrame = face * CFrame.new(0, 0.6, 0), Color = rgb(120, 120, 130), Material = M.Metal})
		elseif kind == "ticketbooth" then
			part(parent, {Size = Vector3.new(6, 7, 5), CFrame = face * CFrame.new(0, 3.5, 0), Color = rgb(220, 40, 60), Material = M.WoodPlanks})
			part(parent, {Size = Vector3.new(4, 3, 0.2), CFrame = face * CFrame.new(0, 4.6, -2.55), Color = rgb(30, 30, 40)})
			for k = 0, 5 do
				part(parent, {Size = Vector3.new(1, 0.4, 6), CFrame = face * CFrame.new(-2.5 + k, 7.6, -0.4) * CFrame.Angles(-0.25, 0, 0), Color = k % 2 == 0 and rgb(255, 255, 255) or rgb(255, 210, 60)})
			end
			local sign = part(parent, {Size = Vector3.new(5, 1.6, 0.3), CFrame = face * CFrame.new(0, 9, -1), Color = rgb(255, 220, 60)})
			Kit.surfaceText(sign, Enum.NormalId.Front, "TICKETS", rgb(200, 30, 40), 20).TextStrokeTransparency = 1
		elseif kind == "drum" then
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 9, 9), CFrame = face * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(220, 40, 60), Material = M.SmoothPlastic})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 9.4, 9.4), CFrame = face * CFrame.new(0, 4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Kit.GOLD, Material = M.Metal})
			for k = 0, 7 do
				part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = face * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.new(4.4, 2, 0), Color = rgb(255, 255, 255), Material = M.SmoothPlastic})
			end
		elseif kind == "globe" then
			cyl(parent, 5, 1, face * CFrame.new(0, 2.5, 0), {Color = rgb(110, 60, 35), Material = M.Wood})
			part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(4.4, 4.4, 4.4), CFrame = face * CFrame.new(0, 7, 0), Color = rgb(70, 140, 210), Material = M.SmoothPlastic})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5.2, 5.2), CFrame = face * CFrame.new(0, 7, 0) * CFrame.Angles(0, math.pi / 2, 0.4), Color = Kit.GOLD, Material = M.Metal})
			for _ = 1, 4 do
				part(parent, {Size = Vector3.new(1.4, 0.9, 0.4), CFrame = face * CFrame.new(0, 7, 0) * CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(0, 6), 0) * CFrame.new(0, 0, -2.05), Color = rgb(110, 180, 90), CanCollide = false})
			end
		elseif kind == "telescope" then
			for k = 0, 2 do
				part(parent, {Size = Vector3.new(0.4, 6, 0.4), CFrame = face * CFrame.Angles(0, k * math.pi * 2 / 3, 0) * CFrame.new(0, 3, -1) * CFrame.Angles(0.3, 0, 0), Color = rgb(110, 60, 35), Material = M.Wood})
			end
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 1.4, 1.4), CFrame = face * CFrame.new(0, 6.6, 0) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0.5), Color = Kit.GOLD, Material = M.Metal})
		elseif kind == "prism" then
			local colors = {rgb(255, 90, 120), rgb(255, 200, 70), rgb(90, 230, 140), rgb(90, 170, 255), rgb(200, 110, 255)}
			for k = 1, 5 do
				part(parent, {Size = Vector3.new(1.4, 9 + k, 1.4), CFrame = face * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(1.8, (9 + k) / 2, 0) * CFrame.Angles(0, 0.78, 0.2), Color = colors[k], Material = M.Glass, Transparency = 0.25})
			end
			local core = part(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = face * CFrame.new(0, 6, 0), Color = rgb(255, 255, 255), Material = M.Neon, CanCollide = false})
			local l = Instance.new("PointLight")
			l.Color = rgb(255, 210, 250)
			l.Range = 14
			l.Shadows = false
			l.Parent = core
		elseif kind == "clock" then
			cyl(parent, 14, 1, face * CFrame.new(0, 7, 0), {Color = rgb(60, 70, 90), Material = M.Metal})
			local dial = face * CFrame.new(0, 15, 0)
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 7, 7), CFrame = dial * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(240, 240, 230), Material = M.SmoothPlastic})
			part(parent, {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 7.6, 7.6), CFrame = dial * CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.pi / 2, 0), Color = color, Material = M.Neon})
			part(parent, {Size = Vector3.new(0.3, 2.6, 0.2), CFrame = dial * CFrame.new(0, 1.1, -0.45), Color = rgb(30, 30, 35), CanCollide = false})
			part(parent, {Size = Vector3.new(1.8, 0.3, 0.2), CFrame = dial * CFrame.new(0.8, 0, -0.45), Color = rgb(30, 30, 35), CanCollide = false})
		end
	end

	-- Each area's emblem (index = area number), shown on the outside of its walls
	local deco = {Name = "WallDecor", CanCollide = false, CanQuery = false, CastShadow = false}
	local function decoPart(parent, props)
		for k, v in pairs(deco) do
			if props[k] == nil then
				props[k] = v
			end
		end
		return part(parent, props)
	end
	-- A spot on the inside face of a wall (half = the level's half-width), facing into the hallway
	-- (local -Z points into the room)
	local function wallCF(side, y, z, half)
		local pos = Vector3.new(side * (half - 0.2), y, z)
		return CFrame.lookAt(pos, pos - Vector3.new(side, 0, 0))
	end
	local function wallGui(p, ppsd)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = ppsd
		-- wall art takes the level's light (VaultMood): a poster must not glow like a lamp in the midnight crypt.
		-- Signs (level names, recommended speed) use their own full-bright guis and stay readable
		sg.LightInfluence = 0.85
		sg.MaxDistance = 260
		sg.Parent = p
		return sg
	end
	local function guiLabel(parent, pos, size, text, color)
		local t = Instance.new("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position, t.Size = pos, size
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = color or Color3.new(1, 1, 1)
		t.Text = text
		t.Parent = parent
		return t
	end

	local function decoWedge(parent, props)
		for k, v in pairs(deco) do
			if props[k] == nil then
				props[k] = v
			end
		end
		return Kit.wedge(parent, props)
	end
	-- A framed picture of one of this level's games: a deep stepped frame round the game's real cover art, with a brass picture
	-- light over it. The art itself is drawn by each player's own game when they're near it (VaultArt), so the walls of
	-- the whole vault don't cost every player tens of thousands of objects.
	local function painting(parent, cf, gameName, T)
		local w, h = 15, 20.4
		local wood, inner = T.Trim:Lerp(DARK, 0.42), T.Trim
		local function bar(x, y, sx, sy, z, depth, color, mat)
			decoPart(parent, {Name = "PaintingFrame", Size = Vector3.new(sx, sy, depth), CFrame = cf * CFrame.new(x, y, -z), Color = color, Material = mat})
		end
		decoPart(parent, {Name = "PaintingShadow", Size = Vector3.new(w + 4.4, h + 4.4, 0.2), CFrame = cf * CFrame.new(0.15, -0.25, -0.1), Color = T.WallColor:Lerp(DARK, 0.55)})
		-- outer moulding, a recess, then a thin gilt slip against the picture
		for _, s in ipairs({-1, 1}) do
			bar(0, s * (h / 2 + 1.25), w + 3.8, 1.3, 0.6, 1, wood, M.Wood)
			bar(s * (w / 2 + 1.25), 0, 1.3, h + 1.2, 0.6, 1, wood, M.Wood)
			bar(0, s * (h / 2 + 0.3), w + 1, 0.6, 0.45, 0.7, inner, M.Metal)
			bar(s * (w / 2 + 0.3), 0, 0.6, h, 0.45, 0.7, inner, M.Metal)
		end
		for _, x in ipairs({-1, 1}) do
			for _, y in ipairs({-1, 1}) do
				decoPart(parent, {Name = "PaintingCorner", Size = Vector3.new(1.7, 1.7, 0.5), CFrame = cf * CFrame.new(x * (w / 2 + 1.25), y * (h / 2 + 1.25), -1.2) * CFrame.Angles(0, 0, math.pi / 4), Color = inner, Material = M.Metal})
			end
		end
		local canvas = decoPart(parent, {Name = "WallPoster", Size = Vector3.new(w, h, 0.2), CFrame = cf * CFrame.new(0, 0, -0.4), Color = T.WallColor:Lerp(DARK, 0.65)})
		canvas:SetAttribute("Game", gameName)
		canvas:AddTag("WallPoster")
		-- the picture light: an arm off the frame and a warm bar over the art
		for _, s in ipairs({-1, 1}) do
			decoPart(parent, {Name = "PictureLightArm", Size = Vector3.new(0.3, 0.3, 2.2), CFrame = cf * CFrame.new(s * 3, h / 2 + 2, -1.6), Color = rgb(178, 136, 64), Material = M.Metal})
		end
		decoPart(parent, {Name = "PictureLight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 0.8, 0.8), CFrame = cf * CFrame.new(0, h / 2 + 2, -2.7), Color = rgb(178, 136, 64), Material = M.Metal})
		decoPart(parent, {Name = "PictureLightGlow", Size = Vector3.new(8.4, 0.2, 0.5), CFrame = cf * CFrame.new(0, h / 2 + 1.6, -2.7), Color = rgb(255, 232, 180), Material = M.Neon})
		-- a small plaque under the picture
		decoPart(parent, {Name = "PaintingPlaque", Size = Vector3.new(6, 0.8, 0.3), CFrame = cf * CFrame.new(0, -h / 2 - 2.5, -0.5), Color = inner, Material = M.Metal})
	end

	-- Gothic levels (the Haunted Crypt, the Vampire Vault): instead of pictures, the walls are lined with recessed stone
	-- niches under pointed arches, each with a ledge, an urn and one candle burning in the level's light. They stand
	-- where the posters and wall pieces would (0.13..0.87 of the length), between the pilasters.
	local function buildNiches(parent, L, z0, half)
		local T = L.Theme
		local stone = T.Trim
		local shadow = T.WallColor:Lerp(DARK, 0.6)
		local flame = T.Accent:Lerp(Color3.new(1, 1, 1), 0.35)
		for _, side in ipairs({-1, 1}) do
			for k, f in ipairs({0.13, 0.26, 0.38, 0.5, 0.62, 0.74, 0.87}) do
				local cf = wallCF(side, 24, z0 + L.Len * f, half)
				local function at(x, y, z)
					return cf * CFrame.new(x, y, z)
				end
				decoPart(parent, {Name = "NicheBack", Size = Vector3.new(10, 22, 0.3), CFrame = at(0, 0, -0.2), Color = shadow, Material = M.Slate})
				for _, sx in ipairs({-1, 1}) do
					decoPart(parent, {Name = "NicheColumn", Size = Vector3.new(1.4, 22, 1.4), CFrame = at(sx * 5.7, 0, -0.75), Color = stone, Material = M.Granite})
					-- the two halves of the pointed arch meet over the middle
					decoPart(parent, {Name = "NicheArch", Size = Vector3.new(1.4, 8.3, 1.4), CFrame = at(sx * 2.85, 14, -0.75) * CFrame.Angles(0, 0, sx * 0.76), Color = stone, Material = M.Granite})
				end
				decoPart(parent, {Name = "NicheKeystone", Size = Vector3.new(1.6, 1.8, 1.8), CFrame = at(0, 17.2, -0.8), Color = stone:Lerp(Color3.new(1, 1, 1), 0.15), Material = M.Granite})
				decoPart(parent, {Name = "NicheLedge", Size = Vector3.new(8, 0.6, 1.8), CFrame = at(0, -6, -1), Color = stone, Material = M.Granite})
				if k % 2 == 1 then
					-- an urn on the ledge
					decoPart(parent, {Name = "NicheUrn", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.6, 2.2), CFrame = at(1.6, -4.4, -1.1), Color = shadow:Lerp(stone, 0.5), Material = M.Slate})
					decoPart(parent, {Name = "NicheUrn", Size = Vector3.new(1.2, 0.5, 1.2), CFrame = at(1.6, -3, -1.1), Color = stone, Material = M.Granite})
				end
				-- one candle, and its light
				decoPart(parent, {Name = "NicheCandle", Size = Vector3.new(0.5, 1.6, 0.5), CFrame = at(-1.6, -4.9, -1.2), Color = rgb(225, 215, 190), Material = M.SmoothPlastic})
				local wick = decoPart(parent, {Name = "NicheFlame", Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.55, 0.35), CFrame = at(-1.6, -3.85, -1.2), Color = flame, Material = M.Neon})
				local light = Instance.new("PointLight")
				light.Color = flame
				light.Range = 14
				light.Brightness = 0.9
				light.Shadows = false
				light.Parent = wick
			end
		end
	end

	-- Posters of the level's games and themed pieces on both walls, and a frieze of the area's pictures up top
	local function buildWallArt(parent, L, z0, half)
		local zi = L.ZoneIndex
		local T = L.Theme
		if T.Gothic then
			buildNiches(parent, L, z0, half)
			return
		end
		local n = #L.Games
		local gi = 0
		for si, side in ipairs({-1, 1}) do
			-- pictures sit between the pilasters, out of the way of the shelves (which stand on the floor below)
			for pi, f in ipairs({0.26, 0.5, 0.74}) do
				gi += 1
				painting(parent, wallCF(side, 27, z0 + L.Len * f, half), L.Games[(gi - 1) % n + 1].Name, T)
			end
			-- the sculptures take turns, offset by level and side, so facing walls and neighbouring levels differ
			for k, f in ipairs({0.13, 0.38, 0.62, 0.87}) do
				VaultDecor.piece(decoPart, decoWedge, parent, wallCF(side, 27, z0 + L.Len * f, half), zi, k + si + L.Index, T)
			end
			-- the frieze: a moulded band with inlaid lozenges and studs, in place of the old row of pictures
			local frieze = wallCF(side, 48, z0 + L.Len / 2, half)
			local bandLen = L.Len - 14
			decoPart(parent, {Name = "Frieze", Size = Vector3.new(bandLen, 4.4, 0.4), CFrame = frieze * CFrame.new(0, 0, -0.35), Color = T.WallColor:Lerp(DARK, 0.28)})
			for _, y in ipairs({-2.5, 2.5}) do
				decoPart(parent, {Name = "FriezeMoulding", Size = Vector3.new(bandLen + 1, 0.7, 0.8), CFrame = frieze * CFrame.new(0, y, -0.55), Color = T.Trim, Material = M.SmoothPlastic})
			end
			local count = math.floor(bandLen / 13)
			for i = 0, count - 1 do
				local x = -bandLen / 2 + (i + 0.5) * bandLen / count
				decoPart(parent, {Name = "FriezeInlay", Size = Vector3.new(2.3, 2.3, 0.5), CFrame = frieze * CFrame.new(x, 0, -0.65) * CFrame.Angles(0, 0, math.pi / 4), Color = T.Accent, Material = M.SmoothPlastic})
				decoPart(parent, {Name = "FriezeStud", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = frieze * CFrame.new(x, 0, -0.95), Color = T.Trim, Material = M.Metal})
				decoPart(parent, {Name = "FriezeStud", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, CFrame = frieze * CFrame.new(x + bandLen / count / 2, 0, -0.65), Color = T.Trim, Material = M.Metal})
			end
		end
	end

	-- A floor-standing shelf of game boxes against a wall
	local function buildShelf(parent, side, z, colors, half, wood)
		local wallX = side * (half - 0.3)
		local shelfX = side * (half - 2.4)
		local lightWood = wood:Lerp(Color3.new(1, 1, 1), 0.2)
		-- One solid invisible block so fast runners can't slip in between the shelves
		part(parent, {Name = "ShelfCollider", Size = Vector3.new(5.2, 16, 19), CFrame = CFrame.new(side * (half - 2.6), 8, z), Transparency = 1, CanCollide = true})
		part(parent, {Size = Vector3.new(0.6, 14, 18), CFrame = CFrame.new(wallX, 7, z), Color = wood, Material = M.Wood, CanCollide = false})
		for _, dz in ipairs({-9, 9}) do
			part(parent, {Size = Vector3.new(4, 14, 0.4), CFrame = CFrame.new(shelfX, 7, z + dz), Color = wood, Material = M.Wood, CanCollide = false})
		end
		for row = 0, 3 do
			local y = 1.5 + row * 3.4
			part(parent, {Size = Vector3.new(3.8, 0.3, 18), CFrame = CFrame.new(shelfX, y, z), Color = lightWood, Material = M.WoodPlanks, CanCollide = false})
			for b = 0, 4 do
				part(parent, {Size = Vector3.new(1.6, 2.4, 1.2), CFrame = CFrame.new(shelfX, y + 1.35, z - 6.4 + b * 3.2) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0), Color = colors[rng:NextInteger(1, #colors)], CanCollide = false})
			end
		end
	end

	------------------------------------------------------------------
	-- THEMED WALL FEATURES: the details that give each level its own look (Theme flags in Config)
	------------------------------------------------------------------
	local function wallFeatures(decor, L, z0, half)
		local T, len = L.Theme, L.Len
		local zMid = z0 + len / 2
		for _, sx in ipairs({-1, 1}) do
			local face = sx * (half - 0.1) -- x of the wall's inside face
			if T.Pixel then
				-- 8-bit squares scattered over the upper wall
				local pal = {rgb(255, 80, 80), rgb(255, 220, 60), rgb(80, 220, 120), rgb(80, 160, 255), rgb(255, 120, 220)}
				for i = 1, math.floor(len / 9) do
					decoPart(decor, {Name = "Pixel", Size = Vector3.new(0.2, 3, 3), CFrame = CFrame.new(face - sx * 0.12, rng:NextNumber(16, 26), z0 + rng:NextNumber(4, len - 4)), Color = pal[i % #pal + 1], Material = M.Neon})
				end
			end
			if T.Shoji then
				-- paper screens: white panels in a dark lattice along the upper wall
				for pz = 10, len - 10, 12 do
					decoPart(decor, {Name = "Shoji", Size = Vector3.new(0.2, 18, 10.8), CFrame = CFrame.new(face - sx * 0.12, 26, z0 + pz), Color = rgb(250, 244, 228), Material = M.Plaster})
					for _, y in ipairs({20, 26, 32}) do
						decoPart(decor, {Name = "Lattice", Size = Vector3.new(0.3, 0.4, 10.8), CFrame = CFrame.new(face - sx * 0.25, y, z0 + pz), Color = rgb(40, 26, 20), Material = M.Wood})
					end
					decoPart(decor, {Name = "Lattice", Size = Vector3.new(0.3, 18, 0.4), CFrame = CFrame.new(face - sx * 0.25, 26, z0 + pz), Color = rgb(40, 26, 20), Material = M.Wood})
				end
			end
			if T.Hazard then
				-- yellow and black warning stripes along the bottom of the wall
				for pz = 2, len - 2, 4 do
					decoPart(decor, {Name = "Hazard", Size = Vector3.new(0.3, 3, 2), CFrame = CFrame.new(face - sx * 0.9, 9.5, z0 + pz) * CFrame.Angles(math.rad(35), 0, 0), Color = (math.floor(pz / 4) % 2 == 0) and rgb(255, 200, 0) or rgb(25, 25, 25)})
				end
			end
			if T.Portholes then
				for pz = 20, len - 10, 30 do
					decoPart(decor, {Name = "Porthole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 9, 9), CFrame = CFrame.new(face - sx * 0.2, 42, z0 + pz), Color = rgb(60, 70, 96), Material = M.Metal})
					decoPart(decor, {Name = "PortholeGlass", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 7, 7), CFrame = CFrame.new(face - sx * 0.25, 42, z0 + pz), Color = rgb(20, 24, 60), Material = M.Glass, Reflectance = 0.3})
				end
			end
			if T.Stars then
				for _ = 1, math.floor(len / 6) do
					local s = rng:NextNumber(0.4, 1.1)
					decoPart(decor, {Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * s, CFrame = CFrame.new(face - sx * 0.1, rng:NextNumber(15, C.WALL_H - 4), z0 + rng:NextNumber(2, len - 2)), Color = rgb(255, 250, 230), Material = M.Neon})
				end
			end
			if T.Awnings then
				-- striped market awnings over the shelves
				for pz = 12, len - 12, 36 do
					for k = 0, 7 do
						decoPart(decor, {Name = "Awning", Size = Vector3.new(7, 0.3, 2), CFrame = CFrame.new(face - sx * 3.4, 19, z0 + pz - 7 + k * 2) * CFrame.Angles(0, 0, sx * 0.35), Color = k % 2 == 0 and T.Accent or rgb(250, 240, 220), Material = M.Fabric})
					end
				end
			end
			if T.Glyphs then
				-- a carved band of picture-writing: raised gold signs on a stone course, in repeating cartouches
				local cf = wallCF(sx, 42, zMid, half)
				local bandLen = len - 6
				decoPart(decor, {Name = "GlyphBand", Size = Vector3.new(bandLen, 6, 0.3), CFrame = cf * CFrame.new(0, 0, -0.35), Color = T.WallColor:Lerp(Color3.new(1, 1, 1), 0.2), Material = T.Wall})
				for _, y in ipairs({-3.2, 3.2}) do
					decoPart(decor, {Name = "GlyphBandEdge", Size = Vector3.new(bandLen, 0.5, 0.6), CFrame = cf * CFrame.new(0, y, -0.45), Color = T.Trim, Material = M.Metal})
				end
				local function sign(x, sy, w, h, tilt)
					decoPart(decor, {Name = "Glyph", Size = Vector3.new(w, h, 0.3), CFrame = cf * CFrame.new(x, sy, -0.65) * CFrame.Angles(0, 0, tilt or 0), Color = T.Trim, Material = M.Metal})
				end
				local count = math.floor(bandLen / 12)
				for i = 0, count - 1 do
					local x = -bandLen / 2 + (i + 0.5) * bandLen / count
					local kind = (i + L.Index) % 4
					if kind == 0 then -- ankh
						sign(x, -0.7, 0.55, 3)
						sign(x, 0.1, 2.2, 0.5)
						for k = 0, 5 do
							local an = k * math.pi / 3
							sign(x + math.cos(an) * 0.7, 1.35 + math.sin(an) * 0.7, 0.42, 0.42, an)
						end
					elseif kind == 1 then -- sun over the horizon
						decoPart(decor, {Name = "Glyph", Shape = Enum.PartType.Ball, Size = Vector3.new(2.3, 2.3, 0.6), CFrame = cf * CFrame.new(x, 0.5, -0.6), Color = T.Trim, Material = M.Metal})
						sign(x, -1.3, 3.8, 0.45)
					elseif kind == 2 then -- wave lines
						for r = 0, 2 do
							for k = 0, 2 do
								sign(x - 1.2 + k * 1.2, -1.1 + r * 1.1, 1.05, 0.34, k % 2 == 0 and 0.45 or -0.45)
							end
						end
					else -- reed
						sign(x, 0, 0.42, 3.8)
						for k = 0, 2 do
							sign(x + 0.55, 0.4 + k * 0.6, 1.1, 0.3, 0.5)
							sign(x - 0.55, 0.4 + k * 0.6, 1.1, 0.3, -0.5)
						end
					end
					-- cartouche divider
					sign(x + bandLen / count / 2, 0, 0.3, 5)
				end
			end
			if T.Sprinkles then
				local pal = {rgb(255, 90, 140), rgb(255, 220, 70), rgb(120, 200, 255), rgb(150, 230, 120), rgb(255, 255, 255)}
				for i = 1, math.floor(len / 3) do
					decoPart(decor, {Name = "Sprinkle", Size = Vector3.new(0.2, 0.5, 1.8), CFrame = CFrame.new(face - sx * 0.12, rng:NextNumber(15, 40), z0 + rng:NextNumber(2, len - 2)) * CFrame.Angles(rng:NextNumber(0, 3.1), 0, 0), Color = pal[i % #pal + 1]})
				end
			end
			if T.Plaid then
				for pz = 0, len, 6 do
					decoPart(decor, {Name = "Plaid", Size = Vector3.new(0.2, 12, 1), CFrame = CFrame.new(face - sx * 0.95, 6, z0 + pz), Color = rgb(40, 40, 50), Transparency = 0.35})
				end
				for _, y in ipairs({3, 7, 11}) do
					decoPart(decor, {Name = "Plaid", Size = Vector3.new(0.2, 1, len), CFrame = CFrame.new(face - sx * 0.95, y, zMid), Color = rgb(40, 40, 50), Transparency = 0.35})
				end
			end
			if T.Stripes then
				-- big-top tent stripes
				for pz = 3, len - 3, 8 do
					decoPart(decor, {Name = "TentStripe", Size = Vector3.new(0.2, C.WALL_H - 16, 4), CFrame = CFrame.new(face - sx * 0.12, 13 + (C.WALL_H - 16) / 2, z0 + pz), Color = T.Stripes, Material = M.Fabric})
				end
			end
			if T.Rivets then
				for pz = 3, len - 3, 4 do
					for _, y in ipairs({14, 44}) do
						decoPart(decor, {Name = "Rivet", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = CFrame.new(face - sx * 0.1, y, z0 + pz), Color = rgb(220, 170, 90), Material = M.Metal})
					end
				end
			end
			if T.Windows then
				-- tall windows onto the open sky
				for pz = 25, len - 15, 40 do
					decoPart(decor, {Name = "WindowFrame", Size = Vector3.new(0.4, 22, 14), CFrame = CFrame.new(face - sx * 0.2, 33, z0 + pz), Color = T.Trim, Material = M.Metal})
					decoPart(decor, {Name = "Window", Size = Vector3.new(0.5, 20, 12), CFrame = CFrame.new(face - sx * 0.25, 33, z0 + pz), Color = rgb(150, 210, 255), Material = M.Glass, Transparency = 0.2, Reflectance = 0.2})
					decoPart(decor, {Name = "WindowBar", Size = Vector3.new(0.6, 20, 0.5), CFrame = CFrame.new(face - sx * 0.3, 33, z0 + pz), Color = T.Trim, Material = M.Metal})
				end
			end
			if T.Vines then
				for _ = 1, math.floor(len / 10) do
					local vz, h = z0 + rng:NextNumber(3, len - 3), rng:NextNumber(14, 34)
					decoPart(decor, {Name = "Vine", Size = Vector3.new(0.4, h, 0.8), CFrame = CFrame.new(face - sx * 0.3, C.WALL_H - h / 2, vz), Color = rgb(60, rng:NextInteger(120, 160), 50), Material = M.Grass})
					decoPart(decor, {Name = "Leaf", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 2, 2), CFrame = CFrame.new(face - sx * 0.5, C.WALL_H - h, vz), Color = rgb(70, 170, 60), Material = M.Grass})
				end
			end
		end
		if T.Beams then
			-- timber mine supports: posts on both walls and a beam overhead, high above the giants
			for pz = 30, len - 20, 55 do
				for _, sx in ipairs({-1, 1}) do
					part(decor, {Name = "MinePost", Size = Vector3.new(2.4, C.WALL_H - 6, 2.4), CFrame = CFrame.new(sx * (half - 1.6), (C.WALL_H - 6) / 2, z0 + pz), Color = rgb(110, 75, 45), Material = M.Wood})
				end
				part(decor, {Name = "MineBeam", Size = Vector3.new(half * 2, 2.6, 2.6), CFrame = CFrame.new(0, C.WALL_H - 5, z0 + pz), Color = rgb(100, 68, 40), Material = M.Wood, CanCollide = false})
				local lamp = part(decor, {Name = "MineLamp", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(0, C.WALL_H - 7, z0 + pz), Color = rgb(255, 200, 110), Material = M.Neon, CanCollide = false})
				local l = Instance.new("PointLight")
				l.Color = rgb(255, 190, 110)
				l.Range = 30
				l.Shadows = false
				l.Parent = lamp
			end
		end
		if T.Grid then
			-- glowing synthwave grid in the floor
			for pz = 0, len, 12 do
				part(decor, {Name = "GridLine", Size = Vector3.new(half * 2, 0.06, 0.35), CFrame = CFrame.new(0, 0.24, z0 + pz), Color = T.Trim, Material = M.Neon, CanCollide = false, CastShadow = false})
			end
			for gx = -half + 6, half - 6, 12 do
				part(decor, {Name = "GridLine", Size = Vector3.new(0.35, 0.06, len), CFrame = CFrame.new(gx, 0.24, zMid), Color = T.Accent, Material = M.Neon, CanCollide = false, CastShadow = false})
			end
		end
		if T.Bubbles then
			for k = 1, 4 do
				local vent = part(decor, {Name = "BubbleVent", Size = Vector3.new(3, 0.4, 3), CFrame = CFrame.new((k % 2 == 0 and 1 or -1) * (half - 8), 0.4, z0 + len * k / 5), Color = rgb(90, 130, 140), Material = M.Metal, CanCollide = false})
				local b = Instance.new("ParticleEmitter")
				b.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				b.Color = ColorSequence.new(rgb(200, 245, 255))
				b.Size = NumberSequence.new(0.5, 1.2)
				b.Transparency = NumberSequence.new(0.2, 1)
				b.Lifetime = NumberRange.new(4, 6)
				b.Rate = 6
				b.Speed = NumberRange.new(4, 7)
				b.SpreadAngle = Vector2.new(12, 12)
				b.EmissionDirection = Enum.NormalId.Top
				b.Parent = vent
			end
		end
		if T.Throne then
			-- a giant throne against the left wall near the end of the level, facing across the hall
			local tz = z0 + len * 0.88
			local tx = -(half - 7)
			local cf = CFrame.lookAt(Vector3.new(tx, 0, tz), Vector3.new(0, 0, tz))
			local function at(x, y, zz) return cf * CFrame.new(x, y, zz) end
			part(decor, {Name = "ThroneStep", Size = Vector3.new(18, 2, 12), CFrame = at(0, 1, 0), Color = T.FloorColor:Lerp(T.Trim, 0.3), Material = T.Floor})
			part(decor, {Name = "ThroneSeat", Size = Vector3.new(12, 4, 8), CFrame = at(0, 4, 1), Color = T.WallColor, Material = T.Wall})
			part(decor, {Name = "ThroneBack", Size = Vector3.new(12, 22, 2), CFrame = at(0, 15, 5), Color = T.WallColor, Material = T.Wall})
			part(decor, {Name = "ThroneTrim", Size = Vector3.new(13, 1.2, 2.4), CFrame = at(0, 26, 5), Color = T.Trim, Material = M.Metal})
			for _, s in ipairs({-1, 1}) do
				part(decor, {Name = "ThroneArm", Size = Vector3.new(2, 3, 8), CFrame = at(s * 6.5, 7, 1), Color = T.Trim, Material = M.Metal})
				part(decor, {Name = "ThroneFinial", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = at(s * 6, 27.5, 5), Color = T.Trim, Material = M.Metal})
			end
		end
	end

	------------------------------------------------------------------
	-- THE VAULT: one long hallway of 40 levels. Each level has its own length, width, materials, palette, wall
	-- features, props and landmark; a gate marks every level and a grand one every new area.
	------------------------------------------------------------------
	local function buildLevel(level)
		local L = C.LEVELS[level]
		local T = L.Theme
		local zone = L.Zone
		local z0, len = segStart(level), L.Len
		local half = L.Width / 2
		local zMid = z0 + len / 2
		local accent = T.Accent
		local zoneStart = (L.Sub == 1)
		local prevHalf = level > 1 and C.LEVELS[level - 1].Width / 2 or half
		local DARKEN = Color3.new(0, 0, 0)
		local panelMat = T.Panel == M.Neon and M.SmoothPlastic or T.Panel

		local seg = Instance.new("Model")
		seg.Name = string.format("%02d_%s", level, L.Store)
		seg.Parent = vault
		W.SegModels[level] = seg
		local decor = Instance.new("Model")
		decor.Name = "Decor"
		decor.Parent = seg

		-- FLOOR: the theme's material, a contrasting runner down the middle, inlaid bands every 25 studs (so you can
		-- read your speed), and a border along the walls
		part(seg, {Name = "Floor", Size = Vector3.new(half * 2 + 6, 8, len), CFrame = CFrame.new(0, -3.8, zMid), Color = T.FloorColor, Material = T.Floor})
		part(seg, {Name = "Underside", Size = Vector3.new(half * 2 + 4, 24, len), CFrame = CFrame.new(0, -20, zMid), Color = rgb(80, 75, 75), Material = M.Slate})
		part(decor, {Name = "Runner", Size = Vector3.new(26, 0.12, len), CFrame = CFrame.new(0, 0.26, zMid), Color = T.FloorColor:Lerp(accent, 0.45), Material = M.Fabric, CanCollide = false})
		for _, sx in ipairs({-1, 1}) do
			part(decor, {Name = "RunnerEdge", Size = Vector3.new(1, 0.14, len), CFrame = CFrame.new(sx * 13.5, 0.27, zMid), Color = T.Trim, Material = M.SmoothPlastic, CanCollide = false})
			part(decor, {Name = "FloorBorder", Size = Vector3.new(6, 0.1, len), CFrame = CFrame.new(sx * (half - 3), 0.24, zMid), Color = T.FloorColor:Lerp(DARKEN, 0.25), Material = T.Floor, CanCollide = false})
		end
		-- a flooded deck (Black Flag Fortress): shallow sea water over the planks, wall to wall. The hammerhead swims
		-- under it (GuardMotion draws its fin on this surface, WATER_Y = 0.42)
		if T.Flooded then
			part(decor, {Name = "FloodWater", Size = Vector3.new(half * 2, 0.1, len), CFrame = CFrame.new(0, 0.37, zMid), Color = rgb(38, 104, 122), Material = M.Glass, Transparency = 0.45, Reflectance = 0.12, CanCollide = false, CanQuery = false, CastShadow = false})
		end
		Environment.vaultFloor(decor, z0, len, half, T, L.ZoneIndex)
		for bz = 12.5, len - 5, 25 do
			part(decor, {Name = "Inlay", Size = Vector3.new(half * 2 - 12, 0.1, 1.2), CFrame = CFrame.new(0, 0.235, z0 + bz), Color = T.FloorColor:Lerp(T.Trim, 0.55), Material = M.SmoothPlastic, CanCollide = false})
		end

		-- WALLS: wainscot panelling, a rail, pilasters with capitals, an accent band, and a cornice (all at 70% of the
		-- old height, so the sky is open overhead)
		for _, sx in ipairs({-1, 1}) do
			part(seg, {Name = "Wall", Size = Vector3.new(3, C.WALL_H, len), CFrame = CFrame.new(sx * (half + 1.5), C.WALL_H / 2, zMid), Color = T.WallColor, Material = T.Wall})
			part(decor, {Name = "Wainscot", Size = Vector3.new(0.8, 12, len), CFrame = CFrame.new(sx * (half - 0.3), 6, zMid), Color = T.WallColor:Lerp(DARKEN, 0.3), Material = panelMat, CanCollide = false})
			if T.Panel == M.Neon then
				part(decor, {Name = "NeonStrip", Size = Vector3.new(0.3, 0.6, len), CFrame = CFrame.new(sx * (half - 0.75), 11, zMid), Color = T.Trim, Material = M.Neon, CanCollide = false})
			end
			part(decor, {Name = "Rail", Size = Vector3.new(1.4, 1, len), CFrame = CFrame.new(sx * (half - 0.6), 12.5, zMid), Color = T.Trim, Material = M.SmoothPlastic, CanCollide = false})
			part(decor, {Name = "Baseboard", Size = Vector3.new(1.2, 1.4, len), CFrame = CFrame.new(sx * (half - 0.5), 0.7, zMid), Color = T.Trim:Lerp(DARKEN, 0.2), CanCollide = false})
			part(decor, {Name = "AccentBand", Size = Vector3.new(0.5, 2, len), CFrame = CFrame.new(sx * (half - 0.15), 40, zMid), Color = accent, Material = M.SmoothPlastic, CanCollide = false})
			part(seg, {Name = "WallCap", Size = Vector3.new(6, 2.4, len), CFrame = CFrame.new(sx * (half + 1.5), C.WALL_H + 1.2, zMid), Color = T.Trim, Material = M.SmoothPlastic})
			part(decor, {Name = "Cornice", Size = Vector3.new(1.6, 1.4, len), CFrame = CFrame.new(sx * (half - 0.6), C.WALL_H - 1.2, zMid), Color = T.Trim, Material = M.SmoothPlastic, CanCollide = false})
			-- pilasters stand in the gaps between the wall art (buildWallArt: posters and pieces at 0.13..0.87 of the
			-- length), so a frame never runs into one whatever the level's length
			for pi, f in ipairs({0.04, 0.195, 0.32, 0.44, 0.56, 0.68, 0.805, 0.96}) do
				local pzw = z0 + len * f
				part(decor, {Name = "Pilaster", Size = Vector3.new(1.6, C.WALL_H - 16, 3.6), CFrame = CFrame.new(sx * (half - 0.6), 15 + (C.WALL_H - 16) / 2, pzw), Color = T.WallColor:Lerp(T.Trim, 0.5), Material = T.Wall, CanCollide = false})
				part(decor, {Name = "Capital", Size = Vector3.new(2.4, 1.6, 4.6), CFrame = CFrame.new(sx * (half - 1), C.WALL_H - 2.6, pzw), Color = T.Trim, Material = M.SmoothPlastic, CanCollide = false})
				if pi % 3 == 2 then
					-- a sconce in the level's light colour
					local sconce = part(decor, {Name = "Sconce", Size = Vector3.new(1.2, 2.4, 1.6), CFrame = CFrame.new(sx * (half - 1.8), 22, pzw), Color = T.Light, Material = M.Neon, CanCollide = false})
					local light = Instance.new("PointLight")
					light.Color = T.Light
					light.Range = 26
					light.Brightness = 1.1
					light.Shadows = false
					light.Parent = sconce
				end
			end
		end
		wallFeatures(decor, L, z0, half)

		-- GATE at the start of the level: piers that also close off any change in width, a beam with the level's
		-- name, and the recommended speed hanging underneath. A new area gets a taller, wider sign.
		local lineColor = zoneStart and T.Trim or accent
		-- the beam sits just under the wall top so its sign is high and clear of the giants; the first level's gate
		-- stands well inside the vault, so its sign doesn't hang in the entrance doorway
		-- as high as the walls allow: the tallest giants (34 studs) walk under the hanging speed sign
		local archH = C.WALL_H - 1
		local gz = z0 + (level == 1 and 30 or 0)
		local outer = math.max(half, prevHalf)
		for _, sx in ipairs({-1, 1}) do
			local inner = math.min(half, prevHalf) - 5
			local w = outer + 3 - inner
			part(decor, {Name = "GatePier", Size = Vector3.new(w, C.WALL_H + 4, 6), CFrame = CFrame.new(sx * (inner + w / 2), (C.WALL_H + 4) / 2, gz + 3), Color = lineColor, Material = zoneStart and M.Marble or M.SmoothPlastic})
			part(decor, {Name = "GateCap", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7), CFrame = CFrame.new(sx * (inner + 2.5), C.WALL_H + 6.5, gz + 3), Color = zoneStart and Kit.GOLD or Color3.new(1, 1, 1), Material = zoneStart and M.Metal or M.SmoothPlastic})
		end
		part(decor, {Name = "Divider", Size = Vector3.new(half * 2, 0.3, zoneStart and 5 or 1.5), CFrame = CFrame.new(0, 0.38, gz + (zoneStart and 8.5 or 6.75)), Color = lineColor, Material = M.SmoothPlastic, CanCollide = false})
		part(decor, {Name = "ArchBeam", Size = Vector3.new(outer * 2, 4, 6), CFrame = CFrame.new(0, archH - 2, gz + 3), Color = lineColor, Material = M.SmoothPlastic, CanCollide = false})
		local floorLabel = part(decor, {Name = "FloorLabel", Size = Vector3.new(9, 0.1, 60), CFrame = CFrame.new(0, 0.5, gz + (zoneStart and 17 or 13)) * CFrame.Angles(0, math.pi / 2, 0), Transparency = 1, CanCollide = false})
		Kit.surfaceText(floorLabel, Enum.NormalId.Top, string.upper(level == 1 and zone.Name or L.Store), Color3.new(1, 1, 1), 20)
		local signW = zoneStart and half * 2 - 24 or 64
		local signH = zoneStart and 10 or 8
		local signY = archH - 4 - signH / 2 - 1
		local sign = part(decor, {Name = "LevelSign", Size = Vector3.new(signW, signH, 0.8), CFrame = CFrame.new(0, signY, gz + 0.2), Color = Color3.new(1, 1, 1), CanCollide = false})
		part(decor, {Name = "LevelSignFrame", Size = Vector3.new(signW + 1.6, signH + 1.6, 0.5), CFrame = CFrame.new(0, signY, gz + 0.6), Color = lineColor:Lerp(DARKEN, 0.15), Material = M.SmoothPlastic, CanCollide = false})
		local signText = zoneStart and string.upper(zone.Name) or string.upper(L.Store)
		local signLabel = Kit.surfaceText(sign, Enum.NormalId.Front, signText, lineColor:Lerp(DARKEN, 0.35), zoneStart and 14 or 20)
		signLabel.TextStrokeTransparency = 1
		do
			local hangW, hangH = zoneStart and 40 or 34, zoneStart and 9.5 or 8.5
			local chainTop = signY - signH / 2 - 0.8
			local chainLen = 1.4
			local hy = chainTop - chainLen - hangH / 2
			for _, cx in ipairs({-hangW / 2 + 2.5, hangW / 2 - 2.5}) do
				part(decor, {Name = "SpeedSignChain", Size = Vector3.new(0.3, chainLen + 0.4, 0.3), CFrame = CFrame.new(cx, chainTop - chainLen / 2, gz + 0.4), Color = rgb(70, 70, 80), Material = M.Metal, CanCollide = false})
			end
			local board = part(decor, {Name = "SpeedSign", Size = Vector3.new(hangW, hangH, 0.6), CFrame = CFrame.new(0, hy, gz + 0.2), Color = rgb(30, 28, 45), CanCollide = false})
			part(decor, {Name = "SpeedSignFrame", Size = Vector3.new(hangW + 1, hangH + 1, 0.4), CFrame = CFrame.new(0, hy, gz + 0.55), Color = lineColor:Lerp(DARKEN, 0.15), CanCollide = false})
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 20
			sg.LightInfluence = 0
			sg.Parent = board
			guiLabel(sg, UDim2.fromScale(0.5, 0.24), UDim2.fromScale(0.9, 0.3), "RECOMMENDED SPEED", rgb(200, 200, 220))
			local num = guiLabel(sg, UDim2.fromScale(0.56, 0.66), UDim2.fromScale(0.78, 0.52), Kit.fmt(C.recommendedSpeed(level)), rgb(120, 255, 140))
			-- the drawn shoe in front of the number (no emoji)
			local shoe = Instance.new("ImageLabel")
			shoe.AnchorPoint, shoe.Position, shoe.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.12, 0.66), UDim2.fromScale(0.2, 0.5)
			shoe.BackgroundTransparency, shoe.ScaleType = 1, Enum.ScaleType.Fit
			shoe.Image = require(game:GetService("ReplicatedStorage"):WaitForChild("GameArt")).Icon.Shoe
			shoe.Parent = sg
			num.TextStrokeTransparency = 0
		end

		-- level 1's gate is the entrance doorway itself: nothing hangs in it, its name is on the floor just inside
		if level == 1 then
			for _, p in ipairs(decor:GetChildren()) do
				if p.Name:match("^Gate") or p.Name:match("Sign") or p.Name == "ArchBeam" then
					p:Destroy()
				end
			end
		end

		-- Shelves of boxed games along both walls, and the theme's props (kept to the sides so the middle stays clear
		-- for running and for the shopkeeper's chase)
		local boxColors = {accent, zone.Color, accent:Lerp(Color3.new(1, 1, 1), 0.4), T.WallColor:Lerp(DARK, 0.3), rgb(240, 240, 240), rgb(40, 40, 50)}
		local wood = T.Trim:Lerp(rgb(70, 50, 35), 0.6)
		for _, side in ipairs({-1, 1}) do
			for _, f in ipairs({0.16, 0.86}) do
				buildShelf(decor, side, z0 + len * f, boxColors, half, wood)
			end
		end
		local spots = {{1, 0.46}, {-1, 0.5}, {1, 0.56}, {-1, 0.6}, {1, 0.8}, {-1, 0.95}, {1, 0.96}} -- clear of the games and the counter
		for i, spot in ipairs(spots) do
			-- the guard's side keeps clear in front of the counter
			local kind = T.Props[(i + level) % #T.Props + 1]
			buildProp(decor, kind, Vector3.new(spot[1] * (half - 11), 0, z0 + len * spot[2]), accent)
		end
		buildWallArt(decor, L, z0, half)

		-- OUTSIDE of the hallway: two colour bands, battlements and a big area emblem
		do
			local outsideColor = T.WallColor:Lerp(Color3.new(1, 1, 1), 0.3)
			for _, sx in ipairs({-1, 1}) do
				local ox = sx * (half + 3)
				for _, by in ipairs({8, C.WALL_H - 8}) do
					part(decor, {Name = "OutBand", Size = Vector3.new(1, 3, len), CFrame = CFrame.new(ox + sx * 0.5, by, zMid), Color = accent, Material = M.SmoothPlastic})
				end
				for pz = 25, len, 50 do
					part(decor, {Name = "OutPilaster", Size = Vector3.new(2.4, C.WALL_H, 6), CFrame = CFrame.new(ox + sx * 1.2, C.WALL_H / 2, z0 + pz), Color = outsideColor, Material = T.Wall})
				end
				for mz = 10, len - 4, 20 do
					part(decor, {Name = "Merlon", Size = Vector3.new(5, 4, 8), CFrame = CFrame.new(sx * (half + 1.5), C.WALL_H + 4.4, z0 + mz), Color = T.Trim, Material = M.SmoothPlastic})
				end
				local ez = zMid
				part(decor, {Name = "EmblemRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 30, 30), CFrame = CFrame.new(ox + sx * 0.6, 32, ez), Color = Color3.new(1, 1, 1), Material = M.SmoothPlastic})
				part(decor, {Name = "EmblemDisc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 26, 26), CFrame = CFrame.new(ox + sx * 0.8, 32, ez), Color = accent, Material = M.SmoothPlastic})
				do
					local spot = Vector3.new(ox + sx * 0.8, 32, ez)
					VaultDecor.piece(decoPart, decoWedge, decor, CFrame.lookAt(spot, spot - Vector3.new(sx, 0, 0)) * CFrame.Angles(0, math.pi, 0), L.ZoneIndex, 1, T, 1.3)
				end
			end
		end

		-- Checkout counter by the shopkeeper's post (the guard stands at x = -(half - 18), C.GUARD_POST_Z into the level, behind the games)
		-- 18 studs out: the giants' bodies reach up to ~17 studs in front of their post (Itza's legs and club used to
		-- stand in the counter, so it looked like it was standing on it)
		local px, pz = -(half - 18), z0 + len * C.GUARD_POST_Z - 11
		part(decor, {Name = "Counter", Size = Vector3.new(18, 3.6, 3), CFrame = CFrame.new(px, 1.8, pz - 7), Color = T.WallColor:Lerp(rgb(255, 255, 255), 0.2), Material = T.Wall})
		part(decor, {Name = "CounterTop", Size = Vector3.new(18.6, 0.4, 3.6), CFrame = CFrame.new(px, 3.8, pz - 7), Color = accent, Material = M.SmoothPlastic})
		part(decor, {Name = "Register", Size = Vector3.new(2, 1.4, 1.6), CFrame = CFrame.new(px - 5, 4.6, pz - 7), Color = rgb(40, 40, 45), Material = M.Metal})

		-- DISPLAY: C.PEDESTALS games in front of the shopkeeper, each on a glowing ring (C.PEDESTAL_LAYOUT: two outer
		-- columns and an inner pair, leaving the runner down the middle clear)
		for i = 1, C.PEDESTALS do
			local p = C.PEDESTAL_LAYOUT[i]
			local pos = Vector3.new(p[1] * half, 0, z0 + len * p[2])
			local ped = part(decor, {Name = "Pedestal", Size = Vector3.new(6, 2.4, 6), CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)), Color = accent:Lerp(Color3.new(1, 1, 1), 0.55), Material = M.Marble})
			part(decor, {Name = "PedestalRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 11, 11), CFrame = CFrame.new(pos + Vector3.new(0, 0.33, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = accent, Material = M.Neon, CanCollide = false, CastShadow = false})
			part(decor, {Name = "PedestalTrim", Size = Vector3.new(6.6, 0.4, 6.6), CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0)), Color = T.Trim, Material = M.Metal, CanCollide = false})
			table.insert(W.Spots, {Pedestal = ped, Level = level, Item = nil, Data = nil, Carried = false})
		end
		local timerPart = part(decor, {Name = "RestockTimer", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(0, 20, z0 + len * 0.26), Transparency = 1, CanCollide = false})
		W.RestockLabels[level] = Kit.billboard(timerPart, 300, 56, 0, "IN STOCK", 140)

		Kit.setGroup(decor, "Decor")
	end
	for level = 1, C.NUM_LEVELS do
		buildLevel(level)
		if level % 4 == 0 then
			task.wait() -- let the server breathe between big batches of parts
		end
	end
	local lastL = C.LEVELS[C.NUM_LEVELS]
	-- Invisible roof: sits right on top of the walls (no gap to climb into) and is thick
	-- and wider than the hallway, so nobody gets in or out over the top at any speed
	part(vault, {Name = "InvisibleRoof", Size = Vector3.new(C.ROOM_W + 24, 10, hallEnd - C.HALL_START_Z + 8), CFrame = CFrame.new(0, C.WALL_H + 2 + 5, (C.HALL_START_Z + hallEnd) / 2), Transparency = 1, CanCollide = true, CanQuery = false, CastShadow = false})
	part(vault, {Name = "VaultEnd", Size = Vector3.new(lastL.Width + 6, C.WALL_H, 3), CFrame = CFrame.new(0, C.WALL_H / 2, hallEnd + 1.5), Color = lastL.Theme.WallColor, Material = lastL.Theme.Wall})

	-- Grand entrance: a big, bright, game-themed gateway.
	-- Built around one rule so nothing clips: the facade is a solid block from F (its front face) back to the hall,
	-- and every trim piece sits wholly in front of F or meets another piece edge to edge, never inside it.
	do
		local front = Instance.new("Model")
		front.Name = "VaultEntrance"
		front.Parent = vault
		local z = C.HALL_START_Z
		local D = 10 -- facade depth
		local F = z - D -- the facade's front face
		local EW, EH = C.ENTRANCE_W, C.ENTRANCE_H
		local FW = C.ROOM_W + 30 -- facade width (wider than the hall, so it reads as the vault's front)
		local GATE_H = 140
		local WHITE = Color3.new(1, 1, 1)
		local PURPLE = rgb(120, 95, 235)
		local PALETTE = {rgb(255, 80, 80), rgb(255, 170, 40), rgb(255, 230, 60), rgb(90, 220, 90), rgb(70, 170, 255), rgb(190, 110, 255), rgb(255, 120, 200)}
		local pillarW = FW / 2 - EW / 2
		local mid = F + D / 2

		-- the facade: two pillars and a lintel around the doorway, a darker base course, a gold cornice on top
		for _, sx in ipairs({-1, 1}) do
			local px = sx * (EW / 2 + pillarW / 2)
			part(front, {Name = "FacadePillar", Size = Vector3.new(pillarW, GATE_H, D), CFrame = CFrame.new(px, GATE_H / 2, mid), Color = PURPLE, Material = M.SmoothPlastic})
			part(front, {Name = "BaseCourse", Size = Vector3.new(pillarW - 3, 6, 0.6), CFrame = CFrame.new(sx * (EW / 2 + 3 + (pillarW - 3) / 2), 3, F - 0.3), Color = PURPLE:Lerp(Color3.new(0, 0, 0), 0.35), Material = M.SmoothPlastic})
			-- gold door jamb, flush on the pillar's face along the doorway edge
			part(front, {Name = "JambTrim", Size = Vector3.new(3, EH, 1), CFrame = CFrame.new(sx * (EW / 2 + 1.5), EH / 2, F - 0.5), Color = Kit.GOLD, Material = M.Metal})
		end
		part(front, {Name = "Lintel", Size = Vector3.new(EW, GATE_H - EH, D), CFrame = CFrame.new(0, EH + (GATE_H - EH) / 2, mid), Color = PURPLE, Material = M.SmoothPlastic})
		part(front, {Name = "HeadTrim", Size = Vector3.new(EW + 6, 3, 1), CFrame = CFrame.new(0, EH + 1.5, F - 0.5), Color = Kit.GOLD, Material = M.Metal})
		part(front, {Name = "Cornice", Size = Vector3.new(FW, 4, D + 2), CFrame = CFrame.new(0, GATE_H + 2, mid), Color = Kit.GOLD, Material = M.Metal})

		-- pixel squares on a loose grid over the pillars (a grid, so no two ever overlap and flicker)
		for _, sx in ipairs({-1, 1}) do
			for gx = EW / 2 + 7, FW / 2 - 4, 5 do
				for gy = 10, GATE_H - 6, 5 do
					if rng:NextNumber() < 0.16 then
						part(front, {Name = "Pixel", Size = Vector3.new(3, 3, 0.4), CFrame = CFrame.new(sx * gx, gy, F - 0.25), Color = PALETTE[rng:NextInteger(1, #PALETTE)], CanCollide = false})
					end
				end
			end
		end

		-- Two giant game-console towers standing against the facade's sides
		local TW, TD, TH = 26, 20, GATE_H + 30
		for _, sx in ipairs({-1, 1}) do
			local tx = sx * (FW / 2 + TW / 2)
			local towerColor = sx < 0 and rgb(255, 85, 95) or rgb(70, 160, 255)
			local tf = mid - TD / 2 -- the tower's front face
			part(front, {Name = "Tower", Size = Vector3.new(TW, TH, TD), CFrame = CFrame.new(tx, TH / 2, mid), Color = towerColor, Material = M.SmoothPlastic})
			part(front, {Name = "TowerTop", Size = Vector3.new(TW + 2, 3, TD + 2), CFrame = CFrame.new(tx, TH + 1.5, mid), Color = WHITE})
			-- a searchlight beam from each tower top, visible from every base
			part(front, {Name = "Searchlight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(160, 7, 7), CFrame = CFrame.new(tx, TH + 4, mid) * CFrame.Angles(0, 0, math.pi / 2 - sx * 0.22) * CFrame.new(80, 0, 0), Color = towerColor:Lerp(WHITE, 0.5), Material = M.Neon, Transparency = 0.82, CanCollide = false, CanQuery = false, CastShadow = false})
			-- A/B/X/Y buttons, a D-pad and a little screen on the tower's front
			for _, btn in ipairs({{0, 30, rgb(255, 230, 60)}, {6, 24, rgb(90, 220, 90)}, {-6, 24, rgb(70, 170, 255)}, {0, 18, rgb(255, 120, 200)}}) do
				part(front, {Name = "Button", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 6, 6), CFrame = CFrame.new(tx + btn[1], btn[2], tf - 0.6) * CFrame.Angles(0, math.pi / 2, 0), Color = btn[3]})
			end
			part(front, {Name = "DPad", Size = Vector3.new(14, 4.6, 1), CFrame = CFrame.new(tx, 48, tf - 0.5), Color = rgb(40, 40, 55)})
			part(front, {Name = "DPad", Size = Vector3.new(4.6, 14, 1), CFrame = CFrame.new(tx, 48, tf - 0.5), Color = rgb(40, 40, 55)})
			part(front, {Name = "ScreenFrame", Size = Vector3.new(20, 14, 0.4), CFrame = CFrame.new(tx, 80, tf - 0.2), Color = WHITE})
			local screen = part(front, {Name = "Screen", Size = Vector3.new(18, 12, 0.4), CFrame = CFrame.new(tx, 80, tf - 0.6), Color = rgb(25, 25, 45)})
			Kit.surfaceText(screen, Enum.NormalId.Front, sx < 0 and "PLAY!" or "WIN!", rgb(120, 255, 140), 20)
		end

		-- THE SIGN: the vault's landmark. A black-and-gold marquee filling the lintel: deep lacquer, stepped gold frames with
		-- lit corner studs, lettering with real depth (gold over a dark drop), warm lamps along the edges, and a vault
		-- wheel crest on top. Sits on the head trim and stops short of the cornice.
		do
			local NIGHT, DEEP, GOLD, BRIGHT = rgb(14, 12, 30), rgb(30, 22, 58), rgb(228, 172, 58), rgb(255, 224, 150)
			local signW, signH = EW + 34, 48
			local signY = EH + 6 + signH / 2
			local at = function(x, y, depth)
				return CFrame.new(x, y, F - depth)
			end
			part(front, {Name = "SignBacker", Size = Vector3.new(signW + 8, signH + 8, 1), CFrame = at(0, signY, 0.5), Color = rgb(70, 50, 22), Material = M.Metal})
			-- stepped frame: a broad gold band, a dark reveal, a thin bright fillet
			local function frame(w, h, thick, depth, zOut, color, mat)
				part(front, {Name = "SignFrame", Size = Vector3.new(w, thick, depth), CFrame = at(0, signY + h / 2 - thick / 2, zOut), Color = color, Material = mat, CanCollide = false})
				part(front, {Name = "SignFrame", Size = Vector3.new(w, thick, depth), CFrame = at(0, signY - h / 2 + thick / 2, zOut), Color = color, Material = mat, CanCollide = false})
				for _, sx in ipairs({-1, 1}) do
					part(front, {Name = "SignFrame", Size = Vector3.new(thick, h - thick * 2, depth), CFrame = at(sx * (w / 2 - thick / 2), signY, zOut), Color = color, Material = mat, CanCollide = false})
				end
			end
			frame(signW + 7, signH + 7, 3, 1.6, 1.6, GOLD, M.Metal)
			frame(signW + 1, signH + 1, 1, 1.2, 1.5, rgb(90, 66, 24), M.Metal)
			frame(signW - 1, signH - 1, 0.5, 1.6, 1.8, BRIGHT, M.Metal)
			local sign = part(front, {Name = "VaultSign", Size = Vector3.new(signW - 2, signH - 2, 1), CFrame = at(0, signY, 1.3), Color = NIGHT, Material = M.SmoothPlastic})
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 14
			sg.LightInfluence = 0
			sg.MaxDistance = 1200
			sg.Parent = sign
			local back = Instance.new("Frame")
			back.Size = UDim2.fromScale(1, 1)
			back.BackgroundColor3 = Color3.new(1, 1, 1)
			back.BorderSizePixel = 0
			back.Parent = sg
			local wash = Instance.new("UIGradient")
			wash.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, NIGHT), ColorSequenceKeypoint.new(0.5, DEEP), ColorSequenceKeypoint.new(1, NIGHT)})
			wash.Rotation = 90
			wash.Parent = back
			-- the lettering is real 3D: a dark drop, a deep gold body and a bright face, built bar by bar, so it stays crisp from anywhere
			-- in the lobby and catches the light. Each glyph is a list of strokes on a 1 x 1 box.
			local GLYPHS = {
				T = {{0, 1, 1, 1}, {0.5, 1, 0.5, 0}},
				H = {{0, 0, 0, 1}, {1, 0, 1, 1}, {0, 0.5, 1, 0.5}},
				E = {{0, 0, 0, 1}, {0, 1, 1, 1}, {0, 0.5, 0.82, 0.5}, {0, 0, 1, 0}},
				G = {{1, 1, 0, 1}, {0, 1, 0, 0}, {0, 0, 1, 0}, {1, 0, 1, 0.48}, {1, 0.48, 0.52, 0.48}},
				A = {{0, 0, 0.5, 1}, {0.5, 1, 1, 0}, {0.2, 0.32, 0.8, 0.32}},
				M = {{0, 0, 0, 1}, {0, 1, 0.5, 0.42}, {0.5, 0.42, 1, 1}, {1, 1, 1, 0}},
				V = {{0, 1, 0.5, 0}, {0.5, 0, 1, 1}},
				U = {{0, 1, 0, 0}, {0, 0, 1, 0}, {1, 0, 1, 1}},
				L = {{0, 1, 0, 0}, {0, 0, 1, 0}},
			}
			-- the viewer looks along +Z, so reading left to right runs toward -X
			local function words(text, cy, h, w, gap, space, th)
				local total = 0
				for i = 1, #text do
					total += (text:sub(i, i) == " " and space or w) + (i < #text and gap or 0)
				end
				local left = total / 2
				local x = left
				for i = 1, #text do
					local ch = text:sub(i, i)
					if ch == " " then
						x -= space + gap
					else
						for _, s in ipairs(GLYPHS[ch]) do
							local ax, ay = x - s[1] * w, cy - h / 2 + s[2] * h
							local bx, by = x - s[3] * w, cy - h / 2 + s[4] * h
							local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
							local turn = CFrame.Angles(0, 0, math.atan2(by - ay, bx - ax))
							local mx, my = (ax + bx) / 2, (ay + by) / 2
							part(front, {Name = "SignLetterDrop", Size = Vector3.new(len + th * 1.25, th * 1.25, 0.8), CFrame = at(mx - th * 0.1, my - th * 0.14, 2.1) * turn, Color = rgb(34, 20, 8), Material = M.Metal, CanCollide = false})
							part(front, {Name = "SignLetter", Size = Vector3.new(len + th, th, 1.5), CFrame = at(mx, my, 2.7) * turn, Color = GOLD, Material = M.Metal, CanCollide = false})
							part(front, {Name = "SignLetterFace", Size = Vector3.new(len + th * 0.42, th * 0.42, 0.2), CFrame = at(mx, my, 3.5) * turn, Color = BRIGHT, Material = M.Neon, CanCollide = false, CastShadow = false})
						end
						x -= w + gap
					end
				end
			end
			words("THE", signY + signH / 2 - 8.2, 7, 5, 1.8, 0, 1.3)
			words("GAME VAULT", signY - 6, 24, 8.6, 2.2, 4.6, 2.7)
			-- fine gold rules either side of THE
			for _, sx in ipairs({-1, 1}) do
				part(front, {Name = "SignRule", Size = Vector3.new(30, 0.6, 0.5), CFrame = at(sx * 30, signY + signH / 2 - 8.2, 1.9), Color = GOLD, Material = M.Metal, CanCollide = false})
				part(front, {Name = "SignRuleEnd", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = at(sx * 15, signY + signH / 2 - 8.2, 2), Color = BRIGHT, Material = M.Metal, CanCollide = false})
			end
			-- warm lamps set into the frame, and lit studs at the corners
			local function lamp(x, y)
				part(front, {Name = "SignLamp", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, CFrame = at(x, y, 2.3), Color = rgb(255, 222, 150), Material = M.Neon, CanCollide = false})
			end
			for x = -signW / 2 + 3, signW / 2 - 2.9, 5.6 do
				lamp(x, signY + signH / 2 + 2)
				lamp(x, signY - signH / 2 - 2)
			end
			for y = signY - signH / 2 + 3.6, signY + signH / 2 - 3.5, 5.6 do
				lamp(-signW / 2 - 2, y)
				lamp(signW / 2 + 2, y)
			end
			for _, c in ipairs({{-1, -1}, {1, -1}, {-1, 1}, {1, 1}}) do
				part(front, {Name = "SignCorner", Shape = Enum.PartType.Ball, Size = Vector3.one * 4.6, CFrame = at(c[1] * (signW / 2 + 2), signY + c[2] * (signH / 2 + 2), 1.8), Color = GOLD, Material = M.Metal, CanCollide = false})
			end
			-- soft light thrown back on the facade
			for _, sx in ipairs({-1, 1}) do
				local spot = part(front, {Name = "SignLight", Size = Vector3.one, CFrame = at(sx * signW * 0.28, signY, 6), Transparency = 1, CanCollide = false})
				local l = Instance.new("PointLight")
				l.Color = rgb(255, 215, 150)
				l.Range = 42
				l.Brightness = 0.9
				l.Shadows = false
				l.Parent = spot
			end
			-- the crest: a vault wheel over the sign, in thick gold
			local cy2 = signY + signH / 2 + 12
			part(front, {Name = "CrestPlate", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 20, 20), CFrame = at(0, cy2, 0.5) * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(70, 50, 22), Material = M.Metal, CanCollide = false})
			part(front, {Name = "CrestRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 17, 17), CFrame = at(0, cy2, 1.2) * CFrame.Angles(0, math.pi / 2, 0), Color = GOLD, Material = M.Metal, CanCollide = false})
			part(front, {Name = "CrestFace", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 13.5, 13.5), CFrame = at(0, cy2, 1.3) * CFrame.Angles(0, math.pi / 2, 0), Color = NIGHT, Material = M.Metal, CanCollide = false})
			for i = 0, 2 do
				part(front, {Name = "CrestSpoke", Size = Vector3.new(13, 1.4, 1), CFrame = at(0, cy2, 2.1) * CFrame.Angles(0, 0, i * math.pi / 3), Color = GOLD, Material = M.Metal, CanCollide = false})
			end
			for i = 0, 5 do
				local a = i * math.pi / 3
				part(front, {Name = "CrestGrip", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.1, CFrame = at(math.cos(a) * 6.5, cy2 + math.sin(a) * 6.5, 2.2), Color = BRIGHT, Material = M.Metal, CanCollide = false})
			end
			part(front, {Name = "CrestHub", Shape = Enum.PartType.Ball, Size = Vector3.one * 4, CFrame = at(0, cy2, 2.4), Color = BRIGHT, Material = M.Metal, CanCollide = false})
		end

		-- Giant controller sitting on the cornice
		local cyTop = GATE_H + 4 + 8
		part(front, {Name = "ControllerBody", Size = Vector3.new(40, 15, 9), CFrame = CFrame.new(0, cyTop, mid), Color = rgb(55, 55, 75)})
		for _, sx in ipairs({-1, 1}) do
			part(front, {Name = "ControllerGrip", Shape = Enum.PartType.Ball, Size = Vector3.new(18, 18, 9), CFrame = CFrame.new(sx * 19, cyTop - 2, mid), Color = rgb(55, 55, 75)})
		end
		part(front, {Name = "CDPad", Size = Vector3.new(8, 2.6, 1), CFrame = CFrame.new(-13, cyTop, mid - 5), Color = rgb(20, 20, 30)})
		part(front, {Name = "CDPad", Size = Vector3.new(2.6, 8, 1), CFrame = CFrame.new(-13, cyTop, mid - 5), Color = rgb(20, 20, 30)})
		for _, btn in ipairs({{13, 2.6, rgb(255, 230, 60)}, {16.2, 0, rgb(255, 80, 80)}, {9.8, 0, rgb(70, 170, 255)}, {13, -2.6, rgb(90, 220, 90)}}) do
			part(front, {Name = "CButton", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.8, 2.8), CFrame = CFrame.new(btn[1], cyTop + btn[2], mid - 5) * CFrame.Angles(0, math.pi / 2, 0), Color = btn[3]})
		end

		-- Red carpet with gold rope posts
		part(front, {Name = "Carpet", Size = Vector3.new(EW - 8, 0.3, 70), CFrame = CFrame.new(0, 0.3, F - 35), Color = rgb(190, 26, 42), Material = M.Fabric, CanCollide = false})
		-- gold piping inside the edge, and a broad stone kerb round it: grass blades are about 4 studs tall and lean, so the lawn has to
		-- stop well short of the carpet. The bare soil under here (Environment.ground) reaches almost to the kerb's outer edge.
		for _, sx in ipairs({-1, 1}) do
			part(front, {Name = "CarpetPiping", Size = Vector3.new(1, 0.06, 70), CFrame = CFrame.new(sx * (EW / 2 - 6), 0.46, F - 35), Color = Kit.GOLD, Material = M.Fabric, CanCollide = false})
			part(front, {Name = "CarpetKerb", Size = Vector3.new(8, 0.3, 78), CFrame = CFrame.new(sx * (EW / 2), 0.14, F - 39), Color = rgb(186, 176, 160), Material = M.Concrete, CanCollide = false})
		end
		part(front, {Name = "CarpetPiping", Size = Vector3.new(EW - 11, 0.06, 1), CFrame = CFrame.new(0, 0.46, F - 69), Color = Kit.GOLD, Material = M.Fabric, CanCollide = false})
		part(front, {Name = "CarpetKerb", Size = Vector3.new(EW - 8, 0.3, 8), CFrame = CFrame.new(0, 0.14, F - 74), Color = rgb(186, 176, 160), Material = M.Concrete, CanCollide = false})
		for _, sx in ipairs({-1, 1}) do
			local px = sx * (EW / 2 - 2)
			local last
			for pz = F - 4, F - 68, -8 do
				cyl(front, 4, 0.8, CFrame.new(px, 2, pz), {Name = "RopePost", Color = Kit.GOLD, Material = M.Metal})
				part(front, {Name = "PostTop", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(px, 4.3, pz), Color = Kit.GOLD, Material = M.Metal})
				if last then
					part(front, {Name = "Rope", Size = Vector3.new(0.35, 0.35, 8), CFrame = CFrame.new(px, 3.4, (pz + last) / 2), Color = rgb(200, 30, 50), Material = M.Fabric, CanCollide = false})
				end
				last = pz
			end
		end

		-- Flags along the main path
		local fi = 0
		for pz = F - 82, z - (C.LOOP_R - 10), -22 do
			for _, sx in ipairs({-1, 1}) do
				fi += 1
				local px = sx * 18
				cyl(front, 14, 0.5, CFrame.new(px, 7, pz), {Name = "FlagPole", Color = WHITE})
				Kit.wedge(front, {Name = "Flag", Size = Vector3.new(0.3, 4, 6), CFrame = CFrame.new(px - sx * 0.2, 12, pz - 3), Color = PALETTE[fi % #PALETTE + 1], CanCollide = false})
			end
		end
	end

	------------------------------------------------------------------
	-- TRAIL SHOP: a little speed boutique hugging the vault's front, right of the doorway (the Lucky Spin mirrors it
	-- on the left). Its back wall stands against the facade; swept fins and a sloping canopy with speed stripes give it
	-- a fast silhouette; a portal of swirling trail ribbons on the back wall and two comet displays show what's sold.
	------------------------------------------------------------------
	do
		local shop = Instance.new("Model")
		shop.Name = "TrailShop"
		shop.Parent = lobby
		-- back face flush against the facade (front face at HALL_START_Z - 10), clear of the doorway (x -40) and the tower
		local pos = ENTRANCE + Vector3.new(-59, 0, -21.5)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
		local function at(x, y, z)
			return cf * CFrame.new(x, y, z)
		end
		local INDIGO, DEEP = rgb(58, 44, 120), rgb(34, 26, 74)
		local TEAL, PINK, ORANGE, CYAN = rgb(40, 200, 205), rgb(255, 92, 190), rgb(255, 160, 60), rgb(90, 225, 255)
		local WHITE = Color3.new(1, 1, 1)
		-- platform with a white kerb and a chequered start line across the front
		part(shop, {Name = "Floor", Size = Vector3.new(24, 1, 18), CFrame = at(0, 0.5, 1), Color = DEEP, Material = M.SmoothPlastic})
		part(shop, {Name = "Kerb", Size = Vector3.new(24.4, 1.1, 0.8), CFrame = at(0, 0.55, -8.2), Color = WHITE, Material = M.SmoothPlastic})
		for i = 0, 11 do
			for row = 0, 1 do
				part(shop, {Name = "StartLine", Size = Vector3.new(1, 0.05, 1), CFrame = at(-5.5 + i, 1.03, -6.6 + row), Color = (i + row) % 2 == 0 and WHITE or rgb(20, 18, 30), Material = M.SmoothPlastic, CanCollide = false})
			end
		end
		-- back wall: deep indigo with a lighter band, and the trail portal
		part(shop, {Name = "Back", Size = Vector3.new(24, 16, 1), CFrame = at(0, 9, 9.5), Color = INDIGO, Material = M.SmoothPlastic})
		part(shop, {Name = "BackBand", Size = Vector3.new(24, 1.2, 0.2), CFrame = at(0, 3.2, 8.95), Color = TEAL, Material = M.SmoothPlastic})
		local portalC = at(0, 10.5, 8.85)
		part(shop, {Name = "PortalDisc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 10, 10), CFrame = portalC * CFrame.Angles(0, math.pi / 2, 0), Color = rgb(18, 14, 40), Material = M.SmoothPlastic, CanCollide = false})
		for i = 0, 23 do
			local ang = i / 24 * math.pi * 2
			part(shop, {Name = "PortalRing", Size = Vector3.new(1.45, 0.55, 0.35), CFrame = portalC * CFrame.Angles(0, 0, ang) * CFrame.new(0, 5.2, -0.1), Color = WHITE:Lerp(CYAN, (i % 6) / 6), Material = M.SmoothPlastic, CanCollide = false})
		end
		-- three trail ribbons swirling out of the portal, each fading as it goes (what a trail looks like behind you)
		for k, color in ipairs({PINK, CYAN, ORANGE}) do
			for j = 0, 13 do
				local f = j / 13
				local ang = k * 2.1 + f * 3.6
				local r = 1 + f * 3.4
				part(shop, {Name = "TrailRibbon", Size = Vector3.new(1.1 - f * 0.5, 0.42 - f * 0.18, 0.12), CFrame = portalC * CFrame.new(math.cos(ang) * r, math.sin(ang) * r, -0.25) * CFrame.Angles(0, 0, ang + math.pi / 2),
					Color = color, Material = M.Neon, Transparency = 0.05 + f * 0.65, CanCollide = false, CanQuery = false, CastShadow = false})
			end
		end
		-- swept side fins: tall at the back, low at the front, with a white speed stripe along each slope
		for _, sx in ipairs({-1, 1}) do
			Kit.wedge(shop, {Name = "Fin", Size = Vector3.new(1, 15, 13), CFrame = at(sx * 11.5, 8.5, 2.5), Color = TEAL})
			part(shop, {Name = "FinEdge", Size = Vector3.new(1.1, 0.6, 19.7), CFrame = at(sx * 11.5, 8.4, 2.6) * CFrame.Angles(math.atan2(15, 13), 0, 0), Color = WHITE, Material = M.SmoothPlastic, CanCollide = false})
		end
		-- the canopy: one sloping slab from the top of the back wall forward, with three speed stripes along it
		local canopy = at(0, 16.4, 0.6) * CFrame.Angles(math.rad(8), 0, 0)
		part(shop, {Name = "Canopy", Size = Vector3.new(25.4, 0.8, 19.6), CFrame = canopy, Color = WHITE, Material = M.SmoothPlastic})
		for k, color in ipairs({PINK, ORANGE, CYAN}) do
			part(shop, {Name = "CanopyStripe", Size = Vector3.new(1.4, 0.1, 19.6), CFrame = canopy * CFrame.new(-6 + k * 3, 0.45, 0), Color = color, Material = M.SmoothPlastic, CanCollide = false})
		end
		part(shop, {Name = "CanopyUnder", Size = Vector3.new(25, 0.2, 19.2), CFrame = canopy * CFrame.new(0, -0.5, 0), Color = rgb(70, 56, 140), Material = M.SmoothPlastic, CanCollide = false})
		-- the sign along the canopy's front edge, with a lightning bolt at each end
		local sign = part(shop, {Name = "Sign", Size = Vector3.new(17, 3.6, 0.5), CFrame = at(0, 14.2, -8.6), Color = DEEP, Material = M.SmoothPlastic})
		Kit.surfaceText(sign, Enum.NormalId.Front, "TRAIL SHOP", rgb(255, 214, 120), 30)
		part(shop, {Name = "SignEdge", Size = Vector3.new(17.6, 4.2, 0.3), CFrame = at(0, 14.2, -8.3), Color = PINK, Material = M.SmoothPlastic})
		for _, sx in ipairs({-1, 1}) do
			Kit.wedge(shop, {Name = "Bolt", Size = Vector3.new(0.3, 2.4, 1.4), CFrame = at(sx * 10, 14.6, -8.8) * CFrame.Angles(0, math.pi / 2, math.rad(sx * 20)), Color = rgb(255, 214, 80), CanCollide = false})
			Kit.wedge(shop, {Name = "Bolt", Size = Vector3.new(0.3, 2.4, 1.4), CFrame = at(sx * 10.4, 13.2, -8.8) * CFrame.Angles(math.pi, math.pi / 2, math.rad(sx * 20)), Color = rgb(255, 214, 80), CanCollide = false})
		end
		-- the counter: white with a teal front, a dark top and one thin light line along its front edge
		part(shop, {Name = "Counter", Size = Vector3.new(15, 3.6, 2.6), CFrame = at(0, 2.8, -3.6), Color = WHITE, Material = M.SmoothPlastic})
		part(shop, {Name = "CounterFront", Size = Vector3.new(13.6, 2.2, 0.2), CFrame = at(0, 2.7, -4.95), Color = TEAL, Material = M.SmoothPlastic, CanCollide = false})
		part(shop, {Name = "CounterTop", Size = Vector3.new(15.6, 0.35, 3.2), CFrame = at(0, 4.75, -3.6), Color = DEEP, Material = M.SmoothPlastic})
		part(shop, {Name = "CounterLight", Size = Vector3.new(15.6, 0.12, 0.12), CFrame = at(0, 4.6, -5.22), Color = CYAN, Material = M.Neon, CanCollide = false, CastShadow = false})
		-- two comet displays at the front corners: a glowing orb with its tail streaming behind
		for k, sx in ipairs({-1, 1}) do
			local color = k == 1 and PINK or CYAN
			cyl(shop, 2.4, 3, at(sx * 8.8, 2.2, -6.2), {Name = "Plinth", Color = WHITE, Material = M.SmoothPlastic})
			part(shop, {Name = "PlinthRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 3.3, 3.3), CFrame = at(sx * 8.8, 3.45, -6.2) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = M.Neon, CanCollide = false})
			local orb = at(sx * 8.8, 5.6, -6.2)
			part(shop, {Name = "Comet", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = orb, Color = color:Lerp(WHITE, 0.4), Material = M.Neon, CanCollide = false})
			for j = 1, 6 do
				local f = j / 6
				part(shop, {Name = "CometTail", Shape = Enum.PartType.Ball, Size = Vector3.one * (1.15 - f * 0.8), CFrame = orb * CFrame.new(-sx * f * 2.6, -f * 0.9, f * 0.6), Color = color, Material = M.Neon, Transparency = 0.15 + f * 0.7, CanCollide = false, CanQuery = false, CastShadow = false})
			end
		end
		-- one warm light under the canopy
		local lamp = part(shop, {Name = "ShopLight", Size = Vector3.new(1, 1, 1), CFrame = at(0, 13.5, -1), Transparency = 1, CanCollide = false, CanQuery = false})
		local light = Instance.new("PointLight")
		light.Color = rgb(255, 222, 190)
		light.Range = 20
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = lamp
		local anchor = part(shop, {Name = "ShopAnchor", Size = Vector3.new(1, 1, 1), CFrame = at(0, 6, -6), Transparency = 1, CanCollide = false})
		Kit.billboard(anchor, 300, 60, 13, '<font color="#ffd678">TRAIL SHOP</font>\nCool trails for speed!', 200)

		-- The Trail Trader: a racer who runs the place. Racing jacket with speed stripes and a bolt on the chest, goggles
		-- pushed up, swept-back hair, a scarf streaming behind and glowing sneaker soles - all welded to the body parts,
		-- so they move with him as he idles and waves at people walking by.
		local npc = makeCharacter(TEAL, rgb(36, 36, 64), Kit.SKIN)
		if npc then
			npc.Name = "Trail Trader"
			npc.Parent = shop
			part(shop, {Name = "Step", Size = Vector3.new(8, 2, 4), CFrame = at(0, 2, 1.4), Color = INDIGO, Material = M.SmoothPlastic})
			npc:PivotTo(at(0, 6.1, 1.4))
			local function gear(attachTo, props, offset)
				local p = part(npc, props)
				p.CFrame = attachTo.CFrame * offset
				p.Anchored = false
				p.CanCollide = false
				p.CanQuery = false
				p.Massless = true
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = attachTo
				wc.Part1 = p
				wc.Parent = p
				return p
			end
			local head, chest = npc:FindFirstChild("Head"), npc:FindFirstChild("UpperTorso")
			if chest then
				for _, sx in ipairs({-1, 1}) do
					gear(chest, {Name = "JacketStripe", Size = Vector3.new(0.18, 1.5, 1.08), Color = WHITE}, CFrame.new(sx * 0.62, -0.05, 0))
				end
				gear(chest, {Name = "ChestBolt", Size = Vector3.new(0.5, 0.75, 0.05), Color = rgb(255, 214, 80)}, CFrame.new(0.32, 0.18, -0.53) * CFrame.Angles(0, 0, math.rad(-18)))
				gear(chest, {Name = "Collar", Size = Vector3.new(1.3, 0.26, 1.15), Color = WHITE}, CFrame.new(0, 0.72, 0))
				-- the scarf, streaming back from his neck
				for k, color in ipairs({PINK, ORANGE}) do
					gear(chest, {Name = "Scarf", Size = Vector3.new(0.34, 0.14, 1.9 - k * 0.3), Color = color}, CFrame.new(-0.25 + k * 0.28, 0.62 - k * 0.12, 1.1 + k * 0.1) * CFrame.Angles(math.rad(-22 - k * 6), math.rad(k * 8 - 12), 0))
				end
			end
			if head then
				gear(head, {Name = "Hair", Size = Vector3.new(1.25, 0.42, 1.3), Color = rgb(70, 40, 120)}, CFrame.new(0, 0.55, 0.12) * CFrame.Angles(math.rad(-12), 0, 0))
				gear(head, {Name = "HairSweep", Size = Vector3.new(1.05, 0.3, 0.75), Color = rgb(90, 52, 150)}, CFrame.new(0, 0.48, 0.72) * CFrame.Angles(math.rad(-28), 0, 0))
				gear(head, {Name = "GoggleBand", Size = Vector3.new(1.3, 0.16, 1.3), Color = rgb(30, 30, 40)}, CFrame.new(0, 0.32, 0))
				for _, sx in ipairs({-1, 1}) do
					gear(head, {Name = "GoggleLens", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.42, 0.42), Color = CYAN, Material = M.Neon, Transparency = 0.25}, CFrame.new(sx * 0.27, 0.36, -0.62) * CFrame.Angles(0, math.pi / 2, 0))
				end
				Kit.billboard(head, 240, 50, 2.7, '<font color="#ffd678">TRAIL TRADER</font>', 80)
			end
			for _, footName in ipairs({"LeftFoot", "RightFoot"}) do
				local foot = npc:FindFirstChild(footName)
				if foot then
					gear(foot, {Name = "Sole", Size = Vector3.new(foot.Size.X + 0.06, 0.12, foot.Size.Z + 0.08), Color = footName == "LeftFoot" and PINK or CYAN, Material = M.Neon}, CFrame.new(0, -foot.Size.Y / 2, 0))
				end
			end
			for _, handName in ipairs({"LeftHand", "RightHand"}) do
				local hand = npc:FindFirstChild(handName)
				if hand then
					gear(hand, {Name = "Wristband", Size = Vector3.new(hand.Size.X + 0.08, 0.2, hand.Size.Z + 0.08), Color = ORANGE}, CFrame.new(0, hand.Size.Y / 2 - 0.05, 0))
				end
			end
			-- a gentle idle, and a welcoming wave every few seconds
			animateNpc(npc, 7)
			W.ShopPrompt = Kit.prompt(anchor, "Talk", "Trail Trader", 0, 14)
		else
			W.ShopPrompt = Kit.prompt(anchor, "Browse Trails", "Trail Shop", 0, 14)
		end

		-- A plain character the trail shop uses to picture each trail
		local dummy = makeCharacter(rgb(80, 150, 255), rgb(50, 60, 90), Kit.SKIN)
		local old = ReplicatedStorage:FindFirstChild("TrailDummy")
		if old then
			old:Destroy()
		end
		if dummy then
			dummy.Name = "TrailDummy"
			dummy:PivotTo(CFrame.new(0, 3, 0))
			dummy.Parent = ReplicatedStorage
		end
	end

	------------------------------------------------------------------
	-- LUCKY SPIN: a standalone prize wheel on a round stage (no hut)
	------------------------------------------------------------------
	do
		local spin = Instance.new("Model")
		spin.Name = "LuckySpin"
		spin.Parent = lobby
		-- left of the doorway (as you walk up to the vault), in front of the left facade pillar, mirroring the Trail Shop
		-- on the right; scaled to SPIN_SCALE once built
		local pos = ENTRANCE + Vector3.new(59, 0, -24)
		local SPIN_SCALE = 0.72
		local cf = CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
		local function at(x, y, z)
			return cf * CFrame.new(x, y, z)
		end
		local WHITE = Color3.new(1, 1, 1)
		local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder lying flat (round side up)
		local FACE = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder facing forward like a wheel
		-- Round two-step stage with a ring of bulbs
		part(spin, {Name = "Stage", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 30, 30), CFrame = at(0, 0.5, 0) * FLAT, Color = rgb(70, 45, 140)})
		part(spin, {Name = "StageTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 22, 22), CFrame = at(0, 1.5, 0) * FLAT, Color = rgb(120, 80, 230)})
		part(spin, {Name = "StageTrim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 30.4, 30.4), CFrame = at(0, 1.05, 0) * FLAT, Color = Kit.GOLD, Material = M.SmoothPlastic})
		for i = 0, 23 do
			local ang = i / 24 * math.pi * 2
			part(spin, {Name = "StageBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = at(math.cos(ang) * 14.2, 1.3, math.sin(ang) * 14.2), Color = i % 2 == 0 and WHITE or Kit.GOLD, Material = M.Neon, CanCollide = false})
		end
		-- White supports holding the wheel up, and two poles for the sign
		for _, sx in ipairs({-1, 1}) do
			part(spin, {Name = "Leg", Size = Vector3.new(1.6, 16, 1.6), CFrame = at(sx * 3.2, 9.5, 1.2) * CFrame.Angles(0, 0, sx * 0.32), Color = WHITE, Material = M.Marble})
			Kit.cylinder(spin, 27, 1, at(sx * 10.5, 15, 1.2), {Name = "SignPole", Color = WHITE, Material = M.Marble})
			part(spin, {Name = "PoleTop", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = at(sx * 10.5, 29.2, 1.2), Color = Kit.GOLD, Material = M.Neon, CanCollide = false})
		end
		-- The wheel (its own model; every player's game turns it, and spins it to their own prize).
		-- Each prize is a true pie slice: three thin triangles fanned from the centre. Neighbouring slices share their
		-- edges exactly and lie on one plane in front of the face, so no two colours ever overlap or flicker.
		spin.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- clients keep hold of these parts to turn them
		local wheel = Instance.new("Model")
		wheel.Name = "SpinWheel"
		wheel.Parent = spin
		local hub = at(0, 15, 0)
		local n = #C.SPIN_REWARDS
		local step = math.pi * 2 / n
		wheel:SetAttribute("Axis", hub.Position)
		wheel:SetAttribute("Facing", hub.LookVector)
		wheel:SetAttribute("Slices", n)
		part(wheel, {Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 22, 22), CFrame = hub * FACE, Color = Kit.GOLD, Material = M.Metal})
		part(wheel, {Name = "Face", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 20.6, 20.6), CFrame = hub * CFrame.new(0, 0, -0.05) * FACE, Color = rgb(34, 22, 66)})
		-- a point on the wheel: r studs out at angle a (clockwise from the top), z in front of the face
		local function onWheel(r, a, z)
			return (hub * CFrame.Angles(0, 0, -a) * CFrame.new(0, r, z)).Position
		end
		-- a flat triangle from two wedges (the usual right-angle split)
		local function triangle(parent, a, b, c, props)
			local ab, ac, bc = b - a, c - a, c - b
			local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
			if abd > acd and abd > bcd then
				c, a = a, c
			elseif acd > bcd and acd > abd then
				a, b = b, a
			end
			ab, ac, bc = b - a, c - a, c - b
			local right = ac:Cross(ab).Unit
			local up = bc:Cross(right).Unit
			local back = bc.Unit
			local height = math.abs(ab:Dot(up))
			local w1 = Kit.wedge(parent, props)
			w1.Size = Vector3.new(0.2, height, math.abs(ab:Dot(back)))
			w1.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
			local w2 = Kit.wedge(parent, props)
			w2.Size = Vector3.new(0.2, height, math.abs(ac:Dot(back)))
			w2.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		end
		local R, Z = 9.9, -1.0
		for i, reward in ipairs(C.SPIN_REWARDS) do
			local mid = (i - 1) * step
			local props = {Name = "Slice", Color = reward.Color, Material = M.SmoothPlastic, CanCollide = false, CastShadow = false}
			for k = 0, 2 do
				local a0 = mid - step / 2 + k * step / 3
				triangle(wheel, onWheel(0, 0, Z), onWheel(R, a0, Z), onWheel(R, a0 + step / 3, Z), props)
			end
			for _, w in ipairs(wheel:GetChildren()) do
				if w.Name == "Slice" and not w:GetAttribute("Slice") then
					w:SetAttribute("Slice", i)
				end
			end
			-- the prize's icon and name, reading outwards along the slice
			local tag = part(wheel, {Name = "SliceLabel", Size = Vector3.new(3.4, 5.4, 0.05), CFrame = hub * CFrame.Angles(0, 0, -mid) * CFrame.new(0, 6.5, Z - 0.14), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false})
			tag:SetAttribute("Slice", i)
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 40
			sg.LightInfluence = 0
			sg.MaxDistance = 220
			sg.Parent = tag
			local icon = Instance.new("TextLabel")
			icon.BackgroundTransparency = 1
			icon.Size = UDim2.fromScale(1, 0.5)
			icon.Position = UDim2.fromScale(0, 0.02)
			icon.TextScaled = true
			icon.Text = reward.Icon
			icon.Parent = sg
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Size = UDim2.fromScale(0.9, 0.3)
			name.Position = UDim2.fromScale(0.05, 0.54)
			name.Font = Enum.Font.FredokaOne
			name.TextScaled = true
			name.TextWrapped = true
			name.TextColor3 = WHITE
			name.Text = string.upper(reward.Text)
			name.Parent = sg
			local ink = Instance.new("UIStroke")
			ink.Color = reward.Color:Lerp(Color3.new(), 0.65)
			ink.Thickness = 3
			ink.Parent = name
			-- gold divider on the edge between this slice and the next, with a peg the pointer clicks over
			local edge = mid + step / 2
			part(wheel, {Name = "Spoke", Size = Vector3.new(0.24, R - 1.6, 0.12), CFrame = hub * CFrame.Angles(0, 0, -edge) * CFrame.new(0, 1.6 + (R - 1.6) / 2, Z - 0.16), Color = Kit.GOLD, Material = M.Metal, CanCollide = false, CastShadow = false})
			part(wheel, {Name = "RimBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.85, 0.85, 0.85), CFrame = hub * CFrame.Angles(0, 0, -edge) * CFrame.new(0, 10.65, -0.8), Color = WHITE, Material = M.Neon, CanCollide = false})
			part(wheel, {Name = "RimBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = hub * CFrame.Angles(0, 0, -mid) * CFrame.new(0, 10.65, -0.8), Color = rgb(255, 225, 120), Material = M.Neon, CanCollide = false})
		end
		local hubCap = part(wheel, {Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 3.6, 3.6), CFrame = hub * CFrame.new(0, 0, Z - 0.3) * FACE, Color = Kit.GOLD, Material = M.Metal, CanCollide = false})
		part(wheel, {Name = "HubDot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.6, 1.6), CFrame = hub * CFrame.new(0, 0, Z - 0.6) * FACE, Color = rgb(255, 245, 200), Material = M.Neon, CanCollide = false})
		local glow = Instance.new("PointLight")
		glow.Color = rgb(255, 230, 150)
		glow.Range = 20
		glow.Brightness = 1.2
		glow.Parent = hubCap
		-- Red pointer at the top (does not spin; each player's game flicks it as the pegs pass)
		Kit.wedge(spin, {Name = "Pointer", Size = Vector3.new(0.8, 2.6, 2.4), CFrame = hub * CFrame.new(0, 12, -1.3) * CFrame.Angles(math.pi / 2, 0, 0), Color = rgb(230, 40, 50)})
		-- SPIN board on the front of the stage: like the Top 10 board, it's always there and each player's game draws
		-- it (the SPIN button, the free-spin countdown, extra spins and buying one)
		part(spin, {Name = "SpinBoardStand", Size = Vector3.new(9.6, 2.6, 1.6), CFrame = at(0, 3.3, -9.2), Color = rgb(70, 45, 140)})
		part(spin, {Name = "SpinBoard", Size = Vector3.new(10.4, 4, 0.5), CFrame = at(0, 4.9, -9.4) * CFrame.Angles(math.rad(32), 0, 0), Color = rgb(30, 20, 60)})
		-- Sign across the top
		local sign = part(spin, {Name = "Sign", Size = Vector3.new(22, 4.4, 0.8), CFrame = at(0, 29.2, 1.2), Color = rgb(40, 25, 90)})
		local st = Kit.surfaceText(sign, Enum.NormalId.Front, "LUCKY SPIN", Kit.GOLD, 30)
		st.TextStrokeTransparency = 1
		part(spin, {Name = "SignFrame", Size = Vector3.new(23, 5.4, 0.5), CFrame = at(0, 29.2, 1.6), Color = Kit.GOLD})
		for x = -10.5, 10.5, 1.75 do
			for _, y in ipairs({31.9, 26.5}) do
				part(spin, {Name = "SignBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = at(x, y, 0.8), Color = rgb(255, 245, 190), Material = M.Neon, CanCollide = false})
			end
		end
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(rgb(255, 240, 160))
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new(0.6, 0)
		sparkle.Lifetime = NumberRange.new(1, 1.6)
		sparkle.Rate = 8
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Parent = hubCap
		-- Walk up to the front of the stage to spin
		local anchor = part(spin, {Name = "SpinAnchor", Size = Vector3.new(1, 1, 1), CFrame = at(0, 4, -12), Transparency = 1, CanCollide = false})
		W.SpinPrompt = Kit.prompt(anchor, "Spin!", "Lucky Spin", 0, 16)
		-- a little smaller than it was built, about its own feet: the wheel's spin axis moves with it
		spin.WorldPivot = CFrame.new(pos)
		spin:ScaleTo(SPIN_SCALE)
		local wheelModel = spin:FindFirstChild("SpinWheel")
		local axis = wheelModel and wheelModel:GetAttribute("Axis")
		if axis then
			wheelModel:SetAttribute("Axis", pos + (axis - pos) * SPIN_SCALE)
		end
	end

	------------------------------------------------------------------
	-- TOP 10 LEADERBOARD board (players' games draw the board and its Money/Speed tabs)
	------------------------------------------------------------------
	do
		local lb = Instance.new("Model")
		lb.Name = "Leaderboard"
		lb.Parent = lobby
		-- out on the grass, clear of the line of sight from the main path to the Trail Shop
		local pos = ENTRANCE + Vector3.new(-110, 0, -95)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(0.7, 0, -0.7))
		local function at(x, y, z)
			return cf * CFrame.new(x, y, z)
		end
		for _, sx in ipairs({-1, 1}) do
			part(lb, {Name = "Post", Size = Vector3.new(1.6, 26, 1.6), CFrame = at(sx * 12.6, 13, 0.8), Color = rgb(250, 250, 255), Material = M.Marble})
			part(lb, {Name = "PostTop", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = at(sx * 12.6, 26.6, 0.8), Color = Kit.GOLD, Material = M.Neon, CanCollide = false})
		end
		part(lb, {Name = "Frame", Size = Vector3.new(25, 21, 0.6), CFrame = at(0, 14.5, 0.5), Color = Kit.GOLD, Material = M.SmoothPlastic})
		local screen = part(lb, {Name = "LeaderboardScreen", Size = Vector3.new(23.6, 19.6, 0.4), CFrame = at(0, 14.5, 0), Color = rgb(30, 22, 60)})
		screen:SetAttribute("Leaderboard", true)
		part(lb, {Name = "Base", Size = Vector3.new(28, 1, 5), CFrame = at(0, 0.5, 0.8), Color = rgb(70, 45, 140)})
		W.LeaderboardScreen = screen
		W.Center = ENTRANCE -- the island's centre (the fence ring is measured from here)
	end

	------------------------------------------------------------------
	-- INVITE A FRIEND: a character on a glowing pad by the main path.
	-- Walking onto the pad opens Roblox's invite list (handled by the client).
	------------------------------------------------------------------
	do
		local inviteModel = Instance.new("Model")
		inviteModel.Name = "InviteFriend"
		inviteModel.Parent = lobby
		local pos = ENTRANCE + Vector3.new(46, 0, -118)
		local faceCF = CFrame.lookAt(pos, Vector3.new(0, 0, pos.Z))
		local pad = part(inviteModel, {Name = "InvitePad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 14, 14), CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Kit.GOLD, Material = M.Neon, Transparency = 0.15, CanCollide = false})
		pad:SetAttribute("InvitePad", true)
		part(inviteModel, {Name = "InviteRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 16, 16), CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(255, 255, 255), Material = M.SmoothPlastic})
		local touch = part(inviteModel, {Name = "InviteTouch", Size = Vector3.new(12, 6, 12), CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)), Transparency = 1, CanCollide = false})
		touch:SetAttribute("InviteTouch", true)
		local glow = Instance.new("PointLight")
		glow.Color = Kit.GOLD
		glow.Range = 16
		glow.Brightness = 1.5
		glow.Parent = pad
		local rays = Instance.new("ParticleEmitter")
		rays.Color = ColorSequence.new(Kit.GOLD)
		rays.LightEmission = 1
		rays.Size = NumberSequence.new(0.6, 0)
		rays.Lifetime = NumberRange.new(1, 1.6)
		rays.Rate = 25
		rays.Speed = NumberRange.new(3, 6)
		rays.EmissionDirection = Enum.NormalId.Right
		rays.SpreadAngle = Vector2.new(15, 15)
		rays.Parent = pad

		-- A big character stands on the pad. Each player's game swaps it for one of their own friends.
		local npc = makeCharacter(rgb(60, 200, 90), rgb(40, 60, 110), Kit.SKIN)
		local standH = 6
		if npc then
			npc.Name = "Inviter"
			npc:ScaleTo(C.INVITE_SCALE)
			-- stand the feet on the pad
			npc:PivotTo(faceCF)
			local box, size = npc:GetBoundingBox()
			npc:PivotTo(npc:GetPivot() + Vector3.new(0, pos.Y + 0.6 - (box.Position.Y - size.Y / 2), 0))
			standH = size.Y
			npc.Parent = inviteModel
			animateNpc(npc, 6)
		end
		-- The label floats on its own part, so swapping the character keeps it
		local labelPart = part(inviteModel, {Name = "InviteLabel", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos + Vector3.new(0, standH + 1.5, 0)), Transparency = 1, CanCollide = false, CanQuery = false})
		Kit.billboard(labelPart, 520, 130, 2.5, '<font color="#ffd23c">INVITE FRIEND</font>\n<font color="#78ff5a">1st Friend +10% Cash</font>', 160)
		-- the extra-friend bonus, smaller, under the main line
		local board = labelPart:FindFirstChildWhichIsA("BillboardGui")
		local main = board and board:FindFirstChildWhichIsA("TextLabel")
		if main then
			main.Size = UDim2.fromScale(1, 0.74)
			local sub = main:Clone()
			sub.Name = "Sub"
			sub.Text = "+2.5% each additional friend"
			sub.TextColor3 = Color3.fromRGB(200, 255, 190)
			sub.Position = UDim2.fromScale(0.15, 0.76)
			sub.Size = UDim2.fromScale(0.7, 0.22)
			sub.Parent = board
		end
		-- Cash bills that orbit the character (spun by each player's game)
		local orbit = Instance.new("Model")
		orbit.Name = "InviteCash"
		orbit.Parent = inviteModel
		for i = 1, 8 do
			local ang = i * math.pi / 4
			local bill = part(orbit, {Name = "Bill", Size = Vector3.new(1.8, 0.15, 0.9), CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 6, 2.5 + (i % 3) * 2, math.sin(ang) * 6)) * CFrame.Angles(0.4, ang, 0.3), Color = rgb(80, 200, 90), CanCollide = false})
			part(orbit, {Name = "Band", Size = Vector3.new(0.35, 0.18, 0.95), CFrame = bill.CFrame, Color = rgb(255, 215, 60), CanCollide = false})
		end
		orbit:SetAttribute("Center", pos)
	end

	------------------------------------------------------------------
	-- AREA PREVIEWS (copies of each area's first level, shown in the Index)
	------------------------------------------------------------------
	do
		local previews = ReplicatedStorage:FindFirstChild("AreaPreviews")
		if previews then
			previews:Destroy()
		end
		previews = Instance.new("Folder")
		previews.Name = "AreaPreviews"
		for _, L in ipairs(C.LEVELS) do
			if L.Sub == 1 then
				local copy = W.SegModels[L.Index]:Clone()
				-- Keep it light: drop small details (shelf boxes, props) and anything that isn't a part
				for _, d in ipairs(copy:GetDescendants()) do
					if d:IsA("BasePart") then
						if d.Size.Magnitude < 6 then
							d:Destroy()
						end
					elseif not d:IsA("Model") and not d:IsA("SurfaceGui") and not d:IsA("TextLabel") then
						d:Destroy()
					end
				end
				copy.Name = tostring(L.ZoneIndex)
				copy:SetAttribute("Z0", segStart(L.Index))
				copy:SetAttribute("SegLen", L.Len)
				copy.Parent = previews
			end
		end
		previews.Parent = ReplicatedStorage
	end

	-- The Pet Hatchery (built by Pets) stands to the left of the Lucky Spin as you walk up to the vault, close to the door and
	-- facing the lobby square-on, with its low sign and open side toward the path
	do
		local pos = ENTRANCE + Vector3.new(102, 0, -38) -- clear of the console tower's front corner
		W.HatcheryCF = CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
	end
	-- The Fusing Machine stands beside the Trail Shop, in front of the right console tower, facing the same way as the shop
	do
		local pos = ENTRANCE + Vector3.new(-88, 0, -29)
		W.FuseCF = CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
	end

	------------------------------------------------------------------
	-- WHERE THE BASES GO
	------------------------------------------------------------------
	for i = 1, C.NUM_PLOTS do
		local angle = math.rad(-C.BASE_ARC / 2 + (i - 1) * C.BASE_ARC / (C.NUM_PLOTS - 1))
		local pos = ENTRANCE + Vector3.new(math.sin(angle), 0, -math.cos(angle)) * C.BASE_RING_RADIUS
		W.PlotCFrames[i] = CFrame.lookAt(pos, Vector3.new(ENTRANCE.X, 0, ENTRANCE.Z))
	end

	return W
end

return World
