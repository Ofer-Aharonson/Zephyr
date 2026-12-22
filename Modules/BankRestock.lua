local _, ns = ...

-- A button at the bank that brings Restock-list items back up to their amount from the bank,
-- so a merchant does not have to sell you what you already own. Moves whole stacks.

local BankRestock = {}
ns.BankRestock = BankRestock

local SETTLE_DELAY = 0.6

-- Picks stacks that cover need: the smallest single stack that is enough, otherwise the
-- largest stacks first. stacks is sorted from small to large and is emptied as it is used.
local function PickStacks(stacks, need, queue)
	while need > 0 and #stacks > 0 do
		local pick = #stacks
		for i = 1, #stacks do
			if stacks[i].count >= need then
				pick = i
				break
			end
		end
		local stack = table.remove(stacks, pick)
		queue[#queue + 1] = stack
		need = need - stack.count
	end
end

local function CountInBags()
	local counts = {}
	ns.Containers.Each(ns.Containers.BagIDs(), function(_, _, info)
		counts[info.itemID] = (counts[info.itemID] or 0) + (info.stackCount or 1)
	end)
	return counts
end

-- The bank stacks to move, and whether anything on the Restock list is short at all.
function BankRestock:Plan()
	local have = CountInBags()
	local inBank = {}
	ns.Containers.Each(ns.Containers.BankIDs(), function(bag, slot, info)
		inBank[info.itemID] = inBank[info.itemID] or {}
		table.insert(inBank[info.itemID], { bag = bag, slot = slot, itemID = info.itemID, count = info.stackCount or 1 })
	end)
	local queue, short = {}, false
	for _, entry in ipairs(ns:RestockList()) do
		local need = (tonumber(entry.count) or 0) - (have[entry.id] or 0)
		if need > 0 then
			short = true
			local stacks = inBank[entry.id] or {}
			table.sort(stacks, function(a, b)
				return a.count < b.count
			end)
			PickStacks(stacks, need, queue)
		end
	end
	return queue, short
end

-- What arrived, from bag counts before and after, and what is still missing.
local function Report(before)
	local after = CountInBags()
	local took, missing = {}, {}
	for _, entry in ipairs(ns:RestockList()) do
		local label = ns:ItemLabel(entry.id)
		local got = (after[entry.id] or 0) - (before[entry.id] or 0)
		if got > 0 then
			took[#took + 1] = label .. " x" .. got
		end
		local need = (tonumber(entry.count) or 0) - (after[entry.id] or 0)
		if need > 0 then
			missing[#missing + 1] = label .. " x" .. need
		end
	end
	if #took > 0 then
		ns:Say("restock", "From the bank: " .. table.concat(took, ", ") .. ".")
	else
		ns:Say("restock", "Nothing arrived from the bank. Check for free bag space.")
	end
	if #missing > 0 then
		ns:Say("restock", "Still short: " .. table.concat(missing, ", ") .. ".")
	end
end

function BankRestock:Run()
	if #ns:RestockList() == 0 then
		ns:Print("Your Restock list is empty. Add items on the Restock page in the settings.")
		return
	end
	local queue, short = self:Plan()
	if not short then
		ns:Print("You already carry everything on your Restock list.")
		return
	end
	if #queue == 0 then
		ns:Print("The bank has none of what you are short of.")
		return
	end
	local before = CountInBags()
	ns.Containers.Move(queue, function()
		C_Timer.After(SETTLE_DELAY, function()
			Report(before)
		end)
	end)
end

ns:RegisterModule({
	key = "bankrestock",
	name = "Restock from bank button",
	desc = "A Restock button in the bank window that tops up your Restock list from what is in the bank.",
	never = "Only when you click it, never in combat, and it stops if the bank closes.",
	default = true,
	start = function()
		ns.BankButtons:Register({
			module = "bankrestock",
			text = "Restock",
			title = "Restock from bank",
			onClick = function()
				BankRestock:Run()
			end,
			tooltip = function(tooltip)
				tooltip:AddLine("Brings items on your Restock list back up to their amount. Moves whole stacks, so you may get a few extra.", 1, 1, 1, true)
			end,
		})
	end,
	refresh = function()
		ns.BankButtons:Refresh()
	end,
})
