# Egg Riders — สรุปเกม, Core Loop และสถานะล่าสุดสำหรับทีมพัฒนา Roblox

**Egg Riders** (Place ใน Roblox Studio: `Untitled Experience`) — เอกสารฉบับนี้อัปเดตจากโค้ดจริงบนสาขา `dev` (`8866b76`, Backend Contract `v0.14.0`) ครอบคลุมกติกา Core Loop, ค่าบาลานซ์ล่าสุดในโค้ด และสถานะการพัฒนาปัจจุบัน

> ผู้เล่นสูงสุด 7 คนต่อเซิร์ฟเวอร์ ขี่สัตว์คู่ใจออกจากคอกส่วนตัว ช่วยกันล้มบอสแต่ละด่านเพื่อเปิดลานไข่ จากนั้นแข่งกันเก็บและขนไข่กลับบ้าน วางฟักในรัง ลุ้นน้ำหนักและระดับ Mutation ด้วย Neck Charm Dice และพัฒนาสัตว์ผ่านการให้อาหาร ฝึกกับหุ่น และการอัปเกรดบ้าน/หุ่นฝึก เพื่อลุยด่านที่ลึกขึ้น

---

## 1. Core Loop — หนึ่งรอบการเล่น (ใช้งานจริงแล้วในโค้ด)

**เลือกสัตว์เริ่มต้น (Tutorial) → เตรียมและฝึกสัตว์ที่คอก → ขี่ไปยังด่าน → สู้บอส → บอสล้มและเปิดรังไข่ 6 จุด → เก็บ/ชิงไข่กลับบ้าน → ฟักไข่ (พร้อมทอยลูกเต๋า Neck Charm) → วางผลิตเงิน / ขาย / อัปเกรด → ปลดล็อกด่านถัดไป**

| ช่วง | สิ่งที่ผู้เล่นทำ | กลไกจริงในโค้ดปัจจุบัน |
|---|---|---|
| 1. เริ่มเกม & Tutorial | ผู้เล่นใหม่เกิดในคอกส่วนตัว (`Pen_01`–`Pen_07`) และเลือกสัตว์เริ่มต้น 1 ตัว | เลือกได้ 1 ครั้งจาก `Puppy`, `Cat`, `Bunny` ผ่าน `ChooseStarterPet` (`OriginStage = 0`, `WeightKg = 1`, `SellPrice = 0`, ขายไม่ได้) |
| 2. เตรียมและฝึกสัตว์ | ให้อาหาร (`FeedPet`) หรือเดินเข้าวงแหวน `TrainingCircle` หน้าบ้านเพื่อฝึกกับหุ่น | แตะวงแหวนแล้วเริ่มฝึกทันที ล็อกเดินและกระโดดระหว่างฝึก ตีอัตโนมัติทุก `0.75s` (คลิกเร่งได้ทุก `0.45s`) ออกจากฝึกแล้วคืนความเร็วสัตว์ขี่หรือความเร็วผู้เล่นให้ตรงสภาพเดิม |
| 3. เลือกด่าน | ขี่สัตว์ (`Ride [R]`) ออกไปตามทางแกน Z ลบ ผ่านประตูบอสที่ปลดล็อกแล้ว | ปัจจุบันเล่นครบระบบแล้ว **2 ด่าน** (Stage 01 Forest & Stage 02 Desert) และมีฉาก/บรรยากาศ **Stage 03 Jungle (Beta)** ฝั่ง Client |
| 4. สู้บอส | กดโจมตีบอส (`AttackBoss` ระยะ `16` studs, คูลดาวน์ `0.65s`) คนเดียวหรือหลายคน | บอสมีระบบเดินไล่ล่าและสกิลเฉพาะตัว (Forest Golem: `HeavyStrike` / `GroundSmash`, Desert Anubis: `StaffSlam` / `SandCleave`) เก็บดาเมจแยกตามผู้เล่นและสัตว์ |
| 5. บอสล้ม & รางวัล | ทำดาเมจถึงเกณฑ์ `10%` ของ MaxHP บอส | ได้รับ **Food** ประจำด่าน + ปลดล็อกประตูผ่านด่านถัดไป (`StagesCleared`) + แบ่ง **XP** ตามสัดส่วนดาเมจที่ทำ พร้อมเปิดรังไข่ทั้ง 6 จุดเป็นเวลา `90` วินาที |
| 6. เก็บและชิงไข่ | ขี่สัตว์เข้าไปเก็บไข่ (`PickUpEgg` ระยะ `13` studs) แล้วพากลับคอกของตัวเอง | ผู้เล่นอื่นสามารถตีสกัดผู้ถือไข่ (`AttackCarrier` ระยะ `11` studs) ให้ไข่ตกพื้น (`Dropped`, คูลดาวน์เก็บซ้ำ `0.65s`) แล้วแย่งเก็บต่อได้ |
| 7. ฟักไข่ & พัฒนา | วางไข่ลงรังในคอก (`PlaceEgg`) รอฟัก `15` วินาที (หรือกด `Grow All`) แล้วกดฟัก (`HatchEgg`) | ถ้าใส่ Neck Charm เซิร์ฟเวอร์จะทอยลูกเต๋า (`DiceShow`) เพิ่มน้ำหนัก (`× √Luck`) และโอกาส Mutation Gold+ แล้วสุ่มสายพันธุ์/Mutation จากนั้นเปิดแอนิเมชัน `HatchShow` นำสัตว์ไปขี่ สู้ วางในคอก (สูงสุด `4` ตัว) หรือขายเป็นเงิน |

