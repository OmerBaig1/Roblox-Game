--[[
	CASE ART: draws the printing on game cases for the ones near this player's camera, and removes it again as they get far away. The server
	only marks each case (CasePackaging.dress: tag CaseArt). Far off, a case is a few pixels of its own plastic colour, so nothing is lost.
	The front cover shows from FRONT_AT studs, the back cover and spines from NEAR_AT. Only a little is drawn per frame, nearest first,
	so running through the vault or into a full base never hitches.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CP = require(ReplicatedStorage:WaitForChild("CasePackaging"))

local FRONT_AT, NEAR_AT, KEEP = 240, 80, 40 -- studs; KEEP is the extra distance before art is removed, so it can't flicker at the edge
local BUDGET = 0.0025 -- seconds of drawing per frame

local cases = {} -- case -> {Level = 0 (bare), 1 (front), 2 (all), Rev}
local queue, head = {}, 1

local function recOf(item)
	return {Name = item:GetAttribute("ArtName"), Rarity = item:GetAttribute("ArtRarity"), Color = item:GetAttribute("ArtColor")}
end

local function add(item)
	if item:IsA("BasePart") then
		cases[item] = {Level = 0, Rev = item:GetAttribute("ArtRev")}
	end
end
CollectionService:GetInstanceAddedSignal("CaseArt"):Connect(add)
CollectionService:GetInstanceRemovedSignal("CaseArt"):Connect(function(item)
	cases[item] = nil
end)
for _, item in ipairs(CollectionService:GetTagged("CaseArt")) do
	add(item)
end

-- brings one case to the level it wants; one step at a time, so a far-off case never costs more than its front
local function work(item, want)
	local st = cases[item]
	if not st or not item.Parent or not item:GetAttribute("ArtName") then
		return
	end
	local rev = item:GetAttribute("ArtRev")
	if rev ~= st.Rev then
		CP.clearArt(item)
		st.Level, st.Rev = 0, rev
	end
	if want < st.Level then
		CP.clearArt(item, want == 1)
		st.Level = want
	elseif st.Level == 0 and want >= 1 then
		CP.dressFront(item, recOf(item), item:GetAttribute("ArtHidden"))
		st.Level = 1
	elseif st.Level == 1 and want == 2 then
		CP.dressNear(item, recOf(item))
		st.Level = 2
	end
end

local nextScan = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now >= nextScan and head > #queue then
		nextScan = now + 0.2
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local at = cam.CFrame.Position
		table.clear(queue)
		head = 1
		for item, st in pairs(cases) do
			local d = (item.Position - at).Magnitude
			local want = st.Level
			if d < NEAR_AT then
				want = 2
			elseif d < FRONT_AT then
				want = (st.Level == 2 and d < NEAR_AT + KEEP) and 2 or 1
			elseif d > FRONT_AT + KEEP then
				want = 0
			end
			if want ~= st.Level or item:GetAttribute("ArtRev") ~= st.Rev then
				table.insert(queue, {Item = item, Want = want, D = d})
			end
		end
		table.sort(queue, function(a, b)
			return a.D < b.D
		end)
	end
	local t0 = os.clock()
	while head <= #queue and os.clock() - t0 < BUDGET do
		local q = queue[head]
		head += 1
		work(q.Item, q.Want)
	end
end)
