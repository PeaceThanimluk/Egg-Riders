# Egg Riders — Project Architecture, Scripts & UI Documentation (Updated)

เอกสารฉบับนี้สรุปโครงสร้าง Component ล่าสุดทั้งหมดภายในโปรเจกต์ Roblox **Egg Riders** (Place: `Untitled Experience`) ครอบคลุมตั้งแต่ `Workspace`, `Lighting`, `ReplicatedStorage`, `ServerScriptService`, `StarterPlayerScripts`, `StarterGui`, `ServerStorage` พร้อมอธิบายการทำงานของสคริปต์แต่ละตัว หน้าตา UI และระบุรายการที่เพิ่มใหม่ล่าสุด (**🆕 NEW / UPDATED**)

---

## สรุปสิ่งที่เพิ่มและอัปเดตใหม่ล่าสุด (What's New)

- **🆕 ขยายลานหน้า Lobby และขยายด่าน Forest (`Stage_01`):**
  - เลื่อนโซนด่าน `RunwayValley` และ `runway` ขึ้นด้านหน้า `-52` Studs เพื่อไม่ให้ขอบผาและต้นไม้ทับรั้วหลังของ `Pen_01` / `Pen_07`
  - ขยายด่าน **Stage 01 — Forest** เป็น **`164 × 242` Studs** (`X: -81.5 .. +82.5`, `Z: -188.5 .. -430.5`) ลบทางเดินดินกลางด่านออก เปลี่ยนเป็นทุ่งหญ้าเปิดโล่งพร้อมหินทางเดินธรรมชาติ
  - ขยาย **คอกรังไม้ซ้อน (`ForestBossEnclosure`)** รัศมี `40` Studs, **วงกิ่งไม้ล้อมบอส (`BossGuardRing`)** ศูนย์กลาง `(0.5, 0, -309.5)` และจัดวาง **รังไข่ 6 จุด (`EggSpawnSites`)** สมมาตรรอบวง 360°
- **🆕 อัปเกรดซุ้มประตูและฉากธรรมชาติใน `Workspace.Map/ForestDecor` (`1,679` Descendants):**
  - **`ForestArchway` & `LobbyFrontPlaza`:** ประตูทางเข้าป่าขนาดใหญ่หน้า Lobby เสาก่อหิน+เสาไม้คาดเหล็ก หลังคา 2 ชั้น ป้าย `FOREST • STAGE 01` โคมไฟ 4 ดวง และลานวงกลมหน้าประตู
  - **`ForestLivingWorld`:** สระน้ำหินซ้อนพร้อมตาน้ำไหล (`CrystalForestPond`), **ประตูซุ้มหินรูนโบราณ (`AncientEmeraldShrine`)** พร้อมคริสตัลมรกตลอยหมุน, ต้นโอ๊ก/สน `16` ต้น (`ForestGroves`), ขอนไม้เห็ด-เสาโคมไฟ-พุ่มเบอร์รี่-ดอกไม้ (`ForestDetails`) และเอฟเฟกต์ใบไม้ร่วง/ผีเสื้อ (`ForestAmbienceVFX`)
- **🆕 ระบบบรรยากาศโลกและท้องฟ้า (`Lighting` + `Workspace.Map/SkyClouds` + `WorldAmbience`):**
  - บันทึกค่าแสงช่วงบ่ายสีทองอบอุ่นลง `Lighting` พร้อม **`WorldColorCorrection` (`ColorCorrectionEffect`)** และปรับ `Bloom` / `Atmosphere` / `SunRays` / `DepthOfField`
  - เพิ่ม **`Workspace.Map/SkyClouds` (`378` Descendants):** ก้อนเมฆปุยกลมฟู 3D 20 ก้อนกระจายทั่วแมพ (ตั้งค่า `ModelStreamingMode = Persistent`)
  - เพิ่มสคริปต์ถาวร **`StarterPlayerScripts/UI/WorldAmbience` (`LocalScript`):** ควบคุมเมฆลอยตามลม, เปลี่ยนโทนแสง Lobby ↔ Forest อัตโนมัติ, ละอองแสง, ลำแสงอาทิตย์, ผีเสื้อ 3D 8 ตัว, นกบินบนฟ้า 5 ตัว, สะเก็ดไฟคบเพลิง และแอนิเมชันคริสตัลศาลารูน
