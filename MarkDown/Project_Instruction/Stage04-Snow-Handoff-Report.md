# Egg Riders — Stage 04: Snow (`Nordic Viking Outpost & Aurora Twilight`) Master Specification & ChatGPT Handoff Report

> **เวอร์ชันเอกสาร:** v2.0 (Detailed Engineering & Art Spec)  
> **สาขา Git ปัจจุบัน:** `dev` (`20da3dd`) และ `stage/stage4` (`20da3dd`) ซิงก์ตรงกันแล้ว  
> **Roblox Studio Place:** `Egg Rider(beta)` — บันทึกแมพเบื้องต้นไว้แล้วที่ **Version 37**  
> **Canva Catalog (16 หน้า `Stage 1–4`):** https://www.canva.com/d/9CPuPHRjUn48-uw (หน้า 13–16 = Stage 4 Snow)

---

## 0. รูปภาพ Reference ทั้ง 5 ภาพ (อยู่ในโฟลเดอร์ `Stage04_References/`)

ส่งไฟล์ `.md` นี้พร้อมรูปทั้ง 5 ไฟล์ใน `MarkDown/Project_Instruction/Stage04_References/` ให้ ChatGPT เพื่อใช้อ้างอิงแบบ 100% ตรงกัน:

| ลำดับ | ไฟล์ภาพ Reference | ใช้สำหรับอ้างอิงส่วนใด |
|---|---|---|
| **1** | `Stage04_References/01_Stage04_Map_Prototype.jpg` | ภาพรวมหุบเขาด่าน 4, สัดส่วน, การจัดวางโซน, บรรยากาศแสงเหนือและไฟอุ่น |
| **2** | `Stage04_References/02_Stage04_Viking_Gate.jpg` | **ประตูทางเข้า `Gate_03` (`SNOW • STAGE 04 • FROST PEAKS`)** — ป้อมหอคอยไม้เก่าไวกิ้ง, หลังคาจั่วหิมะ, หัวจั่วมังกร, สะพานไม้, ตราขวาน–โล่ไขว้, รั้วท่อนซุงปีกข้าง |
| **3** | `Stage04_References/03_Stage04_Hero_Objects_4pcs.jpg` | แผ่นรวม Hero Objects 4 ชิ้นหลัก (กระท่อมไม้, เต็นท์+กองไฟ, ซากเรือไวกิ้ง, เลื่อน+ถัง+เสาตะเกียง) |
| **4** | `Stage04_References/04_Stage04_Two_Viking_Houses.jpg` | **บ้านไวกิ้ง 2 แบบในแมพ** — หลังที่ 1 กระท่อมตรงเรฟ (ซ้าย) และหลังที่ 2 ทรงสูงคล้ายหอนาฬิกา (ขวา) |
| **5** | `Stage04_References/05_Stage04_Boss_Clean_Frost_Yeti.jpg` | **บอส Clean Frost Yeti (3 มุมมอง หน้า / ข้าง / หลัง)** — คลีน 100% ไม่มีอาวุธ ไม่มีเกราะ ไม่มีเครื่องประดับ พร้อมโครงข้อต่อ Motor6D |

![01 Map Prototype](Stage04_References/01_Stage04_Map_Prototype.jpg)
![02 Viking Gate](Stage04_References/02_Stage04_Viking_Gate.jpg)
![03 Hero Objects 4pcs](Stage04_References/03_Stage04_Hero_Objects_4pcs.jpg)
![04 Two Viking Houses](Stage04_References/04_Stage04_Two_Viking_Houses.jpg)
![05 Boss Clean Frost Yeti](Stage04_References/05_Stage04_Boss_Clean_Frost_Yeti.jpg)

---

## 1. กฎเหล็กด้านสถาปัตยกรรม, Git & Art Direction

### 1.1 กฎ Git & Rojo (ห้ามละเมิด)
- โครงสร้าง Rojo ใน `default.project.json`:
  - `src/shared` → `ReplicatedStorage.Shared`
  - `src/server` → `ServerScriptService.CoreSystems`
  - `src/replicated` → `ReplicatedStorage.Modules`
  - `src/client` → `StarterPlayer.StarterPlayerScripts.UI`
  - `Packages/TopbarPlus/src` → `ReplicatedStorage.Icon`
