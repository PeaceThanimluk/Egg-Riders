# Egg Riders — Project Architecture, Scripts & UI Documentation (Updated)

เอกสารฉบับนี้สรุปโครงสร้าง Component ล่าสุดทั้งหมดภายในโปรเจกต์ Roblox **Egg Riders** (สาขา `dev` @ `8866b76`, Backend Contract `v0.14.0`, Rojo `default.project.json`) ครอบคลุมตั้งแต่ `Workspace`, `Lighting`, `Packages` (`TopbarPlus v3.5.0`), `ReplicatedStorage`, `ServerScriptService`, `StarterPlayerScripts` และ `StarterGui` พร้อมรายละเอียดไฟล์ ขนาดจริง และสถาปัตยกรรม UI ล่าสุด

---

## สรุปสิ่งที่เพิ่มและอัปเดตใหม่ล่าสุด (What's New on `dev`)

- **🆕 จัดระเบียบโครงสร้างโปรเจกต์ใหม่ทั้งหมด (Structure Refactor — `resystem/structure1`):**
  - แยกหมวดหมู่ชัดเจนใน `src/shared/{Net,Catalog,Math}`, `src/server/{Runtime,Network,World,Features/*,Data/*,Persistence,Tests}`, `src/replicated/{Net,UI/{Kit,HUD,Screens,Cutscenes},World/{Renderers,Interactables},Models,FX}` และเปลี่ยน `StudController.client.luau` เป็น **`src/client/Main.client.luau`**
- **🆕 สถาปัตยกรรมข้อมูลสัตว์แบบแยกด่าน (`PetData/` + `StageBuilder.luau`):**
  - แยก `SpeciesData.luau` (19 สายพันธุ์) + `StageBuilder.luau` (Declarative Builder, Validation, Deep-Freeze และกฎ `MAX_SPECIES_PER_STAGE = 6` พร้อมข้อยกเว้น Legacy สำหรับ Stage 1 = `10`, Stage 2 = `8`) + `Stages/{Stage0,Stage1,Stage2}.luau` โดยคง API เดิมที่ `CoreSystems.Data.PetData`
- **🆕 ด่าน Stage 02 — Desert (ครบระบบ Backend + Client — `stage/stage2`):**
  - บอส **`Anubis Guardian` (`DesertAnubis`)** (`1,800 HP`, `26 DMG`, `4 Food`, `180 XP`) พร้อมสกิล **`StaffSlam`** (`46 DMG`) และ **`SandCleave`** (`32 DMG` AoE) ใน `Features/Boss/Skills/DesertAnubis/`
  - รังไข่ 6 จุดใน `Workspace.Map.DesertDecor.EggSpawnSites` พร้อมไข่ 3 ชนิด: **`DuneEgg` (60%)**, **`OasisEgg` (35%)**, **`SolarEgg` (5%)** + คง `LegacyPool` และ `FrostFang` (`LegacyOnly`) สำหรับไข่เก่าที่บันทึกไว้
  - สัตว์สายพันธุ์ Desert ใหม่ 5 ตัว (`SandJackal`, `DuneScorpion`, `OasisCobra`, `SunScarab`, `SolarFalcon`) + ปั้นโมเดล 3D ใหม่ครบทั้งด่านใน **`DesertPetBuilders.luau`**
  - บรรยากาศ Desert ใน `Ambience.client.luau` (พายุทรายเบาๆ, Dust Devils, เหยี่ยวทะเลทราย, แสงอุ่น Sahara)
- **🆕 ด่าน Stage 03 — Jungle (Beta ฝั่ง Client — `stage/stage3`):**
  - อัปเกรด `Ambience.client.luau` เป็น **4-Zone Engine** (`Lobby ↔ Forest ↔ Desert ↔ Jungle`, `Z: -984 .. -1320.5`) เพิ่มแสงป่าฝนชุ่มชื้น ผีเสื้อบึงบัว 4 ตัว และนกมาคอว์ 4 ตัว
  - เพิ่มโซน `Jungle 🌴` ใน `ZoneBanner.luau` (`-996.5 .. -1320.5`) และเปลี่ยนธีม `Gate_02` (`Z = -984`) ใน `StageGates.luau` เป็นหินมอสส์/เรืองแสงเขียวมรกต
- **🆕 ติดตั้ง TopbarPlus v3.5.0 และย้ายปุ่ม Settings ขึ้น Topbar (`regui/setting/re1`):**
  - ติดตั้ง **TopbarPlus v3.5.0 (ForeverHD)** แบบ unmodified ที่ `Packages/TopbarPlus/src` → map ไปที่ `ReplicatedStorage.Icon`
  - สร้าง **`TopbarController.luau`** คุมปุ่มเฟืองสีขาว 6 แฉกบน Roblox Topbar มุมซ้ายบน ซิงก์สถานะเปิด/ปิดสองทางกับ `SettingsPanel.luau`
