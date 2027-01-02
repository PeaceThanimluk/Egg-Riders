# Egg Riders — Stage 05: Sakura (`Sakura Shrine & Bamboo Valley`) Master Specification & ChatGPT Handoff Report

> **เวอร์ชันเอกสาร:** v1.0 (1:1 Real-Scale Spec — Layout v4 Final Approved)  
> **สาขา Git ปัจจุบัน:** `stage/stage5` (แตกจาก `dev` ล่าสุด `62f9999`)  
> **Roblox Studio Place:** `Egg Rider(beta)` (`placeId: 129061880300530`) — บันทึกโครงแมพเบื้องต้นไว้แล้วที่ **Version 63**  
> **Canva Catalog (`Stage 1–5`):** https://www.canva.com/d/9CPuPHRjUn48-uw

---

## 0. รูปภาพ Reference ทั้ง 7 ภาพ (อยู่ในโฟลเดอร์ `Stage05_References/`)

ส่งไฟล์ `.md` นี้พร้อมภาพทั้ง 7 ไฟล์ใน `MarkDown/Project_Instruction/Stage05_References/` ให้ ChatGPT เพื่อใช้อ้างอิงให้ตรงแบบ 100%:

| ลำดับ | ไฟล์ภาพ Reference | ใช้สำหรับอ้างอิงส่วนใด |
|---|---|---|
| **1** | `Stage05_References/01_Stage05_Map_1to1_Aerial_v4.jpg` | **ภาพมุมสูงเต็มความยาวด่าน สเกล 1:1 (v4 ล่าสุด)** — ผัง 3 โซน, หน้าซ้ายเป็นสวนซากุระกิ่งย้อย+ป่าไผ่+โคมหิน *(ไม่มีบ่อปลาคาร์ป)*, หลังซ้ายคงบ่อออนเซ็น |
| **2** | `Stage05_References/02_Stage05_Map_1to1_GroundView_v4.jpg` | **ภาพมุมสายตาผู้เล่นจริง สเกล 1:1 (v4 ล่าสุด)** — เทียบสัดส่วนกับตัวละครขี่สัตว์, ถนนหินขลิบแดง, ซุ้มโทริอิ, รถเข็นน้ำชา+ป้ายขอพร, ศาลา, บ่อออนเซ็น, ภูเขา 5–6 ชั้น |
| **3** | `Stage05_References/03_Stage05_Map_1to1_TopDown_v4.jpg` | **แปลนมุมบนตรง Top-Down 1:1 (`324 × 150 studs`, v4 ล่าสุด)** — ระยะเดินขี่, ลานบอส 75 studs, ตำแหน่งออบเจกต์ทุกชิ้น |
| **4** | `Stage05_References/04_Stage05_Sakura_Fortress_Gate_v2.jpg` | **ประตูทางเข้า `Gate_04` (`SAKURA • STAGE 05 • BLOSSOM SHRINE`)** — กำแพงปราสาท `Ishigaki` สูง + หอป้อมเจดีย์ 2 ข้าง + ซุ้มโทริอิเก๋ง 2 ชั้น + เชือก `Shimenawa` *(ตอนทำจริงตัดน้ำตกไกล ๆ หลังเขาออก)* |
| **5** | `Stage05_References/05_Stage05_Detailed_Trees_And_Bamboo.jpg` | **ดีเทลต้นไม้และกอไผ่ 4 แบบ:** ซากุระโบราณกิ่งคดเคี้ยว 3 เฉดสี, ซากุระกิ่งย้อย (`Shidarezakura`), ซากุระบอนไซริมผา, กอไผ่ปล้องละเอียด |
| **6** | `Stage05_References/06_Stage05_Hero_Objects_Reference.jpg` | **อ้างอิงดีไซน์ Hero Objects:** ใช้ **3 ชิ้น** (ศาลาโรงน้ำชา, บ่อออนเซ็นหิน+ฉากไผ่, รถเข็นน้ำชา `Yatai`+ราวป้ายขอพร `Ema`) — **ตัดบ่อปลาคาร์ปและสะพานแดงออกแล้ว!** |
| **7** | `Stage05_References/07_Stage05_Boss_Blossom_Kitsune_3View.jpg` | **บอส Nine-Tailed Blossom Kitsune (3 มุมมอง หน้า / ข้าง / หลัง)** — คลีน 100% 4 ขา + 9 หางแยกชัดเจน *(สำหรับเฟสบอสถัดไป — ยังไม่ต้องสร้างบอสในงานแมพนี้)* |