**วงจรระยะยาว:** สัตว์ในคอกผลิตเงินทุกวินาที → อัปเกรดบ้าน (`Capacity 1→4`) อัปเกรดหุ่นฝึก (`Lv.1→5`) ซื้อ Neck Charm (`18` ชิ้นที่ Charm Shop) → เก็บสะสม **Pet Index** เพื่อรับรางวัล Coins + Food → สู้บอสด่านลึกขึ้น

---

## 2. กติกาและค่าบาลานซ์ล่าสุดในโค้ดจริง

### 2.1 ล็อบบี้, ด่าน และพิกัดโซน (`ZoneBanner`, `StageGates`, `Ambience`)

| โซน / ด่าน | ช่วงแกน Z | ประตูออก (`GateZ`) | บอสประจำด่าน | สถานะปัจจุบัน |
|---|---|---|---|---|
| **Safe Zone / Lobby** | `Z > -188.5` | — | — | ใช้งานจริง (`Pen_01`–`Pen_07`, Charm Shop, House/Dummy Signs, Training Dummy) |
| **Stage 01 — Forest** | `-188.5 .. -672.5` | `Gate_01 = -660` | **Forest Golem** (`300 HP`, `10 DMG`, `1 Food`, `40 XP`) | **เล่นได้ครบระบบ** (6 รัง, ไข่ 4 ชนิด, สัตว์ 10 สายพันธุ์, สกิล 2 ท่า) |
| **Stage 02 — Desert** | `-672.5 .. -996.5` | `Gate_02 = -984` | **Anubis Guardian (`DesertAnubis`)** (`1,800 HP`, `26 DMG`, `4 Food`, `180 XP`) | **เล่นได้ครบระบบ** (6 รัง, ไข่ 3 ชนิด, สัตว์ Desert 7 สายพันธุ์ + Legacy `FrostFang`, สกิล 2 ท่า) |
| **Stage 03 — Jungle** | `-996.5 .. -1320.5` | *(ยังไม่มี Gate 3)* | *(ยังไม่เพิ่มใน `BossData`)* | **Beta ฝั่ง Client เท่านั้น** (`Ambience` โซน 4 + ผีเสื้อ/นกมาคอว์, `ZoneBanner`, ธีมประตูหินมอสส์บน `Gate_02`) |
| **Stages 04–07** | ต่อเนื่องตาม `RunwayValley` | — | *(ยังไม่สร้าง)* | โครงลานในแมพ / แผนพัฒนาอนาคต |

### 2.2 สัตว์เลี้ยง, ไข่ และ Mutation (`PetData` + `EggWeight`)

