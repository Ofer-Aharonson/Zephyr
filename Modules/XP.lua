local _, ns = ...

-- XP per hour, time to level, rested XP, and a summary line when you level up.

local XP = {}
ns.XP = XP

local MIN_SECONDS = 60

local session
local afkSince
local lastXP, lastMax
local mark = time()
local lastMoney

local function NewSession()
	session = { start = time(), away = 0, gained = 0, questXP = 0, quests = 0, kills = 0 }
	if afkSince then
		afkSince = time()
	end
end
NewSession()

-- Seconds in this session, not counting time spent AFK.
local function ActiveSeconds()
	local away = session.away
	if afkSince then
		away = away + (time() - afkSince)
	end
	return time() - session.start - away
end

local function OnAFKChange()
	local afk = UnitIsAFK and UnitIsAFK("player")
	if ns:IsSecret(afk) then
		return
	end
	if afk and not afkSince then
		afkSince = time()
	elseif not afk and afkSince then
		session.away = session.away + (time() - afkSince)
		afkSince = nil
	end
end

-- Starts the XP rate over from now. The level summary keeps its own totals.
function XP:Reset()
	NewSession()
	ns:Print("XP rate starts over from now.")
	if ns.Settings and ns.Settings.Refresh then
		ns.Settings:Refresh()
	end
end

local function MaxLevel()
	if GetMaxPlayerLevel then
		return GetMaxPlayerLevel()
	end
	return MAX_PLAYER_LEVEL or 60
end

local function AtMax()
	return (UnitLevel("player") or 0) >= MaxLevel()
end

local function LevelStats()
	local char = ns:CharData()
	if not char then
		return nil
	end
	local level = UnitLevel("player")
	if type(char.levelStats) ~= "table" or char.levelStats.level ~= level then
		char.levelStats = { level = level, seconds = 0, quests = 0, kills = 0, copper = 0 }
	end
	return char.levelStats
end

-- Adds time played since the last mark. Uses the stored stats as they are, because
-- during PLAYER_LEVEL_UP UnitLevel may already report the new level.
local function Flush()
	local char = ns:CharData()
	local stats = char and char.levelStats
	local now = time()
	if type(stats) == "table" then
		stats.seconds = (stats.seconds or 0) + (now - mark)
	end
	mark = now
end

local function Duration(seconds)
	seconds = math.floor(seconds)
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then
		return hours .. "h " .. minutes .. "m"
	end
	return minutes .. "m"
end