![01 Aerial 1:1 v4](Stage05_References/01_Stage05_Map_1to1_Aerial_v4.jpg)
![02 GroundView 1:1 v4](Stage05_References/02_Stage05_Map_1to1_GroundView_v4.jpg)
![03 TopDown 1:1 v4](Stage05_References/03_Stage05_Map_1to1_TopDown_v4.jpg)
![04 Sakura Fortress Gate v2](Stage05_References/04_Stage05_Sakura_Fortress_Gate_v2.jpg)
![05 Detailed Trees & Bamboo](Stage05_References/05_Stage05_Detailed_Trees_And_Bamboo.jpg)
![06 Hero Objects Reference](Stage05_References/06_Stage05_Hero_Objects_Reference.jpg)
![07 Boss Blossom Kitsune 3-View](Stage05_References/07_Stage05_Boss_Blossom_Kitsune_3View.jpg)

---

## 1. กฎเหล็กด้านสถาปัตยกรรม, Git & Art Direction

### 1.1 กฎ Git & Rojo (ห้ามละเมิด)
- โครงสร้าง Rojo ใน `default.project.json`:
  - `src/shared` → `ReplicatedStorage.Shared`
  - `src/server` → `ServerScriptService.CoreSystems`
  - `src/replicated` → `ReplicatedStorage.Modules`
  - `src/client` → `StarterPlayer.StarterPlayerScripts.UI`
  - `Packages/TopbarPlus/src` → `ReplicatedStorage.Icon`
- ทำงานด่าน 5 บนสาขา **`stage/stage5`** เท่านั้น
- **ห้ามแก้หรือลบ** ระบบ/แมพของ Stage 1–4 (`ForestDecor`, `DesertDecor`, `JungleDecor`, `SnowDecor`, `Gate_01`, `Gate_02`, `Gate_03`)
- กฎ `StageBuilder.luau`: ด่านใหม่จำกัด **ไม่เกิน `6` สายพันธุ์ต่อด่าน** (`MAX_SPECIES_PER_STAGE = 6`)
- **งบ Performance:** คุม BaseParts รวมของด่าน 5 ทั้งหมดให้อยู่ไม่เกิน **`4,500` BaseParts** (โครงเริ่มต้นปัจจุบันใช้ไปเพียง **`2,109` BaseParts** เหลืองบเก็บรายละเอียดอีก **`~2,391` BaseParts**)

### 1.2 กฎ Art Direction ด่าน 5 (ห้ามซ้ำด่าน 1–4 และยึดผัง v4 เป๊ะ!)
- **ธีมหลัก:** หุบเขาศาลเจ้าซากุระและป่าไผ่ญี่ปุ่น (**`Sakura Shrine & Bamboo Valley`**) ใต้บรรยากาศ **Golden-Pink Spring Sunset + กลีบซากุระปลิว**
- **รายการต้องห้าม (Forbidden Clichés & Approved Cuts):**
  - ❌ **ห้ามใส่บ่อปลาคาร์ปและสะพานแดงหน้าซ้าย** *(ผู้ใช้สั่งตัดออกแล้ว — หน้าซ้ายต้องเป็นสวนซากุระกิ่งย้อย + กอไผ่ + โคมหิน + หินก้าวเดินเท่านั้น!)*
  - ✅ **คงบ่อออนเซ็นน้ำพุร้อนไว้ที่หลังซ้าย** ตามผัง v4
  - ❌ ห้ามมี **น้ำตกบนหน้าผา** (ไม่ซ้ำด่าน Jungle)
  - ❌ ห้ามมี **รูปปั้นสัตว์ / เสาโอเบลิสก์ / คบเพลิงเสาหิน** (ไม่ซ้ำด่าน Forest/Desert/Jungle)
  - ❌ ห้ามมี **บ้านไม้ไวกิ้ง / หอนาฬิกา** (ไม่ซ้ำด่าน Snow)
  - ❌ ห้ามมี **แท่นไข่ตรงกลางลานบอส** (ตรงกลางลานบอสต้องเปิดโล่ง 100% สำหรับบอส Blossom Kitsune)
  - ❌ ห้ามตั้ง `PointLight.Brightness` สูงจนเกิด **แสงเป็นวงสว่างจ้าเป็นจุด ๆ** บนพื้น (ดูข้อ 3.2!)

