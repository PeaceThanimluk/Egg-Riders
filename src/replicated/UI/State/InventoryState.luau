--!strict
-- Pure client inventory state & 9-slot Hotbar assignment manager shared by Hotbar and BackpackPanel.
-- Rules:
--   * Categories: Pets and Eggs only (Gear removed).
--   * Eligible pets: bag pets only (not InPen and not Mounted).
--   * Hotbar (1-9) and Backpack are mutually exclusive: pets assigned to Hotbar slots 1-9 do NOT appear in Backpack.
--   * Newly arrived bag pets auto-fill the first free Hotbar slot (1-9); pets explicitly moved to Backpack stay there.
--   * Players can drag Backpack -> Hotbar (assign/swap), Hotbar -> Hotbar (swap/move), and Hotbar -> Backpack (unassign).

export type CategoryId = "Pets" | "Eggs"

export type CategoryDef = {
	id: CategoryId,
	label: string,
	iconKey: string,
}

local PetLimits = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog"):WaitForChild("PetLimits")
)

local MAX_HOTBAR_SLOTS = 9

local CATEGORIES: { CategoryDef } = table.freeze({
	table.freeze({ id = "Pets", label = "Pets", iconKey = "paw" }),
	table.freeze({ id = "Eggs", label = "Eggs", iconKey = "eggIcon" }),
})

local hotbarSlotIds: { [number]: string } = {}
local knownBagIds: { [string]: boolean } = {}
local stateVersion = 0

local InventoryState = {
	MAX_HOTBAR_SLOTS = MAX_HOTBAR_SLOTS,
	Categories = CATEGORIES,
	activeCategory = "Pets" :: CategoryId,
	searchQuery = "" :: string,
}

local function formatSpeciesName(species: string): string
	return (string.gsub(species, "(%l)(%u)", "%1 %2"))
end

-- Human-readable item label (e.g., "Gold Golden Lion" or "Puppy").
function InventoryState.petDisplayName(pet: any): string
	local base = formatSpeciesName(tostring(pet.Species or "Pet"))
	if pet.Mutation and pet.Mutation ~= "" then
		return tostring(pet.Mutation) .. " " .. base
	end
	return base
end

-- Label matching the custom inventory tile style: "<Name> (<Weight>Kg)".
function InventoryState.petTileLabel(pet: any): string
	local kg = math.max(1, math.floor((tonumber(pet.WeightKg) or 1) + 0.5))
	return string.format("%s (%dKg)", InventoryState.petDisplayName(pet), kg)
end

-- Returns all eligible bag pets (not placed in pen and not currently mounted), preserving server order.
function InventoryState.bagPets(player: any): { any }
	local list = {}
	if not player or not player.Pets then
		return list
	end
	local mountedId = player.MountedPetId
	for _, pet in player.Pets do
		if not pet.InPen and pet.Id ~= mountedId then
			table.insert(list, pet)
		end
	end
	return list
end

-- Reconciles client Hotbar slots (1..9) with the latest server bag pets.
-- Prunes pets that moved to pen/mounted/sold and auto-assigns brand-new bag pets into empty slots.
local function reconcile(player: any): ({ any }, { [string]: any }, { [string]: number })
	local bagList = InventoryState.bagPets(player)
	local bagById: { [string]: any } = {}
	for _, pet in bagList do
		bagById[tostring(pet.Id)] = pet
	end

	-- Clear slots for pets no longer in the bag.
	for slot = 1, MAX_HOTBAR_SLOTS do
		local id = hotbarSlotIds[slot]
		if id and not bagById[id] then
			hotbarSlotIds[slot] = nil
		end
	end

	-- Forget pets that left the bag so if they return later from the pen, they auto-fill a free slot again.
	for id in knownBagIds do
		if not bagById[id] then
			knownBagIds[id] = nil
		end
	end

	local inHotbar: { [string]: number } = {}
	for slot = 1, MAX_HOTBAR_SLOTS do
		local id = hotbarSlotIds[slot]
		if id then
			inHotbar[id] = slot
		end
	end

	-- Auto-place newly seen bag pets into the lowest empty Hotbar slot (1..9).
	for _, pet in bagList do
		local id = tostring(pet.Id)
		if not knownBagIds[id] then
			knownBagIds[id] = true
			if not inHotbar[id] then
				for slot = 1, MAX_HOTBAR_SLOTS do
					if not hotbarSlotIds[slot] then
						hotbarSlotIds[slot] = id
						inHotbar[id] = slot
						break
					end
				end
			end
		end
	end

	return bagList, bagById, inHotbar
