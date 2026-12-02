--[[
	STEAL A GAME - BASES (open-concept, one floor)
	A base is a fenced, open yard: rows of glass display cases (6 a row) either side of a clear middle aisle, the TOP 3
	showcase at the back, and a gated entrance at the front. Each base TIER (Starter ... Galaxy) adds rows and has its
	own fence, gate, case and showcase design. The FRONT fixtures (treadmill, cash pad, lock pad, sign) never move.
	Locking closes the gate (each client swings it, StealAGameClient) and turns on invisible walls and a roof that only
	the owner passes (the owner's client makes its own barriers non-solid; the server ejects anyone else who gets in).
	The main script owns the rules; this file only builds and updates the parts.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local CasePackaging = require(ReplicatedStorage:WaitForChild("CasePackaging"))
local TreadModels = require(script.Parent.TreadModels)
local Environment = require(script.Parent.Environment)
local Debris = game:GetService("Debris")

local Base = {}
local C, Kit, M
local FRONT -- local Z of the front fence (the gate)

local PLOT_COLORS = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(90, 160, 255), Color3.fromRGB(90, 220, 120), Color3.fromRGB(255, 200, 70),
	Color3.fromRGB(190, 110, 255), Color3.fromRGB(255, 140, 60), Color3.fromRGB(70, 220, 220), Color3.fromRGB(255, 120, 200),
}

-- case columns, inner pair first: 7 studs of floor between cases, and a 22-stud aisle down the middle. The TOP 3
-- showcase sits within x = +-12.5, so from the gate no row of cases can cover it (on bases up to ~125 deep)
local COLS = {-14, 14, -27, 27}
local ROW0, ROW_GAP -- the first row's distance behind the gate, and the row spacing (Config)
local GATE_HALF = 8          -- the entrance is 16 studs wide
local GATE_TOP = 12          -- where the owner's name hangs over the gate
local ROOF_Y = 40            -- the invisible security roof
local GATE_SOUND = "rbxassetid://9116875342"
Base.PER_ROW = #COLS
Base.GATE_TOP = GATE_TOP

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local WOOD, PAINT, IRON, GOLD = rgb(150, 105, 70), rgb(246, 242, 232), rgb(42, 44, 52), rgb(232, 186, 72)
local MARBLE, STONE, SLATE, SPACE, CYAN = rgb(244, 242, 238), rgb(170, 160, 180), rgb(78, 72, 98), rgb(30, 26, 58), rgb(120, 215, 255)
local CHROME, VIOLET = rgb(215, 220, 232), rgb(160, 110, 255)

-- fence height and post spacing for each tier's design
local STYLE = {
	{H = 4.5, Gap = 8},  -- Starter: white picket fence on wooden posts
	{H = 5, Gap = 8},    -- Deluxe: wrought iron on a stone curb, gold finials
	{H = 5.5, Gap = 10}, -- Mega: low stone wall, iron railings, lantern pillars
	{H = 5.5, Gap = 9},  -- Ultimate: glass panels in gold frames on marble posts
	{H = 5.5, Gap = 9},  -- Legendary: marble balustrade, lamp-lit urn pillars
	{H = 6, Gap = 9},    -- Galaxy: energy panels between neon-edged posts
}

function Base.init(config, kit)
	C, Kit = config, kit
	M = Kit.M
	FRONT = -C.PLOT_D / 2
	ROW0, ROW_GAP = C.BASE_ROW0, C.BASE_ROW_GAP
end

local function style(plot)
	return math.clamp(plot.Tier or 1, 1, #STYLE)
end
local function rowZ(r)
	return FRONT + ROW0 + (r - 1) * ROW_GAP
end
-- how deep a base with this many rows of cases is, gate to back fence
function Base.depth(rows)
	return C.baseDepth(rows)
end
local function backZ(plot)
	return FRONT + plot.D
end
local function midZ(plot)
	return FRONT + plot.D / 2
end
local function showZ(plot)
	return backZ(plot) - 11
end
Base.floorY = function() return 0 end

-- where case i stands: rows front to back, inner columns first
function Base.slotCF(plot, i)
	local row = math.ceil(i / #COLS)
	local x = COLS[(i - 1) % #COLS + 1]
	return plot.CF * CFrame.new(x, 2, rowZ(row))
end

function Base.insidePlot(plot, position)
	local lp = plot.CF:PointToObjectSpace(position)
	return math.abs(lp.X) <= C.PLOT_W / 2 + 12 and lp.Z >= FRONT and lp.Z <= backZ(plot) and lp.Y > -5 and lp.Y < ROOF_Y + 10
end

-- The area insidePlot counts as the base, sideways and front to back: the HUD measures how far away it is
function Base.bounds(plot)
	return C.PLOT_W / 2 + 12, FRONT, backZ(plot)
end

-- Strictly inside the fence (not out on the treadmill or the path)
function Base.insideCore(plot, position)
	local lp = plot.CF:PointToObjectSpace(position)
	return math.abs(lp.X) < C.PLOT_W / 2 - 0.5 and lp.Z > FRONT + 0.6 and lp.Z < backZ(plot) - 0.5 and lp.Y > -5 and lp.Y < ROOF_Y + 10
end

-- Every lock barrier of a base: the gate's laser wall, and the invisible walls and roof
function Base.barriers(plot)
	local list = {plot.Barrier}
	for _, b in ipairs(plot.Security or {}) do
		if b.Parent then
			table.insert(list, b)
		end
	end
	return list
end

-- Lock or unlock: barriers solid (for everyone but the owner, see StealAGameClient), gate shut, lamps red
function Base.setLocked(plot, locked)
	local ownerId = plot.Owner and plot.Owner.UserId or 0
	for _, b in ipairs(Base.barriers(plot)) do
		if b.CanCollide ~= locked then
			b.CanCollide = locked
		end
		b.Transparency = 1
		if b:GetAttribute("OwnerId") ~= ownerId then
			b:SetAttribute("OwnerId", ownerId)
		end
	end
	if plot.Gate and plot.Gate:GetAttribute("Closed") ~= locked then
		plot.Gate:SetAttribute("Closed", locked)
		for _, lamp in ipairs(plot.GateLamps or {}) do
			lamp.Color = locked and rgb(255, 60, 60) or rgb(90, 255, 120)
		end
	end
end

------------------------------------------------------------------
-- PART HELPERS
------------------------------------------------------------------
-- decoration: no collision, touch, queries or shadows (cheap to have hundreds of)
local function deco(parent, props)
	if props.CanCollide == nil then props.CanCollide = false end
	if props.CanQuery == nil then props.CanQuery = false end
	if props.CanTouch == nil then props.CanTouch = false end
	if props.CastShadow == nil then props.CastShadow = false end
	return Kit.part(parent, props)
end
local function decoCyl(parent, h, d, cf, props)
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(h, d, d)
	props.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
	return deco(parent, props)
end
local function ball(parent, d, cf, color, mat)
	return deco(parent, {Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = cf, Color = color, Material = mat or M.SmoothPlastic})
end
local function lamp(parent, part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 10
	l.Brightness = 0.6
	l.Shadows = false
	l.Parent = part
end

------------------------------------------------------------------
-- FENCES: a post every few studs, a panel between each pair, one invisible collider per run
------------------------------------------------------------------
-- cf: on the floor (y = 1 is its top) at the post, local X along the run
local function post(parent, t, cf, H, accent, n)
	local at = function(y) return cf * CFrame.new(0, 1 + y, 0) end
	if t == 1 then
		deco(parent, {Name = "FencePost", Size = Vector3.new(0.9, H + 0.5, 0.9), CFrame = at((H + 0.5) / 2), Color = WOOD, Material = M.WoodPlanks})
		deco(parent, {Name = "PostCap", Size = Vector3.new(1.25, 0.3, 1.25), CFrame = at(H + 0.65), Color = PAINT, Material = M.SmoothPlastic})
	elseif t == 2 then
		deco(parent, {Name = "PostPlinth", Size = Vector3.new(1.5, 0.8, 1.5), CFrame = at(0.4), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "FencePost", Size = Vector3.new(0.8, H, 0.8), CFrame = at(H / 2), Color = IRON, Material = M.Metal})
		deco(parent, {Name = "PostCollar", Size = Vector3.new(1.05, 0.25, 1.05), CFrame = at(H - 0.5), Color = GOLD, Material = M.Metal})
		ball(parent, 0.95, at(H + 0.45), GOLD, M.Metal)
	elseif t == 3 then
		deco(parent, {Name = "FencePost", Size = Vector3.new(2, H + 0.8, 2), CFrame = at((H + 0.8) / 2), Color = STONE, Material = M.Cobblestone})
		deco(parent, {Name = "PostCap", Size = Vector3.new(2.6, 0.5, 2.6), CFrame = at(H + 1.05), Color = SLATE, Material = M.Slate})
		deco(parent, {Name = "LanternBase", Size = Vector3.new(0.9, 0.25, 0.9), CFrame = at(H + 1.42), Color = IRON, Material = M.Metal})
		local glow = deco(parent, {Name = "Lantern", Size = Vector3.new(0.6, 0.8, 0.6), CFrame = at(H + 1.95), Color = rgb(255, 214, 150), Material = M.Neon})
		deco(parent, {Name = "LanternRoof", Size = Vector3.new(1.05, 0.25, 1.05), CFrame = at(H + 2.47), Color = IRON, Material = M.Metal})
		if n % 2 == 0 then lamp(parent, glow, rgb(255, 205, 140), 12) end
	elseif t == 4 then
		deco(parent, {Name = "FencePost", Size = Vector3.new(1.4, H + 0.6, 1.4), CFrame = at((H + 0.6) / 2), Color = MARBLE, Material = M.Marble})
		for _, y in ipairs({0.6, H - 0.2}) do
			deco(parent, {Name = "PostBand", Size = Vector3.new(1.6, 0.25, 1.6), CFrame = at(y), Color = GOLD, Material = M.Metal})
		end
		ball(parent, 1.15, at(H + 1.15), GOLD, M.Metal)
	elseif t == 5 then
		deco(parent, {Name = "PostFoot", Size = Vector3.new(2.4, 0.6, 2.4), CFrame = at(0.3), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "FencePost", Size = Vector3.new(1.9, H, 1.9), CFrame = at(H / 2 + 0.3), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "PostCap", Size = Vector3.new(2.3, 0.35, 2.3), CFrame = at(H + 0.48), Color = GOLD, Material = M.Metal})
		decoCyl(parent, 0.8, 1, at(H + 1.05), {Name = "Urn", Color = GOLD, Material = M.Metal})
		local flame = ball(parent, 0.7, at(H + 1.75), rgb(255, 196, 110), M.Neon)
		if n % 2 == 0 then lamp(parent, flame, rgb(255, 200, 130), 12) end
	else
		deco(parent, {Name = "FencePost", Size = Vector3.new(1.2, H + 1, 1.2), CFrame = at((H + 1) / 2), Color = SPACE, Material = M.Metal})
		for _, sx in ipairs({-1, 1}) do
			deco(parent, {Name = "PostEdge", Size = Vector3.new(0.14, H + 0.6, 0.14), CFrame = cf * CFrame.new(sx * 0.62, 1 + (H + 1) / 2, 0), Color = accent, Material = M.Neon})
		end
		decoCyl(parent, 0.18, 1.9, at(H + 1.9), {Name = "HoloRing", Color = accent, Material = M.Neon, Transparency = 0.25})
		ball(parent, 0.5, at(H + 1.9), CYAN, M.Neon)
	end
end

-- cf: the middle of the panel on the floor, local X along the run; L: its length
local function panel(parent, t, cf, L, H, accent)
	local at = function(x, y, z) return cf * CFrame.new(x, 1 + y, z or 0) end
	if t == 1 then
		for _, y in ipairs({1.3, 3.3}) do
			deco(parent, {Name = "Rail", Size = Vector3.new(L, 0.35, 0.25), CFrame = at(0, y, 0.2), Color = WOOD, Material = M.WoodPlanks})
		end
		local n = math.max(1, math.floor(L / 1.1))
		for k = 1, n do
			deco(parent, {Name = "Picket", Size = Vector3.new(0.55, H - 0.5, 0.14), CFrame = at(-L / 2 + (k - 0.5) * L / n, (H - 0.5) / 2 + 0.1), Color = PAINT, Material = M.WoodPlanks})
		end
	elseif t == 2 then
		deco(parent, {Name = "Curb", Size = Vector3.new(L, 0.7, 1.1), CFrame = at(0, 0.35), Color = rgb(205, 205, 212), Material = M.Concrete})
		for _, y in ipairs({1, H - 1.3, H - 0.35}) do
			deco(parent, {Name = "Rail", Size = Vector3.new(L, 0.25, 0.25), CFrame = at(0, y), Color = IRON, Material = M.Metal})
		end
		local n = math.max(1, math.floor(L / 0.85))
		for k = 1, n do
			local x = -L / 2 + (k - 0.5) * L / n
			deco(parent, {Name = "Bar", Size = Vector3.new(0.16, H - 0.8, 0.16), CFrame = at(x, 0.7 + (H - 0.8) / 2), Color = IRON, Material = M.Metal})
			if k % 2 == 1 then
				deco(parent, {Name = "Spear", Size = Vector3.new(0.26, 0.26, 0.26), CFrame = at(x, H + 0.05) * CFrame.Angles(0, 0, math.rad(45)), Color = GOLD, Material = M.Metal})
			end
		end
	elseif t == 3 then
		deco(parent, {Name = "LowWall", Size = Vector3.new(L, 1.6, 1.3), CFrame = at(0, 0.8), Color = STONE, Material = M.Cobblestone})
		deco(parent, {Name = "Coping", Size = Vector3.new(L + 0.1, 0.3, 1.5), CFrame = at(0, 1.75), Color = SLATE, Material = M.Slate})
		local n = math.max(1, math.floor(L / 0.9))
		for k = 1, n do
			deco(parent, {Name = "Bar", Size = Vector3.new(0.18, H - 1.9, 0.18), CFrame = at(-L / 2 + (k - 0.5) * L / n, 1.9 + (H - 1.9) / 2), Color = IRON, Material = M.Metal})
		end
		deco(parent, {Name = "Rail", Size = Vector3.new(L, 0.3, 0.32), CFrame = at(0, H), Color = VIOLET, Material = M.Metal})
	elseif t == 4 then
		deco(parent, {Name = "Plinth", Size = Vector3.new(L, 0.6, 0.9), CFrame = at(0, 0.3), Color = MARBLE, Material = M.Marble})
		for _, z in ipairs({-0.47, 0.47}) do
			deco(parent, {Name = "Glow", Size = Vector3.new(L, 0.12, 0.08), CFrame = at(0, 0.45, z), Color = accent, Material = M.Neon})
		end
		deco(parent, {Name = "Rail", Size = Vector3.new(L, 0.18, 0.3), CFrame = at(0, 0.69), Color = GOLD, Material = M.Metal})
		deco(parent, {Name = "Pane", Size = Vector3.new(L - 0.1, H - 1.4, 0.2), CFrame = at(0, 0.78 + (H - 1.4) / 2), Color = rgb(205, 232, 255), Material = M.Glass, Transparency = 0.55})
		deco(parent, {Name = "TopRail", Size = Vector3.new(L, 0.35, 0.55), CFrame = at(0, H - 0.45), Color = GOLD, Material = M.Metal})
	elseif t == 5 then
		deco(parent, {Name = "Plinth", Size = Vector3.new(L, 0.8, 1.3), CFrame = at(0, 0.4), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "Handrail", Size = Vector3.new(L, 0.55, 1.3), CFrame = at(0, H - 0.3), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "GoldTrim", Size = Vector3.new(L, 0.12, 1.36), CFrame = at(0, H - 0.62), Color = GOLD, Material = M.Metal})
		local n = math.max(1, math.floor(L / 1.0))
		for k = 1, n do
			decoCyl(parent, H - 1.5, 0.55, at(-L / 2 + (k - 0.5) * L / n, 0.8 + (H - 1.5) / 2), {Name = "Baluster", Color = MARBLE, Material = M.Marble})
		end
	else
		deco(parent, {Name = "Rail", Size = Vector3.new(L, 0.5, 0.6), CFrame = at(0, 0.25), Color = SPACE, Material = M.Metal})
		deco(parent, {Name = "TopRail", Size = Vector3.new(L, 0.4, 0.6), CFrame = at(0, H - 0.2), Color = SPACE, Material = M.Metal})
		for _, y in ipairs({0.55, H + 0.05}) do
			deco(parent, {Name = "Glow", Size = Vector3.new(L, 0.1, 0.65), CFrame = at(0, y), Color = accent, Material = M.Neon})
		end
		deco(parent, {Name = "Field", Size = Vector3.new(L - 0.1, H - 0.9, 0.12), CFrame = at(0, 0.5 + (H - 0.9) / 2), Color = CYAN, Material = M.ForceField, Transparency = 0.1})
	end
end

local function fenceRun(model, plot, x1, z1, x2, z2, startPost, endPost, count)
	local t, S = style(plot), STYLE[style(plot)]
	local a, b = Vector3.new(x1, 0, z1), Vector3.new(x2, 0, z2)
	local L = (b - a).Magnitude
	local dir = (b - a).Unit
	local n = math.max(1, math.floor(L / S.Gap + 0.5))
	local function cfAt(d)
		return plot.CF * CFrame.fromMatrix(a + dir * d, dir, Vector3.yAxis)
	end
	for i = 0, n do
		if (i > 0 or startPost) and (i < n or endPost) then
			count.n += 1
			post(model, t, cfAt(L * i / n), S.H, plot.Accent, count.n)
		end
	end
	local postW = (t == 3 or t == 5) and 2 or 1.2
	for i = 1, n do
		panel(model, t, cfAt(L * (i - 0.5) / n), L / n - postW * 0.5, S.H, plot.Accent)
	end
	-- one plain collider for the whole run (the pretty parts don't collide)
	Kit.part(model, {Name = "FenceCollide", Size = Vector3.new(L, S.H + 0.5, 1), CFrame = cfAt(L / 2) * CFrame.new(0, 1 + (S.H + 0.5) / 2, 0), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false})
end

local function buildFence(model, plot)
	local W2, BACK = C.PLOT_W / 2, backZ(plot)
	local count = {n = 0}
	local gx = GATE_HALF + 1.2 -- the gate pillars' centres
	fenceRun(model, plot, -W2, FRONT, -W2, BACK, true, true, count)
	fenceRun(model, plot, -W2, BACK, W2, BACK, false, false, count)
	fenceRun(model, plot, W2, BACK, W2, FRONT, true, true, count)
	fenceRun(model, plot, -W2, FRONT, -gx - 1.2, FRONT, false, false, count)
	fenceRun(model, plot, gx + 1.2, FRONT, W2, FRONT, false, false, count)
end

------------------------------------------------------------------
-- THE GATE: two leaves on hinges inside a pillared arch. The server leaves them open; every client swings them
-- to match the gate's Closed attribute (StealAGameClient), so the movement is smooth and nothing fights replication.
------------------------------------------------------------------
local function leafParts(leaf, t, hcf, dir, Lg, Hg, accent)
	local at = function(x, y, z) return hcf * CFrame.new(dir * x, y, z or 0) end
	local y0 = 1.1
	if t == 1 then
		local n = 7
		for k = 1, n do
			deco(leaf, {Name = "Board", Size = Vector3.new(Lg / n - 0.08, Hg, 0.25), CFrame = at((k - 0.5) * Lg / n, y0 + Hg / 2), Color = k % 2 == 0 and WOOD or WOOD:Lerp(PAINT, 0.15), Material = M.WoodPlanks})
		end
		for _, y in ipairs({y0 + 1, y0 + Hg - 0.8}) do
			deco(leaf, {Name = "Brace", Size = Vector3.new(Lg - 0.2, 0.45, 0.3), CFrame = at(Lg / 2, y, 0.25), Color = WOOD:Lerp(IRON, 0.3), Material = M.WoodPlanks})
		end
		local rise = Hg - 1.8
		deco(leaf, {Name = "Brace", Size = Vector3.new(math.sqrt(Lg ^ 2 + rise ^ 2) - 0.6, 0.4, 0.3), CFrame = at(Lg / 2, y0 + Hg / 2 - 0.4, 0.25) * CFrame.Angles(0, 0, dir * math.atan2(rise, Lg)), Color = WOOD:Lerp(IRON, 0.3), Material = M.WoodPlanks})
	elseif t == 2 or t == 3 or t == 5 then
		local frame = t == 5 and MARBLE or IRON
		local barC = t == 5 and GOLD or IRON
		for _, y in ipairs({y0 + 0.2, y0 + Hg / 2, y0 + Hg}) do
			deco(leaf, {Name = "FrameBar", Size = Vector3.new(Lg, 0.35, 0.35), CFrame = at(Lg / 2, y), Color = frame, Material = t == 5 and M.Marble or M.Metal})
		end
		for _, x in ipairs({0.18, Lg - 0.18}) do
			deco(leaf, {Name = "FrameSide", Size = Vector3.new(0.35, Hg, 0.35), CFrame = at(x, y0 + Hg / 2), Color = frame, Material = t == 5 and M.Marble or M.Metal})
		end
		local n = math.floor(Lg / 0.7)
		for k = 1, n do
			local x = (k - 0.5) * Lg / n
			deco(leaf, {Name = "Bar", Size = Vector3.new(0.16, Hg - 0.3, 0.16), CFrame = at(x, y0 + Hg / 2 + 0.1), Color = barC, Material = M.Metal})
			if k % 2 == 1 then
				deco(leaf, {Name = "Spear", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(x, y0 + Hg + 0.35) * CFrame.Angles(0, 0, math.rad(45)), Color = GOLD, Material = M.Metal})
			end
		end
		if t == 2 then
			deco(leaf, {Name = "Crest", Size = Vector3.new(1.4, 1.4, 0.18), CFrame = at(Lg / 2, y0 + Hg * 0.72) * CFrame.Angles(0, 0, math.rad(45)), Color = GOLD, Material = M.Metal})
		elseif t == 3 then
			deco(leaf, {Name = "Crest", Size = Vector3.new(1.7, 2.1, 0.22), CFrame = at(Lg / 2, y0 + Hg * 0.7), Color = accent, Material = M.Metal})
			deco(leaf, {Name = "CrestRim", Size = Vector3.new(2, 2.4, 0.16), CFrame = at(Lg / 2, y0 + Hg * 0.7), Color = VIOLET, Material = M.Metal})
		else
			ball(leaf, 1, at(Lg - 0.9, y0 + Hg + 0.9), GOLD, M.Metal)
			for _, dx in ipairs({-0.7, 0.7}) do
				ball(leaf, 0.5, at(Lg - 0.9 + dx, y0 + Hg + 0.55), GOLD, M.Metal)
			end
		end
	elseif t == 4 then
		for _, y in ipairs({y0 + 0.2, y0 + Hg}) do
			deco(leaf, {Name = "FrameBar", Size = Vector3.new(Lg, 0.4, 0.4), CFrame = at(Lg / 2, y), Color = GOLD, Material = M.Metal})
		end
		for _, x in ipairs({0.2, Lg - 0.2}) do
			deco(leaf, {Name = "FrameSide", Size = Vector3.new(0.4, Hg, 0.4), CFrame = at(x, y0 + Hg / 2), Color = GOLD, Material = M.Metal})
		end
		deco(leaf, {Name = "Pane", Size = Vector3.new(Lg - 0.6, Hg - 0.6, 0.15), CFrame = at(Lg / 2, y0 + Hg / 2 + 0.1), Color = rgb(205, 232, 255), Material = M.Glass, Transparency = 0.5})
		deco(leaf, {Name = "Emblem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.8, 1.8), CFrame = at(Lg / 2, y0 + Hg / 2) * CFrame.Angles(0, math.pi / 2, 0), Color = accent, Material = M.Neon})
	else
		for _, y in ipairs({y0 + 0.2, y0 + Hg}) do
			deco(leaf, {Name = "FrameBar", Size = Vector3.new(Lg, 0.45, 0.45), CFrame = at(Lg / 2, y), Color = SPACE, Material = M.Metal})
			deco(leaf, {Name = "Glow", Size = Vector3.new(Lg, 0.1, 0.5), CFrame = at(Lg / 2, y + 0.27), Color = accent, Material = M.Neon})
		end
		for _, x in ipairs({0.22, Lg - 0.22}) do
			deco(leaf, {Name = "FrameSide", Size = Vector3.new(0.45, Hg, 0.45), CFrame = at(x, y0 + Hg / 2), Color = SPACE, Material = M.Metal})
		end
		deco(leaf, {Name = "Field", Size = Vector3.new(Lg - 0.5, Hg - 0.5, 0.12), CFrame = at(Lg / 2, y0 + Hg / 2 + 0.1), Color = CYAN, Material = M.ForceField, Transparency = 0.1})
		for k = 0, 1 do
			for _, s in ipairs({-1, 1}) do
				deco(leaf, {Name = "Chevron", Size = Vector3.new(0.3, 1.6, 0.2), CFrame = at(Lg * 0.4 + k * 1.6, y0 + Hg / 2 + s * 0.55) * CFrame.Angles(0, 0, dir * s * math.rad(-35)), Color = accent, Material = M.Neon})
			end
		end
	end
end

local function buildGate(shell, plot)
	local t, S = style(plot), STYLE[style(plot)]
	local L = plot.Look
	local at = function(x, y, z) return plot.CF * CFrame.new(x, y, z) end
	local gate = Instance.new("Model")
	gate.Name = "Gate"
	gate.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	gate:SetAttribute("Closed", false)
	plot.GateLamps = {}

	-- the two pillars the gate hangs between (no arch or sign: just the gate)
	local gx = GATE_HALF + 1.2
	local pillarC, pillarM = ({WOOD, IRON, STONE, MARBLE, MARBLE, SPACE})[t], ({M.WoodPlanks, M.Metal, M.Cobblestone, M.Marble, M.Marble, M.Metal})[t]
	local trimC, trimM = ({PAINT, GOLD, SLATE, GOLD, GOLD, SPACE})[t], ({M.SmoothPlastic, M.Metal, M.Slate, M.Metal, M.Metal, M.Metal})[t]
	local pillarH = S.H + 3
	local soundAt
	for _, sx in ipairs({-1, 1}) do
		soundAt = Kit.part(gate, {Name = "GatePillar", Size = Vector3.new(2.4, pillarH, 2.4), CFrame = at(sx * gx, 1 + pillarH / 2, FRONT), Color = pillarC, Material = pillarM})
		deco(gate, {Name = "PillarCap", Size = Vector3.new(2.9, 0.5, 2.9), CFrame = at(sx * gx, 1 + pillarH + 0.25, FRONT), Color = trimC, Material = trimM})
		deco(gate, {Name = "PillarFoot", Size = Vector3.new(3, 0.8, 3), CFrame = at(sx * gx, 1.4, FRONT), Color = trimC, Material = trimM})
		if t == 6 then
			for _, dz in ipairs({-1.25, 1.25}) do
				deco(gate, {Name = "PillarGlow", Size = Vector3.new(0.16, pillarH - 1, 0.16), CFrame = at(sx * gx, 1 + pillarH / 2, FRONT + dz), Color = plot.Accent, Material = M.Neon})
			end
		elseif t >= 4 then
			for _, y in ipairs({2.4, pillarH - 0.6}) do
				deco(gate, {Name = "PillarBand", Size = Vector3.new(2.6, 0.3, 2.6), CFrame = at(sx * gx, 1 + y, FRONT), Color = GOLD, Material = M.Metal})
			end
		end
		local lampPart = ball(gate, 1.3, at(sx * gx, 1 + pillarH + 1.15, FRONT), rgb(90, 255, 120), M.Neon)
		lampPart.Name = "GateLamp"
		table.insert(plot.GateLamps, lampPart)
		if t >= 2 then
			-- a banner in the plot's colour hangs on the outside of each pillar
			deco(gate, {Name = "Banner", Size = Vector3.new(1.8, 4.4, 0.15), CFrame = at(sx * gx, 1 + pillarH - 3, FRONT - 1.3), Color = plot.Accent, Material = M.Fabric})
		end
	end

	-- the leaves
	local Lg, Hg = GATE_HALF - 0.08, S.H + 1
	for _, side in ipairs({{"LeafL", -1, 1, -1}, {"LeafR", 1, -1, 1}}) do
		local name, hx, dir, openSign = side[1], side[2], side[3], side[4]
		local leaf = Instance.new("Model")
		leaf.Name = name
		local hcf = at(hx * GATE_HALF, 0, FRONT)
		local hinge = deco(leaf, {Name = "Hinge", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = hcf, Transparency = 1})
		leaf.PrimaryPart = hinge
		leafParts(leaf, t, hcf, dir, Lg, Hg, plot.Accent)
		-- swings inward, round to rest along the inside of the front fence
		local open = openSign * math.rad(100)
		leaf:SetAttribute("ClosedCF", hcf)
		leaf:SetAttribute("OpenAngle", open)
		leaf:PivotTo(hcf * CFrame.Angles(0, open, 0))
		leaf.Parent = gate
	end

	local sound = Instance.new("Sound")
	sound.Name = "GateSound"
	sound.SoundId = GATE_SOUND
	sound.Volume = 0.55
	sound.RollOffMaxDistance = 140
	sound.RollOffMinDistance = 12
	sound.Parent = soundAt

	gate.Parent = shell
	CollectionService:AddTag(gate, "BaseGate")
	plot.Gate = gate
end

------------------------------------------------------------------
-- INVISIBLE SECURITY: walls round the sides and back and a roof, solid only while locked (DoorBarrier: the owner's
-- client lets its owner through, the same as the gate's LaserBarrier)
------------------------------------------------------------------
local function buildSecurity(shell, plot)
	local W, D = C.PLOT_W, plot.D
	local MID, BACK = midZ(plot), backZ(plot)
	local at = function(x, y, z) return plot.CF * CFrame.new(x, y, z) end
	local T = 2.5 -- thick enough that a runner at full speed can't step through in one physics frame, thin enough to leave the gap between neighbours open
	local wide = W + 2 * T + 1
	local function wall(size, cf)
		local b = Kit.part(shell, {Name = "DoorBarrier", Size = size, CFrame = cf, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false})
		table.insert(plot.Security, b)
	end
	plot.Security = {}
	for _, sx in ipairs({-1, 1}) do
		wall(Vector3.new(T, ROOF_Y + 2, D + 2 * T), at(sx * (W / 2 + 0.5 + T / 2), ROOF_Y / 2, MID))
	end
	wall(Vector3.new(wide, ROOF_Y + 2, T), at(0, ROOF_Y / 2, BACK + 0.5 + T / 2))
	-- above the gate's laser wall (which stands 24.5 high), up to the roof
	wall(Vector3.new(wide, ROOF_Y - 24, 1), at(0, 24 + (ROOF_Y - 24) / 2, FRONT))
	wall(Vector3.new(wide, 2, D + 2 * T), at(0, ROOF_Y + 1, MID))
end

------------------------------------------------------------------
-- DISPLAY CASES: a glass box on a pedestal, its design set by the base tier
------------------------------------------------------------------
local GLASS = {rgb(206, 232, 244), rgb(212, 236, 248), rgb(214, 226, 250), rgb(236, 236, 226), rgb(244, 238, 226), rgb(170, 220, 255)}

-- cfB: the middle of the box's floor. w, d: outside width and depth; h: height to the lid
local function glassBox(parent, t, cfB, w, d, h, accent)
	local at = function(x, y, z) return cfB * CFrame.new(x, y, z) end
	local glass = GLASS[t]
	local bevel = rgb(235, 248, 255)
	-- panes: plastic, not the Glass material, which would hide a game's particles. Reflection, two soft glints and a
	-- bright bevel down the edges are what make a clear surface read as glass.
	local function pane(cfPane, pw)
		local ph = h - 0.3
		deco(parent, {Name = "CasePane", Size = Vector3.new(pw, ph, 0.06), CFrame = cfPane, Color = glass, Material = M.SmoothPlastic, Transparency = 0.86, Reflectance = 0.32})
		for _, g in ipairs({{-0.21, 0.12, 0.5}, {-0.07, 0.16, 0.24}}) do
			deco(parent, {Name = "CaseGlint", Size = Vector3.new(g[3], ph * 0.56, 0.02), CFrame = cfPane * CFrame.new(g[1] * pw, g[2] * ph, -0.05) * CFrame.Angles(0, 0, math.rad(-32)), Color = Color3.new(1, 1, 1), Transparency = 0.74})
		end
		for _, s in ipairs({-1, 1}) do
			deco(parent, {Name = "CaseBevel", Size = Vector3.new(0.09, ph - 0.1, 0.08), CFrame = cfPane * CFrame.new(s * (pw / 2 - 0.08), 0, 0), Color = bevel, Transparency = 0.45})
		end
	end
	local py = 0.15 + (h - 0.3) / 2
	pane(at(0, py, -d / 2 + 0.12), w - 0.3)
	pane(at(0, py, d / 2 - 0.12) * CFrame.Angles(0, math.pi, 0), w - 0.3)
	pane(at(-w / 2 + 0.12, py, 0) * CFrame.Angles(0, math.pi / 2, 0), d - 0.3)
	pane(at(w / 2 - 0.12, py, 0) * CFrame.Angles(0, -math.pi / 2, 0), d - 0.3)

	local postC = ({rgb(70, 70, 80), CHROME, rgb(55, 50, 75), GOLD, GOLD, accent})[t]
	local postM = t == 6 and M.Neon or M.Metal
	local postW = ({0.3, 0.24, 0.3, 0.34, 0.42, 0.16})[t]
	local lidC = ({rgb(70, 70, 80), CHROME, rgb(55, 50, 75), GOLD, MARBLE, SPACE})[t]
	local lidM = t == 5 and M.Marble or M.Metal
	for _, cx in ipairs({-1, 1}) do
		for _, cz in ipairs({-1, 1}) do
			local x, z = cx * (w / 2 - postW / 2), cz * (d / 2 - postW / 2)
			deco(parent, {Name = "CasePost", Size = Vector3.new(postW, h, postW), CFrame = at(x, h / 2, z), Color = postC, Material = postM})
			if t == 4 then
				ball(parent, 0.55, at(x, h + 0.55, z), GOLD, M.Metal)
			elseif t == 5 then
				deco(parent, {Name = "Capital", Size = Vector3.new(postW + 0.25, 0.3, postW + 0.25), CFrame = at(x, h - 0.15, z), Color = GOLD, Material = M.Metal})
			end
		end
	end
	local lid = deco(parent, {Name = "CaseLid", Size = Vector3.new(w + 0.2, 0.3, d + 0.2), CFrame = at(0, h + 0.15, 0), Color = lidC, Material = lidM})
	if t == 2 then
		deco(parent, {Name = "LidBevel", Size = Vector3.new(w - 0.6, 0.2, d - 0.6), CFrame = at(0, h + 0.4, 0), Color = CHROME, Material = M.Metal})
	elseif t == 3 then
		deco(parent, {Name = "LidGlow", Size = Vector3.new(w + 0.28, 0.12, d + 0.28), CFrame = at(0, h + 0.02, 0), Color = accent, Material = M.Neon})
	elseif t == 4 then
		deco(parent, {Name = "Molding", Size = Vector3.new(w + 0.5, 0.2, d + 0.5), CFrame = at(0, h - 0.05, 0), Color = GOLD, Material = M.Metal})
	elseif t == 5 then
		deco(parent, {Name = "LidTrim", Size = Vector3.new(w + 0.3, 0.12, d + 0.3), CFrame = at(0, h + 0.33, 0), Color = GOLD, Material = M.Metal})
		decoCyl(parent, 0.5, 0.35, at(0, h + 0.55, 0), {Name = "GemStem", Color = GOLD, Material = M.Metal})
		ball(parent, 0.8, at(0, h + 1.15, 0), accent, M.Neon).Name = "Gem"
	elseif t == 6 then
		decoCyl(parent, 0.1, math.min(w, d) * 0.85, at(0, h + 0.36, 0), {Name = "LidRing", Color = accent, Material = M.Neon})
		for _, cz in ipairs({-1, 1}) do
			deco(parent, {Name = "LidGlow", Size = Vector3.new(w + 0.22, 0.1, 0.1), CFrame = at(0, h + 0.02, cz * (d / 2 + 0.06)), Color = accent, Material = M.Neon})
		end
	end
	if t >= 3 then
		local light = Instance.new("PointLight")
		light.Range = math.max(w, h) + 1
		light.Brightness = 0.4
		light.Color = t == 6 and CYAN or rgb(255, 240, 215)
		light.Shadows = false
		light.Parent = lid
	end
	return lid
end

-- the pedestal under a case (cf: its middle, top at +1); returns how far its front face is from the middle
local function pedestal(parent, t, cf, accent)
	local at = function(y) return cf * CFrame.new(0, y, 0) end
	if t == 1 then
		deco(parent, {Name = "Pedestal", Size = Vector3.new(5.4, 1.75, 5.4), CFrame = at(-0.125), Color = WOOD, Material = M.WoodPlanks})
		deco(parent, {Name = "PedestalTop", Size = Vector3.new(5.8, 0.25, 5.8), CFrame = at(0.875), Color = WOOD:Lerp(IRON, 0.35), Material = M.WoodPlanks})
		return 2.7
	elseif t == 2 then
		deco(parent, {Name = "Plinth", Size = Vector3.new(5.9, 0.6, 5.9), CFrame = at(-0.7), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "Pedestal", Size = Vector3.new(5.3, 1.3, 5.3), CFrame = at(0.25), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "PedestalTop", Size = Vector3.new(5.8, 0.2, 5.8), CFrame = at(0.9), Color = CHROME, Material = M.Metal})
		return 2.65
	elseif t == 3 then
		deco(parent, {Name = "Pedestal", Size = Vector3.new(5.4, 2, 5.4), CFrame = at(0), Color = rgb(45, 40, 60)})
		for _, y in ipairs({-0.6, 0.95}) do
			deco(parent, {Name = "PedestalGlow", Size = Vector3.new(5.5, 0.14, 5.5), CFrame = at(y), Color = accent, Material = M.Neon})
		end
		return 2.7
	elseif t == 4 then
		deco(parent, {Name = "Step", Size = Vector3.new(6.1, 0.5, 6.1), CFrame = at(-0.75), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "Pedestal", Size = Vector3.new(5.5, 1.5, 5.5), CFrame = at(0.25), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "Band", Size = Vector3.new(5.62, 0.2, 5.62), CFrame = at(0.85), Color = GOLD, Material = M.Metal})
		return 2.75
	elseif t == 5 then
		deco(parent, {Name = "Plinth", Size = Vector3.new(6, 0.6, 6), CFrame = at(-0.7), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "Pedestal", Size = Vector3.new(4.6, 1.3, 4.6), CFrame = at(0.25), Color = MARBLE, Material = M.Marble})
		for _, y in ipairs({-0.3, 0.7}) do
			deco(parent, {Name = "Band", Size = Vector3.new(4.72, 0.15, 4.72), CFrame = at(y), Color = GOLD, Material = M.Metal})
		end
		deco(parent, {Name = "PedestalTop", Size = Vector3.new(5.9, 0.25, 5.9), CFrame = at(0.875), Color = MARBLE, Material = M.Marble})
		deco(parent, {Name = "Cushion", Size = Vector3.new(2.8, 0.3, 1.8), CFrame = at(1.15), Color = rgb(150, 25, 45), Material = M.Fabric})
		return 2.3
	end
	decoCyl(parent, 0.7, 6, at(-0.65), {Name = "Pedestal", Color = SPACE, Material = M.Metal})
	decoCyl(parent, 0.14, 6.3, at(-0.28), {Name = "PedestalGlow", Color = accent, Material = M.Neon})
	decoCyl(parent, 1.1, 1.1, at(0.1), {Name = "Emitter", Color = CYAN, Material = M.Neon, Transparency = 0.2})
	decoCyl(parent, 0.4, 5.8, at(0.8), {Name = "PedestalTop", Color = SPACE, Material = M.Metal})
	decoCyl(parent, 0.1, 6, at(1.02), {Name = "PedestalGlow", Color = accent, Material = M.Neon})
	return 3.0
end

local function buildCase(plot, slotIndex, callbacks)
	local t = style(plot)
	local cf = Base.slotCF(plot, slotIndex)
	local accent = plot.Accent

	local model = Instance.new("Model")
	model.Name = "Case" .. slotIndex
	model.Parent = plot.Shell or plot.Model

	-- one plain collider round the whole case: everything you see is decoration
	local ped = Kit.part(model, {Name = "CaseCollide", Size = Vector3.new(6, 8.1, 6), CFrame = cf * CFrame.new(0, 3.05, 0), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false})
	local front = pedestal(model, t, cf, accent)
	glassBox(model, t, cf * CFrame.new(0, 1, 0), 5.5, 5.5, 6.6, accent)
	-- the case's glass floor (RarityFx hangs a rare game's backdrop between it and the lid)
	deco(model, {Name = "CaseBase", Size = Vector3.new(5.1, 0.06, 5.1), CFrame = cf * CFrame.new(0, 1.04, 0), Color = GLASS[t], Transparency = 0.7})
	local number = deco(model, {Name = "CaseNumber", Size = Vector3.new(2.2, 0.8, 0.1), CFrame = cf * CFrame.new(0, -0.15, -front - 0.06), Color = rgb(25, 25, 32)})
	Kit.surfaceText(number, Enum.NormalId.Front, tostring(slotIndex), accent, 30)

	local anchor = Kit.part(model, {Name = "CaseAnchor", Size = Vector3.new(1, 1, 1), CFrame = cf * CFrame.new(0, 3, -3.6), Transparency = 1, CanCollide = false})
	local mainPrompt = Kit.prompt(anchor, "Place game", "Case " .. slotIndex, 0.25, 8, "CasePrompt")
	local sellPrompt = Kit.prompt(anchor, "Sell", "", 0.75, 8, "SellPrompt")
	sellPrompt.KeyboardKeyCode = Enum.KeyCode.F
	sellPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	-- both draw as rows of one small panel (StealAGameClient), like the treadmill's
	mainPrompt.Style = Enum.ProximityPromptStyle.Custom
	sellPrompt.Style = Enum.ProximityPromptStyle.Custom
	mainPrompt:SetAttribute("Kind", "case")
	sellPrompt:SetAttribute("Kind", "sell")

	local slot = {
		Index = slotIndex, Floor = 1, Side = 0, Model = model, Pedestal = ped,
		-- the cover faces the gate, so visitors see it walking in
		ItemCF = cf * CFrame.new(0, 3.8, 0),
		MainPrompt = mainPrompt, SellPrompt = sellPrompt,
		Item = nil, Data = nil, Reserved = false,
	}
	for _, pr in ipairs({mainPrompt, sellPrompt}) do
		pr:SetAttribute("OwnerId", plot.Owner and plot.Owner.UserId or 0)
		pr:SetAttribute("HasGame", false)
	end
	mainPrompt.Triggered:Connect(function(player)
		callbacks.onCase(player, plot, slot)
	end)
	sellPrompt.Triggered:Connect(function(player)
		callbacks.onSell(player, plot, slot)
	end)
	plot.Slots[slotIndex] = slot
	return slot
end

------------------------------------------------------------------
-- THE TOP 3 SHOWCASE: three big glass cases on stepped plinths at the back, #1 in the middle and highest
------------------------------------------------------------------
local function buildShowcase(model, plot)
	local t = style(plot)
	local L = plot.Look
	local Z = showZ(plot)
	local at = function(x, y, z) return plot.CF * CFrame.new(x, y, z) end
	deco(model, {Name = "Dais", Size = Vector3.new(31, 0.8, 16), CFrame = at(0, 1.4, Z), Color = L.Trim, Material = L.TrimMat, CanCollide = true})
	deco(model, {Name = "DaisStep", Size = Vector3.new(31, 0.4, 1.6), CFrame = at(0, 1.2, Z - 8.8), Color = L.Trim, Material = L.TrimMat, CanCollide = true})
	deco(model, {Name = "DaisEdge", Size = Vector3.new(31.2, 0.14, 16.2), CFrame = at(0, 1.84, Z), Color = plot.Accent, Material = t >= 3 and M.Neon or M.SmoothPlastic})
	plot.Podium = {}
	-- three cases side by side, close together in the middle (see COLS)
	local spots = {{x = 0, h = 3, color = rgb(255, 210, 60)}, {x = -9, h = 2, color = rgb(210, 215, 225)}, {x = 9, h = 1.2, color = rgb(215, 140, 80)}}
	for rank, p in ipairs(spots) do
		local y0 = 1.8
		local block = Kit.part(model, {Name = "Podium" .. rank, Size = Vector3.new(7.6, p.h, 7.4), CFrame = at(p.x, y0 + p.h / 2, Z), Color = p.color, Material = M.Marble})
		deco(model, {Name = "PodiumTrim", Size = Vector3.new(7.8, 0.3, 7.6), CFrame = at(p.x, y0 + p.h, Z), Color = p.color:Lerp(Color3.new(1, 1, 1), 0.4)})
		local blockText = Kit.surfaceText(block, Enum.NormalId.Front, "#" .. rank, Color3.new(1, 1, 1), 30)
		local top = y0 + p.h + 0.15
		Kit.part(model, {Name = "ShowcaseCollide", Size = Vector3.new(7, 10.4, 7), CFrame = at(p.x, top + 5.2, Z), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false})
		-- each showcase case is its own model laid out like a display case (CaseLid, CaseBase, CasePost), so RarityFx
		-- can light its frame and play the game's rarity effect round the cover board
		local case = Instance.new("Model")
		case.Name = "Showcase" .. rank
		case.Parent = model
		glassBox(case, t, at(p.x, top, Z), 7, 7, 9.8, plot.Accent)
		deco(case, {Name = "CaseBase", Size = Vector3.new(6.6, 0.06, 6.6), CFrame = at(p.x, top + 0.04, Z), Color = GLASS[t], Transparency = 0.7})
		local board = deco(case, {Name = "PodiumBoard" .. rank, Size = Vector3.new(5.4, 6.75, 0.3), CFrame = at(p.x, top + 0.5 + 3.4, Z + 0.4), Color = rgb(25, 25, 32)})
		deco(case, {Name = "BoardFrame", Size = Vector3.new(5.9, 7.25, 0.2), CFrame = at(p.x, top + 0.5 + 3.4, Z + 0.62), Color = p.color, Material = M.Metal})
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		sg.Parent = board
		plot.Podium[rank] = {Gui = sg, Text = blockText, Key = "", Board = board}
	end
	local title = deco(model, {Name = "PodiumTitle", Size = Vector3.new(14, 2.4, 0.3), CFrame = at(0, 1.8 + 3 + 0.15 + 9.8 + 2.4, Z), Color = rgb(25, 25, 32)})
	Kit.surfaceText(title, Enum.NormalId.Front, "TOP GAMES", Kit.GOLD, 30)
end

------------------------------------------------------------------
-- THE SHELL: floor, fence, gate, security, showcase (rebuilt whenever the tier changes)
------------------------------------------------------------------
local function buildShell(plot)
	local t = style(plot)
	local W, D = C.PLOT_W, plot.D
	local L = plot.Look
	local accent = plot.Accent
	local at = function(x, y, z) return plot.CF * CFrame.new(x, y, z) end
	local MID = midZ(plot)

	local model = Instance.new("Model")
	model.Name = "Shell"
	model.Parent = plot.Model
	plot.Shell = model

	-- the floor runs a stud past the fence on every side, so the fence stands on it
	Kit.part(model, {Name = "Floor", Size = Vector3.new(W + 2, 1, D + 2), CFrame = at(0, 0.5, MID), Color = L.Floor, Material = L.FloorMat})
	deco(model, {Name = "FloorTrim", Size = Vector3.new(W + 3, 0.4, D + 3), CFrame = at(0, 0.2, MID), Color = accent})
	-- checkered entrance, then a carpet runner up the aisle to the showcase
	for col = 0, 3 do
		for row = 0, 3 do
			if (col + row) % 2 == 0 then
				deco(model, {Name = "Tile", Size = Vector3.new(4, 0.06, 4), CFrame = at(-6 + col * 4, 1.03, FRONT + 2 + row * 4), Color = L.Tile, Material = L.FloorMat})
			end
		end
	end
	local runStart, runEnd = FRONT + 17, showZ(plot) - 9.6
	deco(model, {Name = "Runner", Size = Vector3.new(9, 0.08, runEnd - runStart), CFrame = at(0, 1.04, (runStart + runEnd) / 2), Color = accent:Lerp(Color3.new(1, 1, 1), 0.15), Material = M.Fabric})
	deco(model, {Name = "RunnerEdge", Size = Vector3.new(10, 0.06, runEnd - runStart + 1), CFrame = at(0, 1.02, (runStart + runEnd) / 2), Color = L.Trim, Material = L.TrimMat})

	local fence = Instance.new("Model")
	fence.Name = "Fence"
	fence.Parent = model
	buildFence(fence, plot)
	buildGate(model, plot)
	buildSecurity(model, plot)
	buildShowcase(model, plot)
	plot.FloorModels = {model}
end

-- Switch the base to a tier (rebuilds the shell; the caller takes the games out first)
function Base.setTier(plot, t)
	if plot.Tier == t and plot.Shell then
		return false
	end
	local tier = C.BASE_TIERS[t]
	plot.Tier, plot.Look = t, tier
	plot.Rows = tier.Rows
	plot.Capacity = C.tierCapacity(t)
	plot.PerFloor = plot.Capacity
	plot.D = Base.depth(tier.Rows)
	local mostRows = 0
	for _, each in ipairs(C.BASE_TIERS) do
		mostRows = math.max(mostRows, each.Rows)
	end
	Environment.baseFootprint(plot.CF, C.PLOT_W + 2, FRONT, FRONT + plot.D, FRONT + Base.depth(mostRows))
	for _, slot in pairs(plot.Slots) do
		if slot.Item then
			slot.Item:Destroy()
		end
		if slot.Model and slot.Model.Parent then
			slot.Model:Destroy()
		end
	end
	plot.Slots = {}
	plot.Floors, plot.Cases = 1, 0
	if plot.PlaceholderModel then
		plot.PlaceholderModel:Destroy()
		plot.PlaceholderModel = nil
	end
	if plot.Shell then
		plot.Shell:Destroy()
	end
	buildShell(plot)
	return true
end

------------------------------------------------------------------
-- A NEW PLOT (fixtures at the front that never move)
------------------------------------------------------------------
function Base.new(index, cf, parent)
	local part = Kit.part
	local W = C.PLOT_W
	local accent = PLOT_COLORS[(index - 1) % #PLOT_COLORS + 1]
	local at = function(x, y, z) return cf * CFrame.new(x, y, z) end

	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model.Parent = parent

	local plot = {
		Index = index, CF = cf, Model = model, Accent = accent, Owner = nil,
		Slots = {}, Floors = 1, Cases = 0, FloorModels = {}, Bank = 0, LockedUntil = 0,
		Runner = nil, Slats = {}, Security = {},
		-- the treadmill sits in the front yard, a little to the right of the entrance and well clear
		-- of it, with its console facing out toward the lobby
		TreadCF = cf * CFrame.new(C.TREAD_OFFSET_X, 0, FRONT - C.TREAD_OFFSET_Z),
		Spawn = cf * CFrame.new(0, 4, FRONT + 10),
		Podium = {},
	}

	-- the gate's lock wall, the full width of the base (the Tutorial finds your base by it)
	plot.Barrier = part(model, {Name = "LaserBarrier", Size = Vector3.new(W + 9, 24, 0.8), CFrame = at(0, 12.5, FRONT), Color = rgb(255, 40, 40), Material = M.Neon, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false})
	local signPart = part(model, {Name = "Sign", Size = Vector3.new(1, 1, 1), CFrame = at(0, GATE_TOP + 4, FRONT), Transparency = 1, CanCollide = false})
	plot.SignPart = signPart
	plot.SignLabel = Kit.billboard(signPart, 620, 110, 3, "Empty Base", 400)
	-- the treadmill stands on its own platform in the front yard
	part(model, {Name = "TreadPad", Size = Vector3.new(11, 1, 17.6), CFrame = plot.TreadCF * CFrame.new(0, 0.5, -11), Color = rgb(235, 235, 245), Material = M.Marble})
	part(model, {Name = "TreadPadTrim", Size = Vector3.new(11.6, 0.5, 18.2), CFrame = plot.TreadCF * CFrame.new(0, 0.25, -11), Color = accent, Material = M.SmoothPlastic})
	-- where the belt slats sit; the main script slides them along from here
	plot.BeltCF = plot.TreadCF * TreadModels.ORIGIN * CFrame.new(0, TreadModels.SLAT_Y, 0)

	-- Potted bushes in the front corners, inside the fence
	for _, sx in ipairs({-1, 1}) do
		Kit.cylinder(model, 2.4, 3.4, at(sx * (W / 2 - 4), 2.2, FRONT + 4), {Name = "Pot", Color = rgb(170, 95, 60), Material = M.Concrete})
		part(model, {Name = "Bush", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = at(sx * (W / 2 - 4), 4.8, FRONT + 4), Color = rgb(60, 175, 70), Material = M.Grass, CanCollide = false})
	end

	-- Cash pad
	plot.Pad = part(model, {Name = "CollectPad", Size = Vector3.new(9, 0.4, 9), CFrame = at(-18, 1.2, FRONT + 8), Color = rgb(40, 220, 90), Material = M.Neon})
	plot.PadLabel = Kit.billboard(plot.Pad, 220, 70, 3.5, "$0")

	-- Lock pad: step on it to lock your base
	local lockButton = part(model, {Name = "LockPad", Size = Vector3.new(6, 0.5, 6), CFrame = at(15, 1.25, FRONT + 7), Color = rgb(235, 60, 60), Material = M.Neon})
	part(model, {Name = "LockPadRim", Size = Vector3.new(7, 0.3, 7), CFrame = at(15, 1.1, FRONT + 7), Color = rgb(255, 255, 255), Material = M.SmoothPlastic})
	plot.LockButton = lockButton
	plot.LockLabel = Kit.billboard(lockButton, 230, 60, 4.5, "LOCK BASE")
	-- UNLOCK console beside it: hold E (or hold on a phone) to unlock early
	do
		local kx, kz = 22.5, FRONT + 7
		local stand = part(model, {Name = "UnlockStand", Size = Vector3.new(2.6, 3.4, 1.4), CFrame = at(kx, 2.7, kz), Color = rgb(40, 40, 55), Material = M.Metal})
		-- the panel faces into the base, where its owner stands
		local panelCF = at(kx, 4.6, kz + 0.3) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.rad(-30), 0, 0)
		part(model, {Name = "UnlockPanel", Size = Vector3.new(3.2, 0.4, 2.6), CFrame = panelCF, Color = rgb(40, 40, 55)})
		part(model, {Name = "UnlockPanelTrim", Size = Vector3.new(3.6, 0.3, 3), CFrame = panelCF * CFrame.new(0, -0.15, 0), Color = rgb(255, 255, 255)})
		local btn = part(model, {Name = "UnlockButton", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.8, 1.8), CFrame = panelCF * CFrame.new(0, 0.35, 0.3) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(70, 220, 110), Material = M.Neon})
		-- a small floating label: always upright and facing whoever walks up to it
		local label = Kit.billboard(btn, 110, 32, 1.7, "UNLOCK", 40)
		label.TextColor3 = Color3.fromRGB(90, 255, 140)
		plot.UnlockButton = btn
		plot.UnlockPrompt = Kit.prompt(btn, "Hold to Unlock", "Base Lock", 1.5, 8, "OwnerOnlyPrompt")
		plot.UnlockPrompt.MaxActivationDistance = 0 -- turned on only while the base is locked
	end

	-- Treadmill prompts live on an invisible part that never gets rebuilt; only the base's owner sees them
	-- (OwnerId is set by the main script's rebuildTreadmill)
	local treadAnchor = part(model, {Name = "TreadmillAnchor", Size = Vector3.new(1, 1, 1), CFrame = plot.TreadCF * CFrame.new(0, 3, -10), Transparency = 1, CanCollide = false})
	plot.RunPrompt = Kit.prompt(treadAnchor, "Run on Treadmill", "Treadmill", 0, 9, "OwnerOnlyPrompt")
	plot.TreadUpgradePrompt = Kit.prompt(treadAnchor, "Upgrade Treadmill", "Treadmill", 0.3, 9, "OwnerOnlyPrompt")
	plot.TreadUpgradePrompt.KeyboardKeyCode = Enum.KeyCode.F
	plot.TreadUpgradePrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	-- both draw as small keycaps beside the treadmill's console (StealAGameClient), not the default big cards that
	-- covered the runner
	plot.RunPrompt.Style = Enum.ProximityPromptStyle.Custom
	plot.TreadUpgradePrompt.Style = Enum.ProximityPromptStyle.Custom
	-- what the panel shows comes from these (the main script keeps Running, Cost and Maxed up to date)
	plot.RunPrompt:SetAttribute("Kind", "run")
	plot.TreadUpgradePrompt:SetAttribute("Kind", "upgrade")
	local treadLabelPart = part(model, {Name = "TreadmillLabel", Size = Vector3.new(1, 1, 1), CFrame = plot.TreadCF * CFrame.new(0, 14.2, -16), Transparency = 1, CanCollide = false})
	plot.TreadLabel = Kit.billboard(treadLabelPart, 260, 64, 1, "TREADMILL", 90)

	Base.setTier(plot, 1)
	return plot
end

-- Make the base have exactly this many cases (adds or removes). `floors` is kept for callers: bases have one floor.
function Base.setLayout(plot, floors, cases, callbacks)
	cases = math.min(cases, plot.Capacity)
	for i = #plot.Slots, 1, -1 do
		if i > cases and plot.Slots[i] then
			local slot = plot.Slots[i]
			if slot.Item then
				slot.Item:Destroy()
			end
			if slot.Model.Parent then
				slot.Model:Destroy()
			end
			plot.Slots[i] = nil
		end
	end
	for i = 1, cases do
		if not plot.Slots[i] then
			buildCase(plot, i, callbacks)
		end
	end
	plot.Floors, plot.Cases = 1, cases
	Environment.quiet(plot.Model, {LaserBarrier = true, DoorBarrier = true})
end

------------------------------------------------------------------
-- UPGRADE SPOTS: glowing outlines where future cases go (the next one can be bought right there), or a big
-- "UPGRADE BASE" spot in the aisle when every case of this tier is bought.
------------------------------------------------------------------
function Base.setPlaceholders(plot, nextKind, costText, onBuy)
	local part = Kit.part
	if plot.PlaceholderModel then
		plot.PlaceholderModel:Destroy()
		plot.PlaceholderModel = nil
	end
	if not plot.Owner then return end
	local model = Instance.new("Model")
	model.Name = "UpgradeSpots"
	model.Parent = plot.Model
	plot.PlaceholderModel = model
	local ownerId = plot.Owner.UserId

	local function buyPrompt(parent, action, object, distance)
		local pr = Kit.prompt(parent, action, object, 0.3, distance, "OwnerOnlyPrompt")
		pr:SetAttribute("OwnerId", ownerId)
		pr.Triggered:Connect(function(player)
			onBuy(player, plot)
		end)
	end

	for i = plot.Cases + 1, plot.Capacity do
		local cf = Base.slotCF(plot, i)
		local isNext = (i == plot.Cases + 1) and nextKind == "case"
		local color = isNext and Kit.GOLD or rgb(130, 130, 150)
		local pad = part(model, {Name = "CaseSpot", Size = Vector3.new(5.6, 0.2, 5.6), CFrame = cf * CFrame.new(0, -0.9, 0), Color = color, Material = isNext and M.Neon or M.SmoothPlastic, Transparency = isNext and 0.45 or 0.7, CanCollide = false})
		part(model, {Name = "CaseGhost", Size = Vector3.new(5.3, 7.5, 5.3), CFrame = cf * CFrame.new(0, 2.85, 0), Color = color, Material = M.ForceField, Transparency = isNext and 0.45 or 0.75, CanCollide = false, CanQuery = false})
		local text = isNext
			and string.format('<font color="#ffd23c">ADD CASE %d</font>\n%s', i, costText)
			or ('<font color="#9696aa">LOCKED</font>\nCase ' .. i)
		Kit.billboard(pad, 230, 70, 9, text, isNext and 80 or 22)
		if isNext then
			buyPrompt(pad, "Buy case (" .. costText .. ")", "Case " .. i, 9)
		end
	end

	if nextKind == "tier" then
		-- a big glowing spot in the free corner beside the TOP 3 showcase (in the aisle it hid the showcase)
		local nextTier = C.BASE_TIERS[plot.Tier + 1]
		local spotCF = plot.CF * CFrame.new(-27, 1.15, showZ(plot))
		local spot = part(model, {Name = "TierSpot", Size = Vector3.new(10, 0.3, 10), CFrame = spotCF, Color = Kit.GOLD, Material = M.Neon, Transparency = 0.15, CanCollide = false})
		part(model, {Name = "TierBeam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 6, 6), CFrame = spotCF * CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Kit.GOLD, Material = M.ForceField, Transparency = 0.3, CanCollide = false, CanQuery = false})
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Kit.GOLD
		sp.Parent = spot
		Kit.billboard(spot, 340, 110, 9, string.format('<font color="#ffd23c">UPGRADE BASE</font>\n%s\n%s', string.upper(nextTier.Name), costText), 220)
		buyPrompt(spot, "Upgrade to " .. nextTier.Name .. " (" .. costText .. ")", "Base Upgrade", 12)
	end
end

------------------------------------------------------------------
-- TREADMILL: every level is its own machine, built by TreadModels; this swaps it in
------------------------------------------------------------------
Base.SLAT_COUNT, Base.SLAT_GAP = TreadModels.SLAT_COUNT, TreadModels.SLAT_GAP
Base.BELT_START = TreadModels.BELT_START
Base.BELT_TOP = TreadModels.ORIGIN.Y + TreadModels.BELT_TOP -- the belt's height above the ground

function Base.rebuildTreadmill(plot, level, labelText, reveal)
	local old = plot.TreadModel
	if old and reveal then
		-- the bought-over machine stays a moment so clients can break it apart (TreadFx)
		old.Name = "OldTreadmill"
		old:RemoveTag("TreadBelt")
		for _, d in ipairs(old:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d:RemoveTag("BeltSlat")
			elseif d:IsA("Sound") then
				d:Destroy()
			end
		end
		old:AddTag("TreadOld")
		Debris:AddItem(old, 1)
	elseif old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Treadmill"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the client animates it, so it must arrive whole
	model:SetAttribute("MachineName", TreadModels.get(level).Name)
	if reveal then
		model:SetAttribute("RevealAt", workspace:GetServerTimeNow())
	end
	plot.Slats = TreadModels.build(level, model, plot.TreadCF)
	-- the client runs the belt from these (StealAGameClient), so the server sends nothing per frame
	for i, slat in ipairs(plot.Slats) do
		slat:SetAttribute("SlatIndex", i)
		slat:AddTag("BeltSlat")
	end
	model:SetAttribute("BeltCF", plot.BeltCF)
	model:SetAttribute("BeltSpeed", 0)
	model:SetAttribute("Vacant", plot.Owner == nil) -- nobody's base: its machine stands still (TreadFx)
	model:AddTag("TreadBelt")
	model.Parent = plot.Model
	plot.TreadModel = model
	plot.TreadLabel.Text = labelText
end

------------------------------------------------------------------
-- TOP 3 SHOWCASE
------------------------------------------------------------------
function Base.updatePodium(plot, top)
	for rank = 1, 3 do
		local spot = plot.Podium[rank]
		local g = top[rank]
		local key = g and (g.Name .. "|" .. g.IncomeText .. "|" .. tostring(g.R)) or ""
		if spot and spot.Key ~= key then
			spot.Key = key
			spot.Gui:ClearAllChildren()
			-- the rarity effect, the same one the game has in its own case (drawn by RarityFx on each client)
			local board = spot.Board
			if board then
				if g and g.R then
					board:SetAttribute("FxRarity", g.R)
					board:SetAttribute("FxTheme", g.Theme or "")
					board:AddTag("RarityFx")
				else
					board:RemoveTag("RarityFx")
					board:SetAttribute("FxRarity", nil)
				end
			end
			if g then
				CasePackaging.Cover({Name = g.Name, Rarity = g.Rarity, Color = g.Color}).Parent = spot.Gui
				spot.Text.Text = string.format('#%d\n<font color="#5aff78">%s</font>', rank, g.IncomeText)
			else
				local t = Instance.new("TextLabel")
				t.Size = UDim2.fromScale(1, 1)
				t.BackgroundTransparency = 1
				t.Font = Enum.Font.FredokaOne
				t.TextScaled = true
				t.TextColor3 = Color3.fromRGB(120, 120, 135)
				t.Text = "?"
				t.Parent = spot.Gui
				spot.Text.Text = "#" .. rank
			end
		end
	end
end

return Base