### 1.3 จานสีและวัสดุมาตรฐาน (`Roblox Stud-Voxel`)

| องค์ประกอบ | RGB Color3 | Material | TopSurface |
|---|---|---|---|
| หญ้าหุบเขาฤดูใบไม้ผลิ (Spring Grass) | `(112, 174, 84)` / `(102, 164, 76)` | `Plastic` | `Studs` |
| ถนนหิน & ลานบอส (Shrine Cobblestone) | `(154, 158, 162)` / `(138, 142, 148)` / `(116, 120, 126)` | `Plastic` | `Studs` |
| ไม้แดงชาดญี่ปุ่น (Vermilion Torii Red) | `(186, 46, 38)` / `(140, 32, 28)` | `Wood` | `Smooth` |
| กระเบื้องหลังคา (Kawara Roof Tile) | `(54, 58, 66)` / `(38, 42, 48)` | `Plastic` | `Studs` |
| ผนังปูนครีมปราสาท/ศาลา (Shikkui Plaster) | `(240, 232, 214)` / `(244, 236, 218)` | `SmoothPlastic` | `Smooth` |
| ทองประดับสันหลังคา/ตรา (Gold Trim) | `(234, 186, 68)` | `Metal` | `Smooth` |
| ไม้เข้ม/ไม้กลาง (Cedar Timber) | `(68, 44, 28)` / `(116, 78, 46)` / `(168, 126, 78)` | `WoodPlanks` / `Wood` | `Smooth` |
| ผาหินแกรนิต & ฐานกำแพง `Ishigaki` | `(104, 108, 112)` / `(88, 92, 98)` / `(76, 80, 86)` | `Plastic` | `Studs` |
| ดอกซากุระ 3 เฉด (3-Tone Blossom) | ใต้พุ่ม `(214, 108, 148)` → กลาง `(248, 158, 194)` → ยอด `(255, 222, 238)` | `Plastic` | `Studs` |
| กอไผ่ปล้อง (Emerald Bamboo) | `(74, 148, 62)` / `(104, 174, 78)`, ข้อปล้อง `(54, 114, 48)` | `Plastic` | `Studs` |
| น้ำแร่ออนเซ็น (Onsen Hot Water) | `(98, 224, 218)` (`Transparency = 0.24`) | `Neon` / `Glass` | `Smooth` |
| แสงโคมกระดาษ & บานโชจิ (Warm Glow) | โคม `(255, 118, 86)` / โชจิ `(255, 216, 142)` | `Neon` + Soft `PointLight` | `Smooth` |

---

## 2. พิกัดจริงและโครงสร้างที่ขึ้นโครงไว้แล้วใน Roblox Studio (`Version 63`)

### 2.1 สเกลและขอบเขต 1:1 ด่าน 5 (`RunwayValley.Stages.Stage_05`)
- **ช่วงแกน Z:** `Z = -1644.5 .. -1968.5` (ยาว **`324.0` studs** เท่าด่าน 3 & 4 เป๊ะ)
- **ช่วงแกน X:** พื้นหญ้าหุบเขา `X = -83.5 .. +84.5` (`168` studs) | ผาภูเขาและปีกกำแพงประตู `X = -130.0 .. +131.0` (`261` studs)
- **ศูนย์กลางลานบอส:** `Vector3.new(0.5, 0, -1806.5)` | รัศมีวงลาน `R = 34.5` studs (เส้นผ่านศูนย์กลางรวมกรอบ `~75` studs)
- **ประตูทางเข้า (`Gate_04`):** `Z = -1644.0` (`GateZ = -1644`), ช่องลอดกว้าง `25 × 24.5` studs รองรับสัตว์ `MaxPetScale = 7`
- **ประตูทางออก (`Gate_05`):** `Z = -1968.5` (`GateZ = -1968.5`), ป้าย `STAGE 06 / COMING SOON` + พอร์ทัลชมพูอ่อน