- **จำนวนสายพันธุ์ทั้งหมดใน `SpeciesData`:** **19 สายพันธุ์** แบ่งเป็น:
  - **Stage 0 (Starter):** `Fennec` (default fallback; ผู้เล่นใหม่ใน Tutorial เลือก `Puppy` / `Cat` / `Bunny`)
  - **Stage 1 (Forest — 10 สายพันธุ์, ไข่ 4 ชนิด):**
    - `MeadowEgg` (**52%**): `Puppy 55%`, `Bunny 28%`, `Bear 13%`, `GoldenLion 4%`
    - `FrostwoodEgg` (**43%**): `Cat 55%`, `Fox 28%`, `Wolf 13%`, `FrostWolf 4%`
    - `DragonEgg` (**3%**): `BabyDragon 100%`
    - `PhoenixEgg` (**2%**): `Phoenix 100%`
  - **Stage 2 (Desert — 7 สายพันธุ์หลัก + 1 Legacy, ไข่ 3 ชนิด):**
    - `DuneEgg` (**60%**): `SunFox 70%`, `SandJackal 25%`, `DuneScorpion 5%`
    - `OasisEgg` (**35%**): `DawnStag 70%`, `OasisCobra 25%`, `SunScarab 5%`
    - `SolarEgg` (**5%**): `SolarFalcon 100%`
    - *Legacy Saved Eggs (`EggType = nil`):* ใช้ `LegacyPool` (`SunFox 70%`, `DawnStag 25%`, `FrostFang 5%`) โดย `FrostFang` ตั้งค่าเป็น `LegacyOnly = true`
  - **กฎสถาปัตยกรรม `StageBuilder`:** ด่านใหม่ทุกด่านจำกัดไม่เกิน **`6` สายพันธุ์ต่อด่าน** (`MAX_SPECIES_PER_STAGE = 6`) โดยมีข้อยกเว้นชั่วคราวเฉพาะ Stage 1 (`10`) และ Stage 2 (`8`)
- **ระบบ Mutation 5 ระดับ** (ฐาน 1,000,000 ตั๋ว):
  - `None (nil)` **57.5%** (`×1.0` ทุกค่า)
  - `Silver` **30.0%** (`HP ×1.25`, `DMG ×1.20`, `Income ×1.5`)
  - `Gold` **10.0%** (`HP ×1.60`, `DMG ×1.50`, `Income ×2.5`)
  - `Diamond` **2.0%** (`HP ×2.20`, `DMG ×2.00`, `Income ×5.0`)
  - `Rainbow` **0.5%** (`HP ×3.20`, `DMG ×3.00`, `Income ×10.0`)
- **น้ำหนักไข่และขนาดสัตว์ (`EggWeight`):**
  - ไข่ใหม่เริ่มที่ `MinKg = 10` kg (`P(kg >= k) = 15 / (k + 5)`, มัธยฐาน `25` kg)
  - โบนัสสเตตัสตามน้ำหนัก: `1 + 0.15 × log2(kg)` (คูณเข้ากับ `HP`, `Damage`, `IncomePerSecond` หลังคูณ Mutation แล้วปัดขึ้นด้วย `math.ceil`, ไม่เปลี่ยน `Speed`)
  - ขนาดโมเดลสัตว์สูงสุด: **`MaxPetScale = 7`** (อัปเดตจาก `2.25`)

### 2.3 รางวัลจากบอส, PvP, เศรษฐกิจ และ Neck Charms

- **เกณฑ์รางวัลบอส (`BossData.Rewards`):** ยืนยันแล้วที่ **`10%`** ของ MaxHP บอส ทั้งการรับ **Food** (`FoodPercent = 10`) และการปลดล็อกด่าน (`UnlockPercent = 10`)
- **PvP ชิงไข่:** ตีผู้ถือไข่ระยะ `11` studs (`AttackDelay = 0.65s`) ทำให้ไข่ตกทันที (`DropDelay = 0.65s`) เก็บได้เฉพาะตอนขี่สัตว์และรังยังไม่เต็ม ห้ามขโมยสัตว์ที่ฟักแล้วหรือไข่ที่วางในรังแล้ว
- **อัปเกรดบ้านและหุ่นฝึก (`Phase1Config`):**
  - **House (`Capacity` 1 → 4 ช่องรัง):** ราคา **`500 / 5,000 / 25,000`** Coins (กดซื้อผ่านป้าย `HouseSign` หน้าคอก แบบหน้าเดียว ไม่มี ProximityPrompt)
  - **Training Dummy (`DummyLevel` 1 → 5):** ราคา **`250 / 2,500 / 12,500 / 30,000`** Coins | XP ต่อครั้ง: **`5 / 8 / 12 / 18 / 26`** (ซื้อผ่านป้าย `DummySign` ข้างหุ่นฝึก)
  - **คอกเลี้ยงสัตว์:** วางผลิตเงินได้สูงสุด `PenCapacity = 4` ตัวพร้อมกัน | สูตรขายสัตว์: `IncomePerSecond × 60 + (Level - 1) × 10 + Training × 5`
