# Egg Riders • dev • Backend v0.14.0

อ้างอิงโค้ดล่าสุดบน `dev` (`8866b76`) ตาม Rojo mapping ใน `default.project.json` (`src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.CoreSystems`, `src/replicated` → `ReplicatedStorage.Modules`, `src/client` → `StarterPlayerScripts.UI`, `Packages/TopbarPlus/src` → `ReplicatedStorage.Icon`) ดูชนิดข้อมูลและพารามิเตอร์ทั้งหมดใน `src/shared/Net/NetworkNames.luau`

## เริ่มเกม, ตำแหน่งเกิด, บอส และการฝึก

- `src/server/Runtime/Host.luau` จอง `Pen_01` ถึง `Pen_07` และวางผู้เล่นเข้าด้านใน 8 studs จาก `Entrance` หันหน้าออก พร้อมรีเซ็ตความเร็วและค่าตรวจการเคลื่อนที่เมื่อเข้าเกมหรือเกิดใหม่ และอ่านจุดวางไข่ของทั้ง Stage 1 (`ForestDecor`) และ Stage 2 (`DesertDecor`) พร้อมตรวจประตูผ่าน `world:blockedGate()`
- Tutorial (`src/server/Features/Tutorial/` + `src/server/Data/StarterPetData.luau`): ผู้เล่นเริ่มด้วยกระเป๋าว่าง เลือก `Puppy`, `Cat` หรือ `Bunny` ผ่าน `ChooseStarterPet(requestId, species)` ได้ครั้งเดียว สัตว์เริ่มต้นมี `OriginStage = 0`, `WeightKg = 1`, `PetScale = 1` และ `SellPrice = 0` (ขายไม่ได้)
- บอสและสกิล (`src/server/Data/BossData.luau`, `src/server/Features/Boss/`):
  - **Stage 1 — `ForestGolem` ("Forest Golem")**: `300 HP`, Basic `10 DMG`, `1 Food`, `40 XP`, `SkillChance = 40%`, สกิล `HeavyStrike` (CD `6s`) และ `GroundSmash` (CD `10s`) ใน `Features/Boss/Skills/ForestGolem/`
  - **Stage 2 — `DesertAnubis` ("Anubis Guardian")**: `1,800 HP`, Basic `26 DMG`, `4 Food`, `180 XP`, `SkillChance = 50%`, สกิล `StaffSlam` (`46 DMG`, CD `6s`, Windup `0.85s`, Reach `17`) และ `SandCleave` (`32 DMG` AoE, CD `10s`, Windup `1.05s`, Reach `18`) ใน `Features/Boss/Skills/DesertAnubis/` *(ไฟล์ `FrostDragon/IceProjectile.luau` ยังคงอยู่ในโฟลเดอร์เป็นสกิลเก่าที่ไม่ได้ใช้งานใน `BossData.Stages`)*
  - เกณฑ์รางวัลทั้ง `FoodPercent` และ `UnlockPercent` อยู่ที่ **`10%`** ของ MaxHP บอส
- การฝึกหุ่น (`TrainingPlacement`, `TrainRing`, `Host`, `WorldVisuals`): แตะวงแหวนประ Neon สีขาวรอบหุ่นแล้วเริ่มฝึกทันที ตีอัตโนมัติทุก `0.75s` (คลิก `StrikeDummy` เร่งได้ทุก `0.45s`), ล็อก `WalkSpeed`/`JumpPower`/`JumpHeight = 0` ระหว่างฝึก และคืนความเร็วสัตว์ขี่หรือความเร็วผู้เล่นเดิมเมื่อออกจากการฝึก
- อัปเกรด (`src/server/Data/Phase1Config.luau`, `EconomyService`, `HouseSign`, `DummySign`):
  - `HousePrices = {500, 5000, 25000}` (`Capacity` 1 → 4 ช่องรัง)
  - `DummyPrices = {250, 2500, 12500, 30000}` | `DummyGains = {5, 8, 12, 18, 26}` (`DummyLevel` 1 → 5)
  - ป้าย `HouseSign` และ `DummySign` เป็นป้ายหน้าเดียว (`UpgradeSign.luau`) กดซื้อระยะ `24` studs ไม่มี `ProximityPrompt`

