# Egg-Riders — Complete Technical Architecture & AI Handover Document

> **Audit Baseline:** Branch `dev` at commit `f556c2f` (`Merge branch 'regui/pet/re1' into dev`)  
> **Network Contract Version:** `v0.14.0` (`ReplicatedStorage.Shared.NetworkNames`)  
> **Toolchain:** Rojo `7.8.1` (`aftman.toml` & `rokit.toml`)  
> **Audit Scope:** Full read-only source audit of all **70 folders** and **143 files** (including all **82 `.luau` files**, **2 `.meta.json` files**, **5 root configs**, **1 JSON config**, **5 project docs**, and **48 Roblox reference skill files**).  
> **Audience:** Onboarding guide and authoritative technical reference for developers and AI coding agents who have never seen this repository.

---

## Table of Contents

1. [Repository Inventory (Phase 1)](#1-repository-inventory-phase-1)
2. [Module and Component Technical Reference (Phase 2)](#2-module-and-component-technical-reference-phase-2)
3. [System Architecture (Phase 3)](#3-system-architecture-phase-3)
4. [Detailed Logic and Formula Analysis (Phase 4)](#4-detailed-logic-and-formula-analysis-phase-4)
5. [Data Flow and Network Architecture (Phase 5)](#5-data-flow-and-network-architecture-phase-5)
6. [Data Architecture and Schemas (Phase 6)](#6-data-architecture-and-schemas-phase-6)
7. [Dependency Mapping and Coupling Analysis (Phase 7)](#7-dependency-mapping-and-coupling-analysis-phase-7)
8. [UI and World Visuals Architecture (Phase 8)](#8-ui-and-world-visuals-architecture-phase-8)
9. [Security and Server Authority Audit (Phase 9)](#9-security-and-server-authority-audit-phase-9)
10. [Testing Architecture (Phase 10)](#10-testing-architecture-phase-10)
11. [Project Development State, Git History, and Doc Contradictions (Phase 11)](#11-project-development-state-git-history-and-doc-contradictions-phase-11)
12. [Change Impact Guide and Preservation Invariants (Phase 12)](#12-change-impact-guide-and-preservation-invariants-phase-12)

---

## 1. Repository Inventory (Phase 1)

### 1.1 Exact Inventory Counts

| Category | Count | Notes |
|---|---:|---|
| Total non-`.git` directories | **70** | `25` under `src/`, `42` under `Skill/`, `2` under `MarkDown/`, `1` `DataConfig/` |
| Total non-`.git` files | **143** | `84` under `src/`, `48` under `Skill/`, `5` under `MarkDown/`, `5` root files, `1` under `DataConfig/` |
| Luau source files (`.luau`) | **82** | `5` Shared, `32` Server, `42` Replicated UI, `3` Client |
| Rojo metadata files (`.meta.json`) | **2** | `src/client/EggRidersUIController.meta.json`, `src/replicated/UI/init.meta.json` |
| Active runtime scripts | **4** | Server: `Bootstrap.server.luau`, `SystemTest.server.luau`; Client: `StudController.client.luau`, `WorldAmbience.client.luau` |
| Disabled / empty scripts | **2** | `src/client/EggRidersUIController.client.luau` (disabled via `.meta.json`), `src/replicated/UI/Tutorial/TutorialNavigation.luau` (0 bytes) |

### 1.2 Rojo Project Mapping (`default.project.json`)

Project Name: **`Egg-Riders`** (pinned to `rojo-rbx/rojo@7.8.1` in both `aftman.toml` and `rokit.toml`).

| Filesystem Path | Roblox DataModel Path | `$ignoreUnknownInstances` | Purpose |
|---|---|---|---|
| `src/shared` | `ReplicatedStorage.Shared` | `true` | Shared client/server types, network names, math, charm catalog, boss path, training placement. Server creates child folder `Remotes` at runtime. |
| `src/replicated` | `ReplicatedStorage.Modules` | `true` (`UI/init.meta.json` also sets `ignoreUnknownInstances: true`) | Client UI modules (`UI/Core`, `FX`, `Models`, `Panels`, `Stud`, `Tutorial`, `World`). Preserves Studio-authored `ReplicatedStorage.Modules.Assets` if present. |
| `src/server` | `ServerScriptService.CoreSystems` | `true` | All server scripts, static data, persistence, guard/host networking, gameplay services, boss skills, tutorial, and tests. |
| `src/client` | `StarterPlayer.StarterPlayerScripts.UI` | `true` | Client LocalScripts (`StudController`, `WorldAmbience`, disabled `EggRidersUIController`). |

> **Operational Hazard (`$ignoreUnknownInstances: true`):** Because every Rojo root preserves unknown Studio instances, saving a `.rbxl` file after branch switches or Studio edits can leave stale duplicate `ModuleScript` instances baked into the `.rbxl` (e.g., duplicate `CharmCatalog` or `PetData` instances) alongside the live Rojo-synced script, causing `WaitForChild()` to resolve the wrong copy on either Client or Server.

### 1.3 Root Configuration & Auxiliary Directories

- **`.gitignore`**: Ignores `/Egg-Riders.rbxlx`, `/*.rbxlx.lock`, `/*.rbxl.lock`, `sourcemap.json`. (Binary `.rbxl` place files live outside Git; authored world terrain/models such as `Workspace.HollowLobby`, `Workspace.RunwayValley`, `Workspace.Map`, `ReplicatedStorage.Modules.Assets`, and `PlayerGui.EggRidersHUD` starter container live in the Studio `.rbxl` place file.)
- **`aftman.toml`** & **`rokit.toml`**: Dual toolchain manifests both pinning `rojo = "rojo-rbx/rojo@7.8.1"`.
- **`README.md`**: 1-line stub (`# Egg-Riders`).
- **`DataConfig/StarterPets.json`**: Unused legacy JSON placeholder (`starter_1..3`, `"Starter Animal 1..3"`, `HP: 100, ATK: 10, Money: 0`). **Not loaded by any Luau script** (`StarterPetData.luau` is the actual source of truth).
- **`MarkDown/Project_Instruction/`** (5 files): `Coding-Rule.md`, `Egg-Riders-Game-Brief-TH.md`, `Egg-Riders-Project-Architectureupdate.md`, `GPT-Backend-Report-Forest-Eggs-And-Mutations(reportแก้gpt).md`, `MAP_PLAN.md`. *(See Chapter 11 for extensive drift vs. current code.)*
- **`Skill/`** (41 subfolders, 48 files: 23 `SKILL.md` + 25 `references/*.md`): Static Roblox/Luau engineering reference library covering architecture, Luau, networking, security, data stores, UI, physics, animation, performance, testing, tooling, monetization, etc. Not mapped by Rojo; zero runtime impact.

### 1.4 Complete Actual Repository Tree

```text
Egg-Riders/
├── .gitignore
├── README.md
├── aftman.toml
├── default.project.json
├── rokit.toml
├── DataConfig/
│   └── StarterPets.json                         # Unused placeholder JSON
├── MarkDown/
│   └── Project_Instruction/
│       ├── Coding-Rule.md                       # Git workflow & AI agent rules
│       ├── Egg-Riders-Game-Brief-TH.md          # Original early Thai design brief (outdated)
│       ├── Egg-Riders-Project-Architectureupdate.md # Historical v0.9.0 architecture snapshot (outdated)
│       ├── GPT-Backend-Report-Forest-Eggs-And-Mutations(reportแก้gpt).md # Historical handoff spec
│       └── MAP_PLAN.md                          # Backend v0.14.0 summary (partially outdated)
├── Skill/                                       # 23 Roblox dev skill folders + 18 references/ (48 .md files)
└── src/
    ├── client/                                  # -> StarterPlayer.StarterPlayerScripts.UI
    │   ├── EggRidersUIController.client.luau    # Legacy v0.2.0 HUD controller (DISABLED)
    │   ├── EggRidersUIController.meta.json      # { "properties": { "Enabled": false } }
    │   ├── StudController.client.luau           # ACTIVE main client HUD, modals, drawer, input router (1,544 lines)
    │   └── WorldAmbience.client.luau            # ACTIVE lighting, atmosphere, sky clouds, butterflies, shrines
    ├── replicated/                              # -> ReplicatedStorage.Modules
    │   └── UI/
    │       ├── init.meta.json                   # { "ignoreUnknownInstances": true }
    │       ├── Core/
    │       │   ├── NetworkAdapter.luau          # Client remote facade, snapshot cache, PetHatched diff, offline mock
    │       │   ├── PromptAnimator.luau          # Global custom animated ProximityPrompt BillboardGui renderer
    │       │   ├── Sfx.luau                     # AudioDeviceOutput + 4-voice AudioPlayer SFX pool & BGM volume
    │       │   └── UITheme.luau                 # Palette, spritesheet icon helpers, FormatNumber, FormatTime
    │       ├── FX/
    │       │   ├── AttackFX.luau                # Claw beams, shock rings, bursts, floating damage, camera shake, hitbox
    │       │   ├── BiteFX.luau                  # Mounted pet jaw/fangs/sparks animation on bite
    │       │   └── CharmFX.luau                 # Worn neck-charm sparkles, chest light, orbiting motes, foot aura
    │       ├── Models/
    │       │   ├── CharmModels.luau             # 18 procedural 3D pendant models + ViewportFrame orbit renderer
    │       │   ├── DummyStyles.luau             # Training dummy material/color styling for levels 1..5
    │       │   ├── EggLooks.luau                # Unused species-themed egg/nest/litter builders
    │       │   ├── FieldNest.luau               # Procedural woven twig bowl field nest
    │       │   ├── ForestPetBuilders.luau       # 10 bespoke Stage 1 articulated stud-voxel pet builders
    │       │   ├── ModelFactory.luau            # Central rig/golem/egg/dummy builder, Mutate, ScaleRig, AnimateRig
    │       │   ├── RiderPose.luau               # Procedural R6/R15 saddle seating, attack lunge, overhead carry pose
    │       │   └── UpgradeSign.luau             # Reusable single-sided clickable 3D upgrade signpost
    │       ├── Panels/
    │       │   ├── AdminPanel.luau              # Top-left F2 developer admin drawer (IsAdmin gated)
    │       │   ├── BossHealthBar.luau           # Top-center boss HP bar + 3D portrait
    │       │   ├── CharmShopPanel.luau          # Horizontal 18-card Charm Shop modal with expected "xN Luck"
    │       │   ├── CollectionPanels.luau        # Scrollable Stage PetIndex & Eggs-only Inventory body renderers
    │       │   ├── DiceShow.luau                # Full-screen pre-hatch lucky dice cutscene (Player.LastRoll)
    │       │   ├── HatchShow.luau               # Full-screen egg crack, odds slam-in & 3D pet reveal cutscene
    │       │   ├── RideButton.luau              # Bottom-center RIDE! / UNMOUNT! / MY PETS pill with portrait
    │       │   ├── SettingsPanel.luau           # Music/SFX sliders + visibility toggles (currently no HUD opener)
    │       │   └── ZoneBanner.luau              # Full-width Forest entry ribbon + Heartbeat Z-coordinate monitor
    │       ├── Stud/
    │       │   ├── Dice.luau                    # 16x16 pixel-grid animated White/Gold/Rainbow dice & clover
    │       │   ├── Draw.luau                    # Stud UI primitives, spritesheets, 3D ViewportFrame pet/egg icons
    │       │   ├── KitSkins.luau                # Base & Stud bevel/font skin presets
    │       │   ├── KitUI.luau                   # Reduced Stud UI tile/label/stroke/tween kit
    │       │   └── Symbols.luau                 # Procedural vector icons (burst, coin, meat, house, dumbbell, gear) & studs
    │       ├── Tutorial/
    │       │   ├── TutorialNavigation.luau      # Empty 0-byte stub
    │       │   └── TutorialPanel.luau           # Starter animal selection modal (Puppy / Cat / Bunny)
    │       └── World/
    │           ├── CharmShop.luau               # Two-sided plaza Charm Shop 3D stall + dwell zones + animations
    │           ├── DummySign.luau               # Local front-yard Upgrade Dummy clickable sign
    │           ├── HouseSign.luau               # Local front-yard Upgrade House clickable sign
    │           ├── HouseVisuals.luau            # Per-pen Lv 1..4 houses, fence restyling, owner avatar badges
    │           ├── NeckCharmVisuals.luau        # Chest-welded 3D neck pendants + spring physics on all riders
    │           ├── PlaceGuide.luau              # Carried egg arrow/beam/prompt + held pet ground preview circle
    │           ├── Shopkeeper.luau              # 2 animated 3D plaza shopkeeper NPCs (red panda & raccoon)
    │           ├── StageGates.luau              # Per-player boss gate doors, forcefields, unlock sequence
    │           ├── TrainRing.luau               # Ground dwell circle ("TRAIN" / "AUTO") triggering training
    │           ├── VisibilityLayers.luau        # Folder-reparenting visibility filter (OwnPets/OtherPets/OtherEggs)
    │           └── WorldVisuals.luau            # Master 3D world renderer & interaction controller (2,638 lines)
    ├── server/                                  # -> ServerScriptService.CoreSystems
    │   ├── Bootstrap.server.luau                # Server entrypoint -> Host.start()
    │   ├── SystemTest.server.luau               # Boot check confirming Remotes.GetSnapshot exists
    │   ├── Data/
    │   │   ├── BossData.luau                    # Bosses (ForestGolem, FrostDragon), skills, movement, chase, rewards
    │   │   ├── NestStore.luau                   # DataStore "EggRiders_Nest_v1" session-locked Nest persistence
    │   │   ├── Phase1Config.luau                # 28 gameplay, timing, economy, rate-limit, and DevUsers constants
    │   │   ├── StarterPetData.luau              # Tutorial starter choices (Puppy, Cat, Bunny) & stat mapping
    │   │   └── PetData/
    │   │       ├── init.luau                    # Central Stage-based PetData registry & read-only lookup API
    │   │       ├── SpeciesData.luau             # 14 species stats, 4 mutation variants, rewards, samples
    │   │       ├── StageBuilder.luau            # Declarative stage builder, validator, species cap, deepFreeze
    │   │       └── Stages/
    │   │           ├── Stage0.luau              # Starter stage (EggMode="None", Fennec)
    │   │           ├── Stage1.luau              # Forest stage (EggMode="Typed", 4 eggs, 10 species)
    │   │           └── Stage2.luau              # Stage 02 Winter/Ice (EggMode="Direct", 3 species)
    │   ├── Network/
    │   │   ├── Guard.luau                       # Token-bucket rate limiter, 23 action signatures, 128-req dedup
    │   │   └── Host.luau                        # Live Roblox host: map read, anti-cheat track, remotes, 0.1s loop
    │   ├── Services/
    │   │   ├── Admin.luau                       # 17 dev-only AdminCommand subcommands (DevUsers gated)
    │   │   ├── NeckCharms.luau                  # Neck charm setup, buy, equip, and hatch dice roller
    │   │   ├── Pets.luau                        # Pet factory, egg/species/variant rolls, stats, index, leveling, sell
    │   │   ├── Phase1.luau                      # Central Game world state container & command/advance facade
    │   │   ├── Boss/
    │   │   │   └── Skills/
    │   │   │       ├── ForestGolem/
    │   │   │       │   ├── GroundSmash.luau     # Stage 1 AoE slam skill (all mounted non-training riders in 17 studs)
    │   │   │       │   └── HeavyStrike.luau     # Stage 1 single-target strike skill
    │   │   │       └── FrostDragon/
    │   │   │           └── IceProjectile.luau   # Stage 2 single-target ranged strike skill
    │   │   ├── Phase1Modules/
    │   │   │   ├── BossCombat.luau              # Skill loading/selection/cooldowns, windup/resolve, hitBoss, hurtPet
    │   │   │   ├── BossService.luau             # Spawn/respawn, haltBoss, ForestChase pursuit, idle arena roaming
    │   │   │   ├── EconomyService.luau          # Pricing, pen coin payout, boss defeat rewards, claim/sell/upgrade
    │   │   │   ├── EggService.luau              # Field egg spawns/refills, pickup/steal/drop/deposit/expiry/hatch
    │   │   │   ├── PetService.luau              # Mount/dismount, hold/place/stow, pen toggle, feed, auto/manual train
    │   │   │   ├── PlayerService.luau           # 7-slot pen allocation, OBB insidePen check, join/resetRider/leave
    │   │   │   └── SnapshotService.luau         # Global/private revision tracking & per-recipient snapshot builder
    │   │   └── Tutorial/
    │   │       ├── TutorialProgress.luau        # In-memory per-player tutorial state machine
    │   │       ├── TutorialService.luau         # Tutorial controller, starter option builder, ChooseStarterPet
    │   │       └── TutorialSteps.luau           # Static ordered tutorial steps (Step 1: ChooseStarterPet)
    │   └── Tests/
    │       └── Phase1Tests.luau                 # 53-case server simulation test suite (1,709 lines)
    └── shared/                                  # -> ReplicatedStorage.Shared
        ├── BossPath.luau                        # Linear boss path interpolation BossPath.at(boss, now)
        ├── CharmCatalog.luau                    # 18 Neck Charms, White/Gold/Rainbow dice, luck/weight/mutation math
        ├── EggWeight.luau                       # Uncapped kg RNG, stat multiplier, shell/base/pet scale math
        ├── NetworkNames.luau                    # v0.14.0 remote names & 16 wire Luau export types
        └── TrainingPlacement.luau               # Shared front-yard dummy & rider spot geometry calculator
```

---

## 2. Module and Component Technical Reference (Phase 2)

Every one of the **82 Luau modules** in `src/` is documented below from direct code inspection.

### 2.1 Shared Layer (`src/shared/` — 5 Modules)

| Module | Strict | Dependencies | Dependents | Responsibility |
|---|---|---|---|---|
| `src/shared/BossPath.luau` | No | None | `BossService`, `WorldVisuals`, `StudController` | Deterministic straight-line boss position interpolation. |
| `src/shared/CharmCatalog.luau` | Yes | None | `NeckCharms`, `EggService`, `CharmShop`, `CharmShopPanel`, `DiceShow`, `NeckCharmVisuals`, `Phase1Tests` | 18 Neck Charms, 3 die types, dice product & boost formulas. |
| `src/shared/EggWeight.luau` | Yes | None (`Random.new()`) | `Phase1`, `EggService`, `Pets`, `WorldVisuals`, `Phase1Tests` | Uncapped integer egg weight RNG, stat multiplier, visual scales. |
| `src/shared/NetworkNames.luau` | Yes | None | `Host`, `SystemTest`, `NetworkAdapter` | Authoritative `v0.14.0` remote names and 16 wire types. |
| `src/shared/TrainingPlacement.luau` | Yes | `Workspace` | `Host`, `WorldVisuals` | Front-yard training dummy & rider CFrame calculation per pen. |

#### Detailed Exports & Functions (`src/shared/`)

- **`BossPath.luau`** (frozen table; stateless):
  - `BossPath.at(boss, now: number) -> (Vector3, boolean)`: Returns `(boss.Position, false)` if `boss.Path == nil`; returns `(path.To, false)` if `path.EndAt - path.StartAt <= 0`; else `k = math.clamp((now - path.StartAt) / span, 0, 1)` and returns `(path.From:Lerp(path.To, k), k < 1)`.
- **`CharmCatalog.luau`** (frozen table; private unfrozen `byId` map):
  - Exports types `DieKind`, `Die`, `Charm`; frozen tables `Catalog.Dice` (`White: 1..6`, `Gold: 2..6`, `Rainbow: 4..6`) and `Catalog.List` (18 frozen charms).
  - `Catalog.get(id: string?) -> Charm?`: Returns `byId[id]` or `nil`.
  - `Catalog.luck(values: {number}) -> number`: Product of all rolled die values (starts at `1`).
  - `Catalog.weightBoost(luck: number) -> number`: `math.sqrt(math.max(1, luck))`.
  - `Catalog.mutationBoost(luck: number) -> number`: `1 + 0.5 * math.log(math.max(1, luck), 6)`.
- **`EggWeight.luau`** (frozen table; module-level `rng = Random.new()`):
  - Constants: `MinKg = 10`, `MaxHeight = 7.45`, `MaxDiameter = 9.20`, `MaxBaseDiameter = 13.1`, `MaxPetScale = 7`.
  - `EggWeight.roll(draw: (() -> number)?) -> number`: Rejects `u == 0`; returns `math.floor(10 + (15 / u - 15))`.
  - `EggWeight.multiplier(kg: number) -> number`: `1 + 0.15 * math.log(math.max(1, kg), 2)`.
  - `EggWeight.shellFraction(kg: number) -> number`: `0.5 + 0.5 * ((sqrt(max(1, kg)) - 1) / (sqrt(max(1, kg)) + 9))`.
  - `EggWeight.baseDiameter(kg: number) -> number`: `13.1 * shellFraction(kg)`.
  - `EggWeight.petScale(kg: number) -> number`: `1 + (MaxPetScale - 1) * growth(kg)` (`1.0` at 1 kg, approaches `7.0`).
  - `EggWeight.baseScale(kg: number, bounds: Vector3) -> number`: `baseDiameter(kg) / max(bounds.X, bounds.Z)` (returns `1` if span `<= 0`).
  - `EggWeight.scale(kg: number, bounds: Vector3, clearance: number?) -> number`: Caps egg by `MaxHeight`, `MaxDiameter`, and optional `clearance`; returns `0` if invalid bounds or `clearance <= 0` (callers must never pass `0` to `Model:ScaleTo`).
- **`NetworkNames.luau`** (frozen table; stateless):
  - `Version = "0.14.0"`, `FolderName = "Remotes"`, `Events.ClientToServer` (23 events), `Events.ServerToClient` (`StateChanged`, `ActionResult`), `Functions.ClientToServer` (`GetSnapshot`), and 16 exported types.
- **`TrainingPlacement.luau`** (bare function export):
  - `computeFrontYardPlacement(penId: string) -> (Vector3?, Vector3?, Vector3?)`: Reads `Workspace.HollowLobby.Paddocks[penId]` `Entrance` and `Pasture`; computes `outward` unit vector (pasture → entrance), `screenRight = (-outward):Cross(yAxis).Unit`, `dummyPos = (eX, 0.28, eZ) + screenRight * 18 + outward * 10`, `riderSpot = dummyPos + outward * 8.6`. Returns `nil, nil, nil` if map parts are missing/unstreamed or degenerate.

---

### 2.2 Server Entry & Network Layer (`src/server/` & `src/server/Network/` — 4 Modules)

- **`src/server/Bootstrap.server.luau`** (`Script`): Sole server gameplay entry point; executes `require(script.Parent.Network.Host).start()`.
- **`src/server/SystemTest.server.luau`** (`Script`): Boot smoke test; waits up to 10s for `ReplicatedStorage.Shared.Remotes.GetSnapshot` and prints API version or logs warning.
- **`src/server/Network/Guard.luau`** (`ModuleScript`, class `Guard`):
  - **Dependencies:** `Data/Phase1Config` (`ActionBurst = 12`, `ActionsPerSecond = 6`).
  - **State:** `signatures` (23 C2S action format strings); per-instance `self.sessions[userId]` (token bucket + 128-slot dedup ring buffer).
  - **`Guard.new() -> Guard`**, **`Guard:forget(id: number)`**, **`Guard:check(id, now, action, request, ...) -> "OK" | "RATE_LIMIT" | "BAD_REQUEST" | "DUPLICATE"`**: Consumes 1 token first, checks action signature, checks `request` & `"s"` args against `1..48` bytes matching `^[%w_%-]+$`, checks `"n"` args are finite integers `|v| <= 2^53 - 1`, checks `"b"` args are booleans, rejects duplicate `request` in last 128 requests.
- **`src/server/Network/Host.luau`** (`ModuleScript`, frozen `{ start }`):
  - **Dependencies:** `Players`, `RunService`, `HttpService`, `DataStoreService`, `Shared.NetworkNames`, `Shared.TrainingPlacement`, `Data.{Phase1Config, BossData, NestStore}`, `Services.{Phase1, Pets, Admin, Tutorial.TutorialService}`, `Network.Guard`.
  - **State (closure inside `start`):** `pens`, `centers`, `gates`, `sites`, `rng`, `world`, `guard`, `connections`, `clients`, `db` (`EggRiders_Nest_v1` in live servers; `false` in Studio), `closing`, `pending`, `sent`, `nextTick`.
  - **Key internals:** `readMap()` (parses Workspace map geometry), `snapshot(id, now)` (wraps `world:snapshot` + injects `Version` & `Tutorial`), `track(client, now)` (WalkSpeed enforcement, bounds, boss gate pushback, XZ travel budget), `saveNest(c, release)` (queued 3-retry DataStore save), `attach(player)` (waits for `Presence == Connected`, opens `NestStore` lease in 4 retries, joins world, restores nest, starts tutorial, binds respawn spawn teleport), `GetSnapshot.OnServerInvoke` (0.5s `QueryDelay`), 23 C2S `OnServerEvent` bindings, `BindToClose`, and `0.1s` `Heartbeat` simulation/snapshot flush loop.

---

### 2.3 Server Data Layer (`src/server/Data/` — 10 Modules)

- **`src/server/Data/Phase1Config.luau`**: 28 tuning constants (ranges, delays, refill/hatch/expiry timers, `PenCapacity = 4`, `Sale`, `HousePrices = {500, 5000, 25000}`, `DummyPrices = {250, 2500, 12500, 30000}`, `DummyGains = {5, 8, 12, 18, 26}`, `DevUsers`, rate limits). Top-level and `Sale` frozen; price/gain/DevUsers tables are **unfrozen**.
- **`src/server/Data/BossData.luau`**: Deep-frozen boss tuning (`Bosses.ForestGolem` = `Stages[1]`, `Bosses.FrostDragon` = `Stages[2]`), skills (`HeavyStrike`, `GroundSmash`, `IceProjectile`), `Movement`, `Combat`, `ForestChase`, `Rewards` (`FoodPercent = 10`, `UnlockPercent = 10`), `RespawnSeconds = 12`.
- **`src/server/Data/StarterPetData.luau`**: Deep-frozen tutorial starter selection (`Order = {"Puppy", "Cat", "Bunny"}`, `Choices`, `StatMapping = { HP="HP", ATK="Damage", Money="IncomePerSecond" }`).
- **`src/server/Data/NestStore.luau`**:
  - **Dependencies:** `Services.Pets` (`Pets.eggOdds` — notable upward dependency from `Data/` to `Services/`).
  - **`Store.open(db, id, token, now) -> handle?`**: Uses `UpdateAsync` on key `"u_" .. id` with 120s session lease (`Session`/`Until`); fail-closed on corrupt records (`decode` returns `nil`) or active foreign lease.
  - **`Store.save(handle, nest, now, release) -> boolean`**: Uses `UpdateAsync` verifying `old.Session == handle.token`; renews or clears lease depending on `release`.
- **`src/server/Data/PetData/SpeciesData.luau`**: Deep-frozen single source of truth for all 14 species (`Rarity`, `Speed`, `Damage`, `HP`, `IncomePerSecond`), `VariantOrder` (`Rainbow`, `Diamond`, `Gold`, `Silver`), `Variants` (tickets & multipliers), `Rewards` by rarity, `MutationTicket`, and 4 `Samples`.
- **`src/server/Data/PetData/StageBuilder.luau`**:
  - **Dependencies:** `SpeciesData`.
  - **Constants:** `MAX_SPECIES_PER_STAGE = 6`, `LEGACY_STAGE_MAX_SPECIES = { [1] = 10 }`, `EGG_MODES = { None, Typed, Direct }`, `WEIGHT_POLICIES = { Percentage, Ticket }`.
  - **Exports:** `getMaxSpeciesForStage(stageId)`, `deepFreeze(tbl)`, `assertDeepFrozen(value, path?)`, `create(config, options?)` (validates stage schema, weights, species uniqueness & cap, builds keyed `Eggs`/`EggOrder`/`DirectPool`, deep-freezes without mutating input), `validateRegistry(speciesData, stages, stageOrder, catalogStageOrder)` (validates global 1-stage-per-species coverage, Stage 2 Direct invariant, constructs `SpeciesStage`, `EggStage`, `EggWeights`, `SpeciesSource`, `SpeciesOrder`).
- **`src/server/Data/PetData/Stages/Stage0.luau`**: `Stage = 0`, `Id = "Starter"`, `EggMode = "None"`, `DefaultStarterSpecies = "Fennec"`, `SpeciesOrder = {"Fennec"}`.
- **`src/server/Data/PetData/Stages/Stage1.luau`**: `Stage = 1`, `Id = "Forest"`, `EggMode = "Typed"`, `DefaultEggType = "MeadowEgg"`, `WeightPolicy = "Percentage"`, 10 species (legacy cap exception), 4 egg types (`MeadowEgg` 52, `FrostwoodEgg` 43, `DragonEgg` 3, `PhoenixEgg` 2).
- **`src/server/Data/PetData/Stages/Stage2.luau`**: `Stage = 2`, `Id = "Stage02"`, `EggMode = "Direct"`, `WeightPolicy = "Percentage"`, 3 species (`SunFox` 70, `DawnStag` 25, `FrostFang` 5).
- **`src/server/Data/PetData/init.luau`**: Aggregates `SpeciesData` + `Stage0..2`, runs `StageBuilder.validateRegistry` at load time, deep-freezes and exports legacy views (`SpeciesOrder` in `CatalogStageOrder = {0, 2, 1}`, `ForestOrder`, `ForestWeights`, `PoolOrder`, `Pools`) + lookup functions (`getStage`, `getSpecies`, `getStageForSpecies`, `getStageSpeciesOrder`, `getStageEggOrder`, `getStageForEgg`, `getEggWeight`, `getEggConfig`, `getDefaultStarterSpecies`, `findSpeciesSource`, `getMaxSpeciesForStage`, `validateRegistry`).

---

### 2.4 Server Services, Phase1Modules, Boss Skills & Tutorial (`src/server/Services/` — 17 Modules)

#### Top-Level Services (4)
- **`src/server/Services/Phase1.luau`** (class `Game`): World state container (`pens`, `stages`, `players`, `slots`, `timers`, `pickedEggs`, `revision`, `publicRevision`) and facade delegating to all 7 `Phase1Modules`. Key methods: `Game.new`, `Game:advance(now)` (per-stage expiry/respawn + picked expiry + per-player pay/hatchReady/recovery), `Game:command(id, action, now, positions, a, b)` (routes 21 actions, blocks combat/egg actions while `p.Training`, manages public vs private `markChanged`).
- **`src/server/Services/Pets.luau`** (frozen; weak-key `serials` table): Pure pet record logic. Exports: `price(pet)`, `forestEgg(ticket)`, `eggOdds(kind)`, `ticketCount(stage, luck, kind)`, `initIndex(player)`, `claim(player, key)`, `add(player, roll?, mutationRoll?, stage?, luck?, weightKg?, eggType?, mutationBoost?)`, `grantSamples(player)` *(unused live)*, `grant(player, name, mutation?)`, `replaceStarter(player, name)`, `find(player, id)`, `improve(pet, xp, training)`.
- **`src/server/Services/NeckCharms.luau`** (frozen; stateless): Plaza neck charm state & dice rolling. Exports: `setup(player)`, `buy(player, id) -> Code`, `equip(player, id) -> Code`, `roll(player, rollFn) -> {CharmId, Values, Luck}?`.
- **`src/server/Services/Admin.luau`** (frozen): Dev-only command runner (`Config.DevUsers`). Export: `Admin.run(world, id, now, teleport, op, arg, n) -> Code`. 17 subcommands: `coins`, `food`, `pet`, `clearpets`, `petheal`, `petlevel`, `petfaint`, `egg`, `hatchnow`, `clearcharms`, `house`, `dummy`, `stage`, `bosshp`, `bossrespawn`, `tp`, `reset`.

#### Phase1Modules (7 Stateless Domain Modules)
- **`PlayerService.luau`**: `insidePen(world, id, pos)` (OBB check with sphere fallback), `join(world, id, now)` (7 slots, starts with empty `Pets = {}`), `resetRider(world, id, position, now)` (drops egg, clears mount/hold/training), `leave(world, id, position, now)`.
- **`SnapshotService.luau`**: `markChanged(world, ownerId?)`, `needsSnapshot(world, id, lastSent)`, `snapshot(world, id, now)` (assembles sorted `Riders`, `Bosses`, `Eggs`, and caller's `Player`).
- **`EconomyService.luau`**: `prices(p)` (sets `HouseCost`, `DummyCost`, `DummyGain`, `NextGain`, live `Training.Gain`), `pay(p, timer, now)` (whole-second coin accrual), `reward(world, st, now)` (boss defeat `Food`, `StagesCleared`, damage-proportional `XP`), `claimIndex`, `sellPet`, `upgrade(p, action, expectedLevel)`.
- **`EggService.luau`**: `initStage`, `resetField`, `openField`, `eggStage`, `updateNest`, `deposit`, `drop`, `checkExpiry`, `checkPickedExpiry`, `checkHatchReady`, `hatchEgg` (runs `NeckCharms.roll` + `Catalog.weightBoost`/`mutationBoost` + `Pets.add` + sets `p.LastRoll`), `pickUpEgg`, `attackCarrier`.
- **`PetService.luau`**: `place` (pays income before toggling `InPen`), `stepRecovery` (8s faint recovery), `stepTraining` (auto 0.75s / manual 0.45s strike rhythm, 1.6-stud XZ leash), `strikeDummy`, `mountPet`, `dismountPet`, `holdPet`, `placeHeld`, `stowPet`, `feedPet` (+25 XP, +35 HP, clears faint timer), `trainPet`, `setPetInPen`.
- **`BossCombat.luau`**: `totalSkills(bossConfig)`, `isSkillReady(st, skillId, now)`, `selectBossAttack(world, st, now)` (2-stage roll + cooldown stamp), `hurtPet(world, p, pet, amount, now)` (HP clamp & faint), `resolveStrike`, `startStrike` (0.55s windup, halts boss 2.2s), `hitBoss`, `attackBoss`. Caches skill modules in local `skillCache`.
- **`BossService.luau`**: `bossAt(st, now)`, `haltBoss(world, st, now, seconds)`, `spawnBoss(world, st)`, `checkRespawn(world, st, now)`, `stepBoss(world, st, now, spots)` (resolve windup → aggro/strike → Stage 1 `ForestChase` pursuit → idle roam avoiding Stage 2 cage).

#### Boss Skills (3 Modules — Dynamically Required by `BossCombat`)
- **`Services/Boss/Skills/ForestGolem/GroundSmash.luau`**: `execute(ctx) -> boolean` — AoE hit on ALL mounted, non-training riders within `ctx.strikeReach` (17 studs) for `ctx.tuning.Hit` (10) damage.
- **`Services/Boss/Skills/ForestGolem/HeavyStrike.luau`**: `execute(ctx) -> boolean` — Single-target hit on `ctx.targetId` if mounted, non-training, within 17 studs (10 damage).
- **`Services/Boss/Skills/FrostDragon/IceProjectile.luau`**: `execute(ctx) -> boolean` — Single-target hit on `ctx.targetId` if mounted, non-training, within 17 studs (22 damage).

#### Tutorial Subsystem (3 Modules)
- **`TutorialSteps.luau`**: Deep-frozen 1-step definition (`Order = {"ChooseStarterPet"}`, `CompletionCondition = "StarterPetSelected"`).
- **`TutorialProgress.luau`**: Class managing in-memory `records[userId]` (`Active`, `Completed`, `CurrentStepIndex`, `CurrentStepId`, `CompletedSteps`); methods `new`, `init`, `get`, `getCurrentStepId`, `isCompleted`, `isStepCompleted`, `advance`, `stop`, `reset`, `remove`.
- **`TutorialService.luau`**: Singleton wrapper validating `StarterPetData` against `PetData.Species` at load time. Exports: `getStarterOptions`, `isValidStarter`, `initPlayer`, `start`, `stop`, `removePlayer`, `getState`, `getCurrentStep`, `getClientState`, `completeCurrentStep`, `chooseStarterPet` (calls `Pets.replaceStarter`, completes step, marks private change), `reset`.

---

### 2.5 Replicated UI Core, Stud & FX (`src/replicated/UI/{Core,Stud,FX}` — 12 Modules)

#### Core (4)
- **`Core/NetworkAdapter.luau`** (`--!strict`): Client pub/sub (`On`, `GetSnapshot`, `IsMockMode`, `Init`), offline fallback mock mode (triggers after 5s timeout if `Shared.Remotes` missing), 8×0.6s initial `GetSnapshot` retry loop, `PetHatched` diff detector (`knownPetIds` set), and 23 typed C2S command wrappers (all prepending GUID `requestId`; `PlaceHeld` sends `math.round(X*10), math.round(Z*10)`).
- **`Core/PromptAnimator.luau`** (`--!strict`): Replaces all Workspace `ProximityPrompt`s (unless attribute `SkipCustomPrompt` truthy) with `Custom` style animated `BillboardGui` cards under `PlayerGui.EggRidersPrompts` (`DisplayOrder=45`). Supports Keyboard/Gamepad/Touch icons, linear hold bar tween, click/tap `HitArea` forwarding, token-guarded fade-out cleanup, zero per-frame loops. Exports: `Start`, `Stop`, `Config`, test hooks `_activeCount`, `_getEntry`, `_simulateShow`, `_simulateHide`.
- **`Core/Sfx.luau`**: Creates `SoundService.EggRidersOutput` (`AudioDeviceOutput`) and 4-voice round-robin `AudioPlayer` pools for 12 built-in clips (`crack`, `slash`, `lunge`, `hit`, `win`, `ping`, `tick`, `thud`, `bass`, `pop`, `gate`, `coin`). Tracks SoundService BGM tracks in weak table. Exports: `Enabled`, `MusicVolume`, `EffectsVolume`, `setMusicVolume`, `setEffectsVolume`, `play`, `at` (linear falloff from camera), `chime` (4-note arpeggio).
- **`Core/UITheme.luau`** (`--!strict`): Color/rarity/font tables, `IconSheetId` (`rbxassetid://94210815996375`), `FormatNumber` (`B`/`M`/`K`), `FormatTime` (`MM:SS`), `CreateIcon`/`SetIcon`, `AddGlossGradient`, `AddCorner`, `AddStroke`, `AddPadding`, `AddTextConstraint`, `BindButtonFeedback`, `PopIn`.

#### Stud UI Kit (5)
- **`Stud/KitSkins.luau`**: Defines `Skins.Base` and `Skins.Stud` (FredokaOne/BuilderSans, 5px bevel lip, HSV-boosted vivid fills).
- **`Stud/KitUI.luau`**: Reduced UI kit (`use`, `skin`, `tween`, `make`, `studs`, `rainbow`, `vivid`, `block`, `text`, `label`). Note: `style`/`styleCount`/`themes` forward `nil` from current `KitSkins`.
- **`Stud/Symbols.luau`**: Procedural vector icons (`burst`, `cash`, `basket`, `chest`, `sneaker`, `gear`) and `Symbols.studs(face)` beveled stud tile stamper.
- **`Stud/Draw.luau`**: Primary Stud UI helper (calls `K.use("Stud", { texture = { image = false } })` on require). Exports: `Motion = true`, `colors`, `color`, `box`, `tile` (bevel + studs + hover/press scale), `text`, `button`, `image` (2 spritesheets + vector fallback), `icon` (renders 3D voxel egg/mutated pet rigs in `ViewportFrame`s for `"Egg*"` / `"Pet:*"` keys), `bar` (animated progress bar closure).
- **`Stud/Dice.luau`**: 16×16 pixel-grid procedural dice (`mini`, `new` with face/flash/shine API, `Values` color array) and `clover(parent, size)` 4-leaf clover renderer.

#### FX (3)
- **`FX/AttackFX.luau`**: Creates `workspace.EggRidersFX` and binds `EggRidersShake` (`Camera + 1`) for Perlin camera shake + FOV punch (skipped when `CameraType == Scriptable`). Exports: `colorOf`, `number`, `shake`, `impact`, `explode`, `hurt` (`Lighting.EggRidersHurt`), `poof`, `hitbox` (ground `SurfaceGui` ring). Distance-culls beyond 260 studs.
- **`FX/BiteFX.luau`**: Export `update(state, now)` — lazily constructs jaw/tongue/fangs/10 spark rays/2 snap arcs inside `rig.model.BiteFX` when `state.bitePhase` is in `[-0.32, 0.28]`.
- **`FX/CharmFX.luau`**: Export `attach(model, bail, torso, item, weld) -> { step(t, close), burst() }` — rarity-tiered chest sparkles/halos/lights (Rare+), orbiting neon motes (Epic+, 2–4 motes), rising foot aura (Legendary+), custom color/gravity themes for all 18 charms; auto-hides emitters in first-person (`close == true`).

---

### 2.6 Replicated UI Panels & Tutorial (`src/replicated/UI/{Panels,Tutorial}` — 11 Modules)

- **`Panels/AdminPanel.luau`**: `start(root, getPet, notify) -> sync(snapshot)`. Lazily builds top-left `ADMIN` toggle + `F2` drawer only when `Player.IsAdmin == true`. Dispatches `NetworkAdapter.AdminCommand` for coins, food, pets (with mutation selector), clearpets (3s double-click confirm), petheal/level/faint, eggs, hatchnow, clearcharms, house/dummy levels, boss HP/respawn, gate lock/open, teleports, reset (3s confirm).
- **`Panels/BossHealthBar.luau`**: `new(parent) -> { group, scale, update(boss?, visible) }`. Top-center 470×86 crimson bar + 76×76 circular 3D boss portrait (`ForestGolem` Stage 1 / `FrostWolf` Stage 2); 0.16s fill tween.
- **`Panels/CharmShopPanel.luau`**: `Width=664, Height=410, new(root, actions) -> { window, scale, sync(player), unlock(), setVisible(on) }`. Horizontal 18-card shop modal with `Lighting.CharmShopBlur` (`Size=14`), lazy 1-card/frame builder, on-screen-only 3D charm orbit, per-card expected luck label (`'<font color="#1BFF1B">x...</font> Luck'` computed via `Catalog.Dice` means + `Catalog.luck`), double-click lock (`waiting`, 3s timeout), green hint footer.
- **`Panels/CollectionPanels.luau`**: Exports `key(modal, p)`, `index(body, p, rerender, claim)`, `inventory(body, p, hatch, goHome)`, `tick(body, p)`.
  - **Index**: Vertical scrollable stage list (Stage 1, Stage 2, Starter last) with 3D landscape dioramas, 5-col pet grids, remembered selection & `scrollY`, dark gradient `Profile` + `Rewards` detail pane (studs stripped), `Claim!` and `Claim all! (N)` / `Unlocked: X/Y` buttons.
  - **Inventory**: Eggs-only 4-slot nest view (`Eggs X / cap`, 3D egg viewports, live countdowns, `Hatch!`, `Find my nest`).
- **`Panels/DiceShow.luau`**: Single yielding function `(root, roll)`. Single-clock full-screen pre-hatch dice cutscene (ZIndex 44): Luck x1 pop → dice drop → sequential jump/3-flip/land → multiplier fly-up (green `<5`, purple `5..99`, rainbow `>=100`) → total swell + Weight/Mutation boost summary → click-to-skip (after 0.35s) → 0.35s backdrop handoff to `HatchShow`.
- **`Panels/HatchShow.luau`**: Single yielding function `(root, pet, name, odds)`. Full-screen hatch reveal (ZIndex 45): egg drop → 3 rattles progressively showing 16 neon cracks → character-by-character `"1 in ..."` odds slam-in across 9-step heat palette → shell explosion + 3D pet spring reveal + 54 gravity sparks + `SKIP` button.
- **`Panels/RideButton.luau`**: `new(parent, onActivated) -> { group, button, scale, update(mode, pet?, isTouch) }`. Bottom-center blue `"RIDE!"`/`"MY PETS"` or red `"UNMOUNT!"` stud pill with overlapping 3D pet portrait and `"R"` key / touch hand badge.
- **`Panels/SettingsPanel.luau`**: `new(root, close, audio, world) -> { window, scale, sliders, switches }`. Built once (586×530): Music & SFX 0–100% sliders (mouse/touch/gamepad DPad) + 3 `VisibilityLayers` switches (`OtherPets`, `OwnPets`, `OtherEggs`). **Note: No HUD button or keybind currently opens `"Settings"`.**
- **`Panels/ZoneBanner.luau`** (`--!strict`): Exports `SAFE_ZONE_Z = -188.5`, `ZONES` (`Forest: [-430.5, -188.5]`), `Show`, `EvaluateZ`, `GetTriggerCount`, `Start(hudRoot)`. Heartbeat monitors HRP Z; displays animated full-width ice-blue ribbon once per lobby-to-forest trip.
- **`Tutorial/TutorialNavigation.luau`**: **Empty 0-byte file.**
- **`Tutorial/TutorialPanel.luau`**: `new(root, onChoose) -> { window, backdrop, scale, isOpen(), unlock(), sync(tutorialState) }`. Modal (`ZIndex=40`) displaying up to 3 starter cards with hover-spin 3D previews (`1.9 rad/s`, exponential ease-back on leave) and Confirm lock (`submitting`) invoking `ChooseStarterPet`.

---

### 2.7 Replicated UI Models & World (`src/replicated/UI/{Models,World}` — 19 Modules)

#### Models (8)
- **`Models/ModelFactory.luau`** (1,480 lines): Central 3D procedural builder & animator. Exports: `EGG_META`, `BuildAnimalRig` (checks `UI.Parent.Assets[species]` segmented asset first → `BuildForestGolemRig` → `ForestPetBuilders.Build` → `Puppy` fallback), `BuildForestGolemRig` (11-node bipedal rig), `ScaleRig` (idempotent snapshot-based rescaling), `Mutate` (Silver/Gold/Diamond/Rainbow with 15 Hz HSV cycling), `SampleFlightLift`, `AnimateRig` (golem/winged/quadruped gaits + attack/bite), `InferEggType`, `BuildVoxelEgg` (9-slice stud-voxel eggs), `BuildGoldenCage` *(unused)*, `BuildTrainingDummy`, `AnimateTrainingDummy`, `SpawnStrawBurst`.
- **`Models/ForestPetBuilders.luau`** (1,023 lines): `Has(species)`, `Build(name, species)` for all 10 Stage 1 species (`Puppy`, `Cat`, `Bunny`, `Fox`, `Wolf`, `Bear`, `GoldenLion`, `FrostWolf`, `BabyDragon` 2-segment winged, `Phoenix` 2-legged winged).
- **`Models/EggLooks.luau`**: Species-themed voxel egg/nest/litter builders (`Colors`, `Scale`, `title`, `build`, `nest`, `litter`). **Unused in active runtime.**
- **`Models/CharmModels.luau`**: `Rarity` palettes, `build(id)` for all 18 3D pendants (bail at origin), `view(parent, id, x, y, size) -> (ViewportFrame, orbitFn)` (strips Neon/Reflectance for crisp UI lighting).
- **`Models/DummyStyles.luau`**: `apply(rig, level) -> boolean` — recolors training dummy for levels 1..5 using weak-key original caches.
- **`Models/FieldNest.luau`**: `build(stage) -> Model` — deterministic woven twig bowl nest.
- **`Models/RiderPose.luau`**: `attach(rig)`, `release(state)`, `carry(state, char, t)`, `sample(state, char, root, session, t, now)` — procedural R6/R15 Motor6D/AnimationConstraint seating, attack lunge, and overhead carry posing synced with `SampleFlightLift`.
- **`Models/UpgradeSign.luau`**: `price(coins)`, `build(info)`, `set(sign, levelText, priceText, look)` — single-sided (front-only) studded navy signpost with clickable `PlayerGui`-parented `SurfaceGui`.

#### World (11)
- **`World/WorldVisuals.luau`** (2,638 lines): Master 3D client renderer and world interaction controller under `Workspace.EggRidersClientVisuals`. Syncs bosses (walk, dissolve, respawn countdown, strikes, footsteps), 6 Stage 1 + 1 Stage 2 field nests/eggs (red glow/prompt on single closest eligible egg, overhead ceiling raycast while carried), 7 per-player front-yard training dummies (click-to-train, over-shoulder `Scriptable` camera, wobble, straw bursts), pen pets (wandering AI, nest keep-out, sibling separation, hover weight tooltip, `+$X` popups, pickup prompt), held pets, mounted pets (`RiderPose` + `BiteFX` + faint ghost), incubating nest eggs (circular layout + ready prompt), plus orchestrates `HouseVisuals`, `HouseSign`, `DummySign`, `StageGates`, `TrainRing`, `PlaceGuide`, `VisibilityLayers`.
- **`World/CharmShop.luau`**: Two-sided plaza market stall at `(0, 0.72, 0)` with 18 real 3D shelf charms, floating counter showcase, roof spinning clover, glowing dashed walk-in zones (`0.18s` dwell), camera-facing front animation via `BulkMoveTo`, and 2 `Shopkeeper` NPCs.
- **`World/Shopkeeper.luau`**: `new(parent, at, side, charmId)` — procedural animated red panda (wearing `CloverLeaf`) & raccoon (wearing `SunCrest`) NPCs with look-at tracking, breathing, blinking, tail wag, wave/bye animations, and speech bubbles.
- **`World/HouseVisuals.luau`**: Per-pen Lv 1..4 houses (`Straw Hut`, `Stone Cottage`, `Royal Manor`, `Crystal Castle`), pen fence/gate restyling, owner avatar portrait badges, and level-up pop animation.
- **`World/HouseSign.luau`**: Local front-yard clickable `"Upgrade House"` sign (`CLICK_REACH = 24`, `0.6s` cooldown; no ProximityPrompt).
- **`World/DummySign.luau`**: Local front-yard clickable `"Upgrade Dummy"` sign (`CLICK_REACH = 24`, `0.6s` cooldown, disabled while training; no ProximityPrompt).
- **`World/StageGates.luau`**: Per-player boss gate double doors, pulsing forcefields, padlock crack & 104° swing unlock animation, `"STAGE 03 COMING SOON"` final gate lock.
- **`World/TrainRing.luau`**: Ground `"TRAIN"`/`"AUTO"` circle (`Radius = 3.4`, `0.3s` dwell) triggering manual training.
- **`World/PlaceGuide.luau`**: Carried egg floating arrow + HRP-to-nest `Beam` + `E` `Place egg` prompt (`MaxActivationDistance = 16`); held pet green/red cursor ground ring.
- **`World/NeckCharmVisuals.luau`**: Welds 3D neck pendants + cords/beaded chains + `CharmFX` onto all riders' torsos with 2-axis velocity-driven spring swing (`NEAR = 140` studs).
- **`World/VisibilityLayers.luau`**: Folder-reparenting visibility filter (`OwnPets`, `OtherPets`, `OtherEggs`).

---

### 2.8 Client Entry Scripts (`src/client/` — 3 Modules)

- **`src/client/StudController.client.luau`** (**ACTIVE**, 1,544 lines): Main client HUD, modal router, right slide-out `MyAnimalsWin` Pets drawer + `Equip Best`, bottom `CarryHotbar` (`1..9`), `RideButton`, `BossHealthBar`, training `LEAVE` button, `Toast`, `InputBegan`/`TouchTap` attack & placement router, `PetHatched` (`DiceShow` → `HatchShow` → `Hatch` modal) orchestrator, `ActionResult` notification formatter, `CharmShop` walk-up bridge, and `0.2s` `live()` refresh loop.
- **`src/client/WorldAmbience.client.luau`** (**ACTIVE**, 448 lines): Smooth Lobby ↔ Forest `Lighting` + Post-FX interpolation across `Z = -188.5`, `SunMotesBubble` particles, 4 `GodRay` beams, 8 animated butterflies, 5 circling sky birds, and streaming-safe hooks for `SkyClouds`, `EntranceBrazier_1/2` embers, and `AncientEmeraldShrine` floating crystals. (No audio.)
- **`src/client/EggRidersUIController.client.luau`** (**DISABLED** via `EggRidersUIController.meta.json`: `Enabled = false`): Legacy v0.2.0 HUD controller retained in repo as dead code.

---

### 2.9 Server Tests (`src/server/Tests/` — 1 Module)

- **`src/server/Tests/Phase1Tests.luau`** (1,709 lines): Manual-run headless simulation test suite containing **53** `cases.*` functions. *(Detailed in Chapter 10.)*

---

## 3. System Architecture (Phase 3)

### 3.1 System-by-System Architectural Summary

| System | Status | Core Server Modules | Core Client/Shared Modules | Persisted? |
|---|---|---|---|---|
| **1. Player Management** | Complete | `Host`, `PlayerService` | `NetworkAdapter`, `HouseVisuals` | No (session slot 1..7) |
| **2. Player Data** | Complete | `PlayerService`, `Phase1`, `SnapshotService` | `NetworkNames`, `NetworkAdapter` | Partial (Nest only) |
| **3. Data Persistence** | Complete (Nest only) | `NestStore`, `Host` | None | Yes (`EggRiders_Nest_v1`, live servers only) |
| **4. Economy** | Complete | `EconomyService`, `Pets`, `Phase1Config` | `StudController`, `UITheme` | No |
| **5. Boss Combat & Skills** | Complete (2 Stages) | `BossService`, `BossCombat`, `BossData`, `Boss/Skills/*` | `BossPath`, `WorldVisuals`, `BossHealthBar`, `AttackFX` | No |
| **6. Egg System** | Complete (Stages 1–2) | `EggService`, `Pets`, `PetData/*` | `EggWeight`, `WorldVisuals`, `PlaceGuide`, `ModelFactory`, `FieldNest` | Incubating Nest eggs only |
| **7. Hatch System** | Complete | `EggService`, `NeckCharms`, `Pets` | `CharmCatalog`, `DiceShow`, `HatchShow`, `StudController` | No (hatched pets session-only) |
| **8. Pet System** | Complete (Feed/Sell UI orphaned) | `PetService`, `Pets`, `PetData/*` | `StudController`, `WorldVisuals`, `ModelFactory`, `ForestPetBuilders`, `RiderPose`, `BiteFX` | No |
| **9. Pet Variants & Mutations** | Complete (4 tiers) | `Pets`, `SpeciesData` | `ModelFactory.Mutate`, `StudController`, `HatchShow` | No |
| **10. Luck System** | Active (Neck Charm Dice only) | `NeckCharms`, `EggService`, `Pets` | `CharmCatalog`, `CharmShopPanel`, `DiceShow` | No |
| **11. Weight & Scale System** | Complete (`MaxPetScale=7`) | `EggService`, `Pets`, `SnapshotService` | `EggWeight`, `ModelFactory.ScaleRig`, `WorldVisuals`, `RiderPose` | Nest egg `WeightKg` only |
| **12. Neck Charm System** | Complete (18 charms, Dice) | `NeckCharms`, `Phase1`, `EggService` | `CharmCatalog`, `NeckCharmVisuals`, `CharmModels`, `CharmFX`, `DiceShow` | No |
| **13. Charm Shop** | Complete | `NeckCharms`, `Phase1` | `CharmShop`, `Shopkeeper`, `CharmShopPanel`, `CharmModels` | No |
| **14. Equipment System** | Partial (1 Neck Charm + 1 Mount + 1 Held + 4 Pen) | `NeckCharms`, `PetService` | `StudController`, `NeckCharmVisuals`, `WorldVisuals` | No |
| **15. House Upgrade** | Complete (Lv 1–4) | `EconomyService`, `Phase1Config` | `HouseVisuals`, `HouseSign`, `UpgradeSign` | Yes (`Nest.Capacity`) |
| **16. Dummy Upgrade & Training** | Complete (Lv 1–5, auto+manual) | `EconomyService`, `PetService`, `Phase1Config` | `TrainingPlacement`, `DummySign`, `DummyStyles`, `TrainRing`, `WorldVisuals` | No (`DummyLevel` resets to 1) |
| **17. Collection / Pet Index** | Complete (14 species) | `Pets`, `EconomyService`, `PetData` | `CollectionPanels`, `StudController` | No |
| **18. Tutorial / Starter Choice** | Complete (Step 1 only) | `TutorialService`, `TutorialProgress`, `TutorialSteps`, `StarterPetData` | `TutorialPanel`, `StudController` | No (replays every join) |
| **19. Admin System** | Complete (17 commands) | `Admin`, `Phase1Config.DevUsers` | `AdminPanel` (`F2` / top-left button) | Triggers nest save |
| **20. Network & Snapshots** | Complete (`v0.14.0`) | `Host`, `Guard`, `SnapshotService` | `NetworkNames`, `NetworkAdapter` | N/A |
| **21. Security & Validation** | Strong core, known gaps | `Guard`, `Host.track`, `Phase1Modules/*` | Client never authoritative | N/A |
| **22. World Visuals & Ambience** | Complete | Snapshot feeds | `WorldVisuals`, `WorldAmbience`, `StageGates`, `VisibilityLayers` | N/A |
| **23. UI Management** | Active (`StudController`) | Snapshot feeds | `StudController`, `Stud/*`, `Panels/*`, `Core/*` | N/A |

### 3.2 Detailed System Architecture Breakdowns

1. **Player Management & Player Data (`Host`, `PlayerService`, `SnapshotService`)**:
   - Up to `MaxPlayers = 7` concurrent players, each assigned a dedicated paddock (`Pen_01..Pen_07`).
   - Initialization flow: `PlayerAdded` → wait for `Presence == Connected` → `NestStore.open` (live only) → `PlayerService.join` (allocates free slot, creates `PlayerData` with `Pets = {}`, initializes `prices`, `NeckCharms`, `PetIndex`, `timers`) → restores saved `Nest.Capacity`/`Eggs` → `TutorialService.initPlayer(id, false)` → teleports character to `pen.SpawnCFrame` (`Entrance - outward * 8`).
   - Failure conditions: `"FULL"` kicks with `"All seven pens are occupied."`; DataStore open failure kicks with `"Could not safely load your nest. Please rejoin."`.
2. **Data Persistence (`NestStore`, `Host`)**:
   - Persists **only** `Nest.Capacity` (1..4) and `Nest.Eggs` (`Slot`, `Stage`, `EggType`, `WeightKg`, `HatchAt`) under `DataStore("EggRiders_Nest_v1")`, key `"u_<userId>"`.
   - Uses 120s session lease (`Session = GUID`, `Until = now + 120`). Periodic save every 40s, expedited to 5s on `PlaceEgg`/`HatchEgg`/`UpgradeHouse`/`AdminCommand`, released on `PlayerRemoving` and `BindToClose`. Disabled in Studio (`not RunService:IsStudio()`).
3. **Economy (`EconomyService`, `Pets`, `Phase1Config`)**:
   - Single soft currency (`Coins`) + boss combat resource (`Food`).
   - Sources: passive pen income (`sum(rate * floor(dt))`), `SellPet` (`IncomePerSecond*60 + (Level-1)*10 + Training*5`), `ClaimIndex` (25–600 coins & 1–10 food per species), boss defeat (`Food` at `>= 10%` boss damage).
   - Sinks: `UpgradeHouse` (`500 / 5K / 25K`), `UpgradeDummy` (`250 / 2.5K / 12.5K / 30K`), `BuyNeckCharm` (`50 .. 13M`), `FeedPet` (1 Food).
4. **Boss Combat, Patrol & Skills (`BossService`, `BossCombat`, `BossData`, `Boss/Skills/*`)**:
   - 2 stages: Stage 1 `ForestGolem` (300 HP, 10 dmg, 1.7s delay, `HeavyStrike` 6s CD + `GroundSmash` AoE 10s CD, chases riders up to 30 studs from arena center) and Stage 2 `FrostDragon` (1200 HP, 22 dmg, 1.5s delay, `IceProjectile` 8s CD, idle roams avoiding cage).
   - Players must clear Stage `i - 1` (`>= 10%` damage dealt) before `AttackBoss(i, round)` or passing `Gate_(i-1)`.
5. **Egg & Hatch Systems (`EggService`, `NeckCharms`, `Pets`, `PetData/*`)**:
   - Stage 1 opens 6 simultaneous refillable egg sites for 90s (`MeadowEgg` 52%, `FrostwoodEgg` 43%, `DragonEgg` 3%, `PhoenixEgg` 2%; 12s refill per picked slot; boss respawns at `closeAt + 12s`).
   - Stage 2 unlocks 1 untyped direct egg (`stage02_<round>`, `EggType = nil`) while boss respawns in `12s` (moving picked egg into `world.pickedEggs` so it survives round reset).
   - Carry (`120s`), PvP steal/drop (`PvPRange = 11`, `DropDelay = 0.65s`, `90s` dropped expiry), pen deposit (`15s` incubation), ready flag, hatch with Neck Charm dice roll.
6. **Pet, Variant, Mutation, Weight & Scale Systems (`PetService`, `Pets`, `EggWeight`, `ModelFactory`)**:
   - 14 species across 3 logical stages (Stage 0 Starter `Fennec`, Stage 1 Forest 10 species, Stage 2 Ice 3 species).
   - Mutations: `Rainbow` (0.5%), `Diamond` (2%), `Gold` (10%), `Silver` (30%), `None` (57.5%).
   - Weight (`WeightKg`, uncapped integer `>= 10` on spawn, `1` for starter/grants) drives both stat multiplier (`EggWeight.multiplier`) and visual scale (`EggWeight.petScale`, approaching `MaxPetScale = 7`).
7. **Luck & Neck Charm System (`CharmCatalog`, `NeckCharms`, `CharmShop`, `CharmShopPanel`, `DiceShow`, `NeckCharmVisuals`, `CharmFX`)**:
   - **Critical architectural note:** Boss-drop Lucky Charms (`Data/CharmData`, `Services/Charms`, `FX/CharmDrop`, `Player.Charms`/`Player.Luck`/`EquipCharm`) were **deleted** in commit `8bebccd` (merged in `4f4b706`). The `luck` parameter inside `Pets.ticketCount`/`Pets.add`/`variant` still exists in code, but `EggService.hatchEgg` always passes `0`.
   - Active Luck on `dev` comes exclusively from **Plaza Neck Charms**: 18 buyable/equippable charms (`LuckyAcorn` 50 coins → `DragonSoul` 13M coins) carrying 1–8 White/Gold/Rainbow dice rolled at every hatch.
8. **House Upgrade, Dummy Upgrade & Auto-Training (`EconomyService`, `PetService`, `HouseSign`, `DummySign`, `HouseVisuals`, `DummyStyles`, `TrainRing`)**:
   - House levels 1–4 unlock nest slots 1–4 and upgrade 3D house + pen fences (`Straw Hut` → `Crystal Castle`).
   - Dummy levels 1–5 increase XP per strike (`5 / 8 / 12 / 18 / 26`) and restyle dummy materials.
   - Auto-training strikes automatically every `0.75s` (after `0.5s` start delay) with optional manual clicks up to every `0.45s`; every 5th hit grants `+1 Training, +1 DMG, +5 HP` (max 30 bonuses).
9. **Collection / Index & Tutorial (`Pets.initIndex/claim`, `CollectionPanels`, `TutorialService`, `TutorialPanel`)**:
   - 14-entry `PetIndex` persists across pet sales within a session; grants one-time Coins + Food per unlocked species.
   - Tutorial forces Step 1 `ChooseStarterPet` (`Puppy`/`Cat`/`Bunny`) on every join, creating an `OriginStage = 0` protected starter (`SellPrice = 0`).

### 3.3 Systems Explicitly NOT Found (or Removed) on `dev`

- **Boss-Drop Lucky Charms** (`CharmData`, `Services/Charms`, `FX/CharmDrop`, `EquipCharm`, HUD `Luck` indicator, Inventory `Charms` tab): **Removed** in `8bebccd`.
- **Fixed-Percentage Neck Charm Luck** (10 charms, `1 + Luck/100`, no dice): Exists **only** on unmerged branch `remake/rolllucky1` (`d32a9c1`), **NOT** on `dev`.
- **Desert Stage 2** (`DesertAnubis`, `DesertPetBuilders`, Desert eggs): Exists **only** on unmerged branch `feature/stage2` (`f9da796`), **NOT** on `dev`.
- **Full Player DataStore Persistence** (Coins, Food, Pets, PetIndex, StagesCleared, DummyLevel, NeckCharms, Tutorial): **Not implemented** (session-only; only `Nest` persists).
- **Monetization / Robux / Gamepasses / Developer Products / `+1 Equip` slot purchase**: **Not implemented** (`KitUI.ROBUX` symbol exists, unused; `Shop` button in left HUD has `onActivated = nil`).
- **Pet Trading, Gifting, Global Leaderboards, Achievements/Quests, Custom Chat Commands, and BGM Audio Assets**: **Not found**.

---

## 4. Detailed Logic and Formula Analysis (Phase 4)

### 4.1 Complete Hatch Execution Flow & Formulas

```mermaid
sequenceDiagram
    participant C as Client (WorldVisuals / CollectionPanels)
    participant NA as NetworkAdapter
    participant H as Server Host + Guard
    participant ES as EggService.hatchEgg
    participant NC as NeckCharms + CharmCatalog
    participant P as Pets.add
    participant SC as StudController

    C->>NA: HatchEgg(eggId)
    NA->>H: FireServer(guid, eggId)
    H->>H: Guard:check("s") & world:advance(now)
    H->>ES: hatchEgg(world, p, now, eggId)
    ES->>ES: Verify egg in p.Nest.Eggs & now >= HatchAt
    ES->>NC: NeckCharms.roll(p, world.roll)
    NC-->>ES: throw = {CharmId, Values, Luck} or nil
    ES->>ES: kg = round(WeightKg * sqrt(max(1, Luck)))
    ES->>P: ticketCount(Stage, 0, EggType) & Pets.add(..., 0, kg, EggType, mutBoost)
    P->>P: pick() -> variant() -> mutation stats -> weight stats -> PetScale -> SellPrice -> unlock PetIndex
    P-->>ES: pet
    ES->>ES: p.LastRoll = throw; remove Nest egg; updateNest; markChanged()
    H-->>NA: ActionResult(OK) + StateChanged(Snapshot) [on 0.1s flush]
    NA->>SC: emit("PetHatched", pet) + emit("StateChanged", snap)
    SC->>SC: DiceShow(LastRoll) -> HatchShow(pet) -> open("Hatch")
```

#### Exact Server-Side Hatch Formulas (All Calculated on Server)

1. **Neck Charm Dice Throw (`NeckCharms.roll` + `CharmCatalog.luck`):**
   - If `p.NeckCharm == nil`: `throw = nil`, `weightBoost = 1`, `mutationBoost = nil (1)`.
   - Otherwise, for each die `kind` in `CharmCatalog.get(p.NeckCharm).Dice`:
     - `White`: `face = roll(6)` $\in \{1..6\}$
     - `Gold`: `face = 1 + roll(5)` $\in \{2..6\}$
     - `Rainbow`: `face = 3 + roll(3)` $\in \{4..6\}$
   - Product luck:
     $$\text{DiceLuck} = \prod_{i=1}^{n} \text{face}_i$$
     *(Range: `1..6` for LuckyAcorn up to `1,024..1,679,616` for DragonSoul; uncapped.)*
2. **Hatched Weight Boost (`EggService.hatchEgg` + `CharmCatalog.weightBoost`):**
   $$\text{weightBoost} = \sqrt{\max(1, \text{DiceLuck})}$$
   $$\text{kg} = \begin{cases} \text{round}(\text{item.WeightKg} \times \text{weightBoost}) & \text{if } \text{throw} \neq \text{nil} \\ \text{item.WeightKg} & \text{otherwise} \end{cases}$$
3. **Mutation Ticket Boost (`EggService.hatchEgg` + `CharmCatalog.mutationBoost`):**
   $$\text{mutationBoost} = 1 + 0.5 \cdot \log_6(\max(1, \text{DiceLuck}))$$
   *(Every factor of 6 adds `+0.5` to the multiplier; e.g. `Luck = 36` $\implies$ `2.0x`; `DragonSoul` max `6^8` $\implies$ `5.0x`.)*
4. **Species Selection (`Pets.ticketCount` & `pick`):**
   - Source: `luck = 0` hardcoded by `EggService.hatchEgg`.
   - Formula: `weight(pool, amount, luck) = amount` when `luck <= 0`. (If `luck > 0` were passed: non-common species multiply by `100 + luck`, common species by `100`.)
   - Draws `roll(tickets)` uniformly in `1..100` (`world.roll`), walks `pool.SpeciesOrder`, subtracts `weight` until `<= 0`.
   - Conditional inverse odds: $\text{SpeciesOdds} = \text{SpeciesWeightTotal} / \text{amount}$.
5. **Mutation Resolution (`Pets.variant`):**
   - Draws `mutationRoll = world.roll(1000000)` uniformly in `1..1,000,000`.
   - `bonus = clamp(luck or 0, 0, 100)` (`0` in live hatches).
   - Evaluates `VariantOrder = { Rainbow (5,000), Diamond (20,000), Gold (100,000), Silver (300,000) }` **rarest first without normalization**:
     - `Silver`: subtracts `300,000` (fixed 30%, never multiplied).
     - `Rainbow` / `Diamond` / `Gold`: subtracts $\text{round}((\text{Tickets} + \text{round}(\text{Tickets} \cdot \text{bonus} / 100)) \cdot (\text{mutationBoost or } 1))$.
   - First variant reaching `ticket <= 0` wins; `MutationOdds = 1000000 / row.Tickets` (always base odds, never boosted).
   - Because tiers are unnormalized and evaluated rarest-first, high `mutationBoost` consumes `None` (575,000) first and then `Silver` (300,000), never reducing rare tiers.
6. **Final Pet Stats (`Pets.add` + `EggWeight`):**
   - **Step A (Mutation multipliers):**
     $$\text{HP}_1 = \text{round}(\text{base.HP} \cdot m_{\text{HP}}),\quad \text{DMG}_1 = \text{round}(\text{base.Damage} \cdot m_{\text{DMG}}),\quad \text{Inc}_1 = \text{round}(\text{base.IncomePerSecond} \cdot m_{\text{Inc}})$$
     `Speed = base.Speed` (never modified by mutation or weight).
   - **Step B (Weight multiplier — applied only when `kg > 1`):**
     $$\text{factor} = 1 + 0.15 \cdot \log_2(\max(1, \text{kg}))$$
     $$\text{MaxHP} = \text{HP} = \lceil \text{HP}_1 \cdot \text{factor} \rceil,\quad \text{Damage} = \lceil \text{DMG}_1 \cdot \text{factor} \rceil,\quad \text{IncomePerSecond} = \lceil \text{Inc}_1 \cdot \text{factor} \rceil$$
   - **Step C (Visual scale & base display odds):**
     $$\text{growth}(\text{kg}) = \frac{\sqrt{\max(1, \text{kg})} - 1}{\sqrt{\max(1, \text{kg})} + 9},\qquad \text{PetScale} = 1 + (7 - 1) \cdot \text{growth}(\text{kg})$$
     $$\text{Odds} = \text{SpeciesOdds} \times (\text{EggOdds or } 1) \times (\text{MutationOdds or } 1)$$
     *(Displayed `Odds` always reflect base unboosted inverse odds.)*

### 4.2 Egg Spawn Weight & Shell Sizing Formulas

- **Weight Roll (`EggWeight.roll`, server-side):** Draw $u \sim \text{Uniform}(0, 1)$, resample if $u = 0$:
  $$\text{WeightKg} = \left\lfloor 10 + \left(\frac{15}{u} - 15\right) \right\rfloor = \left\lfloor \frac{15}{u} - 5 \right\rfloor$$
  Exact tail probability for integer $k \ge 10$: $P(\text{WeightKg} \ge k) = \frac{15}{k + 5}$ (median `25 kg`, uncapped).
- **Shell & Base Sizing (`EggWeight.shellFraction`, `baseDiameter`, `scale`):**
  $$\text{ShellFraction} = 0.5 + 0.5 \cdot \text{growth}(\text{kg}) \in [0.5, 1.0)$$
  $$\text{BaseDiameter} = 13.1 \cdot \text{ShellFraction} \in [6.55, 13.1)\text{ studs}$$
  $$\text{eggScale} = \min\!\left(\frac{7.45}{b_y},\,\frac{9.20}{\sqrt{b_x^2 + b_z^2}}\right) \cdot \text{ShellFraction}$$
  If `clearance ~= nil`: capped further by $\max(0, \text{clearance}) / b_y$.

### 4.3 Boss Patrol, ForestChase, Two-Stage Skill Selection & Reward Formulas

- **Boss Position (`BossPath.at`):** $k = \text{clamp}\!\left(\frac{\text{now} - \text{StartAt}}{\text{EndAt} - \text{StartAt}}, 0, 1\right)$, $\text{pos} = \text{From}:Lerp(\text{To}, k)$.
- **Target Acquisition (`BossService.stepBoss`):** Eligible riders have `MountedPetId ~= nil`, `Training == nil`, `CarriedEggId == nil`. Aggro radius = `16` studs if rider already in `st.credits`, else `10` studs.
- **Two-Stage Skill Roll (`BossCombat.selectBossAttack`):**
  1. Stage 1: If `totalSkills > 0` and `world.roll(100) <= 40` (`SkillChance`), roll special skill; else Basic Attack (`nil`).
  2. Stage 2: Filter skills where `now >= (st.skillCooldowns[id] or 0)`. If none ready, fall back to Basic Attack; else pick uniformly `available[world.roll(#available)]` and set `skillCooldowns[id] = now + Cooldown`.
- **Strike Resolution (`BossCombat.resolveStrike`):** Windup = `0.55s` (`Windup`); halts boss `2.2s`; strikes at `StrikeReach = 17` studs. Basic Attack / `HeavyStrike` / `IceProjectile` hit `targetId` only; `GroundSmash` hits all mounted non-training riders in 17 studs.
- **Stage 1 ForestChase (`BossService.pursue`):** Enters within `48` studs of center, drops beyond `56` studs (`|dY| < 18`), `3`-stud hysteresis for current target, replans every `0.3s`, stops `8` studs from target, clamped within `30` studs of arena center, moves at `10.5 studs/s`.
- **Boss Defeat Rewards (`EconomyService.reward`):**
  - `Food`: Awarded if $\text{dealt} \times 100 \ge 10 \times \text{MaxHP}$ (`Stage 1: +1`, `Stage 2: +3`).
  - `StagesCleared`: `math.max(StagesCleared, stageIndex)` if $\text{dealt} \times 100 \ge 10 \times \text{MaxHP}$.
  - `XP` per contributing pet: $\left\lfloor \text{tuning.XP} \times \frac{\text{petDamage}}{\text{playerTotalDamage}} \right\rfloor$ (`Stage 1: 40 XP`, `Stage 2: 120 XP`).

### 4.4 Training, Leveling, Passive Income & Sell Price Formulas

- **Training Rhythm (`PetService.stepTraining`):**
  - Startup grace for auto-strike: `0.5s`. Auto interval: `0.75s`. Manual (`StrikeDummy`) interval: `0.45s`.
  - Position leash: XZ distance from `session.Spot` `<= 1.6` studs and `|dY| <= 5` studs.
  - Per hit: `TrainingHits += 1`; awards `DummyGain` XP (`5 / 8 / 12 / 18 / 26` for Dummy Lv `1..5`).
  - Every 5th hit (`TrainingHits % 5 == 0`) while `Training < 30`: `Training += 1`, `Damage += 1`, `MaxHP += 5`, `HP += 5`.
- **Leveling (`Pets.improve`):** Starts at `Level = 1, NextXP = 50`. While `XP >= NextXP`: `XP -= NextXP`, `Level += 1`, `NextXP += 20`, `MaxHP += 10`, `Damage += 2`, `HP = MaxHP`.
- **Pet Sell Price (`Pets.price`):**
  $$\text{SellPrice} = \begin{cases} 0 & \text{if } \text{OriginStage} = 0 \\ \text{IncomePerSecond} \times 60 + (\text{Level} - 1) \times 10 + \text{Training} \times 5 & \text{otherwise} \end{cases}$$
- **Passive Pen Income (`EconomyService.pay`):** Whole seconds only (`seconds = math.floor(now - slot.since)`); `Coins += seconds * slot.rate`; `slot.since += seconds`.
- **Anti-Cheat Travel Budget (`Host.track`):**
  $$\text{allowance} = \text{budget} + \max(0, \text{now} - \text{at}) \cdot (\text{speed} \cdot 1.25 + 2)$$
  Checked against XZ distance only; normal budget caps at `12` studs (bug: violation path caps at `24` studs).
- **Client UI Expected Neck Charm Luck (`CharmShopPanel.luau` — display only):**
  $$E[\text{DiceLuck}] = \prod_{i=1}^{n} \frac{\text{Min}_i + \text{Max}_i}{2} = 3.5^{n_W} \cdot 4^{n_G} \cdot 5^{n_R}$$
  Displayed as `x3.5 Luck` (`LuckyAcorn`) through `x102.4K Luck` (`DragonSoul`).

---

## 5. Data Flow and Network Architecture (Phase 5)

### 5.1 Transport & Provisioning (`NetworkNames.luau` v0.14.0, `Host.luau`)

- **Remotes Container:** `ReplicatedStorage.Shared.Remotes` (`Folder`). Created dynamically by `Host.start()` on the server, populated with all 23 C2S `RemoteEvent`s, 2 S2C `RemoteEvent`s, and 1 C2S `RemoteFunction`, then parented to `ReplicatedStorage.Shared` **last** so clients waiting on `WaitForChild("Remotes")` never observe a half-constructed folder.
- **Wire Protocol Rules:**
  - Every C2S `RemoteEvent` uses **positional arguments** (never a dictionary payload).
  - Argument #1 of every C2S `RemoteEvent` is `requestId: string` — a freshly generated 1..48 byte ASCII token matching `^[%w_%-]+$` (`HttpService:GenerateGUID(false)` in `NetworkAdapter`).
  - All server timestamps are seconds on `Workspace:GetServerTimeNow()`. All distances are in studs.
  - All IDs (`petId`, `eggId`, `charmId`, `requestId`) are opaque strings. Clients never transmit `Player` objects, coin/food amounts, damage values, weights, probabilities, or outcomes.

### 5.2 Complete Network Contract Table

#### Client-to-Server RemoteFunction (1)

| Remote Name | Signature | Client Sender | Server Handler | Data Returned / Side Effects |
|---|---|---|---|---|
| `GetSnapshot` | `()` | `NetworkAdapter.GetSnapshot` / `startConnection` | `Host.start` (`OnServerInvoke`) | Returns `(Snapshot?, string?)`. Bypasses `Guard`; enforces `QueryDelay = 0.5s` (`RATE_LIMIT`), `clients[id]` check (`NOT_READY`), and 0-arg check (`BAD_REQUEST`). Updates `lastSent[id]`. |

#### Server-to-Client RemoteEvents (2)

| Remote Name | Payload | Server Sender | Client Consumer | Semantics |
|---|---|---|---|---|
| `StateChanged` | `(snapshot: Snapshot)` | `Host.flush` (0.1s `Heartbeat` loop) | `NetworkAdapter` → `StudController` & `WorldVisuals` | Full per-recipient state replacement. Only sent to players where `needsSnapshot(id, previous)` is true (`world.publicRevision > lastSent[id]` or `timer.privateRevision > lastSent[id]`). |
| `ActionResult` | `(result: Result)` | `Host.reply` (via `Guard` callback) | `NetworkAdapter` → `StudController` toast handler | Sent to **calling player only**: `{ RequestId, Action, Code, Ok, CoinsEarned?, FoodEarned? }`. |

#### Client-to-Server RemoteEvents (23)

| Remote Name | Guard Signature | Positional Payload (after `requestId`) | Client Sender (`NetworkAdapter`) | Server Handler | Revision Scope & Side Effects |
|---|---|---|---|---|---|
| `ChooseStarterPet` | `"s"` | `(species)` | `ChooseStarterPet(species)` | `TutorialService.chooseStarterPet` | Private rev. Replaces starter if tutorial active; marks tutorial completed. |
| `MountPet` | `"s"` | `(petId)` | `MountPet(petId)` | `PetService.mountPet` | Public rev. Mounts own healthy, unpenned pet; stops carrying/holding/training constraints checked. |
| `DismountPet` | `""` | *(none)* | `DismountPet()` | `PetService.dismountPet` | Public rev. Fails if carrying an egg. |
| `HoldPet` | `"s"` | `(petId)` | `HoldPet(petId)` | `PetService.holdPet` | Public rev. Lifts own pet into hands; requires being inside pen if lifting a penned pet. |
| `PlaceHeld` | `"nn"` | `(x10, z10)` | `PlaceHeld(spot: Vector3)` (`round(X*10), round(Z*10)`) | `PetService.placeHeld` | Public rev. Places held pet inside own pen OBB (`insidePen`), enforces `PenCapacity = 4`. |
| `StowPet` | `""` | *(none)* | `StowPet()` | `PetService.stowPet` | Public rev. Returns held pet to bag. |
| `SetPetInPen` | `"sb"` | `(petId, placed)` | `SetPetInPen(petId, placed)` | `PetService.setPetInPen` | Public rev. Toggles pet pen membership directly from UI (`MyAnimalsWin` / Equip Best). |
| `FeedPet` | `"s"` | `(petId)` | `FeedPet(petId)` *(no active UI button)* | `PetService.feedPet` | Private rev. Spends 1 Food (`FeedDelay = 0.5s`), grants `+25 XP`. |
| `TrainPet` | `"s"` | `(petId)` | `TrainPet(petId)` | `PetService.trainPet` | Public rev. Alias of `TrainManual`. Host teleports character to `session.Spot + (0, 3, 0)` on start. |
| `TrainManual` | `"s"` | `(petId)` | `TrainManual(petId)` | `PetService.trainPet` | Public rev. Toggles training session within `DummyRange = 15` studs of own dummy. |
| `StrikeDummy` | `""` | *(none)* | `StrikeDummy()` | `PetService.strikeDummy` | Public rev. Manual extra dummy hit (`StrikeInterval = 0.45s`). |
| `AttackBoss` | `"nn"` | `(stage, round)` | `AttackBoss(stage, round)` | `BossCombat.attackBoss` | Public rev. Deals mounted pet `Damage` to stage boss (`AttackDelay = 0.65s`, `Range = 16`). |
| `PickUpEgg` | `"s"` | `(eggId)` | `PickUpEgg(eggId)` | `EggService.pickUpEgg` | Public rev. Picks up `Available`/`Dropped` egg within `PickupRange = 13` studs (`CarrySeconds = 120`). |
| `AttackCarrier` | `"ns"` | `(targetUserId, eggId)` | `AttackCarrier(targetUserId, eggId)` | `EggService.attackCarrier` | Public rev. PvP hit (`PvPRange = 11`, `AttackDelay = 0.65s`) against egg carrier's mounted pet. |
| `PlaceEgg` | `"s"` | `(eggId)` | `PlaceEgg(eggId)` | `EggService.deposit` | Public rev + **schedules 5s `NestStore` save**. Places carried egg into own nest (`NestRange = 14`, `HatchSeconds = 15`). |
| `HatchEgg` | `"s"` | `(eggId)` | `HatchEgg(eggId)` | `EggService.hatchEgg` | Public rev + **schedules 5s `NestStore` save**. Hatches ready nest egg; rolls Neck Charm dice, weight, species, mutation; updates `LastRoll` & `PetIndex`. |
| `SellPet` | `"s"` | `(petId)` | `SellPet(petId)` *(no active UI button)* | `EconomyService.sellPet` | Private rev. Sells idle bag pet (`OriginStage ~= 0`); returns `Result.CoinsEarned`. |
| `ClaimIndex` | `"s"` | `(speciesOrAll)` | `ClaimIndex(speciesOrAll)` | `EconomyService.claimIndex` | Private rev. Claims one unlocked species or `"All"`; returns `Result.CoinsEarned` and `Result.FoodEarned`. |
| `UpgradeHouse` | `"n"` | `(expectedCap)` | `UpgradeHouse(expectedCap)` | `EconomyService.upgrade` | Public rev + **schedules 5s `NestStore` save**. Optimistic-lock house capacity upgrade (`1→2→3→4`). |
| `UpgradeDummy` | `"n"` | `(expectedLevel)` | `UpgradeDummy(expectedLevel)` | `EconomyService.upgrade` | Public rev. Optimistic-lock dummy level upgrade (`1→2→3→4→5`). |
| `BuyNeckCharm` | `"s"` | `(charmId)` | `BuyNeckCharm(charmId)` | `NeckCharms.buy` | Public rev. Purchases and auto-equips a `CharmCatalog` item. |
| `EquipNeckCharm` | `"s"` | `(charmId)` | `EquipNeckCharm(charmId)` | `NeckCharms.equip` | Public rev. Equips an already-owned neck charm. |
| `AdminCommand` | `"ssn"` | `(op, arg, n)` | `AdminCommand(op, arg, n)` | `Admin.run` | Public rev + **schedules 5s `NestStore` save**. Gated by `Config.DevUsers[userId]`. |

### 5.3 Request, Validation, and Snapshot Replication Lifecycle

```mermaid
flowchart LR
    UI["Client UI / Input"] --> NA["NetworkAdapter"]
    NA -->|"FireServer(guid, args...)"| RE["RemoteEvent"]
    RE --> G["Guard.receive"]
    G -->|"1. Token Bucket (12 burst, 6/s)"| G2["2. RequestId Regex & 128-Dedup"]
    G2 -->|"3. Exact Arg Count & Type Check"| H["Host Handler"]
    H --> W["Phase1 World / Service"]
    W -->|"ok, code, extra"| AR["ActionResult (Caller Only)"]
    W -->|"markPublic / markPrivate"| REV["Revision Counter"]
    REV -->|"0.1s Heartbeat Flush"| SC["StateChanged (Per-Recipient Snapshot)"]
    SC --> NA
    NA -->|"Diff PetIds"| PH["PetHatched Signal"]
    NA -->|"Publish Snapshot"| UI
```

1. **Client Dispatch (`NetworkAdapter`):** Every action method checks `isOffline`; if connected, generates a GUID `requestId`, calls `remote:FireServer(requestId, ...)`, and returns `requestId`. If `ReplicatedStorage.Shared.Remotes` does not appear within `5s` of startup, `NetworkAdapter` falls back to an offline mock snapshot (`mockMode = true`).
2. **Ingress Guard (`Guard.luau`):**
   - Token bucket refills at `ActionsPerSecond = 6` up to `ActionBurst = 12`. Tokens are deducted **before** argument validation. `RATE_LIMIT` replies are throttled to once per second per player (`c.warnAt`).
   - Checks `requestId` is a 1..48 byte ASCII string matching `^[%w_%-]+$`. Checks per-player 128-slot ring buffer (`c.seen` / `c.order`) for duplicate `requestId` (`DUPLICATE`).
   - Validates exact argument count and exact primitive types against the command signature (`""`, `"s"`, `"n"`, `"nn"`, `"ns"`, `"sb"`, `"ssn"`). Integers (`"n"`) must be finite whole numbers with `|v| <= 2^53 - 1`; strings (`"s"`) must be non-empty (`1..64` bytes).
   - Verifies the player has finished joining (`clients[userId]` active; otherwise `NOT_READY`).
3. **Simulation Execution (`Host.luau` → `Phase1.luau` → Services):** All command handlers execute synchronously without yielding, eliminating TOCTOU race conditions between coin checks, ownership checks, and state mutations.
4. **Dirty-Tracking & Snapshot Flushing (`Host.flush`):**
   - Every `0.1s` on `RunService.Heartbeat`, `Host` steps `world:step(now)` (bosses, training, recovery, egg expiry, passive income) and iterates connected clients.
   - Public changes (mounting, boss HP, eggs, riders, nest, upgrades, neck charms) increment `world.publicRevision` → **all** connected players receive fresh snapshots.
   - Private changes (coins/food delta, XP/leveling, selling, index claims, tutorial choice) increment only that player's `timer.privateRevision` → **only that player** receives a snapshot, minimizing server bandwidth.
5. **Client Reception & Derived Events (`NetworkAdapter`):**
   - `StateChanged` overwrites `lastSnapshot`, diffs `snapshot.Player.Pets` against `knownPetIds` (after initial snapshot load), and fires `PetHatched(pet, snapshot.Player.LastRoll)` for any newly discovered `pet.Id`.
   - Fires all `StateChanged` listeners (`StudController`, `WorldVisuals`).

### 5.4 Trust Boundary Matrix

| Data Category | Trusted Source | Client Allowed to Supply? | Server Enforcement Mechanism |
|---|---|---|---|
| Currency (`Coins`, `Food`), Prices, Rewards | Server (`Phase1Config`, `SpeciesData`, `CharmCatalog`) | Never | Server computes all costs, sales, index payouts, and passive income. |
| Pet Stats (`HP`, `Damage`, `Speed`, `Income`, `PetScale`, `WeightKg`, `Mutation`) | Server (`Pets`, `EggWeight`, `NeckCharms`) | Never | Computed once on hatch/grant/level-up; client treats snapshot values as display-only. |
| RNG / Dice Rolls / Egg & Species & Mutation Rolls | Server (`world.roll` / `math.random`) | Never | Entirely server-side inside `EggService`, `BossCombat`, `NeckCharms`. |
| Player World Position | Server (`Character.HumanoidRootPart.Position`) | Only indirectly via Roblox character physics, **except** `PlaceHeld(x10, z10)` | `Host.track` validates XZ speed budget (`WalkSpeed * 1.25 + 2`), BossGate Z-locks, and falls back/teleports violators; `PlaceHeld` validates `insidePen(pen, spot)`. |
| Action Target IDs (`petId`, `eggId`, `charmId`, `stage`, `round`) | Validated by Server | Yes (opaque IDs/ints) | Verified against player ownership, active round, range, and frozen catalogs. |
| Admin Privileges | Server (`Config.DevUsers[player.UserId]`) | Never | Server checks `IsAdmin` on `AdminCommand`; client `AdminPanel` visibility is cosmetic only. |

---

## 6. Data Architecture and Schemas (Phase 6)

### 6.1 Core Runtime Schemas (`NetworkNames.luau` & `Phase1.luau`)

#### `PlayerData` (Snapshot view per local recipient)

| Field | Type | Default on Join | Readers | Writers | Persisted? |
|---|---|---|---|---|---|
| `UserId` | `number` | `player.UserId` | All UI, Services | `Phase1.join` | Key (`u_<UserId>`) |
| `PenId` | `string` | Assigned `"Pen_01".."Pen_07"` | `WorldVisuals`, `UpgradeSign`, Services | `Phase1.join` | No (session slot) |
| `Coins` | `number` | `0` | HUD, Shop, `UpgradeSign`, `EconomyService`, `NeckCharms` | `EconomyService`, `NeckCharms`, `Admin` | **No** (session-only) |
| `Food` | `number` | `0` | HUD, `PetService`, `EconomyService` | `EconomyService`, `PetService`, `Admin` | **No** (session-only) |
| `Pets` | `{PetData}` | `{Fennec}` (or chosen starter) | `StudController`, `WorldVisuals`, all Pet/Combat/Economy services | `Pets`, `PetService`, `EggService`, `EconomyService`, `TutorialService`, `Admin` | **No** (session-only) |
| `PetIndex` | `{IndexEntry}` | 14 entries (`Fennec` unlocked on join) | `CollectionPanels`, `StudController`, `EconomyService` | `Pets.unlock`, `EconomyService.claimIndex` | **No** (session-only) |
| `MountedPetId` | `string?` | Starter pet ID | `StudController`, `WorldVisuals`, `BossCombat`, `Host` | `PetService`, `TutorialService` | No |
| `HeldPetId` | `string?` | `nil` | `StudController`, `WorldVisuals`, `PetService` | `PetService` | No |
| `CarriedEggId` | `string?` | `nil` | `StudController`, `WorldVisuals`, `EggService`, `PetService` | `EggService` | No |
| `NeckCharms` | `{string}` | `{}` | `CharmShopPanel`, `NeckCharms` | `NeckCharms.buy`, `Admin` | **No** (session-only) |
| `NeckCharm` | `string?` | `nil` | `CharmShopPanel`, `WorldVisuals`, `NeckCharms`, `EggService` | `NeckCharms.buy/equip`, `Admin` | **No** (session-only) |
| `LastRoll` | `DiceRoll?` | `nil` | `StudController`, `DiceShow` | `EggService.hatchEgg` | No |
| `StagesCleared` | `number` | `0` | `Host` (BossGate), `StageGates`, `BossCombat` | `EconomyService.reward`, `Admin` | **No** (session-only) |
| `BossDamage` / `BossDamagePercent` | `{number}` | `{0, 0}` | `WorldVisuals` (boss bar), `EconomyService` | `BossCombat`, `BossService` | No |
| `Nest` | `NestData` | `{Capacity=1, DummyLevel=1, Eggs={}}` | `WorldVisuals`, `HouseSign`, `DummySign`, `EggService`, `EconomyService` | `EggService`, `EconomyService`, `NestStore`, `Admin` | **Yes** (`Capacity` & `Eggs` via `NestStore`; `DummyLevel` is **not** persisted) |
| `Training` | `TrainingData?` | `nil` | `StudController`, `WorldVisuals`, `PetService` | `PetService` | No |
| `Tutorial` | `TutorialState?` | Active `ChooseStarter` step | `TutorialPanel`, `StudController`, `Host` | `TutorialService`, `TutorialProgress` | **No** (replays every join) |
| `HouseCost` / `DummyCost` / `DummyGain` / `NextGain` | `number?` | Derived (`500`, `250`, `5`, `8`) | `HouseSign`, `DummySign`, `WorldVisuals` | `SnapshotService` (computed) | Derived |
| `IsAdmin` / `SamplesGranted` | `boolean?` | `Config.DevUsers[id] == true` / `false` | `AdminPanel`, `Admin` | `Phase1.join` | No |

#### `PetData` (24 fields)

```luau
{
    Id: string, Species: string, Rarity: string, OriginStage: number,
    Level: number, XP: number, NextXP: number,
    Damage: number, HP: number, MaxHP: number, Speed: number,
    Training: number, TrainingHits: number?, IncomePerSecond: number,
    InPen: boolean, DropAt: Vector3?,
    WeightKg: number, PetScale: number, -- Note: NetworkNames.luau:32 comment still says "approaches 2.25"; actual MaxPetScale = 7
    EggType: EggType?, EggOdds: number?,
    Mutation: string?, SpeciesOdds: number?, MutationOdds: number?, Odds: number?,
    SellPrice: number, DevSample: boolean?,
}
```

#### `NestData` & `NestEgg`

- `NestData` maintains **dual compatibility fields**: legacy single-egg `Status: "Empty" | "Incubating"`, `EggId: string?`, `HatchAt: number?` (pointing to the earliest-hatching egg) alongside multi-egg `Capacity: number` (`1..4`), `DummyLevel: number` (`1..5`), and `Eggs: {NestEgg}`.
- `NestEgg`: `{ Id, Slot (1..Capacity), Stage (1|2), EggType?, EggOdds?, WeightKg, ShellFraction, BaseDiameter, HatchAt, Ready? }`.

#### `BossData`, `EggData`, and `Rider`

- `BossData`: `{ Stage, Round, Position, HP, MaxHP, Status ("Alive"|"Defeated"), CageOpen, RespawnAt?, FoodThresholdPercent, Path {From, To, StartAt, EndAt}, StrikeAt?, StrikeUserId? }`. *(Note: `st.lastAttack` skill ID is tracked server-side in `BossCombat` but never added to `BossData` in `SnapshotService`.)*
- `EggData`: `{ Id, Stage, SlotIndex? (1..6), EggType?, EggOdds?, WeightKg, ShellFraction, BaseDiameter, Status ("Locked"|"Available"|"Carried"|"Dropped"), Position?, CarrierUserId?, PickupAt? }`.
- `Rider`: Public projection of each player for rendering other players' mounts, held pets, penned pets, neck charms, nests, and training strikes. *(Contains duplicate fields `PenWeights` and `PenWeightKg` for historical compatibility.)*

### 6.2 `PetData` Static Catalog (`SpeciesData.luau`, `Stages/Stage0..2.luau`, `StageBuilder.luau`, `PetData/init.luau`)

- **Global Catalog Order (`CatalogStageOrder = {0, 2, 1}`):** Preserves exact 14-species `PetIndex` ordering independent of Stage numeric ID.
- **Stage Species Cap:** `MAX_SPECIES_PER_STAGE = 6` globally, with a documented temporary legacy exception `LEGACY_STAGE_MAX_SPECIES = { [1] = 10 }` for Forest.

| Index | Species | Stage | Egg Pool (`Weight`) | Species Weight | Rarity | Speed | Damage | HP | Income/s |
|---:|---|---:|---|---:|---|---:|---:|---:|---:|
| 1 | `Fennec` | 0 (Starter) | *None* (`DefaultStarterSpecies`) | — | Starter | 30 | 20 | 100 | 1 |
| 2 | `SunFox` | 2 (Winter/Ice) | *Direct* (`EggType = nil`) | 70 | Rare | 35 | 26 | 125 | 3 |
| 3 | `DawnStag` | 2 (Winter/Ice) | *Direct* (`EggType = nil`) | 25 | Epic | 38 | 30 | 145 | 5 |
| 4 | `FrostFang` | 2 (Winter/Ice) | *Direct* (`EggType = nil`) | 5 | Legendary | 41 | 40 | 175 | 12 |
| 5 | `Puppy` | 1 (Forest) | `MeadowEgg` (52) | 55 | Common | 32 | 22 | 110 | 2 |
| 6 | `Cat` | 1 (Forest) | `FrostwoodEgg` (43) | 55 | Common | 32 | 22 | 110 | 2 |
| 7 | `Bunny` | 1 (Forest) | `MeadowEgg` (52) | 28 | Common | 33 | 24 | 115 | 3 |
| 8 | `Fox` | 1 (Forest) | `FrostwoodEgg` (43) | 28 | Uncommon | 33 | 24 | 115 | 3 |
| 9 | `Wolf` | 1 (Forest) | `FrostwoodEgg` (43) | 13 | Rare | 35 | 26 | 125 | 4 |
| 10 | `Bear` | 1 (Forest) | `MeadowEgg` (52) | 13 | Rare | 35 | 26 | 125 | 4 |
| 11 | `GoldenLion` | 1 (Forest) | `MeadowEgg` (52) | 4 | Epic | 38 | 30 | 145 | 5 |
| 12 | `FrostWolf` | 1 (Forest) | `FrostwoodEgg` (43) | 4 | Epic | 38 | 30 | 145 | 5 |
| 13 | `BabyDragon` | 1 (Forest) | `DragonEgg` (3) | 100 | Legendary | 41 | 40 | 175 | 12 |
| 14 | `Phoenix` | 1 (Forest) | `PhoenixEgg` (2) | 100 | Legendary | 41 | 40 | 175 | 12 |

#### Mutation Variants (`SpeciesData.luau`)

| Variant | Base Tickets (of 1,000,000) | Base Chance | Inverse Odds | HP Mult | Damage Mult | Income Mult | Boosted by Luck? |
|---|---:|---:|---:|---:|---:|---:|:---:|
| `Rainbow` | 5,000 | 0.5% | 200 | 3.2x | 3.0x | 10.0x | Yes |
| `Diamond` | 20,000 | 2.0% | 50 | 2.2x | 2.0x | 5.0x | Yes |
| `Gold` | 100,000 | 10.0% | 10 | 1.6x | 1.5x | 2.5x | Yes |
| `Silver` | 300,000 | 30.0% | 10/3 (~3.33) | 1.25x | 1.2x | 1.5x | **No** |
| `nil` (None) | 575,000 (remainder) | 57.5% | 1 | 1.0x | 1.0x | 1.0x | Absorbs boost |

#### Index Claim Rewards (`SpeciesData.Rewards`)

| Rarity | Starter | Common | Uncommon | Rare | Epic | Legendary |
|---|---:|---:|---:|---:|---:|---:|
| **Coins** | 25 | 50 | 80 | 150 | 300 | 600 |
| **Food** | 1 | 1 | 2 | 3 | 5 | 10 |

### 6.3 Neck Charm Catalog (`src/shared/CharmCatalog.luau`)

All 18 active neck charms on `dev` (`f556c2f`). Dice faces: `White` (`1..6`, avg `3.5`), `Gold` (`2..6`, avg `4.0`), `Rainbow` (`4..6`, avg `5.0`).

| # | ID | Display Name | Rarity | Price (Coins) | Dice (R / G / W) | Expected Luck Display |
|---:|---|---|---|---:|---|---:|
| 1 | `LuckyAcorn` | Lucky Acorn | Common | 50 | 0R / 0G / 1W | `x3.5` |
| 2 | `PawTag` | Paw Tag | Common | 150 | 0R / 1G / 0W | `x4` |
| 3 | `CatBell` | Cat Bell | Common | 350 | 0R / 1G / 1W | `x14` |
| 4 | `CloverLeaf` | Clover Leaf | Common | 700 | 0R / 2G / 0W | `x16` |
| 5 | `LuckyBone` | Lucky Bone | Uncommon | 1,500 | 0R / 2G / 1W | `x56` |
| 6 | `SpeckledEgg` | Speckled Egg | Uncommon | 3,000 | 0R / 3G / 0W | `x64` |
| 7 | `Horseshoe` | Horseshoe | Uncommon | 6,000 | 0R / 3G / 1W | `x224` |
| 8 | `HoneyComb` | Honeycomb | Uncommon | 12,000 | 0R / 4G / 0W | `x256` |
| 9 | `SeaShell` | Sea Shell | Rare | 25,000 | 0R / 4G / 1W | `x896` |
| 10 | `FrostFlake` | Frost Flake | Rare | 50,000 | 0R / 5G / 0W | `x1K` |
| 11 | `StormBolt` | Storm Bolt | Rare | 100,000 | 0R / 5G / 1W | `x3.6K` |
| 12 | `MoonCrescent` | Moon Crescent | Epic | 200,000 | 0R / 6G / 0W | `x4.1K` |
| 13 | `MysticEye` | Mystic Eye | Epic | 400,000 | 0R / 6G / 1W | `x14.3K` |
| 14 | `NovaStar` | Nova Star | Epic | 800,000 | 0R / 7G / 0W | `x16.4K` |
| 15 | `GolemHeart` | Golem Heart | Legendary | 1,600,000 | 0R / 7G / 1W | `x57.3K` |
| 16 | `SunCrest` | Sun Crest | Legendary | 3,200,000 | 0R / 8G / 0W | `x65.5K` |
| 17 | `PhoenixPlume` | Phoenix Plume | Legendary | 6,500,000 | 1R / 7G / 0W | `x81.9K` |
| 18 | `DragonSoul` | Dragon Soul | Mythic | 13,000,000 | 2R / 6G / 0W | `x102.4K` |

### 6.4 `Phase1Config.luau` & `BossData.luau` Reference

- **`Phase1Config.luau` (28 keys):** `MaxPlayers=7`, `PvPRange=11`, `PickupRange=13`, `NestRange=14`, `DummyRange=15`, `TrainOffset=Vector3.new(13, -0.81, 9)`, `AttackDelay=0.65`, `TrainDelay=0.85`, `StrikeInterval=0.45`, `AutoStrikeInterval=0.75`, `FeedDelay=0.5`, `DropDelay=0.65`, `ForestRefillSeconds=12`, `HatchSeconds=15`, `IdleEggSeconds=90`, `CarrySeconds=120`, `RecoverySeconds=8`, `BonusEvery=5`, `MaxBonuses=30`, `PenCapacity=4`, `Sale={IncomeSeconds=60, PerLevel=10, PerBonus=5}`, `HousePrices={500, 5000, 25000}`, `DummyPrices={250, 2500, 12500, 30000}`, `DummyGains={5, 8, 12, 18, 26}`, `DevUsers={[394135916]=true, [2417311913]=true, [888485988]=true}`, `ActionBurst=12`, `ActionsPerSecond=6`, `QueryDelay=0.5`.
- **`BossData.luau`:**
  - `ForestGolem` (Stage 1): `HP=300`, `Damage=10`, `AttackRate=1.7s`, `XP=40`, `Food=1`, `SkillChance=40%`, Skills: `HeavyStrike` (6s CD), `GroundSmash` (10s CD).
  - `FrostDragon` (Stage 2): `HP=1200`, `Damage=22`, `AttackRate=1.5s`, `XP=120`, `Food=3`, `SkillChance=40%`, Skills: `IceProjectile` (8s CD).
  - `Movement`: `Roam=18`, `Pace=5`, `CageKeepOut=10`. `Combat`: `Aggro=10`, `Range=16`, `Windup=0.55`, `StrikeReach=17`. `ForestChase`: `Enter=48`, `Leave=56`, `Limit=30`, `Speed=10.5`, `Stop=8`, `Replan=0.3`. `Rewards`: `FoodPercent=10`, `UnlockPercent=10`. `RespawnSeconds=12`.

### 6.5 Persisted Save Schema (`NestStore.luau`) & Migration Risks

- **DataStore:** `EggRiders_Nest_v1`, key `"u_" .. tostring(userId)`.
- **Persisted Record:**
  ```luau
  {
      Capacity: number, -- integer 1..4
      Eggs: {
          {
              Slot: number,      -- integer 1..Capacity, unique
              Stage: number,     -- strictly 1 or 2
              EggType: string?,  -- required when Stage == 1, nil when Stage == 2
              WeightKg: number,  -- integer >= 1 (backwards-compatible with 1..9 kg legacy eggs)
              HatchAt: number,   -- server Unix timestamp
          }
      },
      Session: string?, -- active server GUID lease
      Until: number?,   -- lease expiry (now + 120s)
  }
  ```
- **Migration / Compatibility Concerns:**
  1. `NestStore.decode` **hardcodes `Stage == 1 or Stage == 2`** and **`Capacity` in `1..4`**. Adding Stage 3+ eggs or House Capacity > 4 without updating `NestStore.decode` will reject and drop saved records on load!
  2. `NestStore` persists **only** House Capacity and incubating Nest Eggs. Coins, Food, Pets, PetIndex, NeckCharms, DummyLevel, StagesCleared, and Tutorial completion are completely **ephemeral (lost on leave)**.
  3. Changing `Stage 1` `EggType` string names (`MeadowEgg`, `FrostwoodEgg`, `DragonEgg`, `PhoenixEgg`) will cause `NestStore.decode` to reject existing persisted Stage 1 eggs via `Pets.eggOdds(1, eggType) == nil`.

---

## 7. Dependency Mapping and Coupling Analysis (Phase 7)

### 7.1 High-Level Client-Server Architecture Diagram

```mermaid
flowchart TD
    subgraph Client ["Client (StarterPlayerScripts + ReplicatedStorage.Modules)"]
        SC["StudController.client.luau"]
        WA["WorldAmbience.client.luau"]
        NA["Core/NetworkAdapter.luau"]
        WV["World/WorldVisuals.luau"]
        PN["Panels (CollectionPanels, CharmShop, Admin, BossHealthBar, RideButton, ZoneBanner, HatchShow, DiceShow, Tutorial, Settings)"]
        MF["Models/ModelFactory.luau"]
        SC --> NA
        SC --> PN
        SC --> WV
        WV --> NA
        WV --> MF
        PN --> MF
    end

    subgraph Shared ["Shared (ReplicatedStorage.Shared)"]
        NN["NetworkNames.luau"]
        EW["EggWeight.luau"]
        CC["CharmCatalog.luau"]
        BP["BossPath.luau"]
        TP["TrainingPlacement.luau"]
    end

    subgraph Server ["Server (ServerScriptService.CoreSystems)"]
        BS["Bootstrap.server.luau"]
        HO["Network/Host.luau"]
        GD["Network/Guard.luau"]
        P1["Services/Phase1.luau"]
        SVC["Services (Pets, Egg, Pet, Boss, BossCombat, Economy, NeckCharms, Tutorial, Admin, Snapshot)"]
        DAT["Data (PetData, BossData, Phase1Config, StarterPetData, NestStore)"]
        BS --> HO
        HO --> GD
        HO --> P1
        HO --> DAT
        P1 --> SVC
        SVC --> DAT
    end

    NA <-->|"RemoteEvents / GetSnapshot"| HO
    NA --> NN
    SC --> CC
    WV --> BP
    WV --> EW
    WV --> TP
    HO --> NN
    SVC --> EW
    SVC --> CC
    SVC --> BP
    SVC --> TP
```

### 7.2 Server Data & Service Dependency Graph

```mermaid
flowchart LR
    SB["PetData/StageBuilder"]
    SD["PetData/SpeciesData"]
    S0["Stages/Stage0"] --> SB
    S1["Stages/Stage1"] --> SB
    S2["Stages/Stage2"] --> SB
    PD["PetData/init"] --> SD
    PD --> SB
    PD --> S0
    PD --> S1
    PD --> S2

    PETS["Services/Pets"] --> PD
    PETS --> CFG["Data/Phase1Config"]
    PETS --> EW["Shared/EggWeight"]
    PETS --> CC["Shared/CharmCatalog"]

    NS["Data/NestStore"] -.->|"Upward Layer Violation"| PETS
    SPD["Data/StarterPetData"] --> PD
```

### 7.3 Structural Audit Findings

| Audit Category | Findings |
|---|---|
| **Circular Dependencies** | **Zero circular dependencies** exist anywhere in `src/`. `PetData` cleanly enforces one-way flow (`StageBuilder` + `SpeciesData` ← `Stages/*` ← `PetData/init` ← `Services/Pets`). |
| **Layer Violation** | `src/server/Data/NestStore.luau` imports `Services/Pets.luau` (solely to call `Pets.eggOdds(stage, eggType)` during decode validation). `Data/` should ideally depend only on `Data/PetData` rather than `Services/`. |
| **God Modules / Multi-Responsibility** | 1. **`WorldVisuals.luau` (2,638 lines):** Boss rendering, field nests/eggs, training dummies + over-shoulder camera, pen pet AI + floating hover tooltips, mounted/held pets, nest eggs, plus wiring 7 world submodules.<br>2. **`StudController.client.luau` (1,544 lines):** Top/left/right HUD, `MyAnimalsWin` slide-out drawer, `CarryHotbar`, modal state machine, keyboard/touch input, `HatchShow`/`DiceShow` orchestration, `ActionResult` toasts, `CharmShop` bridge.<br>3. **`ModelFactory.luau` (1,480 lines):** Procedural animal rigs, `ForestGolem`, eggs, cages, dummies, mutation shaders, idempotent `ScaleRig`, flight lift, locomotion animation, straw burst VFX. |
| **Single Points of Failure (SPOFs)** | - **`Host.luau` (357 lines):** Sole live server runtime tying together map geometry scanning, anti-cheat, DataStore persistence, Remotes, and the 0.1s `Heartbeat` flush.<br>- **`NetworkAdapter.luau`:** Sole client communication bridge; any schema mismatch breaks both `StudController` and `WorldVisuals`.<br>- **`Services/Pets.luau`:** Highest fan-in module on the server (**12 direct dependents**). |
| **Tightly Coupled Shared Hubs** | `Pets.luau` (12 dependents), `CharmCatalog.luau` (7), `EggWeight.luau` (5), `Stud/Draw.luau` (8+), `NetworkAdapter.luau` (5), `World/WorldVisuals` ↔ `Models/ModelFactory`. |

---

## 8. UI and World Visuals Architecture (Phase 8)

### 8.1 Client Entry Points & ScreenGui Tree

- **Active LocalScripts (`StarterPlayer.StarterPlayerScripts.UI`):**
  1. `StudController.client.luau` — Primary HUD, modal controller, input handler, and `WorldVisuals` bootstrap.
  2. `WorldAmbience.client.luau` — Studio lighting/atmosphere/skybox ambience.
- **Disabled Legacy Script:** `EggRidersUIController.client.luau` (`Enabled = false` in `EggRidersUIController.meta.json`, 47 KB legacy controller; keep disabled or retire cleanly).

```text
PlayerGui
├── EggRidersHUD (ScreenGui, ResetOnSpawn=false, ZIndexBehavior=Sibling, ScreenInsets=CoreUISafeInsets)
│   └── StudHUD (Frame, full-screen transparent root)
│       ├── Game (HUD Layer: Top/Left/Right rails, Coins/Food pills, Pets/Index/Shop buttons, BossHealthBar, Admin toggle) [ZIndex 1–15]
│       ├── Shade (Modal dim backdrop — HIDDEN when modal == "Pets" so camera stays unlocked!) [ZIndex 10]
│       ├── index_body (Centered Pet Index modal, 586x377, continuous stage scroll, Claim All / Unlocked X/14) [ZIndex 11]
│       ├── MyAnimalsWin (Right slide-out Pets drawer, 460x454 + UIScale, slides {1,510} <-> {1,-14}) [ZIndex 12–18]
│       │   ├── Header (Warm peach bar, "X/4 Active", Close button)
│       │   ├── PetList (ScrollingFrame of 90px dark rounded pet cards)
│       │   │   └── PetRow (74x74 rounded-square rarity-gradient Glow + gloss stripes, Mutation badge, Rarity-gradient PetName, lime `$X/s`, red Unequip / green Equip)
│       │   └── EquipBestBtn (Floating bottom-right green "Equip Best" button)
│       ├── SettingsWindow (Instantiated via SettingsPanel — currently unreachable, no HUD open button!) [ZIndex 12]
│       ├── CharmShop (Modal + Lighting.CharmShopBlur, 18 charm cards showing `xN Luck` text, no dice icons) [ZIndex 12]
│       ├── CarryHotbar (Bottom 9-slot hotbar for holding/placing/stowing pets & carrying eggs) [ZIndex 14]
│       ├── RideButton (Bottom-right Ride/Dismount button) [ZIndex 15]
│       ├── AdminPanel (Top-left dev toolbar, visible only when Player.IsAdmin == true) [ZIndex 16]
│       ├── ZoneBannerRibbon (Top zone arrival banner) [ZIndex 28]
│       ├── TutorialBackdrop / TutorialPanel (Starter selection overlay: Bunny, Cat, Puppy) [ZIndex 40]
│       ├── DiceShow (Neck Charm dice roll cutscene overlay on hatch) [ZIndex 44]
│       └── HatchShow (Pet hatch reveal celebration overlay) [ZIndex 45]
├── EggRidersPrompts (ScreenGui, DisplayOrder=45 — managed by PromptAnimator.luau)
├── PenPetHoverGui (ScreenGui — floating pet stats/income tooltip managed by WorldVisuals.luau)
└── UpgradeSign SurfaceGuis (PlayerGui-parented SurfaceGuis adorned to Workspace HouseSign/DummySign front faces)
```

### 8.2 Modal Routing, Input & Cutscene Orchestration (`StudController.client.luau`)

- **Modal State Machine:** `activeModal` holds `nil | "Pets" | "Index" | "CharmShop" | "Settings"`. Opening any modal closes the previously active modal.
  - **Special Camera Rule for `"Pets"` (`MyAnimalsWin`):** Unlike centered modals (`"Index"`, `"CharmShop"`), `"Pets"` sets `Shade.Visible = false` so the user can rotate/move the 3D camera freely while managing active pen pets.
  - **`Equip Best` Button:** Ranks owned pets by `IncomePerSecond` descending, un-equips lower-income active pets and calls `NetworkAdapter.SetPetInPen(id, true)` up to `PenCapacity = 4`.
- **Hatch Cutscene Sequence (`PetHatched` signal):**
  1. When `NetworkAdapter` detects a new `pet.Id`, `StudController` checks `snapshot.Player.LastRoll`.
  2. If `LastRoll` matches `LastRoll.PetId == pet.Id`, `DiceShow` plays the animated dice roll first (displaying rolled dice values & total `Luck`), then chains into `HatchShow` displaying the hatched pet's 3D ViewportFrame, species, mutation, weight, and base odds.
  3. If no Neck Charm was worn (`LastRoll == nil` or mismatch), `HatchShow` plays immediately.
- **Unreachable / Stubbed UI Controls on `dev`:**
  - Left HUD **`Shop` button**: stubbed with `onActivated = nil`.
  - **`SettingsPanel`**: created and wired, but no button or keybind sets `activeModal = "Settings"`.
  - **`FeedPet` & `SellPet`**: `NetworkAdapter` methods and `ActionResult` toast messages exist, but no buttons in `MyAnimalsWin` or HUD invoke them.

### 8.3 World Visuals & 3D Presentation (`Workspace.EggRidersClientVisuals`)

`WorldVisuals.luau` mounts a single client-only folder `Workspace.EggRidersClientVisuals` and reconciles it incrementally on every `StateChanged` snapshot plus a `RenderStepped` animation loop:

| Submodule / Feature | Responsibility |
|---|---|
| `WorldVisuals.luau` | Renders bosses (interpolated via `BossPath.at`), field nests/eggs, front-yard training dummies, over-shoulder training camera, pen pet wandering AI + hover tooltips, mounted/held pets, and incubating nest eggs. |
| `HouseVisuals.luau` | Updates home/nest appearance inside each pen based on `Nest.Capacity` (`1..4`). |
| `HouseSign.luau` & `DummySign.luau` (using `Models/UpgradeSign.luau`) | Build front-side-only `HouseSign` and `DummySign` `SurfaceGui`s (no `ProximityPrompt`, no back face) with click-to-upgrade buttons (`CLICK_REACH = 24`, `0.6s` cooldown) calling `UpgradeHouse`/`UpgradeDummy`. |
| `CharmShop.luau` & `Shopkeeper.luau` | Renders the two-sided plaza Neck Charm stall at `(0, 0.72, 0)` with 18 real 3D shelf charms, 2 animated `Shopkeeper` NPCs (red panda + raccoon), walk-in dwell zones (`0.18s`), and opens `CharmShopPanel`. |
| `StageGates.luau` | Visualizes per-player BossGate double doors, pulsing forcefields, padlock crack/swing unlock animation based on `Player.StagesCleared`, and `"STAGE 03 COMING SOON"` final lock. |
| `TrainRing.luau` / `PlaceGuide.luau` | Ground `"TRAIN"`/`"AUTO"` circle (`Radius=3.4`, `0.3s` dwell) for training and carried-egg guidance beam/arrow + held-pet green/red placement ring. |
| `NeckCharmVisuals.luau` + `FX/CharmFX.luau` | Welds 3D charm pendants (`Models/CharmModels.luau`) onto riders' torsos with 2-axis velocity-driven spring swing and rarity-tiered sparkles/motes/auras. |
| `VisibilityLayers.luau` | Folder-reparenting visibility filter (`OwnPets`, `OtherPets`, `OtherEggs`) wired to `SettingsPanel` switches. |
| `Models/ModelFactory.luau` + `ForestPetBuilders.luau` + `FieldNest.luau` + `DummyStyles.luau` + `RiderPose.luau` | Builds procedural blocky pets (checking `ReplicatedStorage.Modules.Assets[species]` first → `BuildForestGolemRig` → `ForestPetBuilders.Build` → `Puppy` fallback), applies idempotent snapshot-based weight scaling (`ScaleRig`), applies `Silver`/`Gold`/`Diamond`/`Rainbow` mutations (`Mutate`), animates gaits/flight (`AnimateRig`, `SampleFlightLift`), poses R6/R15 riders (`RiderPose`), builds twig nests (`FieldNest`), and restyles training dummies (`DummyStyles`). |

### 8.4 Shared UI Foundation (`Stud/`, `Core/`, `FX/`)

- **`Stud/KitSkins.luau`, `Stud/KitUI.luau`, `Stud/Symbols.luau`, `Stud/Draw.luau`:** Standardized stud-textured Roblox UI primitives (FredokaOne/BuilderSans, 5px bevel lips, HSV-boosted vivid fills, procedural vector icons, beveled stud stamper, 3D `ViewportFrame` voxel egg/pet icons via `Draw.icon`, animated progress bars).
- **`Stud/Dice.luau`:** 16×16 pixel-grid procedural dice (`mini`, `new`) and 4-leaf clover renderer. Retained for `DiceShow` hatch cutscenes (no longer rendered on `CharmShopPanel` cards, which now display `xN Luck` RichText badges).
- **`Core/UITheme.luau`:** Color/rarity/font tables, `IconSheetId`, `FormatNumber` (`B`/`M`/`K`), `FormatTime` (`MM:SS`), gloss/corner/stroke/padding/feedback helpers.
- **`Core/Sfx.luau` & `Core/PromptAnimator.luau`:** 4-voice `AudioPlayer` pool (`SoundService.EggRidersOutput`) for 12 built-in sound effects + custom animated `BillboardGui` replacement for Workspace `ProximityPrompt`s (`PlayerGui.EggRidersPrompts`, `DisplayOrder=45`).
- **`FX/AttackFX.luau`, `FX/BiteFX.luau`, `FX/CharmFX.luau`:** Perlin camera shake + FOV punch, damage numbers, impact/explosion/hurt/poof/hitbox VFX (`workspace.EggRidersFX`), pet jaw/fang/spark bite visuals, and rarity-tiered neck charm chest/orbit/foot particle emitters.

---

## 9. Security and Server Authority Audit (Phase 9)

### 9.1 Existing Protections (Verified in Source)

| Control | Implementation | Details |
|---|---|---|
| **Server-Authoritative Simulation** | `Phase1.luau`, `Services/*` | All currency, pet stats, HP, damage, RNG, eggs, and unlocks live solely on the server; clients receive read-only snapshots. |
| **Non-Yielding Command Core** | `Host.luau` + `Phase1.luau` | No `task.wait` or DataStore yields run inside gameplay command handlers, preventing classic TOCTOU double-spend exploits on buy/sell/upgrade/claim. |
| **Ingress Validation & Rate Limiting** | `Network/Guard.luau` | Token bucket (`ActionBurst=12`, `ActionsPerSecond=6`, deducted prior to arg check), 128-entry `requestId` dedup ring buffer, strict regex (`^[%w_%-]+$`), exact arg count, strict type/finiteness/bounds checks. |
| **GetSnapshot Throttling** | `Network/Host.luau` | `QueryDelay = 0.5s` per player, 0-arg enforcement, ready-state gating. |
| **Movement & Gate Enforcement** | `Host.track` | Server enforces `Humanoid.WalkSpeed` (`16` unmounted, pet `Speed` mounted), BossGate Z-locks (`StagesCleared`), and XZ travel budget (`speed * 1.25 + 2`), snapping back violators. |
| **Optimistic Concurrency on Upgrades** | `EconomyService.upgrade` | `UpgradeHouse(expectedCap)` and `UpgradeDummy(expectedLevel)` reject stale/replayed requests when current level differs from `expected`. |
| **Admin Gate** | `Admin.run`, `Phase1Config.DevUsers` | Server verifies `IsAdmin` (`Config.DevUsers[userId]`); client `AdminPanel` is purely cosmetic. |
| **DataStore Session Locking** | `Data/NestStore.luau` | `UpdateAsync` with 120s GUID session lease (`Session`/`Until`) + `game:BindToClose` flush prevents cross-server overwrite races. |

### 9.2 Missing Protections & Confirmed Vulnerabilities

#### HIGH Severity (4)

| # | Issue | Location | Exploit / Failure Mechanics | Recommended Remediation |
|---:|---|---|---|---|
| **H1** | **Egg-Carrier Boss Immunity Exploit** | `BossCombat.luau` (`attackBoss`) & `BossService.luau` (`pickTarget` / `pursue`) | `BossService` skips players with `CarriedEggId ~= nil`, so bosses cannot aggro or strike egg carriers; however, `BossCombat.attackBoss` never checks `CarriedEggId`, allowing a player carrying any egg to freely DPS and defeat a boss while completely immune to retaliation. | Reject `attackBoss` with `"CARRYING"` when `p.CarriedEggId ~= nil` (or allow bosses to target any player who deals damage regardless of carried egg). |
| **H2** | **Zero-Cooldown Mount/Dismount Boss-Strike Dodge** | `PetService.luau` (`dismountPet`/`mountPet`) & `BossCombat.luau` (`resolveStrike`) | Boss strikes have a `0.55s` `Windup` (`StrikeAt`), and `resolveStrike` + all boss skill modules skip targets with `MountedPetId == nil`. Because `DismountPet` and `MountPet` have **no cooldown**, a player (or script) can dismount during every windup and immediately remount to avoid 100% of boss damage. | Add a dismount/remount cooldown during active combat, or apply boss strike damage to the rider's active/recently-mounted pet (or lock dismount during windup/combat). |
| **H3** | **Admin `house` Command Can Brick Player DataStore** | `Services/Admin.luau` (`commands.house`) & `Data/NestStore.luau` (`decode`) | `Admin.commands.house` lets an admin lower `Nest.Capacity` below an already-occupied egg's `Slot` (e.g., egg in slot 3, capacity set to 1) and schedules a save. On rejoin, `NestStore.decode` rejects the record (`slot > capacity`), permanently blocking/dropping that player's nest save. | Reject lowering `Capacity` below the highest occupied `egg.Slot` (or relocate/clear eggs before shrinking `Capacity`). |
| **H4** | **Orphaned Timers & Credits in `Pets.replaceStarter`** | `Services/Pets.luau` (`replaceStarter`) | Replacing an existing `OriginStage == 0` pet deletes it from `p.Pets` without cleaning `st.credits` (boss damage attribution), `t.recover` (HP recovery), or `t.income` (pen passive income). Can trigger unhandled nil-index runtime errors in `EconomyService.reward` / `PetService.stepRecovery` or leave phantom income. | Clean up `credits`, `recover`, `income`, `MountedPetId`, and `HeldPetId` for the removed pet inside `replaceStarter`, or restrict `replaceStarter` to initial fresh state. |

#### MEDIUM Severity (5)

| # | Issue | Location | Details & Impact |
|---:|---|---|---|
| **M1** | **`SetPetInPen` Missing Proximity, Carry & Faint Checks** | `PetService.luau` (`setPetInPen`, `holdPet`, `placeHeld`) | `SetPetInPen` does not verify `insidePen`, `CarriedEggId == nil`, or `pet.HP > 0`. Players can remotely swap pen pets from boss arenas, and fainted (`HP == 0`) pets can be placed in pen to earn passive income (while `HoldPet`/`PlaceHeld` also permit fainted pets). |
| **M2** | **Stage 2 Egg Availability Truncated to 12s** | `BossService.luau` (`checkRespawn`) vs `Phase1Config.luau` (`IdleEggSeconds = 90`) | `BossService.checkRespawn` triggers `resetField` at `now + 12s` (`RespawnSeconds`), deleting an unpicked `Available` Stage 2 boss egg after 12s instead of honoring `IdleEggSeconds = 90`. |
| **M3** | **`Host.track` Anti-Cheat Gaps** | `Network/Host.luau` (`track`) | Travel budget checks **XZ distance only** (vertical Y unchecked up to 10,000 studs — allows vertical fly/clip exploits). On a violation, the code raises the budget cap from `12` to `24` studs (loosening enforcement for repeat offenders), and snapback teleports without zeroing `AssemblyLinearVelocity`. |
| **M4** | **Unbounded `p.Pets` Inventory Growth on Normal Hatches** | `Services/EggService.luau` (`hatchEgg`) vs `Services/Admin.luau` | `MAX_PETS = 80` is enforced only inside `Admin.commands.pet`, not in `EggService.hatchEgg`. Long sessions can grow `p.Pets` indefinitely, bloating every `StateChanged` snapshot payload and UI scroll list. |
| **M5** | **Session-Only Progression & Leave-Lease Lockout** | `Data/NestStore.luau` & `Services/Phase1.luau` | Only `Nest.Capacity` and incubating `Nest.Eggs` persist. Coins, Food, Pets, PetIndex, NeckCharms, DummyLevel, StagesCleared, and Tutorial completion reset every session. If `NestStore.release` fails on server crash/disconnect, the player's save remains leased for up to `120s`. |

#### LOW Severity & Hardening Items (3)

| # | Issue | Location | Details |
|---:|---|---|---|
| **L1** | **GroundSmash Fainting an Egg Carrier Leaves Stuck Foot-Carry** | `Boss/Skills/ForestGolem/GroundSmash.luau` / `BossCombat.luau` | `hurtPet` does not invoke `world:drop` when an AoE strike faints a carrier's mount, leaving the player carrying an egg on foot while `MountPet` rejects `CARRYING`. |
| **L2** | **Egg Timer Refresh, Dropped Stage-2 Bypass & PvP Safe-Zone Gap** | `EggService.luau` (`pickUpEgg`, `drop`, `attackCarrier`) | Repeated drop/pickup refreshes `IdleEggSeconds` (`90s`) and `CarrySeconds` (`120s`) indefinitely; `PickUpEgg` does not check `StagesCleared` on dropped Stage 2 eggs (allowing unlocked players to smuggle Stage 2 eggs to new players); `AttackCarrier` enforces range (`11` studs) but no lobby safe-zone exclusion. |
| **L3** | **Code Hygiene & Defensive Hardening** | Multiple | - `Phase1Config` subtables (`DevUsers`, `HousePrices`, `DummyPrices`, `DummyGains`) are not recursively frozen.<br>- `Admin.run` always triggers a public revision broadcast to all clients.<br>- `Admin.commands.petlevel` clamps `<= 0` to `1` and has no upper cap.<br>- `BossCombat` tracks `st.lastAttack` internally but never serializes it to `BossData` (clients cannot differentiate boss skill animations).<br>- `Host.snapshot` mutates `world.players[id].Tutorial` in place.<br>- `Host.luau:266` indexes `Character.HumanoidRootPart` without nil-guard after `TrainManual`.<br>- `SnapshotService` duplicates `PenWeights`/`PenWeightKg` and broadcasts every rider's full `Nest` to all players.<br>- `Fennec` (Stage 0) is unreachable in live gameplay without Admin once the player completes the starter tutorial (`Bunny`/`Cat`/`Puppy`), unless never choosing.<br>- `Guard` inserts `requestId` into the dedup ring buffer even when returning `NOT_READY`. |

### 9.3 Areas Requiring Further Security Investigation

- **Studio `.rbxl` Collision Geometry:** Because `Workspace.HollowLobby` and `Workspace.RunwayValley` live outside Git, BossGate physical collision bounds and pen fence heights could not be verified for climb/clip bypasses.
- **DataStore Throttling Under Full 7-Player Load:** `NestStore` schedules debounced 5s saves per player (`PlaceEgg`, `HatchEgg`, `UpgradeHouse`, `AdminCommand`), plus `BindToClose`; real Roblox Cloud DataStore queue pressure under rapid concurrent hatches/leaves has not been load-tested.

---

## 10. Testing Architecture (Phase 10)

### 10.1 Test Suite Organization & Execution (`src/server/Tests/Phase1Tests.luau`, 1,709 lines)

- **Runner Design:** `Phase1Tests.luau` returns a single `function()` that instantiates isolated in-memory `Phase1.new(...)` worlds, runs every entry in the `cases` hash map via `pcall`, prints `[PASS]` / `[FAIL]` lines, and calls `assert(#failures == 0, ...)`.
- **Execution in Roblox Studio:** **Not executed automatically** by `Bootstrap.server.luau` or `SystemTest.server.luau`. Run manually in the Studio Command Bar (Server context):
  ```luau
  require(game:GetService("ServerScriptService").CoreSystems.Tests.Phase1Tests)()
  ```
- **Test Fixtures:**
  - `joinWithPet(w, id, now)`: Joins player `id` and resolves starter pet (`Fennec`, plus dev samples if `IsAdmin`).
  - `setup(weightDraw)`: Builds a deterministic 7-pen, 1-stage (or 2-stage) test world with injectable RNG rolls (defaulting to deterministic high rolls).
  - `won()`: Helper that defeats the Stage 1 boss in 15 hits for post-boss egg tests.

### 10.2 Complete 53-Test Case Inventory (Static Audit on `dev` `f556c2f`)

**Summary:** **53 total test cases** — **49 expected PASS**, **4 confirmed FAIL** due to recent economy/scale balance commits merged into `dev` without updating test assertions.

#### Confirmed Failing Tests (4)

| Test Name | Line | Root Cause of Failure on `dev` (`f556c2f`) |
|---|---:|---|
| `weightVisualTargets` | 152 | Asserts `EggWeight.MaxPetScale == 2.25`, `petScale(100) ≈ 1.59`, `petScale(1000) ≈ 1.94`. Commit `616f84f` / `8bebccd` raised `EggWeight.MaxPetScale` to **`7`** (actual values `~3.84` and `~5.52`). |
| `neckCharmShop` | 893 | Asserts old `PawTag` price = `100` (`260 → 160 → 110` coins). Commit `2de3351` raised `PawTag` price to **`150`** (`260 → 110 → 60`). |
| `neckCharmHatch` | 947 | Grants `350` coins to buy `CloverLeaf`. Fails with `NO_COINS` because commit `2de3351` raised `CloverLeaf` price to **`700`**. |
| `adminTools` | 971 | Grants `100` coins to buy `PawTag`. Fails with `NO_COINS` because commit `2de3351` raised `PawTag` price to **`150`**. |

*(Additionally, `petsLuckMath` at L856 still passes as a pure unit test of `Pets.rollMutation(..., luck)` with `luck > 0`, even though `luck` is now always `0` in live gameplay after Boss-Drop Charms were removed.)*

#### All 53 Test Cases by Domain

| Domain | Count | Test Functions (with starting line in `Phase1Tests.luau`) |
|---|---:|---|
| **Forest Sites & Nest Storage** | 4 | `forestSixSites` (43), `forestReroll` (76), `nestStorage` (101), `forestSiteOverrides` (1219) |
| **Egg Weight & Visual Scaling** | 6 | `weightDimensions` (135), `weightVisualTargets` (152 — **FAIL**), `weightReplication` (165), `newEggWeights` (189), `weightLifecycle` (217), `weightBonuses` (249) |
| **Index, Selling & Economy** | 7 | `indexClaims` (265), `indexSaleDuplicate` (282), `sellOnce` (296), `sellBusy` (313), `sellBonusAndGuard` (329), `saleDuringBoss` (342), `progressAndIncome` (622) |
| **Hatch Odds & Mutations** | 4 | `hatchOdds` (392), `mutationBoundaries` (420), `forestIncome` (438), `petsLuckMath` (856) |
| **Training & Upgrades** | 4 | `trainingLoop` (359), `manualTraining` (462), `upgradeDummy` (477), `autoTraining` (776) |
| **Pens, Capacity, Hold & Place** | 4 | `penBoundaryAndSlots` (501), `developerPen` (536), `sevenPens` (552), `holdAndPlace` (1050) |
| **Boss Combat, Chase & Skills** | 8 | `thresholdAndOverkill` (565), `golemHitboxFollowsChase` (789), `golemCrossesFormerCage` (815), `bossWalksAndStrikes` (828), `stageTwoGate` (1017), `bossSkillSelectionAndCooldowns` (1076), `bossSkillExecution` (1147), `stageTwoCarryAcrossRounds` (1197) |
| **PvP, Egg Carry & Expiry** | 5 | `oneEggAndPvP` (578), `disconnectAndExpire` (611), `rangeAndLock` (643), `leaveOnCarryDeadline` (668), `dropJustBeforeDeadline` (691) |
| **Networking, Guard & Concurrency** | 3 | `guard` (655), `privateAndPublicUpdates` (704), `sevenRidersOneHatch` (738) |
| **Neck Charms** | 4 | `neckCharmCatalog` (868), `neckCharmShop` (893 — **FAIL**), `neckCharmDice` (916), `neckCharmHatch` (947 — **FAIL**) |
| **Admin, Tutorial & PetData Architecture** | 4 | `adminTools` (971 — **FAIL**), `starterChoiceAndForest` (1233), `modularPetDataRegistry` (1250), `stageBuilderAndValidation` (1389) |

### 10.3 Major Missing Test Coverage

1. **`Network/Host.luau`:** Zero automated tests for map scanning, `Host.track` anti-cheat, BossGate blocking, `GetSnapshot`, remote wiring, or debounced `NestStore` scheduling.
2. **Client & Replicated UI (45 files):** **0% automated test coverage** across `StudController`, `NetworkAdapter`, `WorldVisuals`, `ModelFactory`, and all panels.
3. **Partial Server Gaps:** 7 `Admin` subcommands, `PetService.stepRecovery` (faint recovery loop), `Guard` token-bucket refill & 128-slot ring-buffer wraparound, `TutorialProgress` edge states, Stage 2 `CageKeepOut`, `BossPath`, and `TrainingPlacement`.

---

## 11. Project Development State, Git History, and Doc Contradictions (Phase 11)

### 11.1 Feature Implementation Status Matrix

| Status | Systems / Components |
|---|---|
| **Completed & Active** | Modular `PetData` + `StageBuilder` (Stages 0/1/2, 14 species, max-6-per-stage validation with Stage 1 legacy cap 10), Forest 6-site typed eggs + Stage 2 direct eggs, `EggWeight` (`MaxPetScale=7`), 4-tier Mutations, 18-charm Dice Neck Charm system (`CharmShopPanel` text-style `xN Luck` display + `DiceShow`/`HatchShow` cutscenes), Boss AI & Skills (`ForestGolem` + `FrostDragon`), Auto+Manual Dummy Training, House (`1..4`) & Dummy (`1..5`) upgrades via front-only `UpgradeSign`, `MyAnimalsWin` slide-out drawer with rarity-gradient glow cards + `Equip Best` + unlocked camera, Continuous-scroll `index_body` Pet Index, `CarryHotbar`, Starter Tutorial, `AdminPanel`, `Guard` + `Host` networking. |
| **Partially Completed** | **Persistence (`NestStore`):** Saves only `Nest.Capacity` & `Nest.Eggs`; all other player progress is session-only. **Stage Progression:** Only Stages 1 and 2 exist (`MAP_PLAN` / briefs envision future stages). **Pet Management UI:** `FeedPet` and `SellPet` work end-to-end on server + `NetworkAdapter` but have **no active UI buttons** in `StudController` / `MyAnimalsWin`. |
| **Removed Systems** | **Boss-Drop Charms** (`Charms.luau`, `CharmDrop.luau`, Inventory Charms tab, HUD Luck orb) — fully removed in commit `8bebccd` (`resysten/deleteCharm`). **UpgradeSign ProximityPrompts & back faces** — removed in `3681c39` & `5b65318`. |
| **Orphaned / Dead Code on `dev`** | - `src/client/EggRidersUIController.client.luau` (47 KB disabled legacy controller)<br>- `src/replicated/UI/Tutorial/TutorialNavigation.luau` (0-byte empty file)<br>- `src/replicated/UI/Models/EggLooks.luau` (unused)<br>- `src/replicated/UI/Panels/SettingsPanel.luau` (instantiated in `StudController` with no open trigger)<br>- Left HUD `Shop` button in `StudController` (`onActivated = nil` stub)<br>- `ModelFactory.BuildGoldenCage` (unused)<br>- `Pets.grantSamples` (only used in tests; never called in live join)<br>- `DataConfig/StarterPets.json` (unused placeholder JSON)<br>- `Pets.rollMutation(..., luck)` non-zero `luck` branch (always receives `0` live) |
| **Not Found (Confirmed Absent)** | Trading, Gifting, Rebirth/Prestige, Gamepasses/Robux Monetization, Quests/Achievements (beyond Pet Index), Leaderboards, Sound/Music settings toggle UI trigger, Full Player Profile DataStore (Coins/Pets/Index/Charms). |

### 11.2 Git Branch Landscape (`dev` @ `f556c2f`, 78 commits ahead of `main` @ `c5f87e0`)

**18 local branches / 20 remote refs** exist (zero tags/releases):

| Category | Branches | Notes |
|---|---|---|
| **Integration / Release** | `dev` (`f556c2f`, **current**), `main` (`c5f87e0`) | All active work integrates into `dev`. `main` is still at initial commit `c5f87e0`. |
| **Merged into `dev` (9)** | `feature/test` (`0ac5e10`), `remake/gui` (`61a497c`), `remake/gui2` (`fdf7687`), `remake/dataPets` (`83867a3`), `feature/dummyupgrade` (`3681c39`), `feature/rolllucky` (`2de3351`), `remake/rolllucky/text` (`53fdee7`), `resysten/deleteCharm` (`8bebccd`), `regui/pet/re1` (`67312e6`) | Ancestors of `dev` (`f556c2f`). Note typo `resysten` (not `resystem`) in branch name. |
| **Superseded / Folded (5)** | `feature/stage-pet-data` (`35cc6b6`), `feature/homeupgrade` (`5b65318`), `remake/homeupgrade` (`5b65318`), `resystem/ModelSize` (`616f84f`), `origin/feature/upgrade` (`8c45428`) | Predecessors/duplicates whose changes were cherry-picked, re-merged, or superseded on `dev`. |
| **Active / Divergent Unmerged Forks (4)** | - **`remake/rolllucky1`** (`d32a9c1`): Alternative **10-charm Fixed Luck% system** (deletes Dice/DiceShow). **Directly conflicts** with `dev`'s 18-charm Dice + `xN Luck` text design (`remake/rolllucky/text`).<br>- **`feature/stage2`** (`f9da796`): **Desert Stage 2 overhaul** (`DesertAnubis`, `DesertPetBuilders`) replacing Winter/Ice `FrostDragon`.<br>- **`stage2model`** (`7fc7fb7`): Stage 2 boss 3D model experiments.<br>- **`origin/feature/smart`** (`2c80cb5`): Abandoned RPG-gear prototype branched directly from `main`. | Do **not** blindly merge `remake/rolllucky1` or `feature/stage2` into `dev` without an explicit product decision resolving their design conflicts. |

### 11.3 Contradictions in Project Documentation & Stale Code Comments

| File | Documented Claim (OUTDATED / WRONG) | Actual Verified Behavior on `dev` (`f556c2f`) |
|---|---|---|
| `MarkDown/Project_Instruction/Coding-Rule.md` | States branches must never commit directly on `dev` and lists a small set of shared conflict files. | Several commits went directly onto `dev`; newer high-traffic files (`StageBuilder`, `PetData/*`, `UpgradeSign`, `WorldVisuals`) are missing from its conflict watch list. |
| `MarkDown/Project_Instruction/Egg-Riders-Game-Brief-TH.md` | Early Thai brief claiming map-only repo with no scripts, 1 egg per boss, boss-drop special items, and 7 stages at legacy Z coordinates. | Full client/server codebase exists; 6 Forest sites + Stage 2 boss egg; Boss-Drop Charms deleted; only Stages 1–2 exist. |
| `MarkDown/Project_Instruction/Egg-Riders-Project-Architectureupdate.md` | Stuck at `v0.9.0`; documents deleted Boss-Drop Charms (`Charms.luau`, `CharmDrop.luau`, HUD Luck orb, Inventory Charms tab), flat folder structure, and old HUD (`Home` modal, `Settings` button, `Sell`/`Pick up` buttons in Pets). | Network is `v0.14.0`; nested `UI/*` and `PetData/*` folders; Boss-Drop Charms deleted; `MyAnimalsWin` is a right slide-out drawer with `Equip`/`Unequip`/`Equip Best` only; `Settings` has no HUD button. |
| `MarkDown/Project_Instruction/GPT-Backend-Report-Forest-Eggs-And-Mutations(reportแก้gpt).md` | Framed as pending future work; describes mutation-scaled level-up gains and removing `Fennec`. | Already implemented; `Pets.improve` applies flat `+10 HP / +2 Damage` (not mutation-scaled); `Fennec` still exists in `Stage0`. |
| `MarkDown/Project_Instruction/MAP_PLAN.md` | Header references `feature/stage2` while body describes Winter/Ice; claims `MaxPetScale = 2.25`; claims Boss-Drop Charms still exist; claims `51` passing tests. | `dev` is Winter/Ice Stage 2 (`FrostDragon`), `MaxPetScale = 7`, Boss-Drop Charms deleted, `53` tests total (4 failing). |
| `src/shared/NetworkNames.luau:32` | Comment: `PetScale: number, -- 1 at 1 kg, approaches 2.25` | `EggWeight.MaxPetScale = 7`. |
| `src/server/Data/BossData.luau:99` | Comment: `UnlockPercent = 10, -- clears the stage and rolls a charm drop` | Clears stage only; charm drop system was removed. |
| `src/replicated/UI/Panels/AdminPanel.luau:1` | Comment: `(right side)` | Positioned on the **top-left** of screen. |
| `src/server/Data/StarterPetData.luau:2` | Comment referencing `Data/PetData.luau` | `PetData` is now a folder (`Data/PetData/init.luau`). |

---

## 12. Change Impact Guide and Preservation Invariants (Phase 12)

### 12.1 Practical Change Impact Table

| Requested Change | Primary Files to Edit | Also Inspect / Potentially Affected Systems |
|---|---|---|
| **Add a new Pet Species** | `src/server/Data/PetData/SpeciesData.luau`, `src/server/Data/PetData/Stages/StageX.luau` | `PetData/init.luau` (`MAX_SPECIES_PER_STAGE=6`, `CatalogStageOrder`), `UI/Models/ForestPetBuilders.luau` & `ModelFactory.luau` (3D rig), `Panels/CollectionPanels.luau` (scroll sizing), `Phase1Tests.luau` (`modularPetDataRegistry`). |
| **Add Stage 3 (or convert Stage 2 to Desert)** | `src/server/Data/PetData/Stages/Stage3.luau`, `PetData/init.luau`, `src/server/Data/BossData.luau`, `src/server/Services/Boss/Skills/<BossId>/*` | **`src/server/Data/NestStore.luau`** (hardcoded `Stage == 1 or Stage == 2` check!), `Host.luau` (map stage/gate scan), `WorldVisuals.luau` (`BOSS_LOOK`), `StageGates.luau`, `Panels/CollectionPanels.luau`, `.rbxl` `Workspace.RunwayValley.Stages`. |
| **Change Pet Stats, Egg Odds, or Mutation Odds** | `SpeciesData.luau`, `Stages/Stage1.luau`, `Stages/Stage2.luau` | `StageBuilder.luau` (weight total policies), `Services/Pets.luau`, `Phase1Tests.luau` (`hatchOdds`, `mutationBoundaries`, `forestIncome`, `modularPetDataRegistry`). |
| **Change Pet Scale / Egg Weight Formula** | `src/shared/EggWeight.luau` | `NetworkNames.luau` (stale comment), `ModelFactory.luau` (`ScaleRig`), `WorldVisuals.luau`, `Phase1Tests.luau` (`weightVisualTargets`, `weightDimensions`, `weightBonuses`). |
| **Change Neck Charm Prices or Dice** | `src/shared/CharmCatalog.luau` | `CharmShopPanel.luau` (auto-computes `xN Luck` display from Dice), `Services/NeckCharms.luau`, `EggService.luau`, `Phase1Tests.luau` (`neckCharmCatalog`, `neckCharmShop`, `neckCharmHatch`, `adminTools`). |
| **Switch Neck Charms to Fixed Luck% (like `remake/rolllucky1`)** | `CharmCatalog.luau`, `Services/NeckCharms.luau`, `Services/EggService.luau`, `CharmShopPanel.luau`, `StudController.client.luau` | `DiceShow.luau`, `Stud/Dice.luau`, `NetworkNames.luau` (`LastRoll`), `Phase1Tests.luau`. Check Studio `.rbxl` for duplicate `CharmCatalog` instances! |
| **Change House / Dummy Prices or Gains** | `src/server/Data/Phase1Config.luau` | `EconomyService.luau`, `SnapshotService.luau`, `UI/Models/UpgradeSign.luau`, `UI/World/HouseSign.luau`, `UI/World/DummySign.luau`, `UI/World/HouseVisuals.luau`, `NestStore.luau` (if `Capacity > 4`), `Phase1Tests.luau` (`upgradeDummy`, `nestStorage`). |
| **Change Boss HP, Damage, AI, or Skills** | `src/server/Data/BossData.luau`, `Services/Boss/Skills/*`, `Services/BossCombat.luau`, `Services/BossService.luau` | `Shared/BossPath.luau`, `WorldVisuals.luau`, `Phase1Tests.luau` (`bossSkill*`, `bossWalksAndStrikes`, `golemHitbox*`). |
| **Persist Coins, Pets, Index, Charms, or Tutorial** | `src/server/Data/NestStore.luau` (or new `ProfileStore`), `Network/Host.luau`, `Services/Phase1.luau` | `TutorialService.luau`, `Pets.luau` (ID generation uniqueness), `NeckCharms.luau` (legacy charm ID handling), `BindToClose` budget. |
| **Restore `FeedPet` / `SellPet` / `Settings` UI** | `src/client/StudController.client.luau`, `src/replicated/UI/Panels/SettingsPanel.luau` | `NetworkAdapter.luau` (methods already exist!), `EconomyService.sellPet`, `PetService.feedPet`, `Phase1Tests.luau` (`sell*`, `trainingLoop`). |
| **Modify `MyAnimalsWin` Pets Drawer** | `src/client/StudController.client.luau` | Keep `Shade.Visible = false` when `modal == "Pets"` so player camera movement remains unlocked; keep `UIScale` responsive sizing and `SetPetInPen` calls aligned with `PenCapacity = 4`. |
| **Modify `index_body` Pet Index** | `src/replicated/UI/Panels/CollectionPanels.luau`, `StudController.client.luau` | `Pets.luau` (`PetIndex` ordering), `EconomyService.claimIndex` (`"All"` vs single species), `SpeciesData.Rewards`. |
| **Add a New RemoteEvent or Change Wire Payload** | `src/shared/NetworkNames.luau`, `src/server/Network/Guard.luau`, `src/server/Network/Host.luau`, `src/replicated/UI/Core/NetworkAdapter.luau` | Bump `NetworkNames.Version`, update Guard signature map, verify `Phase1Tests.luau` (`guard`). |
| **Fix the 4 Failing `Phase1Tests` Cases** | `src/server/Tests/Phase1Tests.luau` | Update `weightVisualTargets` (to `MaxPetScale=7`), `neckCharmShop` (`PawTag=150`), `neckCharmHatch` (`CloverLeaf=700`), `adminTools` (`PawTag=150`) — verify in Studio Command Bar. |
| **Fix Security Exploits (H1–H4)** | `BossCombat.luau`, `PetService.luau`, `Admin.luau`, `Pets.luau` | `BossService.luau`, `NestStore.luau`, `Phase1Tests.luau` (add regression tests for carrier DPS block, dismount cooldown, capacity guard, starter replacement cleanup). |

### 12.2 Non-Negotiable Preservation Invariants

When making future edits, **never break these invariants** without explicit Project Owner approval:

1. **Public `CoreSystems.Data.PetData` entry point & 14-species `PetIndex` order** (`Fennec → SunFox → DawnStag → FrostFang → Puppy → Cat → Bunny → Fox → Wolf → Bear → GoldenLion → FrostWolf → BabyDragon → Phoenix`).
2. **Stage Species Cap Rule:** `MAX_SPECIES_PER_STAGE = 6` for Stage 0, Stage 2, and all future Stages (`LEGACY_STAGE_MAX_SPECIES = { [1] = 10 }` is temporary for Stage 1 only).
3. **One-Way Data Dependencies:** `Stage0/1/2` may only depend on `StageBuilder`; `SpeciesData` has zero dependencies; `PetData/init` aggregates them and deep-freezes all exported tables.
4. **No Double-Application of Weight or Luck:** Server calculates final `Damage`, `MaxHP`, `IncomePerSecond`, and `PetScale` once; client never re-multiplies stats. `ModelFactory.ScaleRig` must remain idempotent via its cached baseline part snapshot.
5. **Dual-Field `NestData` Compatibility:** Keep legacy `Status`/`EggId`/`HatchAt` synchronized with `Eggs` until all consumers migrate.
6. **Non-Yielding Server Command Handlers:** Never introduce `task.wait()` or DataStore yields inside `Phase1` command methods (prevents race/double-spend exploits).
7. **Auto-Training Requirement (`NetworkNames.luau:14`):** Training must auto-strike every `0.75s` without clicks; manual clicks (`0.45s`) only accelerate it.
8. **Unlocked Camera in Pets Drawer:** `Shade.Visible` must stay `false` when `MyAnimalsWin` is open.
9. **Rojo `$ignoreUnknownInstances` Discipline:** After refactoring/renaming ModuleScripts (e.g., `CharmCatalog`, `PetData`), inspect the `.rbxl` file in Roblox Studio to delete any orphaned duplicate instances baked into the place file.

### 12.3 Explicit Assumptions, Unknowns & Unverifiable Areas

The following artifacts live **outside the Git repository** or require live Roblox Cloud / Studio runtime and therefore **could not be directly inspected or executed** during this read-only source audit:

1. **Binary Roblox Place File (`.rbxl`):** Authored `Workspace.HollowLobby` (7 pen bounds, shop booth geometry, spawn locations), `Workspace.RunwayValley` (Stage 1/2 terrain, exact Forest 6 egg site positions, BossGate physical colliders, boss arena centers), `Lighting` presets, and starter `PlayerGui.EggRidersHUD` hierarchy could only be inferred from `Host.luau` / `WorldVisuals.luau` discovery code and fallback defaults.
2. **Optional Studio Asset Meshes (`ReplicatedStorage.Modules.Assets`):** `ModelFactory.luau` attempts to load pre-built segmented animal/egg meshes from `ReplicatedStorage.Modules.Assets` before falling back to procedural `ForestPetBuilders.luau` / `ModelFactory.luau` builds. Those Studio binary meshes are not tracked in Git.
3. **Audio Assets (`Core/Sfx.luau`):** Sound asset IDs are referenced in code, but actual Roblox audio asset permissions, lengths, and playback behavior require Studio/live runtime.
4. **Live Roblox Studio Execution of `Phase1Tests.luau`:** Test pass/fail statuses (49 expected PASS / 4 confirmed FAIL) were verified via exact static cross-reference of test assertions against current `EggWeight.luau` and `CharmCatalog.luau` constants, rather than live Studio Command Bar execution.
5. **Live Roblox Cloud `DataStoreService` Behavior:** `NestStore.luau` `UpdateAsync` retry behavior, 120s lease contention across multi-server hops, and `BindToClose` shutdown timing were audited statically and not load-tested against live Roblox servers.
6. **Exact Diffs of Unmerged Divergent Branches:** Branch metadata and commit subjects were inspected for all 18 local / 20 remote branches, while full source-level audits were scoped strictly to the active integration branch `dev` (`f556c2f`).