### 2.2 รายการโมเดลทั้งหมดใน Studio (รวมด่าน 5 = **`2,109` BaseParts** / งบ `4,500`)

| Hierarchy Path | BaseParts ปัจจุบัน | ตำแหน่ง/โซน | สถานะ & งานเก็บรายละเอียดที่ส่งต่อให้ ChatGPT |
|---|---:|---|---|
| `RunwayValley.BossGates.Gate_04` | **190** (`SakuraFortressGate = 186`) | `Z = -1644.0`, `X = [-130..131]` | กำแพงปราสาท `Ishigaki` + ผนังปูนไม้แดง + หอป้อมเจดีย์ซ้าย–ขวา + ซุ้มโทริอิเก๋ง 2 ชั้น + ป้าย 2 ด้าน `SAKURA / STAGE 05 • BLOSSOM SHRINE` + เชือก `Shimenawa` — *Polish:* เพิ่มรายละเอียดหิน `Ishigaki` ก้อนสลับขนาด, เชือกเกลียวละเอียด, คานไม้ใต้ชายคา (`Tokyō` brackets), โคมแขวนซี่ไม้, และเก็บแนวเชื่อมต่อขอบผาซ้าย–ขวาให้เป๊ะตามรูป `04` (คงช่องทางเข้า `25×24.5` และ `GateZ = -1644` ห้ามทับ!) |
| `RunwayValley.BossGates.Gate_05` | **187** | `Z = -1968.5`, `X = [-130..131]` | กำแพงปราสาทปิดท้ายด่าน + ป้าย `STAGE 06 / COMING SOON` + พอร์ทัลชมพู — *Polish:* ขัดเกลาให้เข้าชุดกับ `Gate_04` |
| `RunwayValley.StudHills` (Stage 5) | **192** | `Z = -1646 .. -1966` | รีธีมเป็นผาหินแกรนิต + ยอดหญ้าสีเขียวแล้ว — *Polish:* แต่งขอบผาหินให้มีก้อนหินซ้อนลดความแข็ง |
| `SakuraDecor.SakuraValleyFloor` | **118** | `Z = -1644.5 .. -1968.5` | พื้นหญ้า Studs + ถนนหินขลิบแดง + ซุ้มโทริอิ 2 ซุ้ม (`Z = -1690`, `-1732`) + กลีบซากุระร่วงบนพื้น — *Polish:* เติมแผ่นหินปูแตกประปราย, โครงเสาโทริอิโค้งละเอียดขึ้น, ระวังอย่าให้ขอบถนนสูงเกิน `0.25` studs จนสะดุดสัตว์ขี่ |
| `SakuraDecor.SakuraMountains` | **96** | `X = ±90..±142`, สูง `Y = 76..112` | ยอดภูเขาสูง 5–6 ชั้น 10 ยอด ซ้าย–ขวา — *Polish:* ซอยหน้าผาหินให้มีเหลี่ยมชั้นแกรนิต–มอสส์ธรรมชาติเหมือนรูป `01` & `02` *(ห้ามเพิ่มน้ำตก!)* |
| `SakuraDecor.SakuraBossEnclosure` | **213** | ศูนย์กลาง `(0.5, 0, -1806.5)`, `R = 34.5` | พื้นหินวงกลม + รั้วไม้แดงญี่ปุ่น `Tamagaki` (เปิดปากทางเข้าหน้า–หลัง `\|X - 0.5\| < 11.2`) + เสาโคม 6 ต้น — *Polish:* เพิ่มลายแผ่นหินวงกลม, ซี่ลูกกรงรั้วไม้แดง, และคงความนวลของ `PointLight` (`B = 0.34, R = 52`) |
| `SakuraDecor.EggSpawnSites` | **12** | 6 รัง (`EggSite_01..06`) | ครบทุก Attribute (`SlotIndex`, `CenterPos`, `SeatY = 0.72`) — **ห้ามเปลี่ยนชื่อหรือลบ Attribute!** แต่งขอบรังฟาง+ไม้ไผ่สานให้สวยขึ้นได้โดยคง `SeatY = 0.72` เป๊ะ |
| `SakuraDecor.SakuraHeroObjects.FrontLeftSakuraGarden` | **37** | หน้าซ้าย `X = [-62..-16]`, `Z = [-1675..-1756]` | **ไม่มีบ่อปลาคาร์ป/สะพาน!** มีทางหินก้าวเดิน, โขดหินมอสส์, โคมหิน `Toro` 3 ต้น — *Polish:* แต่งโคมหินให้ประณีต, เพิ่มกอหญ้า/เฟิร์น/กลีบดอกไม้รอบหิน |
| `SakuraDecor.SakuraHeroObjects.BlossomFestivalCourtyard` | **97** | หน้าขวา `X = [22..66]`, `Z = [-1680..-1748]` | ลานหินตลาด + รถเข็นน้ำชา `Yatai` ลายแดง–ครีม + ราวป้ายขอพร `Ema` 2 ราว + โคมหิน 2 ต้น — *Polish:* เพิ่มกาน้ำชา/ถ้วยเซรามิก, ซี่ล้อไม้เกวียนละเอียด, กิ่งซากุระพาดบนราว `Ema`, ผ้ากันเปื้อนหน้าร้าน ให้เป๊ะตามรูป `06` (ชิ้นที่ 4) |
| `SakuraDecor.SakuraHeroObjects.MountainOnsenSanctuary` | **77** | หลังซ้าย `X = [-64..-26]`, `Z = [-1872..-1926]` | บ่อหินภูเขาไฟ + น้ำแร่เทอร์ควอยซ์ + `OnsenSteam` ParticleEmitter + ฉากกั้นไม้ไผ่โค้ง `Takegaki` + รางไผ่ `Shishi-odoshi` + ถังและม้านั่งไม้ — *Polish:* ซ้อนชั้นหินภูเขาไฟรอบบ่อให้สมจริง, เพิ่มเชือกมัดแผงไผ่, ก้อนหินมอสส์ และน้ำกระเซ็นเบา ๆ ตามรูป `06` (ชิ้นที่ 3) |
| `SakuraDecor.SakuraHeroObjects.SakuraTeahousePavilion` | **60** | หลังขวา `X = [28..66]`, `Z = [-1868..-1926]` | ฐานหินยกระดับ+บันได + ระเบียงไม้ `Engawa` + ผนังปูนครีม + บานเลื่อนโชจิเรืองแสง + หลังคากระเบื้องโค้งขลิบทอง + โคมแดง — *Polish:* เพิ่มลอนกระเบื้องหลังคา, หน้าต่างระแนงข้าง, โต๊ะน้ำชา/เบาะนั่งตรงชานระเบียง, โคมหินหน้าบันได ตามรูป `06` (ชิ้นที่ 1) |
| `SakuraDecor.SakuraFoliage` | **826** | ทั่วหุบเขาและขั้นหน้าผา | `GrandSakura` 7 ต้น + `WeepingSakura` 3 ต้น + `CliffBonsai` 12 ต้น + `BambooGrove` 15 กอ (วางติดพื้นด้วย Raycast ทุกต้น 0 ลอย!) — *Polish:* เติมพุ่มซากุระซ้อนชั้น 3 เฉดสี, สายซากุระย้อยละเอียดขึ้น, ข้อปล้องไผ่+ใบไผ่หลายชั้น ตามรูป `05` (**ห้ามวางลอย!** ตรวจ Raycast ทุกต้น) |
| `SakuraDecor.SakuraAmbienceVFX` | **4** | `Y = 42`, 4 แผงคลุมด่าน | `DriftingSakuraPetals` กลีบซากุระปลิวทั้งหุบเขา — *Polish:* ปรับรูปทรงกลีบดอกด้วย Texture กลีบซากุระ (หากมี Asset ID ที่ปลอดภัย) |