- **🆕 ปรับโฉม UI & HUD, ระบบ Training Dummy, ป้ายอัปเกรด และ Charm System:**
  - **Slide-out Right Drawers:** หน้าต่าง **`Pets`** (เปลี่ยนชื่อจาก `MyAnimalsWin`, การ์ดเรืองแสงไล่สีตาม Rarity, ปุ่ม `Equip Best`, ไม่มี `Shade` เทาบังกล้อง) และ **`Growing Eggs`** (`GrowingEgg.luau`, ปุ่ม `Grow All` + Remote `GrowAllEggs`, การ์ดสีตามไข่, ปุ่มปิดสีแดง `>` ด้านซ้าย)
  - **Index แบบ Scroll (`CollectionPanels.luau` / `index_body`):** ลบแท็บ เปลี่ยนเป็นเลื่อนลงดูแต่ละด่าน (`Forest`, `Desert`, `Starter`), เพิ่มฉาก Desert 3D, แสดง `Unlocked: X/Y` เมื่อเคลมครบ และลบลาย Stud บนกรอบรูป/กรอบรางวัล
  - **Notification `Toast` Ribbon:** แถบโปร่งเต็มความกว้างจอด้านบน พร้อมตัวนับข้อความซ้ำ `[X2]`
  - **Neck Charm Shop (`CharmShopPanel.luau`):** คง 18 Neck Charms (ปรับราคาใหม่ `$50`–`$13,000,000`), แสดงค่าเฉลี่ย `xN Luck` บนการ์ดแทนไอคอนลูกเต๋า, คงคัตซีน `DiceShow` ตอนฟัก และ **ลบระบบ Boss-Drop Lucky Charm เดิมออกทั้งหมด** (`Charms.luau`, `CharmDrop.luau`, แท็บ Charms)
  - **Training Dummy Remake (`remake/dummy/re1`):** ย้ายหุ่นออกห่าง `DummySign` เพิ่ม `+5` studs (`screenRight * 23`), ลบ Billboard ชื่อหุ่น, ย้าย `TrainingCircle` (วงแหวนประ Neon สีขาวไม่มีข้อความ) เข้า `TrainingDummyGroup` ตรงศูนย์กลางหุ่น แตะแล้วฝึกทันที, ล็อกการเดิน/กระโดดขณะฝึกและคืนความเร็วขี่/เดินเดิมเมื่อออก, ถอด `ProximityPrompt` และด้านหลังของ `UpgradeSign` (`HouseSign` / `DummySign`)
  - **Pet Size Limit:** ปรับ `EggWeight.MaxPetScale` จาก `2.25` เป็น **`7`**

---

## ภาพรวมสถาปัตยกรรมระบบ (System Architecture)

```mermaid
flowchart LR
    subgraph Client ["Client (StarterPlayerScripts/UI + StarterGui)"]
        MAIN["Main.client.luau"]
        AMB["Ambience.client.luau (4-Zone)"]
        HUD["EggRidersHUD (ScreenGui)"]
        MAIN --> HUD
    end

    subgraph RS ["ReplicatedStorage"]
        ICON["Icon/ (TopbarPlus v3.5.0)"]
        SHARED["Shared/ (Net, Catalog, Math)"]
        UIMOD["Modules/ (Net, UI/{Kit,HUD,Screens,Cutscenes}, World/{Renderers,Interactables}, Models, FX)"]
        MAIN --> UIMOD
        UIMOD --> ICON
        UIMOD --> SHARED
    end

    subgraph World ["Workspace & Lighting"]
        MAP["Map/ (ForestDecor, DesertDecor, SkyClouds)"]
        LIGHT["Lighting (+ WorldColorCorrection)"]
        AMB --> MAP
        AMB --> LIGHT
    end

    subgraph Server ["ServerScriptService/CoreSystems"]
        BOOT["Bootstrap.server.luau"] --> HOST["Runtime/Host.luau"]
        HOST --> GUARD["Network/Guard.luau"]
        HOST --> NEST["Persistence/NestStore.luau"]
        HOST --> P1["World/Phase1.luau"]
        P1 --> SNAP["Network/SnapshotService.luau"]
        P1 --> FEAT["Features/ (Boss, Eggs, Pets, Player, Economy, NeckCharms, Tutorial, Admin)"]
        FEAT --> DATA["Data/ (Phase1Config, BossData, StarterPetData, PetData/*)"]
    end

    UIMOD <--> |"Remotes (v0.14.0) + Snapshot"| HOST
    P1 --> SHARED
```

### Rojo Tree Mapping (`default.project.json`)

```text
Egg-Riders/
├── Packages/TopbarPlus/src  ──→ ReplicatedStorage.Icon
├── src/shared/              ──→ ReplicatedStorage.Shared
├── src/replicated/          ──→ ReplicatedStorage.Modules
├── src/server/              ──→ ServerScriptService.CoreSystems
└── src/client/              ──→ StarterPlayer.StarterPlayerScripts.UI
```

---

## 1. `Workspace` & `Lighting` (โลก 3D, แผนที่ 3 ด่าน, เมฆ และแสง)

### 1.1 `Workspace`