- ทำโค้ดด่าน 4 บนสาขา **`stage/stage4`** (ซึ่งอัปเดตตรงกับ `dev` `20da3dd` แล้ว มี Stage 1 Forest, Stage 2 Desert `DesertAnubis` + ไข่ 6 รัง + `TopbarPlus`, และ Stage 3 Jungle lighting ครบ)
- **ห้ามแก้หรือลบ** ระบบ/แมพของ Stage 1–3 (`ForestDecor`, `DesertDecor`, `JungleDecor`, `Gate_01`, `Gate_02`, `DesertAnubis`, `Stage2.luau`)
- กฎ `StageBuilder.luau`: ด่านใหม่จำกัด **ไม่เกิน `6` สายพันธุ์ต่อด่าน** (`MAX_SPECIES_PER_STAGE = 6`)

### 1.2 กฎ Art Direction ด่าน 4 (ห้ามซ้ำด่าน 1–3 เด็ดขาด!)
- **ธีมหลัก:** หมู่บ้าน/ค่ายหน้าด่าน **ไวกิ้งไม้เก่ากลางหิมะ (`Nordic Viking Outpost`)** ใต้บรรยากาศ **พลบค่ำแสงเหนือ Aurora Borealis + หิมะโปรย**
- **รายการต้องห้าม (Forbidden Clichés):**
  - ❌ ห้ามมี **รูปปั้นสัตว์** (หมาป่า/สฟิงซ์/เสือ)
  - ❌ ห้ามมี **เสาโอเบลิสก์ / ศิลาจารึกหิน**
  - ❌ ห้ามมี **คบเพลิงเสาหิน** (ให้ใช้ตะเกียงเหล็กแขวนบนเสาไม้เก่าหรือกองไฟวงหินแทน)
  - ❌ ห้ามมี **น้ำตก / บ่อน้ำ / โอเอซิส**
  - ❌ ห้ามมี **แท่นไข่ตรงกลางคอกบอส** (ตรงกลางต้องเปิดโล่งให้บอส Frost Yeti เกิดและเดินไล่ล่า)
  - ❌ ห้ามมี **บ้านเกิน 2 หลัง** (ต้องมี **2 หลังเท่านั้น**: หลังที่ 1 กระท่อมมาตรฐานตรงเรฟ, หลังที่ 2 หอนาฬิกาไม้ไวกิ้งทรงสูง)
  - ❌ ห้ามใช้ **ทรงหอหินสี่เหลี่ยมจากด่าน Desert** มาทำประตู (ประตูต้องเป็น **หอคอยไม้เก่าไวกิ้งหลังคาจั่วหิมะ + รั้วท่อนซุงปลายแหลม**)
  - ❌ ห้ามใส่ **อาวุธ เกราะ มงกุฎ เข็มขัด รูน หรือคริสตัล** ให้บอส Frost Yeti (ต้องเป็นร่างเยติธรรมชาติคลีน 100%)

### 1.3 จานสีและวัสดุมาตรฐาน (`Roblox Stud-Voxel`)

| องค์ประกอบ | RGB Color3 | Material | TopSurface |
|---|---|---|---|
| หิมะหลัก (Snow Primary) | `(238, 245, 255)` / `(232, 242, 252)` | `Plastic` | `Studs` |
| หิมะเงา (Snow Shadow/Drift) | `(222, 236, 250)` | `Plastic` | `Studs` |
| หน้าผาหินชนวนนอร์ส (Nordic Slate) | `(72, 84, 102)` / `(64, 76, 94)` / `(82, 94, 112)` | `Plastic` | `Studs` |
| หินฐานบ้าน/ถนน (Cobblestone) | `(106, 114, 124)` / `(92, 104, 100)` / `(118, 130, 146)` | `Plastic` | `Studs` |
| ไม้เก่าเข้ม (Weathered Dark Timber) | `(74, 50, 34)` / `(60, 42, 30)` | `WoodPlanks` / `Wood` | `Smooth` |
| ไม้กลาง/ไม้สว่าง (Mid / Trim Wood) | `(100, 70, 46)` / `(126, 92, 60)` | `WoodPlanks` / `Wood` | `Smooth` |
| เหล็กหลอมไวกิ้ง (Forged Iron) | `(48, 54, 62)` | `Metal` | `Smooth` |
| ใบสนหิมะ (Frosted Pine) | `(30, 82, 62)` / `(22, 64, 50)` | `Plastic` | `Studs` |
| น้ำแข็งธารน้ำแข็ง / น้ำแข็งย้อย (Ice) | `(134, 214, 246)` (`Transparency = 0.22`) | `Ice` | `Smooth` |
| แสงไฟอุ่น (หน้าต่าง / ตะเกียง / กองไฟ) | `(255, 192, 86)` / `(255, 146, 36)` | `Neon` + `PointLight` | `Smooth` |
| ผ้าใบเต็นท์ไวกิ้ง (Striped Canvas) | น้ำเงิน `(48, 76, 118)` สลับ ครีม `(224, 214, 192)` | `Plastic` | `Studs` |
| โล่ไม้ไวกิ้ง (Painted Shields) | แดง `(168, 52, 46)`, น้ำเงิน `(48, 92, 148)`, เขียวน้ำทะเล `(54, 128, 124)`, ขอบทอง `(218, 178, 76)` | `Wood` / `Metal` | `Smooth` |