### 2.3 พิกัดจุดเกิดไข่ทั้ง 6 รัง (`SakuraDecor.EggSpawnSites`)
ต้องคงตำแหน่งและ Attribute ต่อไปนี้ไว้เพื่อให้ Backend (`Host.luau` / `EggService.luau`) เชื่อมใช้งานได้ทันทีในอนาคต:

| ชื่อ Model | `SlotIndex` | `CenterPos` | `SeatY` |
|---|---:|---|---:|
| `EggSite_01` | `1` | `Vector3.new(-14.5, 0, -1785.0)` | `0.72` |
| `EggSite_02` | `2` | `Vector3.new( 15.5, 0, -1785.0)` | `0.72` |
| `EggSite_03` | `3` | `Vector3.new(-25.0, 0, -1806.5)` | `0.72` |
| `EggSite_04` | `4` | `Vector3.new( 26.0, 0, -1806.5)` | `0.72` |
| `EggSite_05` | `5` | `Vector3.new(-14.5, 0, -1828.0)` | `0.72` |
| `EggSite_06` | `6` | `Vector3.new( 15.5, 0, -1828.0)` | `0.72` |

---

## 3. สเปกฝั่ง Client & กฎแสงนวล (เชื่อมเสร็จแล้วในโค้ด + Studio)