| ชื่อ Component | ประเภท | หน้าที่และรายละเอียด |
| :--- | :--- | :--- |
| **`HollowLobby`** | `Model` | Safe Zone (`Z > -188.5`): `VillageGreen` (`LobbySpawn`, `SpawnCircle`), คอกส่วนตัว 7 แปลง (`Paddocks/Pen_01`–`Pen_07` มี `Pasture`, `Entrance`, `Fence`, `NestSite`), `Garden` และ `StudHills` |
| **`RunwayValley`** | `Model` | เส้นทางและลานประลอง 7 ด่าน (`Approach`, `Stages/Stage_01`–`Stage_07`, `BossGates/Gate_01` ที่ `GateZ = -660` และ `Gate_02` ที่ `GateZ = -984`, `Garden`, `StudHills`) |
| **`Map/ForestDecor`** | `Model` | ฉาก **Stage 01 — Forest (`Z: -188.5 .. -672.5`)**: `ForestArchway`, `ForestBossEnclosure`, `BossGuardRing`, **`EggSpawnSites` (`EggSite_01`–`06`)**, `ForestLivingWorld` (`CrystalForestPond`, `AncientEmeraldShrine`, `ForestGroves`, `ForestDetails`) |
| **`Map/DesertDecor`** 🆕 | `Model` | ฉาก **Stage 02 — Desert (`Z: -672.5 .. -996.5`)**: `DesertBossEnclosure` (รัศมี `36` studs), **`EggSpawnSites` (`6` รังทะเลทราย)** และ `DesertTempleRuins` (คริสตัลหมุนลอยซิงก์กับ `Ambience.client.luau`) |
| **`Map/SkyClouds`** | `Folder` | ก้อนเมฆ 3D 20 ก้อน (`FluffyCloud_01`–`20`, `ModelStreamingMode = Persistent`) |
| **`runway`** | `Part` | แผ่นพื้นทางเดินหลักเชื่อมทุกด่าน |

### 1.2 `Lighting` & Runtime Client Folders

- **`Lighting`:** เปลี่ยนโทนแสง, `Atmosphere`, `SunRays`, `Bloom`, `DepthOfField`, `WorldColorCorrection` แบบเรียลไทม์ 4 โซนโดย `Ambience.client.luau`:
  - `presetLobby` (`Z > -188.5`)
  - `presetForest` (`-660 <= Z <= -188.5`)
  - `presetDesert` (`-984 <= Z < -660`) — โทนสีทอง Sahara + พายุทราย/Dust Devils
  - `presetJungle` (`-1320.5 < Z < -984`) 🆕 — โทนป่าฝนเขียวมรกตชุ่มชื้น
- **โฟลเดอร์ Runtime ฝั่ง Client:**
  - `Workspace.EggRidersClientVisuals` — เก็บโมเดล 3D ฝั่ง Client ทั้งหมด (บอส, รัง/ไข่, บ้าน, `TrainingDummyGroup` ที่มี `TrainingDummy_*` + `TrainingCircle`, `HouseSign`, `DummySign`, `CharmShop`, สัตว์เลี้ยง, ประตูบอส)
  - `Workspace.EggRidersAmbienceFX` — ละอองแสง, กลีบดอกไม้, พายุทราย, Dust Devils, ผีเสื้อ 3D (Forest + Jungle), นก/เหยี่ยวทะเลทราย/นกมาคอว์, สะเก็ดไฟคบเพลิง
  - `Workspace.EggRidersFX` — เอฟเฟกต์ต่อสู้/สกิลบอสชั่วคราว (`AttackFX`, `BiteFX`, `CharmFX`)

---

## 2. `ReplicatedStorage` (TopbarPlus, Shared & Client Modules)

### 2.1 `ReplicatedStorage/Icon/` (`Packages/TopbarPlus/src` — 🆕 v3.5.0)

- ไลบรารี **TopbarPlus v3.5.0 โดย ForeverHD** (`21` ไฟล์ `.lua` + `LICENSE` + `wally.toml`, ไม่แก้ไขซอร์สโค้ดต้นฉบับ) ใช้สร้างและจัดการไอคอนบน Roblox Topbar โดยเรียกผ่าน `TopbarController.luau`

### 2.2 `ReplicatedStorage/Shared/` (`src/shared/`)

| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`Net/NetworkNames.luau`** | 10,683 B | สัญญากลาง (`v0.14.0`): นิยาม Type ทั้งหมด (`EggType` 7 ชนิด, `PetData`, `NestEgg`, `BossData`, `DiceRoll`, `TutorialState`, `Snapshot`, `Result`), C2S Remotes `23` ตัว (รวม `GrowAllEggs`, `ChooseStarterPet`, `BuyNeckCharm`, `EquipNeckCharm`), S2C `2` ตัว (`StateChanged`, `ActionResult`) และ `GetSnapshot` |
| **`Catalog/CharmCatalog.luau`** | 3,585 B | แค็ตตาล็อก Neck Charm **18 ชิ้น** (`LuckyAcorn $50` ถึง `DragonSoul $13,000,000`), ลูกเต๋า 3 ชนิด (`White 1–6`, `Gold 2–6`, `Rainbow 4–6`) และสูตร `luck()`, `weightBoost()` (`√Luck`), `mutationBoost()` (`1 + 0.5 × log6(Luck)`) |
| **`Math/EggWeight.luau`** | 2,536 B | สุ่มน้ำหนักไข่ (`MinKg = 10`, `P(kg >= k) = 15/(k+5)`), ตัวคูณสเตตัส `1 + 0.15 × log2(kg)` และสูตรขยายโมเดล (`MaxHeight = 7.45`, `MaxDiameter = 9.20`, `MaxBaseDiameter = 13.1`, **`MaxPetScale = 7`**) |
| **`Math/BossPath.luau`** | 528 B | คำนวณตำแหน่งบอสตามเส้นทางเดิน (`BossPath.at(boss, now)`) ให้ Server/Client ตรงกัน |
| **`Math/TrainingPlacement.luau`** | 1,534 B | คำนวณจุดวางหุ่นฝึก (`screenRight * 23 + outward * 10`), ทิศ `outward` และจุดขี่สัตว์ `riderSpot` ของ `Pen_01`–`Pen_07` |

### 2.3 `ReplicatedStorage/Modules/` (`src/replicated/`)

#### `Net/` & `FX/`
| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`Net/NetworkAdapter.luau`** | 10,690 B | ตัวกลางรับ-ส่ง Remote ฝั่ง Client (สร้าง `requestId`, คิว `Revision`, Retry และเมธอดครบทั้ง 23 C2S รวม `GrowAllEggs`) |
| **`FX/AttackFX.luau`** | 21,594 B | เอฟเฟกต์การต่อสู้, ฮิตบ็อกซ์, ตัวเลขดาเมจ/XP/เงิน และเอฟเฟกต์สกิลบอส (`ForestGolem` + `DesertAnubis` `StaffSlam`/`SandCleave`) |
| **`FX/BiteFX.luau`** | 3,453 B | เอฟเฟกต์คมเขี้ยวที่ปากสัตว์ขี่ตอนโจมตี |
| **`FX/CharmFX.luau`** | 7,545 B | เอฟเฟกต์ประกายแสง/ไฟของ Neck Charm ระดับสูงที่คอผู้เล่น |

#### `Models/`
| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`Models/ModelFactory.luau`** | 95,585 B | โรงงานโมเดล 3D และแอนิเมชันกลาง: เชื่อม `ForestPetBuilders` + `DesertPetBuilders`, บอส `ForestGolem` และ `DesertAnubis`, ไข่ 7 ชนิด (`EGG_META`, `BuildVoxelEgg`, `InferEggType`), Mutation (`Mutate`), บิน 2 ท่อน (`SampleFlightLift`) และหุ่นฝึก |
| **`Models/ForestPetBuilders.luau`** | 56,897 B | ปั้นสัตว์ Stud-Voxel ด่าน Forest ครบ 10 ตัว (`Puppy`, `Cat`, `Bunny`, `Fox`, `Wolf`, `Bear`, `GoldenLion`, `FrostWolf`, `BabyDragon`, `Phoenix`) |
| **`Models/DesertPetBuilders.luau`** 🆕 | 31,787 B | ปั้นสัตว์ Stud-Voxel ด่าน Desert ครบ 7 ตัว + Legacy `FrostFang` (`SunFox`, `SandJackal`, `DuneScorpion`, `DawnStag`, `OasisCobra`, `SunScarab`, `SolarFalcon`, `FrostFang`) |
| **`Models/CharmModels.luau`** | 14,533 B | สร้างโมเดล 3D ของ Neck Charm ทั้ง 18 แบบ |
| **`Models/EggLooks.luau`** | 15,984 B | ลายเปลือกไข่และรังประดับฝั่ง Client |
| **`Models/FieldNest.luau`** | 3,342 B | รังไม้สานบนลานบอส (Fallback สำหรับด่านที่ยังไม่มี 6 รัง) |
| **`Models/DummyStyles.luau`** | 2,333 B | ธีมสี/วัสดุของหุ่นฝึกตามเลเวล `Lv.1–5` |
| **`Models/RiderPose.luau`** | 7,699 B | จัดท่าตัวละครตอนขี่สัตว์ (ซิงก์บิน `SampleFlightLift`) และท่าอุ้มสัตว์ |
| **`Models/UpgradeSign.luau`** | 5,842 B | สร้างป้ายอัปเกรดแบบ Stud สีกรมท่า **หน้าเดียว (`Enum.NormalId.Front`)** มีปุ่มกดซื้อบน `SurfaceGui` ไม่มี `ProximityPrompt` |

