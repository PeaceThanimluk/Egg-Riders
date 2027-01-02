-- What the player reads after an action, once the server has answered.
local Messages = {}

-- Why an action was refused, by result code. A code that is missing here is shown as it is.
Messages.failed = {
	NOT_READY = "Server is still loading — please wait",
	NO_CHARACTER = "Character not ready yet",
	TOO_FAR = "Too far! Move closer to target or your Nest",
	COOLDOWN = "On cooldown — wait a moment",
	NO_PET = "Pet not found",
	PET_BUSY = "Remove pet from Pen or dismount first",
	NOT_MOUNTED = "Mount your pet first! (Press R)",
	BOSS_INACTIVE = "Boss is defeated — wait for respawn",
	EGG_UNAVAILABLE = "Egg is not available yet",
	CARRYING = "Cannot do that while carrying an egg",
	BAD_TARGET = "Target is not carrying the egg",
	NOT_CARRIER = "You are not carrying that egg",
	NEST_BUSY = "Nest full! Hatch an egg or upgrade your house",
	INCUBATING = "This egg is still incubating",
	NO_GROWING_EGGS = "No eggs are growing right now",
	NO_COINS = "Not enough coins. Place pets in your pen!",
	MAX_LEVEL = "Already fully upgraded",
	NOT_TRAINING = "Start training first",
	NO_FOOD = "No Boss Food! Deal 10%+ boss damage to earn food",
	TRAINING_ACTIVE = "Leave training before attacking",
	PEN_FULL = "Pen is full (max 4 pets)",
	STAGE_LOCKED = "Beat the boss before this gate first",
	NOT_ADMIN = "Only the developers can use this",
	PET_LIMIT = "Too many pets. Remove some first",
	NOT_IN_PEN = "Walk into your own pen to place this pet",
	NOT_HOLDING = "You are not holding a pet",
	NO_CHARM = "You do not own that charm yet",
	ALREADY_OWNED = "You already own that charm",
	RATE_LIMIT = "Slow down — sending actions too fast",
	INVALID_STARTER = "Invalid starter animal",
	ALREADY_SELECTED = "You already chose your starter animal",
	TUTORIAL_INACTIVE = "Tutorial is not active",
	INVALID_STEP = "Cannot do that in this tutorial step",
	STARTER_PROTECTED = "Starter pet cannot be sold",
	CANNOT_SELL = "Cannot sell this pet right now",
	LAST_PET = "Cannot sell your last pet",
} :: { [string]: string }

-- Shown when an action worked, by action name. An action that is missing here shows nothing.
Messages.done = {
	PickUpEgg = "Egg secured! Follow the trail and press E at the nest",
	UpgradeHouse = "House upgraded! New look and an extra egg slot",
	UpgradeDummy = "Dummy upgraded! More XP per hit",
	SetPetInPen = "Pen updated",
	FeedPet = "Fed pet! +25 XP, +35 HP",
	AdminCommand = "Admin: done",
	BuyNeckCharm = "New charm! Its dice roll every time you hatch an egg",
	EquipNeckCharm = "Charm changed",
	AttackCarrier = "Egg dropped!",
	ChooseStarterPet = "Welcome! Your starter companion is ready!",
	GrowAllEggs = "All eggs are ready to hatch!",
} :: { [string]: string }

return Messages