- **🆕 ระบบสัตว์และไข่ด่าน Forest (`ForestPetBuilders`, `ModelFactory`, `WorldVisuals`, `HatchShow`):**
  - ปั้นโมเดล Stud-Voxel ใหม่ครบทั้ง **10 ตัว** (รวม `BabyDragon` และ `Phoenix` 2 ขาลอยเหนือพื้นพร้อมปีก 2 ท่อน) + **บอส `ForestGolem`** (ข้อต่อ 11 ชิ้น) + **ไข่ 4 แบบ** (`MeadowEgg`, `FrostwoodEgg`, `DragonEgg`, `PhoenixEgg`) พร้อมรองรับ `EggType` และไข่หลายใบพร้อมกัน

---

## ภาพรวมสถาปัตยกรรมระบบ (System Architecture)

```mermaid
flowchart LR
    subgraph Client ["Client (StarterPlayerScripts + StarterGui)"]
        SC["StudController (LocalScript)"]
        WA["WorldAmbience (LocalScript) 🆕"]
        HUD["EggRidersHUD (ScreenGui)"]
        SC --> HUD
    end

    subgraph RS ["ReplicatedStorage"]
        SHARED["Shared/ (NetworkNames, BossPath, EggWeight, TrainingPlacement)"]
        UIMOD["Modules/UI/ (ModelFactory, ForestPetBuilders, WorldVisuals, NetworkAdapter, Stud/, FX, Sfx)"]
        SC --> UIMOD
        UIMOD --> SHARED
    end

    subgraph World ["Workspace & Lighting"]
        MAP["Map/ (ForestDecor, SkyClouds 🆕)"]
        LIGHT["Lighting (+ WorldColorCorrection 🆕)"]
        WA --> MAP
        WA --> LIGHT
    end

    subgraph Server ["ServerScriptService/CoreSystems"]
        BOOT["Bootstrap (Script)"] --> HOST["Network/Host"]
        HOST --> GUARD["Network/Guard"]
        HOST --> P1["Services/Phase1"]
        P1 --> PETS["Services/Pets"]
        P1 --> CHARMS["Services/Charms"]
        P1 --> CFG["Data/Phase1Config"]
        HOST --> ADMIN["Services/Admin"]
    end

    UIMOD <--> |"Remotes + Snapshot"| HOST
    P1 --> SHARED
```

---

## 1. `Workspace` & `Lighting` (โลก 3D, แผนที่, เมฆ และแสง)

### 1.1 `Workspace`