#### `World/Renderers/` & `World/Interactables/`
| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`World/Renderers/WorldVisuals.luau`** | 109,666 B | เรนเดอร์โลก 3D หลัก: บอส Forest/Desert + สกิล, ไข่ 6 รังทั้ง Stage 1 & 2, สัตว์ขี่/เดินเล่น/อุ้ม, `TrainingDummyGroup`, ล็อกการเดิน/กระโดดขณะฝึกและคืนความเร็วหลังออก, กล้องฝึกซ้อม |
| **`World/Renderers/HouseVisuals.luau`** | 18,818 B | บ้านส่วนตัวผู้เล่น `Lv.1–4` และธีมคอก |
| **`World/Renderers/Shopkeeper.luau`** | 14,628 B | NPC พ่อค้าประจำ Charm Shop |
| **`World/Renderers/StageGates.luau`** | 8,393 B | ประตูบอสแยกตามผู้เล่น (`Gate_01 = -660`, `Gate_02 = -984` โทนป่า Jungle) อ่าน `GateZ` จาก Attribute และเล่นแอนิเมชันเปิดประตู |
| **`World/Renderers/NeckCharmVisuals.luau`** | 7,230 B | แสดง Neck Charm 3D ที่คอของผู้เล่นทุกคนตาม `Rider.NeckCharm` |
| **`World/Renderers/VisibilityLayers.luau`** | 1,113 B | ซ่อน/แสดงเลเยอร์ (`OwnPets`, `OtherPets`, `OtherEggs`) ตาม Settings |
| **`World/Interactables/CharmShop.luau`** | 23,493 B | บูธร้าน Charm Shop กลางหมู่บ้าน เดินเข้าเขตเส้นประเพื่อเปิด/ปิด `CharmShopPanel` อัตโนมัติ |
| **`World/Interactables/PlaceGuide.luau`** | 3,764 B | ลูกศรนำทางวางไข่และวงกลมเขียว/แดงตอนวางสัตว์ในคอก |
| **`World/Interactables/TrainRing.luau`** | 2,978 B | วงแหวนประ Neon สีขาว 12 ขีดหมุนรอบหุ่นฝึก (อยู่ใน `TrainingDummyGroup`, แตะแล้วเริ่มฝึกทันที) |
| **`World/Interactables/HouseSign.luau`** | 2,725 B | ป้ายอัปเกรดบ้านหน้าคอก (คลิกซื้อระยะ `24` studs, ไม่มี `ProximityPrompt`) |
| **`World/Interactables/DummySign.luau`** | 2,806 B | ป้ายอัปเกรดหุ่นฝึกข้างหุ่น (ปิดการกดขณะกำลังฝึก, ไม่มี `ProximityPrompt`) |

#### `UI/Kit/`, `UI/HUD/`, `UI/Screens/`, `UI/Cutscenes/`
| หมวด / ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`UI/Kit/KitUI.luau`** / **`KitSkins.luau`** / **`UITheme.luau`** | 8.5K / 4.8K / 6.3K | ธีมสี, ฟอนต์, ปุ่ม/การ์ด Stud, Format ตัวเลข/เวลา |
| **`UI/Kit/Draw.luau`** / **`Symbols.luau`** / **`Dice.luau`** / **`Sfx.luau`** | 7.6K / 5.3K / 5.0K / 3.7K | วาด UI, 3D `ViewportFrame` (`Pet:*`, `Egg:*`), เวกเตอร์ไอคอน, ลูกเต๋า 2D และเสียง Audio Pool |
| **`UI/HUD/TopbarController.luau`** 🆕 | 6,268 B | จัดการปุ่ม Settings (เฟืองสีขาว 6 แฉก) บน **TopbarPlus v3.5.0** มุมซ้ายบน ซิงก์เปิด/ปิดสองทางกับ `SettingsPanel` |
| **`UI/HUD/PromptAnimator.luau`** | 21,587 B | ปรับแต่งและทำแอนิเมชัน `ProximityPrompt` ทั่วเกม |
| **`UI/HUD/RideButton.luau`** | 10,322 B | ปุ่มขี่/ลงจากสัตว์ (`Ride [R]`) ด้านขวาล่าง |
| **`UI/HUD/AdminPanel.luau`** | 9,324 B | ลิ้นชัก Dev Tools ด้านขวา (เฉพาะ `IsAdmin`, `F2` / ปุ่ม `ADMIN`) รองรับเสกไข่ Forest & Desert |
| **`UI/HUD/ZoneBanner.luau`** | 8,983 B | แถบประกาศเข้าโซนครั้งเดียวต่อรอบ (`Forest 🌲`, `Desert 🏜️`, `Jungle 🌴`) รีเซ็ตเมื่อกลับ Lobby (`Z > -188.5`) |
| **`UI/HUD/BossHealthBar.luau`** | 6,801 B | แถบเลือดบอสกลางด้านบน (รองรับทั้ง `Forest Golem` และ `Anubis Guardian`) |
| **`UI/Screens/GrowingEgg.luau`** 🆕 | 24,806 B | ลิ้นชักสไลด์ขวา **Growing Eggs**: แสดงไข่ในรัง สีการ์ดตามชนิดไข่, ชื่อสีตามไข่, สถานะ Mutation / `(Ready)` สีเขียวมะนาว, ปุ่ม `Open`, ปุ่มหัวข้อ `Grow All` และปุ่มปิดสีแดง `>` |
| **`UI/Screens/CharmShopPanel.luau`** | 13,232 B | หน้าต่าง Charm Shop แนวนอน 18 การ์ด แสดงโมเดล 3D, ราคา และข้อความ **`xN Luck`** สีเขียว/ขาว |
| **`UI/Screens/CollectionPanels.luau`** | 10,658 B | หน้าต่าง **Index (`index_body`)** แบบ Scroll แยกด่าน (Forest, Desert, Starter), ฉาก 3D, เคลมรางวัล และปุ่ม `Unlocked: X/Y` เมื่อเคลมครบ |
| **`UI/Screens/TutorialPanel.luau`** | 9,813 B | หน้าต่างเลือกสัตว์เริ่มต้น 3 ตัว (`Puppy`, `Cat`, `Bunny`) ตอนเริ่ม Tutorial |
| **`UI/Screens/SettingsPanel.luau`** | 6,765 B | หน้าต่างตั้งค่า (`Music`, `SFX`, `OtherPets`, `OwnPets`, `OtherEggs`) เปิดผ่าน TopbarPlus |
| **`UI/Screens/TutorialNavigation.luau`** | 0 B | ไฟล์ว่าง (Placeholder ในโครงสร้าง) |
| **`UI/Cutscenes/DiceShow.luau`** | 18,982 B | คัตซีนทอยลูกเต๋า 3D ของ Neck Charm ก่อนฟักไข่ |
| **`UI/Cutscenes/HatchShow.luau`** | 14,358 B | คัตซีนฟักไข่เต็มจอ รองรับไข่ทั้ง 7 แบบ (Forest 4 + Desert 3), Odds, Mutation และปุ่ม `SKIP` |