---

## 2. พิกัดจริงและโครงสร้างใน Roblox Studio (`Egg Rider(beta)` — Version 37)

### 2.1 สเกลและขอบเขตด่าน 4 (`RunwayValley`)
- **ช่วงแกน Z:** `Z = -1320.5 .. -1644.5` (ยาว **`324.0` studs** เท่าด่าน 3)
- **ช่วงแกน X:** พื้นหิมะ `X = -81.5 .. +82.5` (`164` studs) | หน้าผาและปีกประตู `X = -129.0 .. +130.0` (`259` studs)
- **จุดศูนย์กลางลานบอส:** `Vector3.new(0.5, 0, -1482.5)` | รัศมีวงคอกบอส `R = 34.0` studs
- **ประตูทางเข้า (`Gate_03`):** `Z = -1308.0` (ช่องทางลอด `X = -12..+13`, สูง `24.5` studs รองรับสัตว์ `MaxPetScale = 7`; คง `Gate_03.Cliff.WideGapSeal` 28 ชิ้นครบ ไม่มีช่องโหว่)
- **ประตูทางออก (`Gate_04`):** `Z = -1644.0` (ป้าย `STAGE 05 / COMING SOON` + พอร์ทัลฟ้า + หน้าผาปิดเต็ม `X = -129..+130`)

### 2.2 รายการโมเดลทั้งหมดที่ขึ้นโครงไว้แล้วใน `Workspace.Map.SnowDecor` (รวม `1,578` ชิ้น + ประตู 2 บาน `668` ชิ้น)