- **Neck Charm & Lucky Dice (`CharmCatalog`):**
  - มี **18 ชิ้น** ที่ Charm Shop กลางลานหมู่บ้าน ราคาตั้งแต่ **`$50`** (`Lucky Acorn`) ถึง **`$13,000,000`** (`Dragon Soul`)
  - การ์ดร้านแสดงค่าเฉลี่ย `xN Luck`; ตอนฟักไข่จะทอยลูกเต๋า (`White 1–6`, `Gold 2–6`, `Rainbow 4–6`) ผ่าน `DiceShow` → คูณน้ำหนักด้วย `√Luck` และคูณโอกาส Mutation Gold+ ด้วย `1 + 0.5 × log6(Luck)`
  - *หมายเหตุ:* ระบบ **Boss-Drop Lucky Charm เดิมถูกลบออกทั้งหมดแล้ว** (`Charms.luau`, แท็บ Charms ใน Inventory และ `LuckPercent` ไม่มีในเกมแล้ว)
- **การบันทึกข้อมูล (`NestStore`):** ใช้ DataStore `EggRiders_Nest_v1` (คีย์ `u_<UserId>`, ล็อกเซสชัน `120s`) บันทึกเฉพาะ `Capacity` และรายการไข่ในรัง (`Eggs`) ส่วนเงิน, อาหาร, สัตว์ที่ฟักแล้ว, Neck Charms และ Pet Index ยังเป็นข้อมูลรายรอบ (Session-only)
- **Monetization:** ปุ่ม `Grow All` (`GrowAllEggs`) ในแผง Growing Eggs ใช้งานได้ฟรีในปัจจุบัน โดยวางโครงสร้างรองรับการผูก Robux Developer Product ในอนาคต ส่วนปุ่ม `Shop` บนเมนูซ้ายและ `+1 Equip` ยังไม่ได้เชื่อมสินค้าจริง

---

## 3. สถานะโปรเจกต์ปัจจุบันในโค้ดเบสและ Rojo

โปรเจกต์เปลี่ยนจากฉากเปล่ามาเป็น **ระบบเกมสมบูรณ์ฝั่ง Client + Server ผ่าน Rojo** (`default.project.json`) พร้อมไลบรารี `TopbarPlus v3.5.0` แล้ว

| รายการ | สถานะจริงปัจจุบัน |
|---|---|
| Place ID / Universe ID | `75362798726330` / `10794141524` |
| จำนวนผู้เล่น | Server กำหนด `Config.MaxPlayers = 7` (มี `Pen_01`–`Pen_07` — ตรวจสอบ `Players.MaxPlayers = 7` ใน Roblox Studio ก่อนเปิดจริง) |
| โครงสร้างโค้ด (Rojo) | แบ่งโมดูลชัดเจน 4 ชั้น: `src/shared/`, `src/server/`, `src/replicated/`, `src/client/` + `Packages/TopbarPlus/src` (TopbarPlus `v3.5.0`) |
| ระบบ Gameplay Server | ครบทุก Core Loop: Spawn คอก, Tutorial, Boss AI + Skills (Stage 1 & 2), 6-Nest Eggs, PvP Steal, Incubation + `GrowAllEggs`, Mutations, Weight/Scale, Neck Charm Dice, Training, Pen Income, Upgrades, Pet Index, Admin, NestStore |
| ระบบ Client & UI | `Main.client.luau` + `TopbarController` (ปุ่ม Settings บน TopbarPlus) + Slide-out Drawers (`Pets`, `Growing Eggs`) + Scrollable `Index` + `CharmShopPanel` + `DiceShow` + `HatchShow` + `Ambience.client.luau` (4 โซน) + `ZoneBanner` + `WorldVisuals` + `ForestPetBuilders` + `DesertPetBuilders` |
| Automated Tests | `src/server/Tests/Phase1Tests.luau` มี **`53` กรณีทดสอบ** *(หมายเหตุ: assertion บางจุด เช่น `MaxPetScale == 2.25` และ `Stage2.EggMode == "Direct"` รออัปเดตให้ตรงกับการเปลี่ยน `MaxPetScale = 7` และ Stage 2 Desert ล่าสุด)* |

### โครงสร้างฉาก Workspace และ Rojo ที่ใช้งานจริง

