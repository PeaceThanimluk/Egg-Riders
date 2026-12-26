# Backend Handoff Report for GPT — Mutation Overhaul & Stage 01 Forest 4-Egg System

> [!IMPORTANT]
> เอกสารนี้จัดทำโดยฝั่ง **Frontend / Client (Gemini)** สำหรับส่งต่อให้ **GPT (Backend)** นำไปอัปเดตใน `ServerScriptService/CoreSystems/` และ `ReplicatedStorage/Shared/NetworkNames.luau`
> ฝั่ง Client/UI สร้างโมเดล 3D และเชื่อมต่อการรับฟิลด์ใหม่ทั้งหมดรอไว้เรียบร้อยแล้ว (ทดสอบใน Studio ผ่าน 0 Error) ทันทีที่ GPT อัปเดตฝั่ง Server เสร็จ ระบบจะแสดงผลตรงกันทันทีโดยไม่ต้องแก้ฝั่ง Client เพิ่มครับ

---

## ส่วนที่ 1: ปรับระบบ Mutation 5 ระดับ + ตัวคูณ HP / Damage / Income

**ไฟล์เป้าหมายฝั่ง Backend:**
- `ServerScriptService/CoreSystems/Services/Pets`
- `ServerScriptService/CoreSystems/Tests/Phase1Tests`

### 1.1 ตารางเรทการสุ่ม Mutation (เริ่มจาก Silver 30% ไล่ลดตามความหายาก — รวม 100%)