| Hierarchy Path | จำนวน Part | ขอบเขตจริง (Bounding Box) | สถานะปัจจุบัน & สิ่งที่ให้ ChatGPT เก็บรายละเอียดต่อ |
|---|---:|---|---|
| `RunwayValley.StudHills` (Stage 4) | 204 | `Z = -1318 .. -1655` | รีธีมเป็นหินชนวนนอร์ส + หน้าหิมะแล้ว — *Polish:* เติมแท่งน้ำแข็งย้อย (`Icicles`) และก้อนหิมะยื่นตามขอบผาชั้นล่าง–กลาง |
| `RunwayValley.BossGates.Gate_03` | 341 (`365` desc) | `X = [-129..130]`, `Z = [-1322..-1293]` | อัปเกรดเป็นหอคอยไม้เก่าไวกิ้ง 2 ข้าง + สะพานไม้ + ป้าย 2 ด้าน `SNOW / STAGE 04 • FROST PEAKS` + ตราขวาน–โล่ + รั้วท่อนซุงปีกข้าง — *Polish:* เพิ่มรายละเอียดหัวมังกรบนยอดจั่ว, เสริมคานไม้ค้ำระเบียง, วางพร็อพหน้าประตู (ถังโอ๊ค, ลังไม้, เลื่อนหิมะ, ตะเกียงข้างประตู) ให้เป๊ะตามรูป `02_Stage04_Viking_Gate.jpg` และเก็บความเนียนรอยต่อหน้าผาด้าน Stage 3 → Stage 4 |
| `RunwayValley.BossGates.Gate_04` | 280 (`303` desc) | `X = [-129..130]`, `Z ≈ -1644` | ป้อมไม้ไวกิ้ง `STAGE 05 / COMING SOON` + พอร์ทัลฟ้า + หน้าผาปิดเต็ม — *Polish:* ปรับลวดลายป้ายและเพิ่มความละเอียดให้เข้าชุดกับ `Gate_03` |
| `SnowDecor.SnowValleyFloor` | 307 | `X = [-81.5..82.5]`, `Y = [0..0.2]`, `Z = [-1644.8..-1313.5]` | พื้นหิมะ + เนินหิมะ 8 ผืน + ถนนหินปูสลับไม้กระดาน + ลานหินกลางคอกบอส — *Polish:* เพิ่มแผ่นหินแตกประปราย, ขอบหิมะซ้อนข้างถนนให้ดูมีมิติ (ระวังอย่าให้ขอบนูนสูงเกิน `0.25` studs จนสะดุดสัตว์ขี่) |
| `SnowDecor.SnowBossEnclosure` | 292 | `X = [-36.2..37.2]`, `Y = [0..11.6]`, `Z = [-1515.9..-1448.1]` | `BossGuardRing` (244 parts: รั้วท่อนซุง+โล่ไวกิ้ง+คานเหล็ก, เปิดปากทางเข้าหน้า–หลัง `|X| <= 11.5`) + `ArenaLanternPost_1..6` (6 เสาตะเกียงไฟอุ่น) — *Polish:* เพิ่มลายโล่ (กากบาท/เส้นแบ่งสี), โซ่แขวนตะเกียงละเอียด, กองหิมะพิงโคนรั้ว |
| `SnowDecor.EggSpawnSites` | 18 | 6 รัง (`EggSite_01..06`) | ครบทุก Attribute (`SlotIndex`, `CenterPos`, `SeatY = 0.72`) — **ห้ามเปลี่ยนชื่อ/Attribute!** *Polish:* แต่งขอบรังไม้-หิน-หิมะให้ละเอียดเหมือนรูป `01_Stage04_Map_Prototype.jpg` ได้โดยคง `SeatY = 0.72` และ `CenterPos` เดิมเป๊ะ |
| `SnowDecor.VikingHouses.VikingCabin_Standard` | 124 | `X = [-65.9..-38.1]`, `Y = [0..26.4]`, `Z = [-1567.6..-1524.4]` | **บ้านหลังที่ 1 (ตรงเรฟ)** — *Polish:* เพิ่มแผ่นมุงหลังคาซ้อนสลับสี/ความหนา, แต่งหัวจั่วมังกรแกะสลัก, เพิ่มบานพับเหล็กประตู, กองฟืนทรงกระบอกใต้ชายคา, หิมะพอกปล่องไฟ ให้ตรงรูป `04_Stage04_Two_Viking_Houses.jpg` (ซ้าย) |
| `SnowDecor.VikingHouses.VikingClockTowerHouse` | 224 | `X = [37.9..66.1]`, `Y = [0..50.4]`, `Z = [-1445.9..-1402.1]` | **บ้านหลังที่ 2 (หอนาฬิกาไม้ไวกิ้งทรงสูง)** — *Polish:* ขัดเกลาหน้าปัดนาฬิกา (กรอบเฟือง/เหล็ก, ตัวเลขรูน/ขีดโรมัน, เข็มสั้น–ยาวมีมิติ), เสริมราวระเบียงไม้หอนาฬิกา, หน้าต่างโค้ง/บานเกล็ดด้านข้างหอ และน้ำแข็งย้อยใต้ชายคา ให้ตรงรูป `04_Stage04_Two_Viking_Houses.jpg` (ขวา) *(ทำเข็มนาฬิกาหมุนช้า ๆ ฝั่ง Client ได้จะยิ่งสวยมาก!)* |
| `SnowDecor.FrozenVikingLongship` | 76 | `X = [-57.0..-32.3]`, `Y = [-0.8..19.9]`, `Z = [-1437.0..-1398.1]` | ซากเรือไวกิ้งเกยตื้นในแผ่นน้ำแข็ง — *Polish:* เก็บทรงกราบเรือโค้งและหัวมังกรแกะสลักให้คม, เพิ่มเชือกขึงเสากระโดง (Rope/Beam/thin parts), เพิ่มสีสันลวดลายบนโล่ข้างเรือ, ก้อนน้ำแข็งโปร่งแสงล้อมหัวเรือ ให้ตรงรูป `03_Stage04_Hero_Objects_4pcs.jpg` (ชิ้นที่ 3) |
| `SnowDecor.VikingExpeditionCamp` | 106 | `X = [32.2..61.7]`, `Y = [-0.5..10.9]`, `Z = [-1573.1..-1521.8]` | `ExpeditionTent_1..2` (เต็นท์ผ้าใบน้ำเงิน-ครีม 2 หลัง) + กองไฟวงหิน + ขอนไม้นั่ง + ลังไม้ — *Polish:* เพิ่มขอบขนสัตว์สีครีมตรงปากเต็นท์, เชือกสมอบกขึงข้างเต็นท์, ถังไม้โอ๊ค, ตะเกียงแขวนรายละเอียดสูง ให้ตรงรูป `03_Stage04_Hero_Objects_4pcs.jpg` (ชิ้นที่ 2) |
| `SnowDecor.VikingOutpostProps` | 32 | `OutpostSled_FrontRight` + `OutpostSled_RearLeft` | เลื่อนหิมะ+ถัง+ลัง+เสาตะเกียง+ป้ายไม้ 2 ชุด — *Polish:* เพิ่มสายรัดถัง/ลัง, ขอบเหล็กบนถังโอ๊ค, หัวลูกศรบนป้ายไม้ และเพิ่มกองฟืน/ถังไม้ประปรายริมลานไม่ให้โล่ง (ห้ามขวางถนนกลาง) |
| `SnowDecor.SnowEnvironment` | 306 | 22 ต้นสนหิมะ + 4 แนวรั้วไม้บนผา | ต้นสนทุกต้นวางด้วย Raycast ติดพื้น 100% — *Polish:* เติมต้นสนขนาดย่อมตามหลืบผาที่ยังโล่ง (ตรวจ Raycast ห้ามลอย!), เติมรั้วท่อนซุงบนหน้าผาฝั่งซ้าย–ขวา และก้อนหิมะ/น้ำแข็งเล็ก ๆ ตามขอบลาน |
| `SnowDecor.SnowAmbienceVFX` | 7 | `AuroraRibbon_1..3` + `SnowfallLayer_1..4` | แถบแสงเหนือ Beam 3 เส้น + หิมะโปรย 4 ชั้น — *Polish:* ปรับ `Texture` ของ Aurora Beam ให้ดูเป็นม่านแสงเหนือแนวตั้งพลิ้วไหว (แทนแถบเรียบ) และทำคลื่นขยับช้า ๆ ใน `Ambience.client.luau` |

