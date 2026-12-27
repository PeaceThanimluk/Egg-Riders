# Egg Riders • feature/stage2 • Backend v0.14.0

แก้เฉพาะ `src/server` และ `src/shared` ของโปรเจกต์ Antigravity ตาม Rojo mapping เดิม ดูชนิดข้อมูลและพารามิเตอร์ทั้งหมดใน `src/shared/NetworkNames.luau` ไม่มี Remote ใหม่

## เริ่มเกมและตำแหน่งเกิด

- Host จอง Pen_01 ถึง Pen_07 และวางผู้เล่นเข้าด้านใน 8 studs จาก Entrance หันหน้าออก พร้อมรีเซ็ตความเร็วและค่าตรวจการเคลื่อนที่เมื่อเข้าเกมหรือเกิดใหม่
- คง Tutorial ของสาขานี้ ผู้เล่นเริ่มด้วยกระเป๋าว่าง เลือก Puppy, Cat หรือ Bunny ผ่าน `ChooseStarterPet(requestId, species)` ได้ครั้งเดียวใน Tutorial สัตว์เริ่มต้นมี OriginStage 0, WeightKg 1, PetScale 1 และขายไม่ได้

## ด่าน 2 และ Gate_02

- ใช้ `Snapshot.Bosses[2]` โดย `BossId = "DesertAnubis"` และ `DisplayName = "Anubis Guardian"` มี HP 1,800 ตีทุก 1.8 วินาที โอกาสใช้สกิลพิเศษ 50% เมื่อมีสกิลพร้อม เลือกเท่ากันเฉพาะสกิลที่พ้นคูลดาวน์ สกิล ForestGolem คงเดิม
- `DesertChase` ใช้จุดกลาง Stage_02 ตรงกับลาน DesertBossEnclosure เริ่มไล่ที่ 34 studs เลิกไล่เมื่อเกิน 36 วัดในแนวราบ จำกัดจุดกลางตัวบอสไว้ไม่เกิน 30 เผื่อขอบตัว 6 studs วิ่ง 12 studs/s หยุดห่าง 8 วางเส้นทางใหม่ทุก 0.2 วินาที
- ต้องผ่าน Forest ก่อนจึงจะตี Anubis หรือหยิบไข่ที่รังได้ เมื่อชนะ ผู้เล่นที่ทำดาเมจอย่างน้อย 10% (180 HP) ได้อาหารด่าน 2 จำนวน 4 และผ่าน Gate_02 เฉพาะตัวเอง ตรวจ `Player.StagesCleared >= 2` ฝั่งเซิร์ฟเวอร์ตรวจการข้ามที่ Z < GateZ − 4 ค่า XP 180 ต่อผู้ร่วมต่อสู้ แบ่งให้สัตว์ที่โจมตีตามสัดส่วนดาเมจของแต่ละตัว

| StrikeSkill | เป้าหมาย | ดาเมจ | ระยะ (studs) | ง้าง (วินาที) | คูลดาวน์สกิล (วินาที) |
|---|---|---:|---:|---:|---:|
| BasicAttack | ผู้ขี่เป้าหมาย | 26 | 17 | 0.55 | — |
| StaffSlam | ฟาดผู้ขี่คนเดิม ไม่เปลี่ยนเป้าถ้าหลบ | 46 | 17 | 0.85 | 6 |
| SandCleave | กวาดรอบตัว โดนผู้ขี่ในระยะคนละครั้ง | 32 | 18 | 1.05 | 10 |

- Client เล่นแอนิเมชันตาม `StrikeSkill` ครั้งเดียวต่อ `(Stage, Round, StrikeAt)` หันหา `StrikeUserId` ใช้ตำแหน่งจาก `Shared.BossPath.at(boss, now)` ส่วน Position เป็นศูนย์กลางลาน ใช้ `StrikeReach` วาดระยะเตือนและ `StrikeImpactAt` ซิงก์ VFX เวลาเริ่มกับเวลากระทบเป็นวินาทีตามนาฬิกาเซิร์ฟเวอร์ ข้ามการง้างที่หมดเวลาแล้ว ยกเลิกเมื่อบอสล้มหรือเปลี่ยนรอบ เซิร์ฟเวอร์วัดระยะตอนกระทบจริง ผู้เล่นหลบได้