| ชื่อ Component | ประเภท | Descendants | หน้าที่และรายละเอียด |
| :--- | :--- | :---: | :--- |
| **`HollowLobby`** | `Model` | 3,169 | โซน Safe Zone / ล็อบบี้หลักของเกม:<br>• `VillageGreen`: ลานกลางหมู่บ้าน จุดเกิด `LobbySpawn` (`SpawnLocation`) และลานวงกลม `SpawnCircle`<br>• `Paddocks`: คอกฟาร์มส่วนตัวผู้เล่น 7 หลัง (`Pen_01`–`Pen_07`) มีรั้ว, `Entrance`, `Pasture` และ `NestSite`<br>• `Garden` & `StudHills`: ต้นไม้ ดอกไม้ และเนินเขาหิน Stud รอบล็อบบี้ |
| **`RunwayValley`** | `Model` | 3,782 | เส้นทางผจญภัยและลานประลอง 7 ด่าน (เลื่อนขึ้นหน้า `-52Z` เปิดลาน Lobby กว้างขึ้น):<br>• `Approach`: ถนนทางเชื่อมหน้า Lobby ขยายกว้าง `26` Studs เชื่อมถึง `Z = -189`<br>• `Stages`: ลานประลอง 7 ด่าน (`Stage_01` ศูนย์กลางอยู่ที่ `(0.5, 0.0, -309.5)`)<br>• `BossGates`: โครงประตูหินกั้นระหว่างด่าน (`Gate_01` อยู่ที่ `GateZ = -418`, `Gate_02` อยู่ที่ `GateZ = -580`)<br>• `Garden` & `StudHills`: ฉากหุบเขาและต้นไม้สองข้างทาง |
| **`Map/ForestDecor`** 🆕 | `Model` | 1,679 | พร็อพและโครงสร้างด่าน **Stage 01 — Forest (`164 × 242` Studs)**:<br>• `ForestWideMeadowFloor` (4): ปีกพื้นหญ้าซ้าย-ขวาเสมอกับ `runway` (`TopY = 0.023`)<br>• `ForestArchway` (154): ซุ้มประตูทางเข้าป่าขนาดใหญ่หน้า Lobby (`Z = -188.5`) พร้อมป้าย `FOREST • STAGE 01` และ `LobbyFrontPlaza` ลานโค้งหน้าประตู<br>• `ForestBossEnclosure` (225): คอกรังไม้ซ้อนขนาดใหญ่รัศมี `40` Studs, กระถางคบเพลิงคู่ และวงล้อมบอส `BossGuardRing` รัศมี `12` Studs<br>• `EggSpawnSites` (150): รังวางไข่ถักกิ่งไม้ **6 จุด (`EggSite_01`–`EggSite_06`)** มี Attribute `SlotIndex` และ `CenterPos` ให้ Server อ่านได้<br>• `ForestLivingWorld` (1,056): สระน้ำหินซ้อนพร้อมตาน้ำไหล (`CrystalForestPond`), ซุ้มประตูหินรูนเรืองแสง (`AncientEmeraldShrine`), ต้นไม้ `16` ต้น (`ForestGroves`) และขอนไม้เห็ด/โคมไฟ/ดอกไม้/พุ่มเบอร์รี่ (`ForestDetails`)<br>• `ForestAmbienceVFX` (14): โซนปล่อยใบไม้ร่วง 3 โซน และผีเสื้อ/หิ่งห้อย 4 โซน |
| **`Map/SkyClouds`** 🆕 | `Folder` | 378 | ก้อนเมฆปุยกลมฟู 3D สไตล์การ์ตูน **20 ก้อน (`FluffyCloud_01`–`20`)** กระจายทั่วท้องฟ้าทั้งแมพ ตั้งค่า `ModelStreamingMode = Persistent` เพื่อไม่ให้หายเมื่ออยู่ไกล |
| **`runway`** | `Part` | 0 | แผ่นพื้นทางเดินหลักเชื่อมต่อด่าน (`Pos = (0.5, -0.5, -795.5)`, `Size = (108, 1, 1214)`) |

### 1.2 `Lighting` 🆕

| ชื่อ Component | ประเภท | ค่าสำคัญและการทำงาน |
| :--- | :--- | :--- |
| **`Lighting` (Properties)** | Service | `ClockTime = 15.55`, `Brightness = 2.85`, `ExposureCompensation = 0.06`, `ShadowSoftness = 0.34` ให้แสงแดดช่วงบ่ายอบอุ่นและเงาเฉียงมีมิติ |
| **`WorldColorCorrection`** 🆕 | `ColorCorrectionEffect` | เพิ่มความอิ่มสีและความคมชัดสดใส (`Contrast = 0.09`, `Saturation = 0.20`, `TintColor` โทนอุ่น) |
| **`Atmosphere` / `Sky` / `SunRays` / `Bloom` / `DepthOfField`** | Lighting Effects | ปรับ `Bloom` (`Threshold = 1.48`, `Intensity = 0.26`) ให้ไม่จ้าแสบตา, `SunRays` อุ่นๆ และ `DepthOfField` เบลอระยะไกลเบาๆ |

> [!NOTE]
> **โฟลเดอร์ฝั่ง Client ที่สร้างอัตโนมัติตอนเล่น (Runtime Client Folders):**
> - `Workspace.EggRidersClientVisuals` — เก็บโมเดล 3D ฝั่ง Client ทั้งหมด (บอส, รัง/ไข่ 4 แบบ, บ้าน Lv.1–4, หุ่นฝึก, สัตว์ขี่/เดินเล่น/อุ้ม, ประตูบอส) แยกผ่าน `VisibilityLayers`
> - `Workspace.EggRidersAmbienceFX` 🆕 — สร้างโดย `WorldAmbience` เก็บละอองแสง, กลีบดอกไม้, ลำแสง God-Ray 4 จุด, ผีเสื้อ 3D 8 ตัว, นก 5 ตัว และสะเก็ดไฟคบเพลิง
> - `Workspace.EggRidersFX` — เก็บเอฟเฟกต์ต่อสู้ชั่วคราว (รอยกรงเล็บ, คลื่นกระแทก, ตัวเลขดาเมจ/XP, เศษฟาง)

