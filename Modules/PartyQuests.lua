local _, ns = ...

-- Optional: tells your party when one of your quest objectives moves ("Kobold Vermin slain: 7/10").
-- Off by default. Party chat only, never say, yell, raid or a channel.

local THROTTLE = 1.5
local lastText
local lastTime = 0

local function OnInfo(...)
	local message
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if type(value) == "string" then
			message = value
		end
	end
	if not message or ns:IsSecret(message) then
		return
	end
	local _, have, need = message:match("^(.+): (%d+)/(%d+)$")
	if not have then
		return
	end
	have, need = tonumber(have), tonumber(need)
	if ns:ModuleOption("partyquests", "onlyDone") and have < need then
		return
	end
	if not IsInGroup or not IsInGroup() or (IsInRaid and IsInRaid()) then
		return
	end
	local now = GetTime()
	if message == lastText and now - lastTime < THROTTLE then
		return
	end
	lastText, lastTime = message, now
	if SendChatMessage then
		SendChatMessage("Quest: " .. message, "PARTY")
	end
end

ns:RegisterModule({
	key = "partyquests",
	name = "Party quest progress",
	desc = "Tells your party when one of your quest objectives moves, like \"Kobold Vermin slain: 7/10\".",
	never = "Off unless you turn it on. Party chat only, never in a raid, say or yell.",
	default = false,
	options = {
		{ key = "onlyDone", name = "Only when an objective is finished", default = false },
	},
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("UI_INFO_MESSAGE")
		frame:SetScript("OnEvent", function(_, _, ...)
			if ns:ModuleOn("partyquests") then
				OnInfo(...)
			end
		end)
	end,
})