### 3.1 โค้ดฝั่ง Client ที่เชื่อมเรียบร้อยแล้ว (ทั้งใน Git `stage/stage5` และ Studio Version 63)
1. **`src/client/Ambience.client.luau` (6 โซน: Lobby ↔ Forest ↔ Desert ↔ Jungle ↔ Snow ↔ Sakura):**
   - ขอบเขตโซน Sakura: `SAKURA_ENTRY_Z = -1644.5` ถึง `SAKURA_EXIT_Z = -1968.5`
   - `presetSakura` (Warm Golden-Pink Spring Sunset): `ClockTime = 17.15`, `Brightness = 2.45`, `Ambient = (132, 114, 128)`, `OutdoorAmbient = (168, 142, 152)`, `AtmColor = (255, 206, 198)`, `AtmDecay = (218, 144, 166)`, `BloomIntensity = 0.22`, `BloomThreshold = 1.66`, `CCContrast = 0.05`
2. **`src/replicated/UI/HUD/ZoneBanner.luau`:**
   - เพิ่มโซน `Sakura 🌸` (`zMax = -1644.5`, `zMin = -1968.5`, ไล่เฉดชมพูซากุระ `(238, 92, 148)` → `(255, 224, 238)` → `(246, 132, 178)`)
3. **`src/replicated/World/Renderers/Bosses/StageGates.luau`:**
   - เพิ่มประตู `[4]` ที่ `z = -1644` (ธีมไม้แดงชาด `A62A24` / ทอง `EAB948` / แรงกั้นชมพู `FF8EC2`) เตรียมพร้อมสำหรับระบบปลดล็อก

### 3.2 กฎเหล็กเรื่องแสง `PointLight` (ป้องกันปัญหาแสงเป็นวงจ้าแบบที่เคยเจอในด่าน 4!)
- **ห้ามตั้ง `PointLight.Brightness > 0.55`** ในด่าน 5 เด็ดขาด!
- เสาโคมลานบอส 6 ต้น: คง **`Brightness = 0.34, Range = 52`** เพื่อให้แสงเกลี่ยเนียนทั่วทั้งลานรวมตรงกลาง ไม่มีหลุมมืดและไม่มีวงขาวจ้า
- โคมหิน / โคมกระดาษ / ศาลา / รถเข็น / ออนเซ็น: คุม **`Brightness = 0.26–0.38`**, **`Range = 24–34`**, `Shadows = false`, โทนอุ่นนวล `(255, 200, 142)`