end

function InventoryState.sync(player: any)
	reconcile(player)
end

-- Returns a sparse map [1..9] -> pet? representing the current Hotbar slots.
function InventoryState.hotbarSlotMap(player: any): { [number]: any }
	local _, bagById = reconcile(player)
	local map: { [number]: any } = {}
	for slot = 1, MAX_HOTBAR_SLOTS do
		local id = hotbarSlotIds[slot]
		if id then
			map[slot] = bagById[id]
		end
	end
	return map
end

function InventoryState.hasAnyHotbarPet(player: any): boolean
	reconcile(player)
	for slot = 1, MAX_HOTBAR_SLOTS do
		if hotbarSlotIds[slot] ~= nil then
			return true
		end
	end
	return false
end

-- Returns the bag pet in hotbar slot 1..9, or nil if out of range / empty.
function InventoryState.hotbarPetAt(player: any, slotIndex: number): any?
	if slotIndex < 1 or slotIndex > MAX_HOTBAR_SLOTS or slotIndex % 1 ~= 0 then
		return nil
	end
	local _, bagById = reconcile(player)
	local id = hotbarSlotIds[slotIndex]
	return id and bagById[id] or nil
end

-- Returns bag pets NOT currently in any Hotbar slot (shown inside the Backpack grid).
function InventoryState.backpackPets(player: any): { any }
	local bagList, _, inHotbar = reconcile(player)
	local list = {}
	for _, pet in bagList do
		if not inHotbar[tostring(pet.Id)] then
			table.insert(list, pet)
		end
	end
	return list
end

-- Assigns a bag pet to targetSlot (1..9).
-- If already in another Hotbar slot, swaps the two slots; if from Backpack, any displaced Hotbar pet moves to Backpack.
function InventoryState.assignToHotbar(player: any, petId: string, targetSlot: number): boolean
	if targetSlot < 1 or targetSlot > MAX_HOTBAR_SLOTS or targetSlot % 1 ~= 0 then
		return false
	end
	local _, bagById, inHotbar = reconcile(player)
	local id = tostring(petId)
	if not bagById[id] then
		return false
	end
	local existingSlot = inHotbar[id]
	if existingSlot == targetSlot then
		return false
	end
	if existingSlot then
		hotbarSlotIds[existingSlot], hotbarSlotIds[targetSlot] = hotbarSlotIds[targetSlot], hotbarSlotIds[existingSlot]
	else
		hotbarSlotIds[targetSlot] = id
	end
	stateVersion += 1
	return true
end

-- Swaps (or moves into an empty slot) two Hotbar slots 1..9.
function InventoryState.swapHotbarSlots(player: any, slotA: number, slotB: number): boolean
	if slotA < 1 or slotA > MAX_HOTBAR_SLOTS or slotA % 1 ~= 0 then
		return false
	end
	if slotB < 1 or slotB > MAX_HOTBAR_SLOTS or slotB % 1 ~= 0 then
		return false
	end
	if slotA == slotB then
		return false
	end
	reconcile(player)
	if hotbarSlotIds[slotA] == nil and hotbarSlotIds[slotB] == nil then
		return false
	end
	hotbarSlotIds[slotA], hotbarSlotIds[slotB] = hotbarSlotIds[slotB], hotbarSlotIds[slotA]
	stateVersion += 1
	return true
end