local function Number(value)
	local text = tostring(math.floor(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

local function OnXPUpdate()
	local xp, max = UnitXP("player"), UnitXPMax("player")
	if ns:IsSecret(xp) or ns:IsSecret(max) then
		return
	end
	if lastXP then
		local delta = xp - lastXP
		if delta < 0 and lastMax then
			delta = (lastMax - lastXP) + xp
		end
		if delta > 0 then
			session.gained = session.gained + delta
		end
	end
	lastXP, lastMax = xp, max
end

function XP:Lines()
	if AtMax() then
		return { "Max level." }
	end
	local lines = {}
	local xp, max = UnitXP("player"), UnitXPMax("player")
	if ns:IsSecret(xp) or ns:IsSecret(max) then
		return { "XP is hidden here." }
	end
	local need = max - xp
	local elapsed = ActiveSeconds()
	local rested = GetXPExhaustion and GetXPExhaustion() or nil
	if elapsed >= MIN_SECONDS and session.gained > 0 then
		local perHour = session.gained / elapsed * 3600
		lines[#lines + 1] = "XP per hour: " .. Number(perHour)
		lines[#lines + 1] = "Level in about " .. Duration(need / perHour * 3600)
		local killXP = session.gained - session.questXP
		if session.kills > 0 and killXP > 0 then
			lines[#lines + 1] = "About " .. math.ceil(need / (killXP / session.kills)) .. " kills to level"
		end
		if session.quests > 0 and session.questXP > 0 then
			lines[#lines + 1] = "About " .. math.ceil(need / (session.questXP / session.quests)) .. " quests to level"
		end
	else
		lines[#lines + 1] = "XP per hour: gathering..."
	end
	lines[#lines + 1] = Number(need) .. " XP to level " .. ((UnitLevel("player") or 0) + 1)
	if rested and rested > 0 then
		lines[#lines + 1] = "Rested: " .. Number(rested) .. " XP"
	end
	return lines
end

local function OnLevelUp(newLevel)
	Flush()
	local char = ns:CharData()
	local stats = char and char.levelStats
	if ns:ModuleOption("xp", "levelSummary") and type(stats) == "table" then
		local parts = { Duration(stats.seconds or 0) .. " played on level " .. tostring(stats.level) }
		if (stats.quests or 0) > 0 then
			parts[#parts + 1] = stats.quests .. " quests"
		end
		if (stats.kills or 0) > 0 then
			parts[#parts + 1] = stats.kills .. " kills"
		end
		if (stats.copper or 0) > 0 then
			parts[#parts + 1] = ns:CoinText(stats.copper) .. " earned"
		end
		ns:Say("info", "Level " .. tostring(newLevel) .. "! " .. table.concat(parts, ", ") .. ".")
	end
	if char then
		char.levelStats = { level = newLevel, seconds = 0, quests = 0, kills = 0, copper = 0 }
	end
	mark = time()
end

local hookedBar = false

local function HookBar()
	if hookedBar then
		return
	end
	local bar = _G.MainMenuExpBar or _G.MainMenuBarExpBar
	if not bar or not bar.HookScript then
		return
	end
	hookedBar = true
	bar:HookScript("OnEnter", function(self)
		if not ns:ModuleOn("xp") then
			return
		end
		if not GameTooltip:IsOwned(self) then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
		end
		local lines = XP:Lines()
		for i = 1, #lines do
			GameTooltip:AddLine(lines[i], 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	bar:HookScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

ns:RegisterModule({
	key = "xp",
	name = "XP rate",
	desc = "XP per hour, time to level, kills and quests to level, rested XP, on the XP bar and with /zephyr xp.",
	never = "Counts from when you logged in or last reset it, without your AFK time. A /reload starts it fresh.",
	default = true,
	options = {
		{ key = "levelSummary", name = "Summary line when you level up", default = true },
	},
	commands = {
		xp = function(rest)
			if rest:lower() == "reset" then
				XP:Reset()
				return
			end
			ns:PrintLines(XP:Lines())
		end,
	},
	summary = function()
		if AtMax() then
			return {}
		end
		local lines = XP:Lines()
		return { lines[1], lines[2] }
	end,
	start = function()
		HookBar()
		lastXP, lastMax = UnitXP("player"), UnitXPMax("player")
		if ns:IsSecret(lastXP) or ns:IsSecret(lastMax) then
			lastXP, lastMax = nil, nil
		end
		lastMoney = GetMoney and GetMoney() or 0
		local frame = CreateFrame("Frame")
		OnAFKChange()
		frame:RegisterEvent("PLAYER_XP_UPDATE")
		frame:RegisterEvent("PLAYER_FLAGS_CHANGED")
		frame:RegisterEvent("PLAYER_LEVEL_UP")
		frame:RegisterEvent("PLAYER_LOGOUT")
		frame:RegisterEvent("PLAYER_MONEY")
		frame:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
		pcall(frame.RegisterEvent, frame, "QUEST_TURNED_IN")
		frame:SetScript("OnEvent", function(_, event, ...)
			if event == "PLAYER_LOGOUT" then
				Flush()
				return
			end
			if event == "PLAYER_FLAGS_CHANGED" then
				if (...) == "player" then
					OnAFKChange()
				end
				return
			end
			if not ns:ModuleOn("xp") then
				return
			end
			if event == "PLAYER_XP_UPDATE" then
				OnXPUpdate()
			elseif event == "PLAYER_LEVEL_UP" then
				OnLevelUp(...)
			elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
				session.kills = session.kills + 1
				local stats = LevelStats()
				if stats then
					stats.kills = (stats.kills or 0) + 1
				end
			elseif event == "QUEST_TURNED_IN" then
				local _, xp = ...
				xp = tonumber(xp) or 0
				session.quests = session.quests + 1
				session.questXP = session.questXP + xp
				local stats = LevelStats()
				if stats then
					stats.quests = (stats.quests or 0) + 1
				end
			elseif event == "PLAYER_MONEY" then
				local money = GetMoney()
				if money > lastMoney then
					local stats = LevelStats()
					if stats then
						stats.copper = (stats.copper or 0) + (money - lastMoney)
					end
				end
				lastMoney = money
			end
		end)
	end,
})