## ไข่ฟรีจากบอส

### Forest

| EggType | โอกาสต่อรัง | โอกาสภายในไข่ก่อน Luck |
|---|---:|---|
| MeadowEgg | 52% | Puppy 55%, Bunny 28%, Bear 13%, GoldenLion 4% |
| FrostwoodEgg | 43% | Cat 55%, Fox 28%, Wolf 13%, FrostWolf 4% |
| DragonEgg | 3% | BabyDragon 100% |
| PhoenixEgg | 2% | Phoenix 100% |

- ForestGolem เริ่มตรงศูนย์กลางด่าน เมื่อชนะเปิดให้เก็บไข่ 90 วินาที จากนั้นบอสกลับใน 12 วินาที ตำแหน่งใช้ SlotIndex และ CenterPos จาก Workspace.Map.ForestDecor.EggSpawnSites และมีตำแหน่งสำรองเฉพาะจุดที่ขาด
- แต่ละด่านมีไข่ได้สูงสุด 6 ใบรวมที่ขนหรือตก แต่ละใบจองจุดเดิมจนฝากหรือหมดอายุ นับเวลาตั้งแต่หยิบ 12 วินาที ถ้ารังว่างและลานยังเปิดจึงเติมใบใหม่ สุ่มชนิดและน้ำหนักใหม่ เมื่อบอสเกิดใหม่จะไม่ล้างไข่ที่ขนหรือตก

### Desert

| EggType | โอกาสต่อรัง | โอกาสภายในไข่ก่อน Luck |
|---|---:|---|
| DuneEgg | 60% | SunFox 70%, SandJackal 25%, DuneScorpion 5% |
| OasisEgg | 35% | DawnStag 70%, OasisCobra 25%, SunScarab 5% |
| SolarEgg | 5% | SolarFalcon 100% |

- ด่าน 2 ใช้ `Workspace.Map.DesertDecor.EggSpawnSites` อ่าน SlotIndex และ CenterPos ทั้ง 6 จุด สุ่มแยกต่อรัง เปิด 90 วินาที เติมและเกิดบอสใหม่ด้วยเวลาเดียวกับ Forest ใช้สูตรน้ำหนักและ Mutation ด้านล่างทั้งสองด่าน
- รังเก่าด่าน 2 ที่ EggType เป็น nil คง Slot, WeightKg, HatchAt และเรทเดิม SunFox 70%, DawnStag 25%, FrostFang 5% โดยไม่มี EggOdds ห้ามสุ่มชนิดทับเมื่อโหลด FrostFang มี `LegacyOnly = true` ให้ Client แยกออกจากยอดสะสมชุดใหม่และยังแสดงให้เจ้าของเก่ารับรางวัลได้

### การต่อ Client และ Admin

- `Snapshot.Eggs[i]` ใช้ Id เป็นคีย์โมเดล ฟิลด์ Stage, SlotIndex (1 ถึง 6 ภายในแต่ละด่าน), Status, EggType, EggOdds, WeightKg, ShellFraction และ BaseDiameter ใช้ Position เมื่ออยู่บนพื้น หรือ CarrierUserId ระหว่างขน ให้กรอง Stage และเลือก Available หรือ Dropped ที่ใกล้ที่สุดในระยะ 9 studs
- `Player.Nest.Eggs[i]` และ `Riders[i].Nest.Eggs[j]` ใช้ Slot ของบ้านและ HatchAt จากเวลาเซิร์ฟเวอร์ ฟักหลังฝาก 15 วินาที ชนิดและน้ำหนักเดิมส่งถึง `Player.Pets[i]` สำหรับ HatchShow
- เรียกจาก ReplicatedStorage/Shared/Remotes ด้วย requestId ใหม่ทุกครั้ง ใช้ PickUpEgg(requestId, eggId), AttackCarrier(requestId, targetUserId, eggId), PlaceEgg(requestId, eggId), HatchEgg(requestId, eggId) โดย eggId เป็น string และ targetUserId เป็น number
- แอดมินใช้ `egg DuneEgg 2`, `egg OasisEgg 2`, `egg SolarEgg 2` หรือ `egg - 2` เพื่อสุ่ม ส่ง `AdminCommand(requestId, "egg", eggType, 2)` โดย eggType เป็น string ตามตารางหรือ "-" และ stage เป็น number ได้ไข่พร้อมฟักในรังของตน ชนิดผิดด่านคืน BAD_REQUEST

