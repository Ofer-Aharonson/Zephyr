local _, ns = ...

-- One chat line the first time Zephyr runs on an account: what it does, how to pause it, and
-- where the switches are. It is never shown again, and never to someone who already used Zephyr.

local Welcome = {}
ns.Welcome = Welcome

local DELAY = 6

function Welcome:Start()
	local global = ns:AccountData()
	if not global or global.welcomed then
		return
	end
	global.welcomed = true
	if not ns.freshInstall then
		return
	end
	-- Wait for the login chat spam to pass so the line is seen.
	C_Timer.After(DELAY, function()
		ns:Print("is on: it loots, sells junk, repairs, opens mail and turns in finished quests. "
			.. "Hold Shift to pause it for one window. Type /zephyr or click the minimap button to change things.")
	end)
end