---

## 3. `ServerScriptService/CoreSystems/` (`src/server/`)

### Entry Points, Runtime, Network, World & Persistence
| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`Bootstrap.server.luau`** | 113 B | จุดเริ่มต้นฝั่ง Server เพียงตัวเดียว เรียก `Runtime/Host.start()` |
| **`SystemTest.server.luau`** | 740 B | Runner เสริมสำหรับรันชุดทดสอบบน Server |
| **`Runtime/Host.luau`** | 18,078 B | สร้าง `Remotes`, อ่านคอก/ด่าน/ประตู/รังไข่ (`ForestDecor` & `DesertDecor`), จัดจุดเกิดในคอก, ล็อกความเร็ว/กระโดดตอนฝึก, Anti-Teleport, ตรวจประตูผ่าน `world:blockedGate()`, ซิงก์ Snapshot |
| **`Network/Guard.luau`** | 2,223 B | ตรวจสอบอาร์กิวเมนต์ทุก Remote และ Rate Limit (`ActionBurst = 12`, `ActionsPerSecond = 6`) |
| **`Network/SnapshotService.luau`** | 3,289 B | สร้าง `Snapshot` แยกข้อมูลส่วนตัว/สาธารณะ และจัดการ `Revision` |
| **`World/Phase1.luau`** | 8,361 B | World Coordinator กลาง เชื่อม `Boss`, `Egg`, `Pet`, `Player`, `Economy`, `NeckCharms` และกระจายคำสั่งทั้งหมดใน `Game:command(...)` |
| **`Persistence/NestStore.luau`** | 3,093 B | DataStore `EggRiders_Nest_v1` (คีย์ `u_<UserId>`, `UpdateAsync` ล็อก `120s`) บันทึก `Capacity` และ `Eggs` (รองรับทั้ง Stage 1 และ Stage 2 รวมไข่เก่า `EggType = nil`) |

### Data Modules (`src/server/Data/`)
| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`Data/Phase1Config.luau`** | 1,378 B | ค่าบาลานซ์กลาง: `MaxPlayers = 7`, ระยะ/คูลดาวน์, `HatchSeconds = 15`, `IdleEggSeconds = 90`, `PenCapacity = 4`, `HousePrices = {500, 5000, 25000}`, `DummyPrices = {250, 2500, 12500, 30000}`, `DummyGains = {5, 8, 12, 18, 26}`, `DevUsers` |
| **`Data/BossData.luau`** | 4,551 B | ค่าบอสทั้ง 2 ด่าน (`ForestGolem` Stage 1, `DesertAnubis` Stage 2), สกิล/คูลดาวน์, `Movement`, `Combat`, `ForestChase`, `DesertChase`, `Rewards` (`10%`), `RespawnSeconds = 12` |
| **`Data/StarterPetData.luau`** | 1,202 B | ตัวเลือกสัตว์เริ่มต้น Tutorial (`Puppy`, `Cat`, `Bunny`) |
| **`Data/PetData/init.luau`** | 5,194 B | Registry กลาง (`CoreSystems.Data.PetData`) รวม `SpeciesData` + `Stages/*`, ตรวจ Integrity และ Deep-Freeze |
| **`Data/PetData/SpeciesData.luau`** | 5,366 B | สเตตัสฐานทั้ง **19 สายพันธุ์**, `VariantOrder`/`Variants` (5 ระดับ Mutation), `Rewards`, `MutationTicket`, `Samples` |
| **`Data/PetData/StageBuilder.luau`** | 28,716 B | Declarative Builder + Validator (`MAX_SPECIES_PER_STAGE = 6`, Legacy Stage 1 = `10`, Stage 2 = `8`) + `deepFreeze` |
| **`Data/PetData/Stages/Stage0.luau`** | 447 B | Stage 0 Starter (`Fennec`, `EggMode = "None"`) |
| **`Data/PetData/Stages/Stage1.luau`** | 1,780 B | Stage 1 Forest (`EggMode = "Typed"`, 4 ไข่, 10 สายพันธุ์) |
| **`Data/PetData/Stages/Stage2.luau`** | 1,846 B | Stage 2 Desert (`EggMode = "Typed"`, 3 ไข่ `DuneEgg`/`OasisEgg`/`SolarEgg`, 7+1 สายพันธุ์ + `LegacyPool`) |

