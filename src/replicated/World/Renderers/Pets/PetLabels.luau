--!strict
-- Name and colour helpers for the labels floating over pets.

local PetLabels = {}

PetLabels.MutationColors = {
	Silver = Color3.fromHex("E0EEFF"),
	Gold = Color3.fromHex("FFDA47"),
	Diamond = Color3.fromHex("67FFFF"),
	Rainbow = Color3.fromHex("FF8EEF"),
} :: { [string]: Color3 }

function PetLabels.speciesName(species: string): string
	return (species:gsub("(%l)(%u)", "%1 %2"))
end

return PetLabels