## ไข่ฟรีจากบอส (Modular `src/server/Data/PetData/` + `StageBuilder.luau`)

กฎ `StageBuilder`: จำกัดไม่เกิน **`6` สายพันธุ์ต่อด่าน** (`MAX_SPECIES_PER_STAGE = 6`) พร้อมข้อยกเว้นชั่วคราวเฉพาะ Stage 1 (`10`) และ Stage 2 (`8`)

### Stage 01 — Forest (`Stages/Stage1.luau`, 6 รัง `ForestDecor.EggSpawnSites`)

| `EggType` | โอกาสต่อรัง | โอกาสภายในไข่ |
|---|---:|---|
| `MeadowEgg` | 52% | `Puppy` 55%, `Bunny` 28%, `Bear` 13%, `GoldenLion` 4% |
| `FrostwoodEgg` | 43% | `Cat` 55%, `Fox` 28%, `Wolf` 13%, `FrostWolf` 4% |
| `DragonEgg` | 3% | `BabyDragon` 100% |
| `PhoenixEgg` | 2% | `Phoenix` 100% |

### Stage 02 — Desert (`Stages/Stage2.luau`, 6 รัง `DesertDecor.EggSpawnSites`)

| `EggType` | โอกาสต่อรัง | โอกาสภายในไข่ |
|---|---:|---|
| `DuneEgg` | 60% | `SunFox` 70%, `SandJackal` 25%, `DuneScorpion` 5% |
| `OasisEgg` | 35% | `DawnStag` 70%, `OasisCobra` 25%, `SunScarab` 5% |
| `SolarEgg` | 5% | `SolarFalcon` 100% |
| `nil` *(Legacy Saved)* | *(ไม่สุ่มใหม่)* | `LegacyPool`: `SunFox` 70%, `DawnStag` 25%, `FrostFang` 5% (`LegacyOnly = true`) |

- ทั้ง Stage 1 และ Stage 2 เริ่มบอสตรงศูนย์กลางด่าน เมื่อชนะเปิดลานให้เก็บไข่ `90` วินาที (`IdleEggSeconds = 90`) จากนั้นบอสเกิดใหม่หลังปิดลาน `12` วินาที (`RespawnSeconds = 12`) ตำแหน่งรังอ่านจาก `Workspace.Map.<ForestDecor|DesertDecor>.EggSpawnSites` (`SlotIndex`, `CenterPos`) โดยมีตำแหน่งสำรอง (`nestOffsets` / `desertOffsets`)
- แต่ละด่านมีไข่พร้อมกันสูงสุด 6 ใบรวมที่ขนหรือตก แต่ละใบจองจุดเดิมจนฝากหรือหมดอายุ นับเวลาเติมรัง `12` วินาที (`ForestRefillSeconds = 12`) ตั้งแต่หยิบ เมื่อบอสเกิดใหม่จะไม่ล้างไข่ที่ขนหรือตก
- `Snapshot.Eggs[i]` ใช้ `Id` เป็นคีย์โมเดล มี `Stage`, `SlotIndex` (`1..6`), `Status`, `EggType`, `EggOdds`, `WeightKg`, `ShellFraction`, `BaseDiameter`, `Position` (เมื่ออยู่บนพื้น) หรือ `CarrierUserId` (ระหว่างขน) Client เลือก `Available`/`Dropped` ที่ใกล้ที่สุดในระยะ 9 studs
- `Player.Nest.Eggs[i]` และ `Riders[i].Nest.Eggs[j]` ใช้ `Slot` ของบ้านและ `HatchAt` (`+15` วินาทีหลังฝาก) มี Remote **`GrowAllEggs(requestId)`** สำหรับเร่งไข่ที่กำลังฟักทั้งหมดในรังให้พร้อมฟักทันที (คืน `OK` หรือ `NO_GROWING_EGGS`; เตรียมรองรับสินค้า Robux ในอนาคต)
- เรียกจาก `ReplicatedStorage/Shared/Remotes` ด้วย `requestId` ใหม่ทุกครั้ง: `PickUpEgg(requestId, eggId)`, `AttackCarrier(requestId, targetUserId, eggId)`, `PlaceEgg(requestId, eggId)`, `HatchEgg(requestId, eggId)`, `GrowAllEggs(requestId)`
- แอดมินใช้ `AdminCommand(requestId, "egg", eggType, stage)` เพื่อเพิ่มไข่พร้อมฟักในรัง ใช้ `EggType` ที่ตรงกับด่าน (Stage 1: `MeadowEgg`/`FrostwoodEgg`/`DragonEgg`/`PhoenixEgg`, Stage 2: `DuneEgg`/`OasisEgg`/`SolarEgg`) หรือ `"-"` เพื่อสุ่มตามเรทของด่านนั้น

