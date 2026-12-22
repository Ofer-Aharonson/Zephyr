local _, ns = ...

-- Puts a coin on the quest reward choice that sells for the most. Display only: the player
-- still picks the reward.

local Rewards = {}
ns.Rewards = Rewards

local COIN = "Interface\\Buttons\\UI-GroupLoot-Coin-Up"
local MARK_SIZE = 18

local choosing = false
local updatePending = false

-- Index and copper value of the best-selling choice. nil when there is no choice to make, all
-- choices sell for the same, or the game has not loaded one of the items yet.
function Rewards:Best()
	local choices = GetNumQuestChoices and GetNumQuestChoices() or 0
	if choices < 2 or not GetQuestItemLink or not GetQuestItemInfo then
		return nil
	end
	local best, bestValue, lowest
	for i = 1, choices do
		local link = GetQuestItemLink("choice", i)
		local name, price, _
		if link then
			name, _, _, _, _, _, _, _, _, _, price = C_Item.GetItemInfo(link)
		end
		if not name then
			return nil
		end
		local _, _, count = GetQuestItemInfo("choice", i)
		local value = (price or 0) * math.max(count or 1, 1)
		if not best or value > bestValue then
			best, bestValue = i, value
		end
		if not lowest or value < lowest then
			lowest = value
		end
	end
	if bestValue == lowest then
		return nil
	end
	return best, bestValue
end

local function EachChoiceButton(fn)
	local frame = _G.QuestInfoRewardsFrame
	local buttons = frame and frame.RewardButtons
	if type(buttons) ~= "table" then
		return
	end
	for _, button in pairs(buttons) do
		fn(button)
	end
end

local function EnsureMark(button)
	if not button.ZephyrBestMark then
		local mark = button:CreateTexture(nil, "OVERLAY", nil, 7)
		mark:SetTexture(COIN)
		mark:SetSize(MARK_SIZE, MARK_SIZE)
		mark:SetPoint("TOPLEFT", button, "TOPLEFT", -4, 4)
		mark:Hide()
		button.ZephyrBestMark = mark
		button:HookScript("OnEnter", function(self)
			if self.ZephyrBestMark:IsShown() and self.zephyrValue then
				GameTooltip:AddLine("Sells for the most: " .. ns:CoinText(self.zephyrValue) .. ".", 1, 0.82, 0)
				GameTooltip:Show()
			end
		end)
	end
	return button.ZephyrBestMark
end

function Rewards:Update()
	local best, value
	if choosing and ns:ModuleOn("rewards") then
		best, value = self:Best()
	end
	EachChoiceButton(function(button)
		if best and button.type == "choice" and button:GetID() == best and button:IsShown() then
			button.zephyrValue = value
			EnsureMark(button):Show()
		elseif button.ZephyrBestMark then
			button.ZephyrBestMark:Hide()
		end
	end)
end

-- One frame later, so the game has laid out its reward buttons first.
local function QueueUpdate()
	if updatePending then
		return
	end
	updatePending = true
	C_Timer.After(0, function()
		updatePending = false
		Rewards:Update()
	end)
end

ns:RegisterModule({
	key = "rewards",
	name = "Best-selling reward",
	desc = "Puts a coin on the quest reward that sells for the most when you have a choice.",
	never = "Only a mark. Zephyr never picks a reward for you.",
	default = true,
	refresh = function()
		Rewards:Update()
	end,
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("QUEST_COMPLETE")
		frame:RegisterEvent("QUEST_DETAIL")
		frame:RegisterEvent("QUEST_FINISHED")
		frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
		frame:SetScript("OnEvent", function(_, event)
			if event == "GET_ITEM_INFO_RECEIVED" then
				if choosing then
					QueueUpdate()
				end
				return
			end
			choosing = event == "QUEST_COMPLETE"
			QueueUpdate()
		end)
	end,
})