---

## 2. `ReplicatedStorage` (ModuleScripts กลาง & ฝั่ง Client/UI)

### 2.1 `ReplicatedStorage/Shared/` (โมดูลกลางใช้ร่วมกัน Server ↔ Client)

| ชื่อไฟล์ | ประเภท | ขนาด | การทำงานโดยย่อ |
| :--- | :--- | :---: | :--- |
| **`NetworkNames`** | `ModuleScript` | 7,380 B | ไฟล์สัญญากลาง (v0.9.0) กำหนดชื่อ `RemoteEvent` / `RemoteFunction` ใน `ReplicatedStorage/Shared/Remotes` และนิยาม Type โครงสร้าง `Snapshot`, `Pet`, `Boss`, `Egg`, `Nest` *(รอ GPT เพิ่ม `EggType: string?`)* |
| **`BossPath`** | `ModuleScript` | 516 B | คำนวณตำแหน่งบอสที่กำลังเดินแบบเส้นตรง (`BossPath.at(boss, now)`) ให้ Server กับ Client ซิงก์ตรงกัน |
| **`TrainingPlacement`** | `ModuleScript` | 1,497 B | คำนวณพิกัดวางหุ่นฝึกซ้อม (`dummyPos`), ทิศหน้าบ้าน (`outward`) และจุดยืนขี่สัตว์ตีหุ่น (`riderSpot`) หน้าบ้าน `Pen_01`–`Pen_07` |
| **`EggWeight`** | `ModuleScript` | 1,057 B | สูตรสุ่มน้ำหนักไข่ (kg), ตัวคูณขนาดโมเดล (`scale`) และโบนัสน้ำหนัก (`multiplier`) |

### 2.2 `ReplicatedStorage/Modules/UI/` (โมดูลระบบภาพ 3D, แอนิเมชัน, เสียง และเน็ตเวิร์กฝั่ง Client)