## Mutation และน้ำหนัก

| ระดับ | โอกาสฐาน | HP | Damage | รายได้ต่อวินาที |
|---|---:|---:|---:|---:|
| `None (nil)` | 57.5% | ×1.00 | ×1.00 | ×1.0 |
| `Silver` | 30.0% | ×1.25 | ×1.20 | ×1.5 |
| `Gold` | 10.0% | ×1.60 | ×1.50 | ×2.5 |
| `Diamond` | 2.0% | ×2.20 | ×2.00 | ×5.0 |
| `Rainbow` | 0.5% | ×3.20 | ×3.00 | ×10.0 |

- สุ่มแยกจากสายพันธุ์เมื่อฟัก ฐาน `1,000,000` ตั๋ว `Silver` คงที่ 30% โบนัส `mutationBoost` จาก Neck Charm Dice เพิ่มโอกาส `Gold` ขึ้นไปโดยหักจากส่วน `None` ก่อน ค่า `Odds` ที่แสดง = `EggOdds × SpeciesOdds × MutationOdds` ตามเรทฐาน
- ปัด `math.round` หลัง Mutation แล้วคูณ `1 + 0.15 × log2(kg)` ปัดขึ้นด้วย `math.ceil` คง `Speed` ราคาขาย = `IncomePerSecond × 60 + (Level - 1) × 10 + Training × 5` อย่าคูณซ้ำบน Client
- ไข่ใหม่เริ่ม `10` กก. (`EggWeight.MinKg = 10`) โอกาสหนักอย่างน้อย `k` กก. เท่ากับ `15/(k+5)` (มัธยฐาน `25` กก.) คงน้ำหนักเก่าที่ต่ำกว่า `10` ได้
- ใช้ `Shared/Math/EggWeight.scale(kg, originalBounds, clearance?)` และ `baseScale(kg, originalBounds)` ด้วยค่า `MaxHeight = 7.45`, `MaxDiameter = 9.20`, `MaxBaseDiameter = 13.1` studs และ **`MaxPetScale = 7`** กรณีไม่มีช่องว่างเหลือ `scale` คืน `0` ห้ามส่ง `0` ให้ `ScaleTo`
- ใช้ `PetScale` จาก `PetData` หรือ `MountScale`, `HeldScale`, `PenScales[j]` จาก `Rider` คู่กับ `MountWeightKg`, `HeldWeightKg`, `PenWeightKg[j]` จับคู่ด้วย `PenPetIds[j]`

## Charm ที่ห้อยคอและลูกเต๋า (Neck Charms)