### 2.3 พิกัดจุดเกิดไข่ทั้ง 6 รัง (`SnowDecor.EggSpawnSites`)
ต้องคงตำแหน่งและ Attribute ต่อไปนี้ไว้เพื่อให้ `Host.luau` & `EggService.luau` อ่านใช้งานได้เหมือน Forest / Desert / Jungle:

| ชื่อ Model | `SlotIndex` | `CenterPos` | `SeatY` |
|---|---:|---|---:|
| `EggSite_01` | `1` | `Vector3.new(-14.5, 0, -1461.0)` | `0.72` |
| `EggSite_02` | `2` | `Vector3.new( 15.5, 0, -1461.0)` | `0.72` |
| `EggSite_03` | `3` | `Vector3.new(-25.0, 0, -1482.5)` | `0.72` |
| `EggSite_04` | `4` | `Vector3.new( 26.0, 0, -1482.5)` | `0.72` |
| `EggSite_05` | `5` | `Vector3.new(-14.5, 0, -1504.0)` | `0.72` |
| `EggSite_06` | `6` | `Vector3.new( 15.5, 0, -1504.0)` | `0.72` |

---

## 3. สเปกฝั่ง Client: แสงเหนือ Aurora Twilight, หิมะโปรย, ZoneBanner & ประตู

### 3.1 `src/client/Ambience.client.luau` (ขยายจาก 4 โซน → 5 โซน)
- **ขอบเขตโซน:**
  - `JUNGLE_EXIT_Z = -1308.0` (เดิม `-1328.0` — ปรับให้รอยต่ออยู่ที่ `Gate_03` ที่ `-1308.0`)
  - `SNOW_ENTRY_Z = -1308.0`
  - `SNOW_EXIT_Z = -1644.5`
