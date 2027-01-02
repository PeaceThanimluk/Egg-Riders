# Backend Specification & Contract Report — Mutations, Stage 01 Forest & Stage 02 Desert Eggs, Pen Spawning

> [!IMPORTANT]
> **สถานะล่าสุด (`dev` @ `8866b76`, Contract `v0.14.0`):** รายการ Backend และ Frontend ในรายงานนี้ **ดำเนินการครบและรวมเข้าสู่สาขา `dev` เรียบร้อยแล้ว** ทั้งระบบ Mutation 5 ระดับ, ไข่ Forest 4 ชนิด, ไข่ Desert 3 ชนิด (+ Legacy Pool), จุดเกิดหน้าบ้าน `Pen_01`–`Pen_07`, โครงสร้าง `PetData/` + `StageBuilder` และ Remote `GrowAllEggs`
> เอกสารนี้อัปเดตเป็นสเปกอ้างอิงที่ตรงกับโค้ดจริงล่าสุดใน `src/server/`, `src/shared/` และ `src/replicated/`

---

## ส่วนที่ 1: ระบบ Mutation 5 ระดับ, น้ำหนักไข่ และตัวคูณสเตตัส

**ไฟล์ที่รับผิดชอบในโค้ดปัจจุบัน:**
- `src/server/Data/PetData/SpeciesData.luau`
- `src/server/Features/Pets/Pets.luau`
- `src/server/Features/Eggs/EggService.luau`
- `src/shared/Math/EggWeight.luau`
- `src/shared/Catalog/CharmCatalog.luau`

### 1.1 ตารางเรทการสุ่ม Mutation (ฐาน `1,000,000` ตั๋ว — รวม 100%)