| ชื่อไฟล์ | ประเภท | ขนาด | การทำงานโดยย่อ |
| :--- | :--- | :---: | :--- |
| **`NetworkAdapter`** | `ModuleScript` | 9,332 B | ตัวกลางรับ-ส่งข้อมูลกับ Server ผ่าน `NetworkNames` (สร้าง `requestId`, คุม `Revision`, Retry และ Mock Mode สำรอง) |
| **`WorldVisuals`** 🆕 | `ModuleScript` | 57,882 B | เรนเดอร์โลก 3D ฝั่ง Client ตาม Snapshot: บอส `ForestGolem` (พร้อม AI เดินไล่และทุบโจมตี), ไข่บนลาน/หลัง/รัง (ผูกตาม `egg.Id` รองรับไข่ **6 ใบพร้อมกัน** และสลับโมเดลตาม `EggType`), สัตว์ขี่, สัตว์เดินเล่นในฟาร์ม, สัตว์ที่อุ้ม, หุ่นฝึก 7 หลัง และกล้องฝึกซ้อม |
| **`ModelFactory`** 🆕 | `ModuleScript` | 61,187 B | โรงงานโมเดล 3D และแอนิเมชัน: เชื่อมต่อสัตว์เลี้ยง 10 ตัวจาก `ForestPetBuilders`, บอส **Forest Golem** (ข้อต่อ 11 ชิ้น), แอนิเมชันเดิน/วิ่ง/โจมตี/บิน 2 ท่อน (`SampleFlightLift` + `AnimateRig`), สีกลายพันธุ์ (`Mutate`), ไข่ Forest 4 แบบ (`BuildVoxelEgg`, `EGG_META`, `InferEggType`) และหุ่นฝึก |
| **`ForestPetBuilders`** 🆕 | `ModuleScript` | 55,873 B | สร้างโมเดลสัตว์เลี้ยงด่าน Forest สไตล์ Stud-Voxel แยกโครงสร้างเฉพาะสายพันธุ์ครบ **10 ตัว** (`Puppy`, `Cat`, `Bunny`, `Fox`, `Wolf`, `Bear`, `GoldenLion`, `FrostWolf`, `BabyDragon`, `Phoenix` 2 ขาแท้ พร้อมปีก 2 ท่อนลอยเหนือพื้น) |
| **`RiderPose`** 🆕 | `ModuleScript` | 6,710 B | จัดท่าตัวละครตอนขี่สัตว์ (ซิงก์จังหวะกระโดด/บิน `SampleFlightLift` ของสัตว์ปีกให้คนขี่ลอยตามพอดี) และท่าอุ้มสัตว์เหนือหัว |
| **`StageGates`** 🆕 | `ModuleScript` | 6,909 B | สร้างประตูบอสกั้นระหว่างด่านแยกตามผู้เล่น โดย **อ่านค่า `GateZ` จาก Attribute ใน `RunwayValley.BossGates` แบบไดนามิก** (อัปเดตตามตำแหน่ง `Gate_01 = -418`, `Gate_02 = -580`) |
| **`ZoneBanner`** 🆕 | `ModuleScript` | 8,227 B | ตรวจจับพิกัดแกน Z และแสดงป้ายชื่อเขต (`Forest 🌲`) ครั้งเดียวต่อรอบ อัปเดตเขตใหม่เป็น `SAFE_ZONE_Z = -188.5`, Forest `-188.5 .. -430.5` |
| **`HouseVisuals`** | `ModuleScript` | 18,362 B | สร้าง/อัปเกรดบ้านส่วนตัว (`Lv.1–4`) พร้อมเปลี่ยนธีมสีรั้ว/ประตูคอกและเล่นเอฟเฟกต์อัปเกรด |
| **`FieldNest`** | `ModuleScript` | 3,262 B | สร้างโมเดลรังไม้สานบนลานบอส (ใช้เป็น Fallback หรือด่าน 2+) |
| **`EggLooks`** | `ModuleScript` | 15,700 B | โมดูลสร้างเปลือกไข่ลายตามสายพันธุ์และรังประดับฝั่ง Client |
| **`DummyStyles`** | `ModuleScript` | 2,289 B | เปลี่ยนธีมสีและวัสดุของหุ่นฝึกซ้อมหน้าบ้านตามเลเวล (`Lv.1–5`) |
| **`AttackFX`** | `ModuleScript` | 9,823 B | เอฟเฟกต์การต่อสู้ (รอยกรงเล็บ, คลื่นกระแทก, ประกายไฟ, ตัวเลขดาเมจ/XP/เงิน, ควันปุย, จอแดง, สั่นกล้อง) |
| **`BiteFX`** | `ModuleScript` | 3,365 B | เอฟเฟกต์คมเขี้ยว/ประกายแสงที่ปากสัตว์ขี่ตอนโจมตี |
| **`CharmDrop`** | `ModuleScript` | 4,445 B | แอนิเมชัน Lucky Charm เด้งจากบอสที่ตายแล้วพุ่งเข้าตัวผู้เล่น |
| **`TrainRing`** | `ModuleScript` | 3,471 B | วงแหวนเรืองแสงบนพื้นข้างหุ่นฝึกหน้าบ้าน |
| **`PlaceGuide`** | `ModuleScript` | 3,679 B | ลูกศร + เส้นทาง + Prompt กด `E` ตอนถือไข่ และวงกลมเขียว/แดงใต้เมาส์ตอนวางสัตว์ในฟาร์ม |
| **`AdminPanel`** | `ModuleScript` | 8,713 B | ลิ้นชัก Dev Tools ด้านขวาจอ (เฉพาะ `IsAdmin`, เปิด/ปิดด้วย `F2` หรือปุ่ม `ADMIN`) |
| **`VisibilityLayers`** | `ModuleScript` | 1,082 B | จัดกลุ่มโฟลเดอร์ (`OwnPets`, `OtherPets`, `OtherEggs`) สำหรับซ่อน/แสดงในหน้า Settings |
| **`UITheme`** | `ModuleScript` | 6,155 B | ชุดสีหลัก, ฟอนต์, ตัวจัดรูปแบบตัวเลข/เวลา, Spritesheet และ Helper ตกแต่งกรอบ |
| **`Sfx`** | `ModuleScript` | 3,617 B | ตัวจัดการเสียง Audio API แบบ Pool พร้อมปรับ `MusicVolume` / `EffectsVolume` |
| **`Assets/`** | `Folder` | 0 | โฟลเดอร์ว่างสำหรับวาง Model Template เสริม |