### Feature Services (`src/server/Features/`) & Tests
| ไฟล์ | ขนาด | การทำงานโดยย่อ |
| :--- | :---: | :--- |
| **`Features/Boss/BossService.luau`** & **`BossCombat.luau`** | 7.1K / 7.0K | AI เดิน/ไล่ล่า (`ForestChase` / `DesertChase`), สุ่มสกิล 2 ขั้น, คูลดาวน์, ดาเมจ และโหลดสกิลจาก `Skills/<BossId>/` (`ForestGolem`: `HeavyStrike`, `GroundSmash`; `DesertAnubis`: `StaffSlam`, `SandCleave`; legacy `FrostDragon/IceProjectile`) |
| **`Features/Eggs/EggService.luau`** | 11,608 B | วงจรชีวิตไข่ 6 รังทั้ง Stage 1 & 2, หยิบ/ตก/ชิงไข่, วางรัง, ฟักไข่ร่วมกับ `NeckCharms.roll` และ **`EggService.growAll`** |
| **`Features/Pets/Pets.luau`** & **`PetService.luau`** | 10.4K / 7.1K | สุ่มไข่/สายพันธุ์/Mutation, คำนวณน้ำหนัก/ราคาขาย/Index, ขี่/ลง/อุ้ม/วางคอก, ให้อาหาร, ฝึกหุ่น (`AutoStrike 0.75s` + `StrikeDummy 0.45s`) และฟื้น HP |
| **`Features/Economy/EconomyService.luau`** | 3,645 B | จ่ายรายได้คอกรายวินาที, แจกรางวัลบอส (`Food` / `StagesCleared` / `XP`), เคลม Index, ขายสัตว์ และอัปเกรด House/Dummy |
| **`Features/NeckCharms/NeckCharms.luau`** | 1,514 B | ซื้อ/สวมใส่ Neck Charm (`18` ชิ้น) และทอยลูกเต๋าตอนฟักไข่ |
| **`Features/Player/PlayerService.luau`** | 2,780 B | เข้า/ออกเซิร์ฟเวอร์, จองคอก `Pen_01`–`Pen_07` และตรวจขอบเขตคอก |
| **`Features/Tutorial/`** (`TutorialService`, `TutorialProgress`, `TutorialSteps`) | 5.0K / 2.4K / 0.6K | ลำดับ Tutorial และการเลือกสัตว์เริ่มต้นครั้งแรก (`ChooseStarterPet`) |
| **`Features/Admin/Admin.luau`** | 5,875 B | คำสั่ง Admin (`coins`, `food`, `pet`, `clearpets`, `petheal`, `petlevel`, `petfaint`, `egg`, `hatchnow`, `clearcharms`, `house`, `dummy`, `stage`, `bosshp`, `bossrespawn`, `tp`, `reset`) ตรวจ `Config.DevUsers` ทุกครั้ง |
| **`Tests/Phase1Tests.luau`** | 82,499 B | ชุด Unit Tests ฝั่ง Server **`53` กรณี** *(หมายเหตุ: assertion เดิมบางจุด เช่น `MaxPetScale == 2.25` และ `Stage2.EggMode == "Direct"` รออัปเดตให้ตรงกับ Stage 2 Desert และ `MaxPetScale = 7`)* |

---

## 4. `StarterPlayer/StarterPlayerScripts/UI` (`src/client/`) & `StarterGui`

