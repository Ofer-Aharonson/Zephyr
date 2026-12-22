local _, ns = ...

-- Which containers are bags and which are the bank, and a paced mover between the two.
-- Shared by alt inventory, bag value, the bank deposit button and bank restocking.

local Containers = {}
ns.Containers = Containers

local MOVE_PACE = 0.15
local MOVE_MAX = 80
local BANK_TABS = 9

local moving = false

local function LastBag()
	return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end

function Containers.BagIDs()
	local ids = {}
	for bag = 0, LastBag() do
		ids[#ids + 1] = bag
	end
	return ids
end

-- The main bank window plus bank bags or bank tabs. The client's API has both layouts, so
-- this lists every id either can use; ids that do not exist simply have no slots.
function Containers.BankIDs()
	local index = Enum and Enum.BagIndex
	local ids, seen = {}, {}
	local function Add(bag)
		if type(bag) == "number" and not seen[bag] and not (bag >= 0 and bag <= LastBag()) then
			seen[bag] = true
			ids[#ids + 1] = bag
		end
	end
	Add((index and index.Bank) or BANK_CONTAINER or -1)
	local first = LastBag() + 1
	for bag = first, first + (NUM_BANKBAGSLOTS or 6) - 1 do
		Add(bag)
	end
	for tab = 1, BANK_TABS do
		Add(index and index["CharacterBankTab_" .. tab])
	end
	return ids
end

-- Calls fn(bag, slot, info) for every filled slot in the given containers.
function Containers.Each(ids, fn)
	if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo then
		return
	end
	for i = 1, #ids do
		for slot = 1, C_Container.GetContainerNumSlots(ids[i]) or 0 do
			local info = C_Container.GetContainerItemInfo(ids[i], slot)
			if info and info.itemID and not ns:IsSecret(info.itemID) then
				fn(ids[i], slot, info)
			end
		end
	end
end

local function CanMove()
	local bank = _G.BankFrame
	return bank and bank:IsShown() and not (InCombatLockdown and InCombatLockdown())
end

-- Moves stacks across the open bank window, one every 0.15 seconds, after the player clicked
-- a button. queue holds { bag, slot, itemID }. Stops when the bank closes or combat starts,
-- because using an item with the bank closed would really use it. done(moved) runs at the end.
function Containers.Move(queue, done)
	if moving then
		ns:Print("Still moving items. Try again in a moment.")
		return
	end
	if not CanMove() then
		ns:Print("Open the bank first, out of combat.")
		return
	end
	moving = true
	local index, moved = 0, 0
	local function Step()
		index = index + 1
		local entry = queue[index]
		if not entry or index > MOVE_MAX or not CanMove() then
			moving = false
			done(moved)
			return
		end
		-- The bags may have changed since the click; only move the item that was meant.
		local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
		if info and info.itemID == entry.itemID and not info.isLocked then
			C_Container.UseContainerItem(entry.bag, entry.slot)
			moved = moved + 1
		end
		C_Timer.After(MOVE_PACE, Step)
	end
	Step()
end