```text
Workspace
├── HollowLobby (VillageGreen/LobbySpawn, Paddocks/Pen_01..Pen_07, StudHills, Garden)
├── runway
├── RunwayValley (Approach, Stages/Stage_01..Stage_07, BossGates/Gate_01..Gate_02, StudHills, Garden)
└── Map
    ├── ForestDecor (ForestArchway, ForestBossEnclosure, EggSpawnSites/EggSite_01..06, ForestLivingWorld, ...)
    ├── DesertDecor (DesertBossEnclosure, EggSpawnSites, DesertTempleRuins, ...)
    └── SkyClouds (FluffyCloud_01..20)

Rojo Source Tree
├── Packages/TopbarPlus/src  ──→ ReplicatedStorage.Icon (TopbarPlus v3.5.0)
├── src/shared/              ──→ ReplicatedStorage.Shared (Net, Catalog, Math)
├── src/replicated/          ──→ ReplicatedStorage.Modules (Net, UI, World, Models, FX)
├── src/server/              ──→ ServerScriptService.CoreSystems (Bootstrap, Runtime, Network, World, Features, Data, Persistence, Tests)
└── src/client/              ──→ StarterPlayer.StarterPlayerScripts.UI (Main, Ambience, EggRidersUIController)
```

---

## 4. ทิศทางงานภาพ

- เกมอ้างอิงคือ [Steal An Egg](https://www.roblox.com/games/107778070777162/Steal-An-Egg) สำหรับความเสี่ยงระหว่างขนไข่ และ [Drag An Egg](https://www.roblox.com/games/129522611302751/Drag-An-Egg) สำหรับการขี่สัตว์และบรรยากาศ
- สไตล์โมเดล 3D และ UI ใช้ **Roblox Stud-Voxel** สีสด อ่านทรงชัดจากระยะเล่นจริง (ปั้นครบแล้วทั้งสัตว์ 10 ตัวใน Forest, สัตว์ 7+1 ตัวใน Desert, บอส Forest Golem และ Anubis Guardian, ไข่ 7 แบบ และ Neck Charms 18 ชิ้น)
- UI ล่าสุดเน้นความคล่องตัวไม่บังกล้อง: แผง `Pets` และ `Growing Eggs` เป็น **Slide-out Right Sidebar** ไม่มีฉากมืดบังกล้อง, `Settings` ย้ายขึ้น **TopbarPlus** มุมซ้ายบน, การแจ้งเตือน `Toast` เป็นแถบโปร่งกลางบน

---

## 5. งานที่ยังเปิดอยู่ / แผนพัฒนาขั้นถัดไป

1. **Stage 03 — Jungle (Backend & Models):** เพิ่มข้อมูลบอส, สกิล, สายพันธุ์ (ไม่เกิน 6 ชนิดตามกฎ `StageBuilder`), ไข่, โมเดล 3D และ `Gate_03` ต่อจากส่วนแผนที่/บรรยากาศ Beta ที่รวมเข้า `dev` แล้ว (และขยายต่อ Stage 04–07)
2. **DataStore เต็มรูปแบบ:** ปัจจุบัน `NestStore` บันทึกเฉพาะ `Capacity` และไข่ในรัง ยังต้องออกแบบการบันทึก Coins, Food, Pets, NeckCharms, DummyLevel, StagesCleared และ PetIndex ข้ามเซสชัน
3. **อัปเดต `Phase1Tests.luau`:** ปรับ assertion เดิม (`MaxPetScale == 2.25`, `Stage2.EggMode == "Direct"`, `#SpeciesOrder == 14`) ให้ตรงกับข้อมูล Stage 2 Desert และ `MaxPetScale = 7` ปัจจุบัน พร้อมเพิ่มเทสต์สำหรับ `GrowAllEggs` และ Stage 2 Desert eggs
4. **Monetization & UI ที่ยังว่าง:** ผูก Robux Developer Product ให้ปุ่ม `Grow All`, เชื่อมฟังก์ชันให้ปุ่ม `Shop` บนเมนูซ้าย และพิจารณาฟีเจอร์ `+1 Equip`
5. **ตรวจสอบก่อนเปิดทดสอบจริง:** ตั้ง `Players.MaxPlayers = 7` ใน Studio, ล้าง Instance ซ้ำเก่าใน `.rbxl` ที่อยู่นอก Rojo sync และตรวจขอบเขต PvP บริเวณปากทางเข้า Lobby