- ร้าน Charm Shop ตั้งกลางลานหมู่บ้าน สร้างฝั่ง Client ใน `src/replicated/World/Interactables/CharmShop.luau` เดินเข้ากรอบเส้นประแล้วเปิด `src/replicated/UI/Screens/CharmShopPanel.luau` เดินออกแล้วปิดเอง
- ชื่อ ราคา และลูกเต๋าของทั้ง **18 แบบ** (`LuckyAcorn $50` → `DragonSoul $13,000,000`) อยู่ใน `src/shared/Catalog/CharmCatalog.luau` ที่เดียว เซิร์ฟเวอร์อ่านราคาจากสำเนาของตัวเอง Client ส่งเฉพาะ `charmId`
- การ์ดใน `CharmShopPanel` แสดงค่าเฉลี่ย **`xN Luck`** สีเขียว/ขาวแทนแถวไอคอนลูกเต๋า ส่วนตอนฟักไข่ยังเล่นคัตซีนทอยลูกเต๋า 3D ใน `src/replicated/UI/Cutscenes/DiceShow.luau` ก่อน `HatchShow`
- `BuyNeckCharm(requestId, charmId)` หักเงินแล้วใส่ทันที (`OK`, `NO_COINS`, `ALREADY_OWNED`, `BAD_REQUEST`) | `EquipNeckCharm(requestId, charmId)` ใส่ชิ้นที่มีอยู่ (`OK`, `NO_CHARM`, `UNCHANGED`)
- `Player.NeckCharms` คือรายการที่ครอบครอง, `Player.NeckCharm` คือชิ้นที่ใส่อยู่, `Riders[i].NeckCharm` ส่งให้ `src/replicated/World/Renderers/NeckCharmVisuals.luau` แสดงที่คอทุกคน
- ตอน `HatchEgg` เซิร์ฟเวอร์ทอยลูกเต๋าของ Neck Charm ที่ใส่อยู่ (`White 1–6`, `Gold 2–6`, `Rainbow 4–6`) คูณทุกหน้าเป็น `Luck` เก็บใน `Player.LastRoll` (`CharmId`, `Values`, `Luck`, `PetId`):
  - น้ำหนักสัตว์ = `math.round(WeightKg × √Luck)`
  - โอกาส Mutation Gold+ = `× (1 + 0.5 × log6(Luck))`
  - โอกาสสายพันธุ์ไม่เปลี่ยน (`luck = 0`) และค่า `Odds` ที่แสดงยังเป็นเรทฐาน
- **ระบบ Boss-Drop Lucky Charm เดิมถูกลบออกทั้งหมดแล้ว** (ไม่มี `Charms.luau`, `EquipCharm`, `LuckPercent` หรือแท็บ Charms ใน Inventory อีกต่อไป) ของที่ซื้อจาก Charm Shop ยังเป็นข้อมูลรายรอบ ไม่บันทึกใน `NestStore`

## ข้อมูลคงอยู่, Client ล่าสุด และการทดสอบ

- `src/server/Persistence/NestStore.luau` ใช้ DataStore `EggRiders_Nest_v1` คีย์ `u_<UserId>` เฉพาะเซิร์ฟเวอร์ที่เผยแพร่ บันทึก `Capacity` และ `Eggs` (`Slot`, `Stage`, `EggType`, `WeightKg`, `HatchAt`) ล็อก `UpdateAsync` นาน `120s` ต่ออายุทุก `40s` บันทึกหลังรังเปลี่ยน ~`5s` และเมื่อออก/ปิดเซิร์ฟเวอร์ ข้อมูลอื่น (เงิน, สัตว์ที่ฟักแล้ว, Neck Charms, Pet Index) ยังเป็นรายรอบ
- Client ล่าสุดเพิ่ม **TopbarPlus v3.5.0** (`TopbarController.luau` ปุ่ม Settings บน Topbar), ลิ้นชักสไลด์ขวา `Pets` และ `Growing Eggs` (`GrowingEgg.luau`), และ **Stage 03 Jungle (Beta)** เฉพาะฝั่ง Client (`Ambience.client.luau` 4 โซน, `ZoneBanner.luau` `-996.5..-1320.5`, `StageGates.luau` ธีม `Gate_02` ที่ `-984`)
- `src/server/Tests/Phase1Tests.luau` มี **`53` กรณี** ครอบคลุม Tutorial, Neck Charm/Dice, สกิลบอส, ไข่ 6 รัง, น้ำหนัก, Mutation, ราคาขาย, DataStore จำลอง, `modularPetDataRegistry` และ `stageBuilderAndValidation` *(หมายเหตุ: assertion เดิมบางจุด เช่น `MaxPetScale == 2.25` และ `Stage2.EggMode == "Direct"` รออัปเดตให้ตรงกับการปรับ `MaxPetScale = 7` และ Stage 2 Desert ล่าสุด)*