## Mutation และน้ำหนัก

| ระดับ | โอกาส | HP | Damage | รายได้ต่อวินาที |
|---|---:|---:|---:|---:|
| None (nil) | 57.5% | ×1 | ×1 | ×1 |
| Silver | 30% | ×1.25 | ×1.20 | ×1.5 |
| Gold | 10% | ×1.60 | ×1.50 | ×2.5 |
| Diamond | 2% | ×2.20 | ×2 | ×5 |
| Rainbow | 0.5% | ×3.20 | ×3 | ×10 |

- สุ่มแยกจากสายพันธุ์เมื่อฟัก 1,000,000 ตั๋ว Silver คงที่ Luck เพิ่ม Gold ขึ้นไปจากส่วน None เท่านั้น ค่าที่แสดง Odds = EggOdds × SpeciesOdds × MutationOdds ตามเรทฐาน หัวข้อที่เป็น nil ให้คิดเป็น 1 ตัวปกติแสดงเรทสายพันธุ์รวมทุก Mutation
- ปัด math.round หลัง Mutation แล้วคูณ 1 + 0.15 × log2(kg) ปัดขึ้น คง Speed ราคาขายอิงรายได้สุดท้าย อย่าคูณซ้ำบน Client
- ไข่ใหม่เริ่ม 10 กก. โอกาสหนักอย่างน้อย k กก. เท่ากับ 15/(k+5) สำหรับจำนวนเต็ม k ตั้งแต่ 10 ขึ้นไป คงน้ำหนักเก่าที่ต่ำกว่า 10 ได้
- ใช้ Shared/EggWeight.scale(kg, originalBounds, clearance?) และ baseScale(kg, originalBounds) กับขนาดดั้งเดิม MaxHeight 7.45, MaxDiameter 9.20, MaxBaseDiameter 13.1 studs และ MaxPetScale 2.25 กรณีไม่มีช่องว่างเหลือ scale คืน 0 ให้ปรับตำแหน่งก่อนใช้ ScaleTo
- ใช้ PetScale จาก PetData หรือ MountScale, HeldScale, PenScales[j] จาก Rider ส่งน้ำหนักคู่กันด้วย MountWeightKg, HeldWeightKg, PenWeightKg[j] จับคู่ด้วย PenPetIds[j] คง PenWeights, PenRarities, MountHP และ MountMaxHP ให้ Client เดิม ไม่ต้องขยายซ้ำด้วยตัวคูณชั่วคราว

## ข้อมูลคงอยู่และการทดสอบ

- Data/NestStore ใช้ EggRiders_Nest_v1 คีย์ u_<UserId> เฉพาะเซิร์ฟเวอร์ที่เผยแพร่ บันทึก Capacity และ Eggs ที่ฝากแล้ว แต่ละใบมี Slot, Stage, EggType, WeightKg, HatchAt กำหนด Id ใหม่ตอนโหลด ข้อมูลอื่นรวมถึงสัตว์ที่ฟักแล้วและเงินยังเป็นรายรอบ
- ใช้ UpdateAsync ตรวจ Session และ Until ล็อก 120 วินาที ต่ออายุทุก 40 วินาที ตั้งบันทึกภายในประมาณ 5 วินาทีหลังรังเปลี่ยน และบันทึกเมื่อออกหรือปิดเซิร์ฟเวอร์ หากเปิดรังไม่ได้ใน 4 ครั้งจะขอให้ผู้เล่นเข้าใหม่เพื่อหลีกเลี่ยงการเขียนทับ
- `Tests/Phase1Tests` มี 54 กรณี ครอบคลุม Tutorial, การหลบและคูลดาวน์สกิล Anubis, ระยะไล่ล่า, Gate_02 ที่ 179 และ 180 ดาเมจ, การชิงไข่ 6 รัง, การนับตั๋วสุ่ม, คำสั่ง Admin, น้ำหนัก, Mutation, ราคาขาย และโหลดเซฟเก่าผ่าน DataStore จำลอง