### 2.3 `ReplicatedStorage/Modules/UI/Stud/` (ชุดไลบรารีสร้าง Stud UI)

| ชื่อไฟล์ | ประเภท | หน้าที่โดยย่อ |
| :--- | :--- | :--- |
| **`KitSkins`** | `ModuleScript` | นิยามธีมสี, ฟอนต์ (`FredokaOne`, `BuilderSans`), ขอบมน และเอฟเฟกต์ปุ่มสไตล์ Stud |
| **`KitUI`** | `ModuleScript` | Helper สร้าง Instance UI, `UIStroke`, `UIGradient`, ลาย Stud และ Animation Tween |
| **`Draw`** 🆕 | `ModuleScript` | วาดคอมโพเนนต์ UI หลัก (`tile`, `button`, `text`, `bar`, `image`, `icon`) และรองรับ 3D `ViewportFrame` ทั้ง `"Pet:..."` และ **`"Egg:<EggType>"`** สำหรับไข่ 4 แบบ |
| **`Symbols`** | `ModuleScript` | วาดไอคอนเวกเตอร์และลายปุ่ม Stud แบบ Procedural |
| **`HatchShow`** 🆕 | `ModuleScript` | แอนิเมชันฟักไข่เต็มจอ (รองรับเปลือกไข่ 4 ชนิดตาม `EggType` + ระบบถอดรหัส `ModelFactory.InferEggType`, ตัวเลข Odds, ระเบิดเปลือกไข่, ปุ่ม `SKIP`) |
| **`CollectionPanels`** | `ModuleScript` | สร้างหน้าต่าง **Index** (สมุดสะสมสัตว์แยกด่าน + Claim รางวัล) และ **Inventory** (`Eggs` / `Charms`) |
| **`SettingsPanel`** | `ModuleScript` | สร้างหน้าต่างตั้งค่า (สไลเดอร์ `Music`/`SFX` และสวิตช์ `OtherPets`/`OwnPets`/`OtherEggs`) |

---

## 3. `ServerScriptService` (Server Script และ CoreSystems — ฝั่ง GPT)

| ตำแหน่งไฟล์ | ประเภท | ขนาด | การทำงานโดยย่อ |
| :--- | :--- | :---: | :--- |
| **`CoreSystems/Bootstrap`** | `Script` *(Enabled)* | 111 B | **จุดเริ่มต้นฝั่ง Server เพียงตัวเดียว** เรียก `Network/Host.start()` |
| **`CoreSystems/Data/Phase1Config`** | `ModuleScript` | 1,488 B | ตั้งค่าบาลานซ์เกม: `MaxPlayers = 7`, สเตตัสบอส, เกณฑ์อาหาร/ปลดล็อก, ราคาขาย และ `DevUsers` |
| **`CoreSystems/Network/Host`** | `ModuleScript` | 10,680 B | สร้าง `Remotes`, อ่านพิกัดคอก/ด่าน (`readMap()`), จัดสรรคอก, คุม Anti-Teleport และส่ง `Snapshot` |
| **`CoreSystems/Network/Guard`** | `ModuleScript` | 2,105 B | ตรวจสอบชนิด/จำนวนอาร์กิวเมนต์ของ Remote และป้องกันการส่งคำขอถี่เกินไป |
| **`CoreSystems/Services/Phase1`** | `ModuleScript` | 27,981 B | **สมองหลัก Gameplay ฝั่ง Server:** บอส, PvP ตีผู้ถือไข่, เก็บ/วาง/ฟักไข่, เทรนนิ่งหุ่น, ให้อาหาร, อัปเกรดบ้าน/หุ่น, วางสัตว์ในคอกและรายได้/วินาที *(รออัปเดตไข่ 6 รัง & `EggType`)* |
| **`CoreSystems/Services/Pets`** | `ModuleScript` | 7,253 B | จัดการข้อมูลสัตว์เลี้ยง, Pool สายพันธุ์, Mutation, ราคาขาย (`Pets.price`), `PetIndex` และอัปเลเวล *(รออัปเดตเรท Mutation ใหม่ + ตัวคูณ HP/DMG + Pool ไข่ 4 แบบ)* |
| **`CoreSystems/Services/Charms`** | `ModuleScript` | 1,651 B | ระบบ Lucky Charms 5 ระดับ (`Common +5%` ถึง `Legendary +60%`) |
| **`CoreSystems/Services/Admin`** | `ModuleScript` | 5,696 B | คำสั่ง Admin Panel ฝั่ง Server (ตรวจ `Config.DevUsers` ซ้ำทุกคำสั่ง) |
| **`CoreSystems/Tests/Phase1Tests`** | `ModuleScript` | 32,339 B | ชุด Automated Unit Tests ฝั่ง Server สำหรับ Logic เกมทั้งหมด |