-- Removes the pet from slotIndex (1..9) so it appears in the Backpack grid instead.
function InventoryState.moveHotbarSlotToBackpack(player: any, slotIndex: number): boolean
	if slotIndex < 1 or slotIndex > MAX_HOTBAR_SLOTS or slotIndex % 1 ~= 0 then
		return false
	end
	reconcile(player)
	if hotbarSlotIds[slotIndex] == nil then
		return false
	end
	hotbarSlotIds[slotIndex] = nil
	stateVersion += 1
	return true
end

function InventoryState.isHeld(player: any, petId: string?): boolean
	return player ~= nil and petId ~= nil and player.HeldPetId == petId
end

-- Case-insensitive substring search against display name, raw species, mutation, and rarity.
function InventoryState.matchesSearch(pet: any, query: string?): boolean
	if not query or query == "" then
		return true
	end
	local needle = string.lower((string.gsub(query, "^%s*(.-)%s*$", "%1")))
	if needle == "" then
		return true
	end
	local hay = string.lower(
		InventoryState.petDisplayName(pet)
			.. " " .. tostring(pet.Species or "")
			.. " " .. tostring(pet.Mutation or "")
			.. " " .. tostring(pet.Rarity or "")
	)
	return string.find(hay, needle, 1, true) ~= nil
end

-- Returns Backpack items for a category (excludes items currently assigned to Hotbar slots 1..9).
function InventoryState.itemsForCategory(player: any, category: CategoryId?): { any }
	local cat = category or InventoryState.activeCategory
	if cat == "Pets" then
		return InventoryState.backpackPets(player)
	end
	-- Eggs tab is reserved for future unplaced bag eggs.
	return {}
end

function InventoryState.filteredItems(player: any, category: CategoryId?, query: string?): { any }
	local cat = category or InventoryState.activeCategory
	local q = if query ~= nil then query else InventoryState.searchQuery
	local raw = InventoryState.itemsForCategory(player, cat)
	if q == "" then
		return raw
	end
	local result = {}
	for _, item in raw do
		if InventoryState.matchesSearch(item, q) then
			table.insert(result, item)
		end
	end
	return result
end

-- How many items the player has in a category, and the most they can have (nil when there is no limit).
-- Pets counts every pet the player owns, also in the farm or being ridden, because the limit does too.
function InventoryState.categoryCount(player: any, category: CategoryId?): (number, number?)
	local cat = category or InventoryState.activeCategory
	if cat == "Pets" then
		return if player and player.Pets then #player.Pets else 0, PetLimits.MaxPets
	end
	return 0, nil
end

function InventoryState.setCategory(category: CategoryId): boolean
	if category ~= "Pets" and category ~= "Eggs" then
		return false
	end
	if InventoryState.activeCategory == category then
		return false
	end
	InventoryState.activeCategory = category
	return true
end

function InventoryState.setSearchQuery(query: string): boolean
	if InventoryState.searchQuery == query then
		return false
	end
	InventoryState.searchQuery = query
	return true
end

function InventoryState.resetFilters()
	InventoryState.activeCategory = "Pets"
	InventoryState.searchQuery = ""
end

function InventoryState.version(): number
	return stateVersion
end

-- Deterministic render key so BackpackPanel and Hotbar rebuild cleanly on any slot or snapshot change.
function InventoryState.key(player: any, category: CategoryId?, query: string?): string
	local cat = category or InventoryState.activeCategory
	local q = if query ~= nil then query else InventoryState.searchQuery
	local bagList = reconcile(player)
	local parts = {
		tostring(stateVersion),
		cat,
		q,
		player and (player.MountedPetId or "") or "",
		player and (player.HeldPetId or "") or "",
		tostring((InventoryState.categoryCount(player, "Pets"))),
	}
	for slot = 1, MAX_HOTBAR_SLOTS do
		table.insert(parts, "H" .. slot .. "=" .. (hotbarSlotIds[slot] or ""))
	end
	for _, item in bagList do
		table.insert(
			parts,
			tostring(item.Id)
				.. ":" .. tostring(item.Species or "")
				.. ":" .. tostring(item.Mutation or "")
				.. ":" .. tostring(item.WeightKg or 1)
				.. ":" .. tostring(item.IncomePerSecond or 0)
		)
	end
	return table.concat(parts, "|")
end

return InventoryState
