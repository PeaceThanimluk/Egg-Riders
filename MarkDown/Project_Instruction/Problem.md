# Egg Riders: Known Problems

**Checked against:** `dev` @ `ab70458`, 2027-01-02, by reading the source. Nothing here has been reproduced in Roblox Studio yet.

**Priority:** High = hurts players or blocks planned work. Medium = should be fixed soon. Low = cleanup.

| ID | Problem | Priority | Status |
|---|---|---|---|
| G1 | Most player progress is lost on leave | High | Open |
| G2 | Egg carriers can attack a boss without being targeted | High | Open |
| G3 | Mount/dismount has no cooldown, so boss hits can be dodged | High | Open |
| G4 | No UI for feeding or selling pets | Medium | Open |
| G5 | Stage 03 Jungle has no gameplay | Medium | Open |
| P1 | Saved nests reject eggs from Stage 3 and above | High (before Stage 3) | Open |
| P2 | Automated tests expect old values | Medium | Open |
| P3 | Technical architecture document is outdated | Low | Open |

---

## Gameplay problems

### G1. Most player progress is lost on leave

- **Problem:** Only the house level (`Capacity`) and the eggs in the nest are saved. Coins, food, hatched pets, Neck Charms, dummy level, Pet Index and cleared stages reset when a player leaves.
- **Where:** `encode` in `src/server/Persistence/NestStore.luau`
- **Suggested fix:** Design a full player save, including how existing `EggRiders_Nest_v1` data is kept or migrated.

### G2. Egg carriers can attack a boss without being targeted

- **Problem:** Bosses never choose a player carrying an egg as their target, and basic attacks skip them. `attackBoss` does not check for a carried egg, so that player can keep dealing damage at little risk. An area skill aimed at another player may still hit them.
- **Where:** `src/server/Features/Boss/BossService.luau:14`, `src/server/Features/Boss/BossCombat.luau:112` and `:152`
- **Suggested fix:** Reject `AttackBoss` while the player carries an egg, or let bosses target carriers who attack.

### G3. Mount/dismount has no cooldown, so boss hits can be dodged

- **Problem:** Boss attacks have a windup and only hurt mounted players. A player can dismount during the windup, avoid the hit, and remount immediately.
- **Where:** `mountPet` and `dismountPet` in `src/server/Features/Pets/PetService.luau:76-92`
- **Suggested fix:** Add a remount cooldown during boss combat, or block dismounting during a windup.

### G4. No UI for feeding or selling pets

- **Problem:** `FeedPet` and `SellPet` exist on the server and in `NetworkAdapter`, and their result messages exist, but no active client code calls them. Players earn food from bosses with no way to use it.
- **Where:** `src/replicated/Net/NetworkAdapter.luau:330` and `:351`, `src/client/Main.client.luau`
- **Suggested fix:** Add Feed and Sell buttons to the `Pets` drawer, with a confirmation before selling.

### G5. Stage 03 Jungle has no gameplay

- **Problem:** Jungle only has its atmosphere, zone banner and gate theme. It has no boss, skills, eggs, pets or `Gate_03`.
- **Suggested fix:** Build the Stage 3 backend and models, with at most 6 species. Fix P1 first.

---

## Project problems

### P1. Saved nests reject eggs from Stage 3 and above

- **Problem:** When loading a save, any egg whose stage is not 1 or 2 makes the whole nest record invalid, not just that egg. Once Stage 3 eggs exist, a player who saves one could fail to load their nest.
- **Where:** `src/server/Persistence/NestStore.luau:31`
- **Suggested fix:** Validate the stage against the registered stages in `PetData` instead of fixed numbers, and add a save/load test for Stage 3 eggs.

### P2. Automated tests expect old values

- **Problem:** At least these 6 of the 53 tests should fail, because the game data changed and the tests did not. The suite has not been run to confirm the full list.

| Test in `Phase1Tests.luau` | Expects | Current value |
|---|---|---|
| `weightVisualTargets` | `MaxPetScale == 2.25` | `7` |
| `neckCharmShop` | `PawTag` costs 100 | 150 |
| `neckCharmHatch` | `CloverLeaf` affordable with 350 coins | 700 |
| `adminTools` | `PawTag` affordable with 100 coins; Stage 2 boss has 1,200 HP | 150 coins; 1,800 HP |
| `modularPetDataRegistry` | 14 species; Stage 2 `EggMode` is `"Direct"` | 19 species; `"Typed"` |
| `stageBuilderAndValidation` | 14 species; Stage 2 `EggMode` is `"Direct"` | 19 species; `"Typed"` |

- **Suggested fix:** Run the suite in Studio, then update the outdated checks. Add tests for `GrowAllEggs` and the Desert eggs.

### P3. Technical architecture document is outdated

- **Problem:** `Egg-Riders-Complete-Technical-Architecture.md` describes commit `f556c2f`. It still lists an ice Stage 2 with `FrostDragon`, 14 species, and old file names and paths such as `StudController` and `src/server/Services/`. It can mislead developers and AI agents.
- **Suggested fix:** Update it, or mark it as historical at the top. Until then, use the other files in `MarkDown/Project_Instruction/` for the current state.

---

## Suggested order

1. G1: full player saving, including P1
2. G2 and G3: boss exploits
3. P2: tests
4. G4: feed and sell buttons
5. G5: Stage 3 Jungle
6. P3: documentation
