-- The "New companion!" page: the pet that just hatched, its odds, and what to do with it.
local Kit = script.Parent.Parent:WaitForChild("Kit")
local D = require(Kit:WaitForChild("Draw"))
local theme = require(Kit:WaitForChild("UITheme"))

local RARITY_TILE = { Starter = "blue", Common = "teal", Uncommon = "green", Rare = "purple", Epic = "gold", Legendary = "red" }
local MUTATION_TEXT = { Silver = "E0EEFF", Gold = "FFDA47", Diamond = "67FFFF", Rainbow = "FF8EEF" }
local GOLD_TEXT = "FFF074"

type Actions = {
	placeInFarm: (pet: any) -> (),
	hold: (pet: any) -> (),
	openPets: () -> (),
	hatchNext: () -> (),
}

local HatchResult = {}

-- `eggs` are the eggs in the nest; the ready ones are offered as the next to open.
function HatchResult.render(body: Instance, pet: any?, eggs: { any }?, actions: Actions)
	local art = D.tile(body, "Artwork", 20, 24, 199, 206, pet and (RARITY_TILE[pet.Rarity] or "purple") or "green", 3)
	D.icon(art, pet and "Pet:" .. pet.Species or "chest", 12, 11, 175, true, pet and pet.Mutation)
	if not pet then
		return
	end

	local odds = theme.FormatOdds
	local function row(name: string, value: string, y: number)
		D.text(body, "Label", name, 241, y, 158, 26, "ice", true)
		D.text(body, "Value", value, 400, y, 162, 26)
	end
	D.text(body, "Species", theme.FormatPetName(pet), 231, 15, 338, 42, MUTATION_TEXT[pet.Mutation] or GOLD_TEXT)
	D.text(body, "Odds", odds(pet.Odds), 230, 62, 338, 40, GOLD_TEXT)
	local hasEgg = pet.EggOdds and pet.EggType
	if hasEgg then
		row((pet.EggType:gsub("(%l)(%u)", "%1 %2")), odds(pet.EggOdds), 103)
	end
	row(pet.Rarity, odds(pet.SpeciesOdds), hasEgg and 129 or 114)
	row(pet.Mutation or "Mutation", pet.MutationOdds and odds(pet.MutationOdds) or "None", hasEgg and 155 or 154)
	D.text(body, "Income", "$" .. pet.IncomePerSecond .. "/s  •  " .. (pet.WeightKg or 1) .. " kg", 19, 241, 201, 36, "ice")

	if not pet.InPen then
		D.button(body, "PlaceFarm", "Place in Farm", 239, 184, 158, 44, "green", function() actions.placeInFarm(pet) end)
		D.button(body, "HoldNew", "Hold to place", 405, 184, 155, 44, "teal", function() actions.hold(pet) end)
	end
	local ready = 0
	for _, egg in eggs or {} do
		if egg.Ready then
			ready += 1
		end
	end
	D.button(body, "Visit", "My Animals", 239, 236, ready > 0 and 140 or 321, 46, "blue", actions.openPets)
	if ready > 0 then
		D.button(body, "Next", "NEXT EGG! (" .. ready .. ")", 387, 236, 173, 46, "gold", actions.hatchNext)
	end
end

return HatchResult