| ระดับ (`Mutation`) | Base Rate | `MutationOdds` (1 in X) | Ticket Weight (ฐาน `1,000,000`) | เลือด (`HP` / `MaxHP`) | ดาเมจ (`Damage`) | เงิน (`IncomePerSecond`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `nil` *(None)* | **57.5%** | `nil` | ส่วนที่เหลือ (`575,000`) | `×1.00` | `×1.00` | `×1.0` |
| `"Silver"` | **30.0%** | `3.33` *(10/3)* | `300,000` | `×1.25` *(+25%)* | `×1.20` *(+20%)* | `×1.5` *(+50%)* |
| `"Gold"` | **10.0%** | `10` | `100,000` | `×1.60` *(+60%)* | `×1.50` *(+50%)* | `×2.5` *(+150%)* |
| `"Diamond"` | **2.0%** | `50` | `20,000` | `×2.20` *(+120%)* | `×2.00` *(+100%)* | `×5.0` *(+400%)* |
| `"Rainbow"` | **0.5%** | `200` | `5,000` | `×3.20` *(+220%)* | `×3.00` *(+200%)* | `×10.0` *(+900%)* |

### 1.2 ข้อกำหนดการคำนวณฝั่ง Server
1. **การสุ่ม (`variant(ticket, luck)`):**
   - ไล่ตรวจจากหายากสุดลงมา: `Rainbow` → `Diamond` → `Gold` → `Silver` → `None (nil)`
   - เมื่อมีค่า `luck` สูง ให้คุมผลรวมโอกาสออก Mutation ไม่ให้เกิน `100%` (หรือปรับสัดส่วนเฉพาะตัวหายากอย่าง `Gold / Diamond / Rainbow` เพื่อให้ผลรวมไม่ล้น)
2. **การคูณค่าสเตตัสใน `Pets.add`:**
   - นำตัวคูณจากตารางด้านบนคูณกับค่าฐานของสายพันธุ์แล้วปัดเศษด้วย `math.round(...)`:
     - `MaxHP = math.round(baseHP * hpMult)` และ `HP = MaxHP`
     - `Damage = math.round(baseDamage * dmgMult)`
     - `IncomePerSecond = math.round(baseIncome * incomeMult)`
   - **หมายเหตุการอัปเลเวล (`Pets.improve`):** แนะนำให้คงความได้เปรียบของ Mutation เวลาอัปเลเวล/เทรนนิ่งด้วย หรือเก็บฐานเดิมแล้วบวกตามสูตรเดิมตามความเหมาะสมของบาลานซ์
   - อัปเดต `SellPrice = Pets.price(pet)` ให้สะท้อน `IncomePerSecond` ใหม่โดยอัตโนมัติ
3. **อัปเดต `mutationTicket` สำหรับ `Pets.grant` / Admin Panel:**
   - ปรับเลขตั๋วตัวอย่างให้ตรงกับช่วงใหม่ เช่น:
     ```lua
     local mutationTicket = { Rainbow = 1, Diamond = 6000, Gold = 26000, Silver = 126000 }
     ```

---

## ส่วนที่ 2: แยกไข่ด่าน Forest (Stage 01) เป็น 4 แบบ (`EggType`)

**ไฟล์เป้าหมายฝั่ง Backend:**
- `ReplicatedStorage/Shared/NetworkNames` *(เพิ่ม optional field `EggType: string?` ใน type ของ Egg / NestEgg / Pet)*
- `ServerScriptService/CoreSystems/Services/Pets` *(แยก Pool ของแต่ละ `EggType`)*
- `ServerScriptService/CoreSystems/Services/Phase1` *(สุ่ม `EggType` ตอนบอส Stage 01 ดรอปไข่ และส่งต่อค่า `EggType` จาก Field Egg → Carried → Nest → Hatch → Pet)*
- `ServerScriptService/CoreSystems/Services/Admin` *(รองรับเสกไข่แต่ละแบบเพื่อทดสอบ ถ้ามี)*

### 2.1 ตารางเรทดรอปไข่ด่าน Forest ทั้ง 4 แบบ (รวม 100%)

เมื่อบอส Stage 01 (`Forest Golem`) ถูกปราบและเสกไข่ด่าน Forest ให้สุ่ม `EggType` ตามตารางนี้ (รองรับการเพิ่มโอกาสไข่แรร์ตาม `luck` หากต้องการ):

| `EggType` (String ID ต้องตรงกันเป๊ะ) | ชื่อแสดงผล | ระดับไข่ | เรทดรอปไข่จากบอส | `EggOdds` | Pool สัตว์ในไข่และน้ำหนักสุ่มภายในไข่ |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `"MeadowEgg"` | Meadow Egg | Common–Epic | **52.0%** | `1.92` | `Puppy` **55%**, `Bunny` **28%**, `Bear` **13%**, `GoldenLion` **4%** |
| `"FrostwoodEgg"` | Frostwood Egg | Common–Epic | **43.0%** | `2.33` | `Cat` **55%**, `Fox` **28%**, `Wolf` **13%**, `FrostWolf` **4%** |
| `"DragonEgg"` | Dragon Egg | **Legendary** | **3.0%** | `33.3` | `BabyDragon` **100%** *(+ สุ่ม Mutation แยก)* |
| `"PhoenixEgg"` | Phoenix Egg | **Legendary** | **2.0%** | `50.0` | `Phoenix` **100%** *(+ สุ่ม Mutation แยก)* |

*(Stage 02 ยังคงใช้ `Stage = 2`, `EggType = nil` และ Pool เดิมตามปกติ)*

### 2.2 ตำแหน่งจุด Spawn ไข่ทั้ง 6 จุด และจุดบอสตรงกลางในคอกรังไม้ (`Stage_01` — ขยายขนาด `164 × 242` Studs + ขยายลานหน้า Lobby แล้ว)

ฝั่ง Client/Map (Gemini) ได้ขยายลานหน้า Lobby ไม่ให้ทับ `Pen_01`/`Pen_07` โดยเลื่อนด่าน Forest (`Stage_01`) เป็นขนาด **`164 × 242` Studs** (`X: -81.5 .. +82.5`, `Z: -188.5 .. -430.5`), ลบทางเดินดินกลางด่านออก, พร้อมสร้าง **คอกรังไม้ซ้อนขนาดใหญ่ (`ForestBossEnclosure`, รัศมี `40` Studs)**, **วงกิ่งไม้ล้อมบอสตรงกลาง (`BossGuardRing`, รัศมี `12` Studs)** และ **รังวางไข่ 6 จุด (`Workspace.Map.ForestDecor.EggSpawnSites/EggSite_01`–`EggSite_06`)** เรียงสมมาตรรอบทิศ 360° ไว้เรียบร้อยแล้ว

- **จุดกลางด่าน Stage 01 (`Stage_01:GetBoundingBox().Position`):** `(0.5, 0.0, -309.5)` *(ระบบ `Host.readMap()` อ่านค่าใหม่ให้อัตโนมัติ)*
- **จุดยืนกลางของบอส Stage 01 (`BossGuardRing`):** `(0.5, 0.0, -309.5)` *(รัศมีวงกิ่งไม้ `12.0` Studs อยู่กลางคอกพอดี)*
- **ตำแหน่งประตู BossGates ใหม่:** `Gate_01` อยู่ที่ `GateZ = -418` และ `Gate_02` อยู่ที่ `GateZ = -580` *(อัปเดต Attribute บน `Workspace.RunwayValley.BossGates` และเลื่อน `Stage_02`–`Stage_07` ตามแล้ว `Host.readMap()` อ่านอัตโนมัติ)*
- **ตำแหน่งจุด Spawn ไข่ 6 รัง** *(กระจายสมมาตรรอบทิศ 360° รัศมี ~26.8 Studs รอบวงบอส สามารถอ่านอัตโนมัติใน `Host.readMap()` จาก `workspace.Map.ForestDecor.EggSpawnSites:GetChildren()` ผ่าน Attribute `SlotIndex` และ `CenterPos` หรือใช้พิกัดตรงนี้ได้เลย)*:

| Slot | ชื่อ Model ใน `EggSpawnSites` | ตำแหน่ง (`CenterPos`) | โซน |
| :-: | :--- | :---: | :--- |
| **1** | `EggSite_01` | `(-14.5, 0.0, -287.5)` | หน้าซ้าย |
| **2** | `EggSite_02` | `(15.5, 0.0, -287.5)` | หน้าขวา |
| **3** | `EggSite_03` | `(-26.5, 0.0, -309.5)` | กลางซ้าย (ข้างวงบอส) |
| **4** | `EggSite_04` | `(27.5, 0.0, -309.5)` | กลางขวา (ข้างวงบอส) |
| **5** | `EggSite_05` | `(-14.5, 0.0, -331.5)` | หลังซ้าย (โซนลึกหลังบอส) |
| **6** | `EggSite_06` | `(15.5, 0.0, -331.5)` | หลังขวา (โซนลึกหลังบอส) |

**แนวทางทำงานของระบบ Spawn ไข่ 6 จุดฝั่ง Server (`Phase1.luau`):**
1. ด่าน Forest (`Stage = 1`) สามารถมีไข่เกิดพร้อมกันได้สูงสุด **6 ใบ** (1 ใบต่อ 1 รัง `EggSite_01`–`EggSite_06`) โดยสุ่ม `EggType` ของแต่ละใบอิงจากเรทในตาราง 2.1 (`MeadowEgg 52%`, `FrostwoodEgg 43%`, `DragonEgg 3%`, `PhoenixEgg 2%`)
2. ส่งไข่ทุกใบที่อยู่บนลาน/ถืออยู่/ตกพื้นเข้า `Snapshot.Eggs` โดยให้แต่ละใบมี **`Id` ไม่ซ้ำกัน**, **`Stage = 1`**, **`Position = CenterPos`**, **`EggType`**, **`WeightKg`**, และ **`Status`** (`"Available"` / `"Carried"` / `"Dropped"`)
3. เมื่อมีผู้เล่นเก็บไข่จากรังใดไปแล้ว ให้เริ่มตัวนับเวลา Respawn ไข่ใบใหม่ลงรังว่างนั้น (สุ่ม `EggType` + `WeightKg` ใหม่ตามเรทเดิม)
4. ฝั่ง Client (`WorldVisuals`) อัปเกรดการเรนเดอร์ให้ผูกตาม **`egg.Id`** แทน `egg.Stage` เรียบร้อยแล้ว สามารถแสดงไข่ 3D ทั้ง 6 ใบบนรังทั้ง 6 จุดพร้อมกันได้ทันที

### 2.3 API / Snapshot Contract ที่ฝั่ง Client (Gemini) เชื่อมต่อรอไว้แล้ว

ฝั่ง Client อ่านฟิลด์ **`EggType: string?`** จาก 4 ตำแหน่งต่อไปนี้ (ย้อนหลังเข้ากันได้ 100% หากยังเป็น `nil` จะ Fallback เป็น `"MeadowEgg"` สำหรับ Stage 1):

1. **`Snapshot.Eggs[i].EggType`** *(ไข่บนลานบอส / ตอนถือบนหลัง / ตอนตกพื้น)*
   - `WorldVisuals` จะสลับโมเดลไข่ 3D (`MeadowEgg` / `FrostwoodEgg` / `DragonEgg` / `PhoenixEgg`) พร้อมสีป้ายและชื่อไข่บนหัวไข่โดยอัตโนมัติ
2. **`Snapshot.Player.Nest.Eggs[i].EggType` และ `Snapshot.Riders[i].Nest.Eggs[i].EggType`** *(ไข่ที่กำลังฟักอยู่ในรังของแต่ละบ้าน)*
   - `WorldVisuals` จะวางโมเดลไข่ตรงชนิดลงในรัง (รวมถึงบ้านของผู้เล่นอื่น) และขึ้นป้ายชื่อไข่ + น้ำหนัก + เวลานับถอยหลัง เช่น `Dragon Egg • 2.4 kg • READY!`
   - **DataStore:** ควรบันทึก `EggType` ลงในข้อมูล Nest Egg ของผู้เล่นด้วย เพื่อไม่ให้ไข่เปลี่ยนชนิดหลังออกเข้าเกมใหม่
3. **`Snapshot.Player.Pets[i].EggType`** *(optional)*
   - `HatchShow` จะใช้ค่า `pet.EggType` ในการแสดงเปลือกไข่ที่แตกระหว่างแอนิเมชันฟักไข่ (ถ้าไม่ได้ส่งมา Client มีตัวช่วย `ModelFactory.InferEggType(pet.Species, pet.OriginStage)` แมปให้ตรงกับสัตว์ทั้ง 10 ตัวไว้แล้ว)
4. **คำนวณ `Odds` รวมตอนฟักไข่:**
   - สำหรับไข่ Legendary (`DragonEgg`, `PhoenixEgg`) สัตว์ในไข่คือ 100% (`SpeciesOdds = 1` หรือคูณรวมกับโอกาสออกไข่ `33.3` / `50` ตามแนวทางการโชว์ตัวเลข 1 in X ใน `HatchShow`)

---

## ส่วนที่ 3: แก้ไขจุด Spawn ให้ผู้เล่นเกิดที่บ้าน/คอกของตัวเอง (`Pen_01`–`Pen_07`)

**ไฟล์เป้าหมายฝั่ง Backend:**
- `ServerScriptService/CoreSystems/Network/Host`

### เหตุผลที่ต้องทำฝั่ง Server (`Host.luau`)
1. ปัจจุบันทุกคนเกิดรวมกันที่ `Workspace.HollowLobby.VillageGreen.LobbySpawn` `(0, 0, 0)` แต่คอกของผู้เล่นแต่ละคน (`Pen_01`–`Pen_07`) ถูกจัดสรรแบบ Dynamic ใน `Host.luau` (`world:join`)
2. `Player.RespawnLocation` ทำงานได้เฉพาะฝั่ง Server เท่านั้น และใน `Host.luau` (บรรทัด 101–113) มีระบบ **Anti-Teleport (Travel Budget)** หากฝั่ง Client วาร์ปตัวละครไปหน้าบ้านเอง Server จะดึงตัวผู้เล่นกลับไปจุดเดิมทันที

### แนวทางแก้ไขใน `ServerScriptService/CoreSystems/Network/Host`
1. ใน `readMap()` คำนวณจุดเกิดหน้าบ้านของแต่ละคอก (`SpawnCF`) เก็บไว้ใน `pens[i]` โดยวางอยู่ด้านในลานหน้าประตูบ้าน หันหน้าออกทางประตูรั้ว (โล่ง ไม่ทับรั้ว บ้าน รังไข่ หรือหุ่นฝึก):
   ```lua
   local eCF = pen.Entrance:GetBoundingBox()
   local pCF = pen.Pasture.CFrame
   local outVec = Vector3.new(eCF.Position.X - pCF.Position.X, 0, eCF.Position.Z - pCF.Position.Z).Unit
   local spawnPos = Vector3.new(eCF.Position.X, 4.0, eCF.Position.Z) - outVec * 8
   local spawnCF = CFrame.lookAt(spawnPos, spawnPos + outVec)
   ```
   *(หรือหากอยากให้เกิดด้านนอกหน้าประตูรั้วพอดี ให้ใช้ `+ outVec * 6` แทน `- outVec * 8`)*
2. ใน `attach(player)` หลัง `world:join(player.UserId, clock())` สำเร็จ:
   - ผูก `player.CharacterAdded` (และเช็ก `player.Character` ที่มีอยู่แล้วตอนเข้าเกม) ให้ย้าย `HumanoidRootPart.CFrame = pen.SpawnCF` พร้อมรีเซ็ต `AssemblyLinearVelocity = Vector3.zero` และอัปเดตตัวแปร Anti-Teleport ทันที:
     ```lua
     c.last, c.at, c.budget = pen.SpawnCF.Position, clock(), 12
     ```
   - ใช้ `task.defer` / รอ `HumanoidRootPart` พร้อม แล้ววาร์ปไปที่ `pen.SpawnCF` ทั้งตอน **เข้าเกมครั้งแรก** และตอน **Respawn หลังตาย** (และยกเลิก Connection ใน `PlayerRemoving`)
   - *(ทางเลือกเสริม: สร้าง `SpawnLocation` ซ่อนไว้ที่ `pen.SpawnCF` ของแต่ละคอกแล้วตั้ง `player.RespawnLocation = penSpawn` ควบคู่กันเพื่อไม่ให้ตัวละครโผล่แวบที่กลางหมู่บ้านก่อนย้าย)*

### พิกัดอ้างอิงจุดเกิดหน้าบ้านทั้ง 7 คอก (ตรวจสอบจาก `Workspace.HollowLobby.Paddocks`)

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

## ส่วนที่ 4: สิ่งที่ฝั่ง Frontend / Client (Gemini) ดำเนินการเสร็จแล้วใน Studio

- **โมเดลสัตว์เลี้ยงด่าน Forest ใหม่ทั้ง 10 ตัว (`ForestPetBuilders` + `ModelFactory`):**
  - สไตล์ Roblox Stud-Voxel แยกโครงสร้างเฉพาะสายพันธุ์ครบ 10 ตัว (`Puppy`, `Cat`, `Bunny`, `Fox`, `Wolf`, `Bear`, `GoldenLion`, `FrostWolf`, `BabyDragon`, `Phoenix` 2 ขาแท้)
  - สัตว์ปีก (`BabyDragon`, `Phoenix`) ลอยเหนือพื้นอย่างพอดี มีข้อต่อปีก 2 ท่อน (`WingL/R` → `WingTipL/R`) พร้อมแอนิเมชันบินตามหลักอากาศพลศาสตร์และซิงก์จังหวะลอยตัวกับ `RiderPose`
- **โมเดลบอสใหม่ Stage 01 (`ForestGolem`) + AI เดินไล่ตามและทุบโจมตีในเขตป่า** (`ModelFactory` + `WorldVisuals`) และลบโมเดลเก่า 7 ตัวออกจากฝั่ง Client แล้ว *(หมายเหตุเสริม: หากต้องการลบสัตว์เริ่มต้นเก่า `"Fennec"` ออกจาก Backend ด้วย สามารถเปลี่ยน Starter Pet ใน `ServerScriptService/CoreSystems/Services/Pets` เป็น `"Puppy"` ได้เลย)*
- **โมเดลไข่ด่าน Forest ใหม่ครบทั้ง 4 แบบ (`ModelFactory.BuildVoxelEgg`):**
  - `MeadowEgg` (37 ชิ้น), `FrostwoodEgg` (30 ชิ้น), `DragonEgg` (39 ชิ้น), `PhoenixEgg` (43 ชิ้น) ระดับก้นไข่ตรงกันทุกใบ (`bottomY = -1.73`) วางพอดีบนรังและอานหลัง
  - เชื่อมต่อใน `WorldVisuals`, `Stud/Draw` (`Egg:MeadowEgg` ฯลฯ) และ `Stud/HatchShow` เรียบร้อยแล้ว ทดสอบใน Playtest ผ่าน 0 Error