---

## 4. `StarterPlayer/StarterPlayerScripts` และ `StarterGui`

| ตำแหน่งไฟล์ | ประเภท | ขนาด | สถานะ | การทำงานโดยย่อ |
| :--- | :--- | :---: | :---: | :--- |
| **`StarterPlayerScripts/UI/StudController`** | `LocalScript` | 48,447 B | **ใช้งานหลัก (`Enabled`)** | ตัวควบคุม Client & UI หลัก: สร้าง Stud HUD ลงใน `EggRidersHUD`, จัดสเกล PC/มือถือ, คีย์ลัด (`R`, `G`, `1–9`, คลิกซ้ายตี), เปิด-ปิด Modal ทั้งหมด, เชื่อม `WorldVisuals` + `ZoneBanner` + `AdminPanel` |
| **`StarterPlayerScripts/UI/WorldAmbience`** 🆕 | `LocalScript` | 18,796 B | **ใช้งานหลัก (`Enabled`)** | ตัวควบคุมบรรยากาศและเอฟเฟกต์โลก (รองรับ `StreamingEnabled` 100%): ขยับเมฆ `SkyClouds` ลอยตามลม, เกลี่ยแสง Lobby ↔ Forest (`Z = -188.5`), ละอองแสงและกลีบดอกไม้รอบผู้เล่น, ลำแสง God-Ray 4 จุด, ผีเสื้อ 3D 8 ตัว, นกบินบนฟ้า 5 ตัว, สะเก็ดไฟคบเพลิง และแอนิเมชันคริสตัลศาลารูน |
| **`StarterPlayerScripts/UI/EggRidersUIController`** | `LocalScript` | 46,280 B | รุ่นเก่า (Legacy) | ตัวควบคุม UI รุ่นแรก (ถูกแทนที่ด้วย `StudController`) |
| **`StarterGui/EggRidersHUD`** | `ScreenGui` | — | โครงหลัก | `ScreenGui` หลัก (`ResetOnSpawn = false`, `CoreUISafeInsets`) ที่ `StudController` สร้าง HUD เข้าไปตอนเริ่มเกม |

---

## 5. `ServerStorage` (คลังสำรองข้อมูลและฉากเวอร์ชันเก่า)

เก็บ Snapshot Backup ก่อนการอัปเดตใหญ่ (ไม่ถูกรันในเกมหลัก):
- **สคริปต์+ฉาก:** `BeforeBossAIUpdate` (15), `BeforeStage2Update` (14)
- **ฉากเวอร์ชันเก่า:** `BeforeWidening` (5,577), `BeforeLongTrail` (2,326), `BeforeRunway` (329), `ValleyLightingBackup` (4), `LegacyValley` (4,694), `EggRiders_PreFantasy` (2,736), `ArchivedEggRiders` (8,964)

---

## 6. หน้าตา UI และรายละเอียด UI Components ทั้งหมด