- **Preset แสง `presetSnow` (Aurora Twilight — เทสต์ใน Studio แล้ว อ่านทางและลานบอสชัดมาก):**
  ```lua
  local presetSnow: ZonePreset = {
      ClockTime = 18.05, Brightness = 1.55, ExposureCompensation = 0.02,
      Ambient = Color3.fromRGB(64, 82, 118), OutdoorAmbient = Color3.fromRGB(88, 112, 152),
      ColorShift_Top = Color3.fromRGB(168, 214, 255), ColorShift_Bottom = Color3.fromRGB(48, 62, 92),
      ShadowSoftness = 0.52, GeographicLatitude = 62,
      AtmDensity = 0.36, AtmOffset = 0.14, AtmColor = Color3.fromRGB(108, 146, 198),
      AtmDecay = Color3.fromRGB(36, 56, 102), AtmGlare = 0.12, AtmHaze = 3.80,
      SunIntensity = 0.06, SunSpread = 0.85,
      BloomIntensity = 0.44, BloomSize = 26, BloomThreshold = 1.18,
      CCBright = 0.01, CCContrast = 0.10, CCSat = 0.08, CCTint = Color3.fromRGB(228, 238, 255),
      DofFar = 0.16, DofFocus = 64, DofRadius = 96,
  }
  ```
- **Player-Following `SnowfallBubble` (ทำงานเฉพาะเมื่อ `snowBlend > 0.02`):**
  - `GentleSnowFlakes`: หิมะสีขาว-ฟ้าอ่อนโปรยเฉียงเบา ๆ (`Rate = 52 * snowBlend`, `Speed = 4..8`, `Size = 0.14..0.28`, `Lifetime = 3.5..6.0`)
  - `FrostSparkles`: เกร็ดหิมะเรืองแสงระยิบระยับเล็ก ๆ รอบตัว (`Rate = 14 * snowBlend`, `LightEmission = 0.9`, `Color = (180, 235, 255)`)
  - ลด `meadowWeight = math.max(0, 1 - desertBlend - jungleBlend - snowBlend)` เพื่อปิดเกสรด่านป่าในด่านหิมะ
- **Optional Visual Polish ใน `RenderStepped`:**
  - ขยับ `CurveSize0`/`CurveSize1` ของ `SnowDecor.SnowAmbienceVFX.AuroraRibbon_*` เป็นคลื่นไซน์ช้า ๆ (`math.sin(t * 0.25 + i)`) ให้แสงเหนือพลิ้วไหวมีชีวิตชีวา
  - หมุน `MinHand` / `HourHand` ของ `VikingClockTowerHouse` ช้า ๆ ให้หอนาฬิกาเดินได้จริง!

### 3.2 `src/replicated/UI/HUD/ZoneBanner.luau`
เพิ่มโซนที่ 4 ต่อจาก `"Jungle"`:
```lua
{
    id = "Snow",
    nameText = "Snow",
    emoji = "❄️",
    zMax = -1320.5,
    zMin = -1644.5,
    gradStart = Color3.fromRGB(72, 168, 245),
    gradMid = Color3.fromRGB(228, 246, 255),
    gradEnd = Color3.fromRGB(96, 188, 255),
}
```

### 3.3 `src/replicated/World/Interactables/StageGates.luau` & `src/server/World/Phase1.luau`
- `Gate_03` (`Z = -1308`) คือประตูทางเข้า Stage 4 (ปลดล็อกเมื่อผ่านบอส Stage 3 เมื่อระบบ Stage 3 เปิดใช้งาน)
- ห้ามลบทับโมเดล `VikingTimberGate` ที่สร้างไว้บน `Gate_03` และ `Gate_04` (ถ้า `StageGates.luau` สร้างแถบกั้นประตู ให้วางเฉพาะ Barrier/Sign ล็อกทับตรงช่องทางลอด `X = [-12..13], Y = [0..24]`)

---

## 4. สเปกบอสด่าน 4 — `SnowYeti` ("Frost Yeti") แบบคลีน 100%

> **อ้างอิงภาพ 3 มุมมอง (หน้า / ข้าง / หลัง):** `Stage04_References/05_Stage04_Boss_Clean_Frost_Yeti.jpg`

### 4.1 กฎงานศิลป์และสัดส่วนโมเดล (Roblox Stud-Voxel)
- **คลีน 100% ตามบรีฟ:**
  - ❌ **ไม่มีอาวุธใด ๆ** (มือเปล่าทั้งสองข้าง)
  - ❌ **ไม่มีชุดเกราะ, ไม่มีผ้า, ไม่มีเข็มขัด, ไม่มีปลอกแขน/สนับแข้ง**
  - ❌ **ไม่มีมงกุฎ, ไม่มีเขาโลหะ, ไม่มีคริสตัลหรือรูนเกาะหลัง**
