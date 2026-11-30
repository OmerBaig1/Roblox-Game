-- Tests for the one-floor bases: each tier holds more than the one before, a fully upgraded base holds 20 games,
-- upgrades run cases then tiers to the end, and old saves keep their tier with extra case slots refunded.
return function(t)
	local C = require(game:GetService("ServerScriptService").StealAGame.Config)
	local expect = t.expect

	t.test("tiers grow to 20 cases", function()
		for i = 2, #C.BASE_TIERS do
			expect.truthy(C.tierCapacity(i) > C.tierCapacity(i - 1))
		end
		expect.equal(C.tierCapacity(#C.BASE_TIERS), 20)
		expect.truthy(C.tierCapacity(1) >= C.START_CASES)
		for _, tier in ipairs(C.BASE_TIERS) do
			expect.equal(tier.Rows, math.ceil(tier.Cases / C.CASES_PER_ROW))
		end
	end)

	t.test("upgrades: cases until full, then the next tier, to the top", function()
		local prevCases, prevTier = C.START_CASES, 1
		for n = 1, C.MAX_UPGRADES do
			local floors, cases, tier = C.baseLayout(n)
			expect.equal(floors, 1)
			expect.truthy(cases <= C.tierCapacity(tier))
			if tier == prevTier then
				expect.equal(cases, prevCases + 1)
			else
				expect.equal(tier, prevTier + 1)
				expect.equal(prevCases, C.tierCapacity(prevTier))
			end
			prevCases, prevTier = cases, tier
		end
		expect.equal(prevTier, #C.BASE_TIERS)
		expect.equal(prevCases, 20)
		expect.equal(C.nextUpgrade(1, prevCases, prevTier), nil)
	end)

	t.test("old saves keep their tier; cases over the limit are refunded", function()
		for _, version in ipairs({nil, 2}) do
			for old = 0, 140 do
				local n, refund = C.migrateUpgrades(old, version)
				local _, c, tier = C.baseLayout(n)
				expect.truthy(c >= C.START_CASES and c <= C.tierCapacity(tier))
				expect.truthy(refund >= 0)
			end
		end
		expect.equal(C.migrateUpgrades(0), 0)
		-- a Deluxe base with 21 cases (two floors) stays Deluxe, keeps 10, gets 11 refunded
		local old = 0
		while true do
			local _, c, t2 = C.oldBaseLayout(old)
			if t2 == 2 and c == 21 then break end
			old += 1
		end
		local n, refund = C.migrateUpgrades(old)
		local _, c, tier = C.baseLayout(n)
		expect.equal(tier, 2)
		expect.equal(c, 10)
		expect.truthy(refund > 0)
	end)
end