### 6.1 สไตล์และอัตลักษณ์ภาพรวม
- **ธีม:** **Roblox Stud Toy-Tile / Glossy Simulator UI** — ปุ่มและการ์ดทรงบล็อกขอบมน มีขอบดำหนา (`UIStroke`), ขอบนูนล่าง (Bevel Lip), แอนิเมชันยุบ-ขยายเวลา Hover/Click และลาย Stud
- **ฟอนต์และไอคอน:** หัวข้อใช้ `FredokaOne`, ข้อความใช้ `BuilderSans Heavy` ผสมไอคอน 3D Glossy กับ **3D `ViewportFrame`** (แสดงสัตว์เลี้ยงพร้อมสี Mutation และไข่ 4 แบบ)
- **Responsive PC + Mobile:** จัดกลุ่ม HUD ปรับขนาดอัตโนมัติผ่าน `UIScale` ตาม `ViewportSize` และเว้นระยะปุ่มระบบผ่าน `CoreUISafeInsets`

### 6.2 องค์ประกอบบนหน้าจอหลัก (Main HUD — 6 โซน)

```text
+-------------------------------------------------------------------------+
| [💰 Coins +$/s ]            STAGE 01 • 120 studs              [ ADMIN ] |
| [🍖 Food][🔮Luck]          [===== Boss HP =====]                        |
|                             Reach arena to fight                        |
|                                                                         |
| [🐾Pets ][🥚Inv ]                                                       |
| [🏠Home ][🏆Idx ]               (Toast / Zone Banner)                   |
| [ ⚙ Settings    ]                                                       |
|                                                                         |
|                                  [ HATCH! (1) ]             [ Pick up ] |
| [3D Pet | Name Lv.1 ]                                       [ Hold [G]] |
| [SPD    | HP / XP   ]      [1][2][3][4][5] Hotbar           [ Ride [R]] |
+-------------------------------------------------------------------------+
```

| โซน | Component | รายละเอียด |
| :--- | :--- | :--- |
| **ซ้ายบน** | `Resources` | แถบ **Wallet** (เงิน + `+$X/s`), **Food** (น่องเนื้อ), **Luck** (ลูกแก้ว `+X%` กดเปิด Charms) |
| **กลางซ้าย** | `Menu` | กริด 2×2 (**Pets**, **Inventory**, **Home**, **Index**) + ปุ่มยาว **Settings** สีแดง |
| **กลางบน** | `Objective` | ระยะด่าน (`STAGE 01 • X studs`), หลอดเลือดบอส / หลอด Training XP, `Toast` แจ้งเตือน และตัวเลข `+XP` |
| **ล่างซ้าย** | `Companion (PetCard)` | ภาพ 3D สัตว์ที่ใช้งาน, ความเร็ว (`SPD`), ชื่อ + Mutation + เลเวล, หลอด `HP` / `XP` |
| **กลางล่าง** | `CarryHotbar` + `HATCH!` | ช่องถือสัตว์สูงสุด 9 ช่อง (`1–9`) พร้อมภาพ 3D และ `$X/s` + ปุ่มทอง `HATCH! (N)` เมื่อไข่พร้อมฟัก |
| **ล่างขวา** | `Actions` | ปุ่มขนาดใหญ่กดง่ายบนมือถือ: `Ride/Dismount [R]`, `Attack`, `Hold [G]`, `Pick up` |

### 6.3 หน้าต่าง Modal, Overlay และ 3D World UI (8 หน้าต่าง + 4 World UI)
- **Modal / Overlay:** `My Animals` (Pick up / Place / Sell / Equip Best), `Inventory` (`Eggs` / `Charms`), `Index` (สมุดสะสมแยกด่าน + Claim รางวัล), `Home` (อัปเกรด House Lv.1–4 & Dummy Lv.1–5), `HatchShow` + `Hatch` Modal (แอนิเมชันฟักไข่ 4 แบบ + สรุปผล), `Settings` (สไลเดอร์ Music/SFX + สวิตช์ซ่อน/แสดงสัตว์และไข่), `ZoneBanner` (`Forest 🌲`), `AdminPanel` (เฉพาะ `IsAdmin`)
- **3D World UI:** ป้ายเลือดบอส (`Forest Golem`), ป้ายชื่อไข่+น้ำหนัก+เวลาฟักตามสีไข่, ป้ายชื่อบ้าน (`Lv.1–4`), `ProximityPrompt` กด `E`, วงแหวนฝึก (`TrainRing`), ลูกศรนำทาง (`PlaceGuide`) และตัวเลขลอย (`AttackFX.number`)