- **กายวิภาคและสี (`Stud-Voxel`):**
  - **สัดส่วน:** ทรงเยติ/กอริลลายักษ์ไหล่กว้างหนากว่า Anubis แขนยาวทรงพลัง หมัดใหญ่มีกรงเล็บสีเทาเข้ม (`(62, 74, 88)`) ยืนมั่นคง ความสูงรวมประมาณ `15–17` studs (สเกลสมดุลกับลานรัศมี `34` studs และ `ForestGolem` / `DesertAnubis`)
  - **ชั้นขน (Fur Plates):** บล็อกสีขาวหิมะ `(242, 246, 252)` สลับสีเงินน้ำแข็งอ่อน `(212, 224, 238)` และสีเทาฟ้าอ่อน `(186, 202, 220)` ซ้อนเป็นขั้นมี `TopSurface = Studs` ทั่วหัว ไหล่ แผ่นหลัง อก แขน และขา
  - **ผิวหนัง (Exposed Skin):** สีฟ้าหม่น-เทา `(122, 146, 170)` และเงา `(94, 118, 144)` ที่ใบหน้า, คิ้ว, จมูก, อกบางส่วน, ฝ่ามือ และนิ้วเท้า
  - **ใบหน้า:** คิ้วขมวดดุดัน, ดวงตาเรืองแสงสีฟ้าไซแอน `(92, 232, 255)` (`Neon`), เขี้ยวล่างขาว 2 ซี่, เคราขนขาวรอบกรอบหน้า
  - **ข้อต่อ (Articulated Joints):** ข้อต่อสีเทาเข้ม `(58, 68, 82)` แยกชัดเจนที่ **คอ, ไหล่ซ้าย–ขวา, ศอกซ้าย–ขวา, ข้อมือซ้าย–ขวา, สะโพกซ้าย–ขวา, เข่าซ้าย–ขวา** เพื่อให้ `ModelFactory` ขยับแขน–ขา–ลำตัวได้สมจริงไม่ทะลุกัน

### 4.2 จุดเชื่อมโค้ดทั้งหมดในโปรเจกต์ (ตามรูปแบบเดียวกับ `DesertAnubis`)

| ไฟล์ในโปรเจกต์ | สิ่งที่ต้องเพิ่มเมื่อเชื่อมบอส `SnowYeti` |
|---|---|
| `src/replicated/Models/ModelFactory.luau` | เพิ่ม `ModelFactory.buildSnowYeti()` (แยก builder จาก `buildDesertAnubis`) คืน `ArticulatedRig` พร้อมข้อต่อแขน 2 ข้าง (`armL`, `armR`, `forearmL`, `forearmR`), ขา (`legL`, `legR`), หัว (`head`), ลำตัว (`torso`) และรองรับแอนิเมชัน `YetiGroundPound` (ยกสองแขนทุบพื้น) & `FrostRoarSwipe` (เงื้อแขนตบกวาด) |
| `src/replicated/World/Renderers/WorldVisuals.luau` | เพิ่ม entry `[4]` ใน `BOSS_LOOK` (`species = "SnowYeti"`) และเพิ่มสี Warning Ring ของสกิล `YetiGroundPound` / `FrostRoarSwipe` (โทนฟ้า-ขาวน้ำแข็ง `(130, 224, 255)`) |
| `src/replicated/FX/AttackFX.luau` | เพิ่ม VFX สกิล `YetiGroundPound` (วงคลื่นกระแทกหิมะ+เศษน้ำแข็งพุ่งกระจาย 360°) และ `FrostRoarSwipe` (คลื่นลมหิมะรูปพัดกวาดด้านหน้า + เสียงคำราม/ทุบหนัก) |
| `src/replicated/UI/HUD/BossHealthBar.luau` | เพิ่ม `[4] = { name = "Frost Yeti", species = "SnowYeti", bg = Color3.fromRGB(32, 68, 108) }` ใน `STAGE_META` |
| `src/server/Data/BossData.luau` | เพิ่ม `SnowYeti` (`Id = "SnowYeti"`, `DisplayName = "Frost Yeti"`, `Stage = 4`) + `SnowChase` (`Enter = 34, Leave = 36, Limit = 30`) *(ค่า HP/DMG/XP/Food รอยืนยันบาลานซ์ร่วมกับ Stage 3)* |
| `src/server/Features/Boss/Skills/SnowYeti/` | สร้าง `YetiGroundPound.luau` (AOE รอบตัวหลัง Windup) และ `FrostRoarSwipe.luau` (Single/Cone กวาดด้านหน้า) |
| `src/server/Runtime/Host.luau` & `src/server/World/Phase1.luau` | อ่านจุดวางไข่ 6 รังจาก `Workspace.Map.SnowDecor.EggSpawnSites` และรองรับบอส Stage 4 |