| ไฟล์ | ขนาด | สถานะ | การทำงานโดยย่อ |
| :--- | :---: | :---: | :--- |
| **`Main.client.luau`** | 72,253 B | **ใช้งานหลัก (`Enabled`)** | ตัวควบคุม Client & UI หลัก: สร้าง Stud HUD ลงใน `EggRidersHUD`, เปิดใช้ `TopbarController` (Settings), `ZoneBanner`, `PromptAnimator`, `BossHealthBar`, `RideButton`, Slide-out `Pets` & `GrowingEggs`, `index_body`, `CharmShopPanel`, `SettingsPanel`, `TutorialPanel`, `DiceShow`, `HatchShow`, `AdminPanel` และคีย์ลัด (`R`, `G`, `1–9`, คลิกซ้ายโจมตี) |
| **`Ambience.client.luau`** | 34,715 B | **ใช้งานหลัก (`Enabled`)** | เอนจินบรรยากาศ 4 โซน (`Lobby ↔ Forest ↔ Desert ↔ Jungle`): เกลี่ย Lighting/Atmosphere, เมฆ `SkyClouds`, ละอองป่า, พายุทราย+Dust Devils, ผีเสื้อ Forest & Jungle, นก/เหยี่ยวทะเลทราย/นกมาคอว์, สะเก็ดคบเพลิง และคริสตัลศาลารูน/วิหารทะเลทราย |
| **`EggRidersUIController.client.luau`** | 47,769 B | ปิดใช้งาน (Legacy) | ตัวควบคุม UI รุ่นแรก (`Disabled` ผ่าน `EggRidersUIController.meta.json`) |
| **`StarterGui/EggRidersHUD`** | — | โครงหลัก | `ScreenGui` หลัก (`ResetOnSpawn = false`, `ZIndexBehavior = Sibling`, `CoreUISafeInsets`) |

---

## 5. หน้าตา UI และรายละเอียด UI Components ล่าสุด

### 5.1 แผนผังหน้าจอหลัก (Main HUD)

```text
+-------------------------------------------------------------------------+
| [⚙ Settings (TopbarPlus)]  [===== Boss Health Bar =====]     [ ADMIN ]  |
|                            (Toast Ribbon / Zone Banner)                 |
|                                                                         |
| [🛒 Shop  ]                                                 [🥚 Eggs ]  |
| [📖 Index ]                                                 [🐾 Pets ]  |
|                                                                         |
|                                                                         |
| [🍖 Food ]                                                  [ Ride [R]] |
| [💰 $Coins]             [1][2][3][4][5] Carry Hotbar        [ Actions ] |
+-------------------------------------------------------------------------+
```

### 5.2 หน้าต่าง Modal, Slide-out Drawers และ 3D World UI

- **Topbar (`TopbarController` + TopbarPlus v3.5.0):** ปุ่มเฟืองสีขาว 6 แฉกด้านซ้ายบน เปิด/ปิด **`SettingsPanel`** (Music/SFX + สวิตช์ซ่อน/แสดงสัตว์และไข่)
- **Slide-out Right Drawers (ไม่สร้าง `Shade` บังกล้อง สามารถหมุนกล้องได้ขณะเปิด):**
  - **`Pets`** (`Main.client.luau`, `460×396`): ปุ่มปิดสีแดง `>` ด้านซ้าย, การ์ดสัตว์พร้อมพื้นหลังไล่สีตาม Rarity, ชื่อสีตาม Rarity, `$X/s` ใต้ชื่อ, ปุ่ม `Equip Best`, Place/Pick up/Sell
  - **`Growing Eggs`** (`GrowingEgg.luau`, `460×396`): ปุ่มปิดสีแดง `>` ด้านซ้าย, ปุ่มหัวข้อ **`Grow All`** (เขียวเมื่อมีไข่กำลังฟัก), การ์ดไข่สีตามชนิดไข่ + ชื่อไข่ + สถานะ Mutation หรือ `(Ready)` สีเขียวมะนาว + ปุ่ม `Open` / หลอดเวลานับถอยหลัง
- **Center Modals & Cutscenes:**
  - **`index_body` (`CollectionPanels.luau`):** สมุดสะสมแบบเลื่อนดูทุกด่าน (`Forest`, `Desert`, `Starter`), ฉาก 3D, กรอบรูป/รางวัลไม่มีลาย Stud, ปุ่ม `Claim All` เปลี่ยนเป็น `Unlocked: X/Y` เมื่อเคลมครบ
  - **`CharmShopPanel`:** ร้าน Neck Charm 18 ชิ้น แสดงโมเดล 3D, ราคา และข้อความ `xN Luck` (เปิดอัตโนมัติเมื่อเดินเข้า `CharmShop`)
  - **`TutorialPanel`:** หน้าต่างเลือกสัตว์เริ่มต้น (`Puppy` / `Cat` / `Bunny`)
  - **`DiceShow`** → **`HatchShow`:** คัตซีนทอยลูกเต๋า Neck Charm ตามด้วยแอนิเมชันฟักไข่ทั้ง 7 แบบ
  - **`AdminPanel`:** ลิ้นชัก Dev Tools ด้านขวา (เฉพาะ `IsAdmin`)
- **3D World UI:** ป้ายอัปเกรดหน้าเดียว **`HouseSign`** และ **`DummySign`** (คลิกซื้อระยะ `24` studs ไม่มี `ProximityPrompt`), วงแหวนประ Neon **`TrainingCircle`** (แตะแล้วฝึกทันที ไม่มีข้อความ), ป้ายเลือดบอส, ป้ายชื่อไข่บนรัง/สนาม, ลูกศรนำทาง `PlaceGuide` และตัวเลขดาเมจ/XP ลอยจาก `AttackFX`