---

## 4. คอนเซปต์บอส & สัตว์เลี้ยง (สำหรับเฟสถัดไป — ยังไม่ต้องสร้างในงานแมพนี้)

- **บอสด่าน 5 (`Blossom Kitsune` — Nine-Tailed Spirit Fox):** อ้างอิง `07_Stage05_Boss_Blossom_Kitsune_3View.jpg` — สัตว์เทพจิ้งจอกเก้าหาง 4 ขาแบบคลีน 100% (ไม่มีเกราะ ไม่มีอาวุธ) ขนขาว–ชมพูซากุระ + 9 หางแยกชัดเจนปลายเปลวเพลิงแดง พร้อมข้อต่อ `Motor6D`
- **แนวคิดสกิล:** `NineTailFireWave` (สะบัดหางปล่อยคลื่นเพลิงซากุระแนวโค้ง) และ `BlossomSpiritDash` (พุ่งชนทิ้งกลีบเพลิง)
- **สายพันธุ์สัตว์เลี้ยงในอนาคต (ไม่เกิน 6 สายพันธุ์ตามกฎ `StageBuilder`):** แนะนำ Kitsune Pup, Tanuki, Red Panda, Koi Spirit, Origami Crane, Blossom Lion-Dog (Komainu)

---

## 5. คำสั่งส่งต่อให้ ChatGPT เก็บรายละเอียดต่อ (Checklist)

1. **Polish โมเดลใน `Workspace.Map.SakuraDecor`, `Gate_04`, `Gate_05` ให้ละเอียดตรงภาพ Reference ทั้ง 7 ภาพ** โดยเฉพาะ:
   - หินกำแพงปราสาท `Ishigaki`, โครงไม้ใต้ชายคาและหอป้อมเจดีย์ของ `Gate_04` / `Gate_05` (รูป `04`)
   - ลำต้นกิ่งคดเคี้ยว + พุ่มดอก 3 เฉด + สายซากุระย้อย + ข้อปล้องไผ่ของ `SakuraFoliage` (รูป `05`) — **ตรวจ Raycast ทุกต้น ห้ามลอย!**
   - ดีเทลหลังคากระเบื้อง/ชานระเบียงของ `SakuraTeahousePavilion`, ล้อ/ถ้วยชา/ราวป้าย `Ema` ของ `BlossomFestivalCourtyard`, และโขดหิน/ฉากไผ่ของ `MountainOnsenSanctuary` (รูป `06`)
   - หน้าผาภูเขา 5–6 ชั้นใน `SakuraMountains` ให้ดูเป็นธรรมชาติแบบ Stud-Voxel (รูป `01`–`02`)
2. **ข้อห้ามเด็ดขาดระหว่าง Polish:**
   - ❌ ห้ามเติมบ่อปลาคาร์ป/สะพานแดงหน้าซ้าย และห้ามเติมน้ำตกบนหน้าผา
   - ❌ ห้ามลบหรือย้าย `EggSpawnSites/EggSite_01..06` หรือเปลี่ยน `SlotIndex` / `CenterPos` / `SeatY`
   - ❌ ห้ามเกินงบ **`4,500` BaseParts** รวมทั้งด่าน 5
   - ❌ ห้ามแก้ระบบหรือแมพด่าน 1–4 (`ForestDecor`, `DesertDecor`, `JungleDecor`, `SnowDecor`, `Gate_01..03`)
   - ❌ ยังไม่ต้องสร้างบอส สัตว์ ไข่ หรือแก้โค้ด `src/server`
3. **เมื่อทำเสร็จแล้ว Export สำรองไว้ใน `Maps/Stage05/`** (`SakuraDecor.rbxm`, `Gate_04.rbxm`, `Gate_05.rbxm`, `README.md`) แล้วส่งกลับมาให้ Antigravity ตรวจ FPS/Streaming, Commit และอัปเดต Canva เป็นสถานะ `✅ แมพเสร็จ` ต่อไป