---

## 5. สิ่งที่ยัง "ไม่ Confirm" (ห้ามล็อกเองก่อนผู้ใช้ยืนยัน)

1. **ตัวเลขบาลานซ์บอส Stage 4 (`HP`, `Damage`, `XP`, `Food`):** รอสรุปร่วมกับ Stage 3 Jungle
2. **ดีไซน์ไข่และรายชื่อสัตว์เลี้ยง Stage 4 Snow:** ยังไม่เริ่มออกแบบ (เมื่อเริ่มออกแบบต้องไม่เกิน **6 สายพันธุ์** ตามกฎ `StageBuilder.MAX_SPECIES_PER_STAGE = 6`)

---

## 6. Prompt พร้อมก๊อปปี้ส่งให้ ChatGPT (แนบไฟล์นี้ + รูป 5 ภาพใน `Stage04_References/`)

```text
นี่คือสเปกและภาพ Reference ทั้ง 5 ภาพของด่าน 4 (Stage 04 — Snow: Nordic Viking Outpost & Aurora Twilight) ของเกม Roblox "Egg Riders"
Antigravity ได้ขึ้นโครงแมพเบื้องต้นไว้ใน Roblox Studio แล้วภายใต้ Workspace.Map.SnowDecor, RunwayValley.BossGates.Gate_03 (SNOW), Gate_04 (STAGE 05) และรีธีมหน้าผา StudHills ของ Stage 4 เรียบร้อยแล้ว (อยู่บน branch dev / stage/stage4 commit 20da3dd)

ขอให้คุณช่วยเก็บรายละเอียดต่อตามไฟล์ Stage04-Snow-Handoff-Report.md และภาพทั้ง 5 ภาพ โดยเคร่งครัดกฎต่อไปนี้:
1. ห้ามเพิ่มรูปปั้น เสาโอเบลิสก์ คบเพลิงเสาหิน น้ำตก หรือแท่นไข่ตรงกลางคอกบอส (ห้ามซ้ำด่าน 1-3)
2. บ้านในแมพมี 2 หลังเท่านั้น: หลังที่ 1 กระท่อมไม้ไวกิ้งตรงเรฟ (VikingCabin_Standard) และหลังที่ 2 ทรงสูงคล้ายหอนาฬิกา (VikingClockTowerHouse) — ช่วยเก็บรายละเอียดสถาปัตยกรรมไม้เก่า, หลังคาหิมะ, หน้าปัดหอนาฬิกา, ซากเรือไวกิ้ง, ค่ายเต็นท์, เลื่อนหิมะ และประตูไม้ไวกิ้ง Gate_03 ให้คมและละเอียดตรงภาพเรฟที่สุด
3. คงตำแหน่งและ Attribute ของ EggSpawnSites (EggSite_01..06) และความกว้างช่องประตู (อย่างน้อย 24x24 studs) ห้ามลบ WideGapSeal และห้ามให้พร็อพ/ต้นไม้ลอย
4. บอส Frost Yeti ต้องคลีน 100% ตามภาพ 05_Stage04_Boss_Clean_Frost_Yeti.jpg (ไม่มีอาวุธ ไม่มีเกราะ ไม่มีมงกุฎ ไม่มีคริสตัลเกาะตัว) แยกข้อต่อพร้อมทำแอนิเมชันมือเปล่า (YetiGroundPound & FrostRoarSwipe)
5. ถ้าจะแก้โค้ดใน repo (เช่น Ambience.client.luau โซน 5 Aurora Twilight, ZoneBanner, ModelFactory.buildSnowYeti) ให้ทำเฉพาะบน branch stage/stage4 และห้ามแตะระบบด่าน 1-3 ครับ
```