| ระดับ (`Mutation`) | Base Rate | `MutationOdds` (1 in X) | Ticket Weight (`SpeciesData.Variants`) | เลือด (`HP` / `MaxHP`) | ดาเมจ (`Damage`) | เงิน (`IncomePerSecond`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `nil` *(None)* | **57.5%** | `nil` *(คิดเป็น 1)* | ส่วนที่เหลือ (`575,000`) | `×1.00` | `×1.00` | `×1.0` |
| `"Silver"` | **30.0%** | `3.33` *(10/3)* | `300,000` | `×1.25` | `×1.20` | `×1.5` |
| `"Gold"` | **10.0%** | `10` | `100,000` | `×1.60` | `×1.50` | `×2.5` |
| `"Diamond"` | **2.0%** | `50` | `20,000` | `×2.20` | `×2.00` | `×5.0` |
| `"Rainbow"` | **0.5%** | `200` | `5,000` | `×3.20` | `×3.00` | `×10.0` |

### 1.2 ลำดับการคำนวณจริงฝั่ง Server (`Pets.add` + `EggService.hatchEgg`)
1. **Neck Charm Dice (`NeckCharms.roll`):**
   - ถ้าผู้เล่นสวม Neck Charm (`18` ชิ้นใน `CharmCatalog.luau`) เซิร์ฟเวอร์ทอยลูกเต๋า (`White 1–6`, `Gold 2–6`, `Rainbow 4–6`) คูณทุกหน้าได้ `Luck`
   - น้ำหนักสัตว์สุดท้าย: `kg = math.round(egg.WeightKg * math.sqrt(math.max(1, Luck)))`
   - ตัวคูณโอกาส Mutation Gold+: `mutationBoost = 1 + 0.5 * math.log(math.max(1, Luck), 6)`
   - *หมายเหตุ:* ระบบ Boss-Drop Lucky Charm เดิมถูกลบแล้ว `EggService.hatchEgg` ส่ง `luck = 0` ให้การสุ่มสายพันธุ์เสมอ (Neck Charm Dice ไม่เปลี่ยนโอกาสสายพันธุ์)
2. **การสุ่ม Mutation (`variant(ticket, luck, boost)`):**
   - ไล่ตรวจจากหายากสุดลงมาตาม `PetData.VariantOrder`: `Rainbow` → `Diamond` → `Gold` → `Silver` → `None (nil)`
   - `Silver` คงตั๋วไว้ที่ `300,000` เสมอ ส่วน `Gold` / `Diamond` / `Rainbow` คูณด้วย `mutationBoost` (หักจากส่วน `None` ก่อน หากค่า `Luck` สูงมากจึงกินเข้าส่วน `Silver` โดยไม่กินตัวแรร์)
3. **การคูณสเตตัส Mutation และน้ำหนัก (`Pets.add`):**
   - ขั้นที่ 1 — คูณ Mutation แล้วปัดด้วย `math.round(...)`:
     - `MaxHP = math.round(s.HP * m.HP)`, `Damage = math.round(s.Damage * m.Damage)`, `IncomePerSecond = math.round(s.IncomePerSecond * m.Income)`
   - ขั้นที่ 2 — ถ้าน้ำหนัก `WeightKg > 1` คูณต่อด้วย `factor = EggWeight.multiplier(WeightKg) = 1 + 0.15 * math.log(kg, 2)` แล้วปัดขึ้นด้วย `math.ceil(...)` (คง `Speed` ไม่เปลี่ยนแปลง)
   - `PetScale = EggWeight.petScale(WeightKg)` โดย **`EggWeight.MaxPetScale = 7`** (`MaxHeight = 7.45`, `MaxDiameter = 9.20`, `MaxBaseDiameter = 13.1`)
   - `SellPrice = Pets.price(pet) = IncomePerSecond * 60 + (Level - 1) * 10 + Training * 5` (`0` สำหรับสัตว์เริ่มต้น `OriginStage == 0`)
4. **`MutationTicket` ใน `SpeciesData.luau` (สำหรับ `Pets.grant` / Admin):**
   ```lua
   MutationTicket = table.freeze({ Rainbow = 1, Diamond = 6000, Gold = 26000, Silver = 126000 })
   ```

---

## ส่วนที่ 2: ระบบไข่แบบ Typed แยกด่าน (Stage 01 Forest & Stage 02 Desert)

**ไฟล์ที่รับผิดชอบในโค้ดปัจจุบัน:**
- `src/shared/Net/NetworkNames.luau` (`EggType` 7 ชนิด + `GrowAllEggs`)
- `src/server/Data/PetData/` (`init.luau`, `SpeciesData.luau`, `StageBuilder.luau`, `Stages/Stage0.luau`, `Stages/Stage1.luau`, `Stages/Stage2.luau`)
- `src/server/Features/Pets/Pets.luau`
- `src/server/Features/Eggs/EggService.luau`
- `src/server/Features/Admin/Admin.luau`
- `src/server/Persistence/NestStore.luau`

### 2.1 ตารางไข่ Stage 01 — Forest (`Stages/Stage1.luau`, บอส `ForestGolem`, `EggMode = "Typed"`)

| `EggType` | ชื่อแสดงผล | ระดับไข่ | โอกาสสุ่มต่อรัง | `EggOdds` | Pool สายพันธุ์และน้ำหนักในไข่ |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `"MeadowEgg"` | Meadow Egg | Common–Epic | **52.0%** | `1.92` | `Puppy` **55%**, `Bunny` **28%**, `Bear` **13%**, `GoldenLion` **4%** |
| `"FrostwoodEgg"` | Frostwood Egg | Common–Epic | **43.0%** | `2.33` | `Cat` **55%**, `Fox` **28%**, `Wolf` **13%**, `FrostWolf` **4%** |
| `"DragonEgg"` | Dragon Egg | **Legendary** | **3.0%** | `33.33` | `BabyDragon` **100%** |
| `"PhoenixEgg"` | Phoenix Egg | **Legendary** | **2.0%** | `50.00` | `Phoenix` **100%** |

### 2.2 ตารางไข่ Stage 02 — Desert (`Stages/Stage2.luau`, บอส `DesertAnubis`, `EggMode = "Typed"`)

| `EggType` | ชื่อแสดงผล | ระดับไข่ | โอกาสสุ่มต่อรัง | `EggOdds` | Pool สายพันธุ์และน้ำหนักในไข่ |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `"DuneEgg"` | Dune Egg | Rare–Epic | **60.0%** | `1.67` | `SunFox` **70%**, `SandJackal` **25%**, `DuneScorpion` **5%** |
| `"OasisEgg"` | Oasis Egg | Epic–Legendary | **35.0%** | `2.86` | `DawnStag` **70%**, `OasisCobra` **25%**, `SunScarab` **5%** |
| `"SolarEgg"` | Solar Egg | **Legendary** | **5.0%** | `20.00` | `SolarFalcon` **100%** |
| *`nil` (Legacy Saved Egg)* | Legacy Stage 02 | Backward-Compat | *(ไม่สุ่มใหม่)* | `nil` | `LegacyPool`: `SunFox` **70%**, `DawnStag` **25%**, `FrostFang` **5%** (`LegacyOnly = true`) |

### 2.3 โครงสร้างรังไข่ 6 จุด, พิกัดประตู และโซน (`Host.luau` + `EggService.luau` + `StageGates.luau`)

- **การอ่านจุด Spawn อัตโนมัติ (`Host.readMap()`):**
  - `stageSites[1]` อ่านจาก `Workspace.Map.ForestDecor.EggSpawnSites` (`SlotIndex 1..6`, `CenterPos`) — หากจุดใดขาดใช้ `nestOffsets` (`(-15,0,22)`, `(15,0,22)`, `(-27,0,0)`, `(27,0,0)`, `(-15,0,-22)`, `(15,0,-22)` เทียบกับศูนย์กลางด่าน)
  - `stageSites[2]` อ่านจาก `Workspace.Map.DesertDecor.EggSpawnSites` (`SlotIndex 1..6`, `CenterPos`) — หากจุดใดขาดใช้ `desertOffsets` (`(-15,0,21.5)`, `(15,0,21.5)`, `(-25.5,0,0)`, `(25.5,0,0)`, `(-15,0,-21.5)`, `(15,0,-21.5)` เทียบกับศูนย์กลางด่าน)
- **ตำแหน่งประตูและขอบเขตโซนปัจจุบัน (`StageGates.luau` & `ZoneBanner.luau`):**
  - `Safe Zone (Lobby)`: `Z > -188.5`
  - `Stage 01 — Forest`: `Z: -188.5 .. -672.5` | `Gate_01`: `GateZ = -660`
  - `Stage 02 — Desert`: `Z: -672.5 .. -996.5` | `Gate_02`: `GateZ = -984` (ธีมประตู Jungle)
  - `Stage 03 — Jungle (Client Beta)`: `Z: -996.5 .. -1320.5`
- **การทำงานของไข่ 6 รัง (`EggService.luau`):**
  - เมื่อบอส Stage 1 หรือ Stage 2 ถูกปราบ ลานเปิด `IdleEggSeconds = 90` วินาที เกิดไข่สูงสุด 6 ใบ (`forest_<n>` หรือ `stage02_<n>`) และบอสเกิดใหม่หลังปิดลาน `12` วินาที (`RespawnSeconds = 12`)
  - เมื่อหยิบไข่จากรังใด รังนั้นจองคิวเติมใบใหม่หลัง `ForestRefillSeconds = 12` วินาที (ถ้าลานยังเปิดและไข่ใบเดิมถูกฝาก/หมดอายุแล้ว) โดยไม่ล้างไข่ที่ผู้เล่นกำลังขนหรือตกพื้นอยู่เมื่อบอสเกิดใหม่

### 2.4 Snapshot, Remote และ DataStore Contract

1. **`Snapshot.Eggs[i]`**: ส่ง `Id`, `Stage`, `SlotIndex` (`1..6`), `EggType`, `EggOdds`, `WeightKg`, `ShellFraction`, `BaseDiameter`, `Status`, `Position` / `CarrierUserId`, `PickupAt`
2. **`Player.Nest.Eggs[i]` และ `Riders[i].Nest.Eggs[j]`**: ส่ง `Id`, `Slot`, `Stage`, `EggType`, `EggOdds`, `WeightKg`, `ShellFraction`, `BaseDiameter`, `HatchAt` (`+15s`), `Ready`
3. **`NestStore.luau` (`EggRiders_Nest_v1`)**: บันทึก `Capacity` และ `Eggs` (`Slot`, `Stage`, `EggType`, `WeightKg`, `HatchAt`) โดยคง `EggType = nil` สำหรับไข่ Stage 2 เก่า และแปลงไข่ Stage 1 ที่ `EggType == nil` เป็น `"MeadowEgg"`
4. **`GrowAllEggs` Remote**: ปิดตัวจับเวลาไข่ที่กำลังฟักทั้งหมดในรังของผู้เล่นทันที (`EggService.growAll` คืน `"OK"` หรือ `"NO_GROWING_EGGS"`) เตรียมพร้อมสำหรับการผูก Robux Developer Product ในอนาคต
5. **`AdminCommand(requestId, "egg", eggType, stage)`**: รองรับทั้ง `"-"` (สุ่มตามเรทด่าน) หรือระบุชื่อ `EggType` ที่ตรงกับด่าน (`MeadowEgg` / `FrostwoodEgg` / `DragonEgg` / `PhoenixEgg` สำหรับ Stage 1 และ `DuneEgg` / `OasisEgg` / `SolarEgg` สำหรับ Stage 2)

---

## ส่วนที่ 3: จุดเกิดผู้เล่นหน้าบ้าน/คอกส่วนตัว (`Pen_01`–`Pen_07`) — ดำเนินการแล้ว

**ไฟล์ที่รับผิดชอบ:** `src/server/Runtime/Host.luau`

- `Host.readMap()` คำนวณ `SpawnCF` ของแต่ละคอก (`8` studs ด้านในประตูรั้ว `Entrance` หันหน้าออกทาง `outward`) เก็บไว้ใน `pens[i]`
- เมื่อผู้เล่นเข้าเกม (`attach`) และทุกครั้งที่ `CharacterAdded` (รวมตอน Respawn) เซิร์ฟเวอร์จะวางตัวละครที่ `pen.SpawnCF`, รีเซ็ตความเร็ว (`AssemblyLinearVelocity = Vector3.zero`) และรีเซ็ตตัวแปร Anti-Teleport (`c.last, c.at, c.budget = pos, now, 12`)
- `Host.start()` ยังดูแลการล็อก `WalkSpeed`/`JumpPower`/`JumpHeight = 0` ระหว่าง `p.Training ~= nil` และคืนความเร็วสัตว์ขี่หรือผู้เล่นเดิมเมื่อออกจากการฝึก พร้อมตรวจประตูผ่าน `world:blockedGate(id, pos.Z, gates)`

| คอก | พิกัดในลานหน้าประตู (`- outward * 8`) | พิกัดนอกหน้าประตู (`+ outward * 6`) | ทิศหันหน้า (`outward`) |
| :--- | :---: | :---: | :---: |
| `Pen_01` | `(-86.5, 4.0, -86.5)` | `(-76.6, 4.0, -76.6)` | `(0.71, 0, 0.71)` |
| `Pen_02` | `(-122.3, 4.0, 0.0)` | `(-108.3, 4.0, 0.0)` | `(1.00, 0, 0.00)` |
| `Pen_03` | `(-86.5, 4.0, 86.5)` | `(-76.6, 4.0, 76.6)` | `(0.71, 0, -0.71)` |
| `Pen_04` | `(0.0, 4.0, 122.3)` | `(0.0, 4.0, 108.3)` | `(0.00, 0, -1.00)` |
| `Pen_05` | `(87.8, 4.0, 87.8)` | `(77.9, 4.0, 77.9)` | `(-0.71, 0, -0.71)` |
| `Pen_06` | `(122.3, 4.0, 0.0)` | `(108.3, 4.0, 0.0)` | `(-1.00, 0, 0.00)` |
| `Pen_07` | `(87.8, 4.0, -87.8)` | `(77.9, 4.0, -77.9)` | `(-0.71, 0, 0.71)` |

---

## ส่วนที่ 4: สรุปสถานะ Client & Backend ที่เชื่อมต่อสมบูรณ์แล้ว

- **โมเดลสัตว์เลี้ยง 3D ครบ 19 สายพันธุ์:**
  - ด่าน Forest 10 ตัวใน `src/replicated/Models/ForestPetBuilders.luau` (`Puppy`, `Cat`, `Bunny`, `Fox`, `Wolf`, `Bear`, `GoldenLion`, `FrostWolf`, `BabyDragon`, `Phoenix`)
  - ด่าน Desert 7 ตัว + Legacy `FrostFang` ใน `src/replicated/Models/DesertPetBuilders.luau` (`SunFox`, `SandJackal`, `DuneScorpion`, `DawnStag`, `OasisCobra`, `SunScarab`, `SolarFalcon`, `FrostFang`)
  - สัตว์ปีก (`BabyDragon`, `Phoenix`, `SolarFalcon`) มีปีก 2 ท่อน + `SampleFlightLift` ซิงก์กับ `RiderPose.luau`
- **โมเดลบอสและสกิล 2 ด่าน:** `ForestGolem` (`HeavyStrike`, `GroundSmash`) และ `DesertAnubis` / `"Anubis Guardian"` (`StaffSlam`, `SandCleave`) เชื่อม `WorldVisuals` + `AttackFX` + `BossHealthBar` ครบแล้ว
- **โมเดลไข่ Voxel 7 ชนิด (`ModelFactory.EGG_META`):** `MeadowEgg`, `FrostwoodEgg`, `DragonEgg`, `PhoenixEgg`, `DuneEgg`, `OasisEgg`, `SolarEgg` เชื่อมต่อใน `WorldVisuals`, `GrowingEgg`, `Draw` และ `HatchShow`
- **Starter Tutorial:** ผู้เล่นใหม่เลือก `Puppy`, `Cat` หรือ `Bunny` ผ่าน `ChooseStarterPet` (แทน `Fennec` ที่คงไว้เฉพาะใน `Stage0` เป็น Default fallback)
- **Stage 03 Jungle (Client Beta):** พร้อมแล้วด้านบรรยากาศ 4 โซน (`Ambience.client.luau`), ป้ายโซน (`ZoneBanner.luau`) และธีมประตู (`StageGates.luau`) — รอเพิ่มข้อมูลบอส/ไข่/สัตว์ Stage 3 ฝั่ง Backend ในรอบถัดไป
