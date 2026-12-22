-- XP per hour: AFK time does not count, and reset starts over.

return function(T, World)
	local function Setup()
		local w = World.new()
		w:login()
		w:slash("xp reset")
		return w
	end

	local function Gain(w, amount)
		w.xp = w.xp + amount
		w:fire("PLAYER_XP_UPDATE")
	end

	local function SetAFK(w, afk)
		w.afk = afk
		w:fire("PLAYER_FLAGS_CHANGED", "player")
	end

	T.test("time spent AFK does not lower the rate", function()
		local w = Setup()
		Gain(w, 100)
		w:advance(1800)
		T.eq(w.ns.XP:Lines()[1], "XP per hour: 200", "before AFK")
		SetAFK(w, true)
		w:advance(7200)
		T.eq(w.ns.XP:Lines()[1], "XP per hour: 200", "while AFK")
		SetAFK(w, false)
		w:advance(1800)
		T.eq(w.ns.XP:Lines()[1], "XP per hour: 100", "after coming back")
	end)

	T.test("someone else's AFK flag is ignored", function()
		local w = Setup()
		w.afk = true
		w:fire("PLAYER_FLAGS_CHANGED", "party1")
		Gain(w, 100)
		w:advance(3600)
		T.eq(w.ns.XP:Lines()[1], "XP per hour: 100", "rate")
	end)

	T.test("reset starts the rate over, also while AFK", function()
		local w = Setup()
		Gain(w, 500)
		w:advance(3600)
		SetAFK(w, true)
		w:advance(600)
		w:slash("xp reset")
		w:advance(600)
		SetAFK(w, false)
		Gain(w, 50)
		w:advance(3600)
		T.eq(w.ns.XP:Lines()[1], "XP per hour: 50", "rate after reset")
	end)
end
