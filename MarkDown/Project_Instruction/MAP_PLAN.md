# Egg Riders • feature/stage2 • Backend v0.14.0

แก้เฉพาะ `src/server` และ `src/shared` ของโปรเจกต์ Antigravity ตาม Rojo mapping เดิม ดูชนิดข้อมูลและพารามิเตอร์ทั้งหมดใน `src/shared/NetworkNames.luau` Remote ที่เพิ่มใน v0.14.0 มีสองตัว ดูหัวข้อ Charm ที่ห้อยคอและลูกเต๋า

## เริ่มเกมและตำแหน่งเกิด

- Host จอง Pen_01 ถึง Pen_07 และวางผู้เล่นเข้าด้านใน 8 studs จาก Entrance หันหน้าออก พร้อมรีเซ็ตความเร็วและค่าตรวจการเคลื่อนที่เมื่อเข้าเกมหรือเกิดใหม่
- คง Tutorial ของสาขานี้ ผู้เล่นเริ่มด้วยกระเป๋าว่าง เลือก Puppy, Cat หรือ Bunny ผ่าน `ChooseStarterPet(requestId, species)` ได้ครั้งเดียวใน Tutorial สัตว์เริ่มต้นมี OriginStage 0, WeightKg 1, PetScale 1 และขายไม่ได้
- คงสกิลของ ForestGolem และ FrostDragon ใน Services/Boss/Skills

## ไข่ฟรีจากบอส

| EggType | โอกาสต่อรัง | โอกาสภายในไข่ก่อน Luck |
|---|---:|---|
| MeadowEgg | 52% | Puppy 55%, Bunny 28%, Bear 13%, GoldenLion 4% |
| FrostwoodEgg | 43% | Cat 55%, Fox 28%, Wolf 13%, FrostWolf 4% |
| DragonEgg | 3% | BabyDragon 100% |
| PhoenixEgg | 2% | Phoenix 100% |

- ForestGolem เริ่มตรงศูนย์กลางด่าน เมื่อชนะเปิดให้เก็บไข่ 90 วินาที จากนั้นบอสกลับใน 12 วินาที ตำแหน่งใช้ SlotIndex และ CenterPos จาก Workspace.Map.ForestDecor.EggSpawnSites และมีตำแหน่งสำรองเฉพาะจุดที่ขาด
- ไข่ Forest มีได้สูงสุด 6 ใบรวมที่ขนหรือตก แต่ละใบจองจุดเดิมจนฝากหรือหมดอายุ นับเวลาตั้งแต่หยิบ 12 วินาที ถ้ารังว่างและลานยังเปิดจึงเติมใบใหม่ สุ่มชนิดและน้ำหนักใหม่ เมื่อบอสเกิดใหม่จะไม่ล้างไข่ที่ขนหรือตก
- ด่าน 2 คงไข่สนามหนึ่งใบและนับเวลาเกิดบอสตั้งแต่บอสแพ้ ไข่ที่ขนอยู่แยกจากรอบใหม่ EggType และ EggOdds เป็น nil สุ่ม SunFox 70%, DawnStag 25%, FrostFang 5%
- `Snapshot.Eggs[i]` ใช้ Id เป็นคีย์โมเดล ฟิลด์ Stage, SlotIndex (เฉพาะ Forest), Status, EggType, EggOdds, WeightKg, ShellFraction และ BaseDiameter ใช้ Position เมื่ออยู่บนพื้น หรือ CarrierUserId ระหว่างขน ให้กรอง Stage และเลือก Available หรือ Dropped ที่ใกล้ที่สุดในระยะ 9 studs
- `Player.Nest.Eggs[i]` และ `Riders[i].Nest.Eggs[j]` ใช้ Slot ของบ้านและ HatchAt จากเวลาเซิร์ฟเวอร์ ฟักหลังฝาก 15 วินาที ชนิดและน้ำหนักเดิมส่งถึง `Player.Pets[i]` สำหรับ HatchShow
- เรียกจาก ReplicatedStorage/Shared/Remotes ด้วย requestId ใหม่ทุกครั้ง ใช้ PickUpEgg(requestId, eggId), AttackCarrier(requestId, targetUserId, eggId), PlaceEgg(requestId, eggId), HatchEgg(requestId, eggId) โดย eggId เป็น string และ targetUserId เป็น number
- แอดมินใช้ AdminCommand(requestId, "egg", eggType, stage) เพื่อเพิ่มไข่พร้อมฟักในรังของตน ใช้ชนิดในตารางหรือ "-" สำหรับสุ่ม ด่าน 2 ต้องใช้ "-" เท่านั้น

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

## Charm ที่ห้อยคอและลูกเต๋า

- ร้าน Charm Shop ตั้งกลางลานหมู่บ้าน สร้างฝั่ง Client ใน `UI/World/CharmShop` เดินเข้ากรอบเส้นประแล้วหน้าต่าง `UI/Panels/CharmShopPanel` เปิดเอง เดินออกแล้วปิดเอง
- ชื่อ ราคา และลูกเต๋าของทั้ง 18 แบบอยู่ใน `Shared/CharmCatalog` ที่เดียว เซิร์ฟเวอร์อ่านราคาจากสำเนาของตัวเอง Client ส่งเฉพาะ charmId
- `BuyNeckCharm(requestId, charmId)` หักเงินแล้วใส่ให้ทันที ได้รหัส OK, NO_COINS, ALREADY_OWNED หรือ BAD_REQUEST ส่วน `EquipNeckCharm(requestId, charmId)` ใส่ชิ้นที่มีอยู่แล้ว ได้รหัส OK, NO_CHARM หรือ UNCHANGED
- `Player.NeckCharms` คือที่มี `Player.NeckCharm` คือที่ใส่อยู่ ส่วน `Riders[i].NeckCharm` ให้ `UI/World/NeckCharmVisuals` แสดงที่คอของทุกคน
- ตอน HatchEgg เซิร์ฟเวอร์ทอยลูกเต๋าของ charm ที่ใส่อยู่ ลูกขาวออก 1 ถึง 6 ลูกทอง 2 ถึง 6 ลูกรุ้ง 4 ถึง 6 แล้วคูณทุกหน้าเป็น Luck ผลอยู่ใน `Player.LastRoll` (CharmId, Values, Luck, PetId) ให้ `UI/Panels/DiceShow` เล่นก่อน HatchShow
- น้ำหนักสัตว์ = น้ำหนักไข่ × √Luck และโอกาส Gold ขึ้นไป × (1 + 0.5 × log6(Luck)) ค่า Odds ที่แสดงยังเป็นเรทฐาน ถ้าไม่ใส่ charm ผลการฟักเหมือนเดิมทุกอย่าง
- แยกจาก Lucky Charm ที่ดรอปจากบอสซึ่งเพิ่ม Luck % ของสายพันธุ์ ใส่พร้อมกันได้อย่างละหนึ่งชิ้น ของที่ซื้อเป็นรายรอบเหมือนเงินและสัตว์ ยังไม่บันทึกใน NestStore

## ข้อมูลคงอยู่และการทดสอบ

- Data/NestStore ใช้ EggRiders_Nest_v1 คีย์ u_<UserId> เฉพาะเซิร์ฟเวอร์ที่เผยแพร่ บันทึก Capacity และ Eggs ที่ฝากแล้ว แต่ละใบมี Slot, Stage, EggType, WeightKg, HatchAt กำหนด Id ใหม่ตอนโหลด ข้อมูลอื่นรวมถึงสัตว์ที่ฟักแล้วและเงินยังเป็นรายรอบ
- ใช้ UpdateAsync ตรวจ Session และ Until ล็อก 120 วินาที ต่ออายุทุก 40 วินาที ตั้งบันทึกภายในประมาณ 5 วินาทีหลังรังเปลี่ยน และบันทึกเมื่อออกหรือปิดเซิร์ฟเวอร์ หากเปิดรังไม่ได้ใน 4 ครั้งจะขอให้ผู้เล่นเข้าใหม่เพื่อหลีกเลี่ยงการเขียนทับ
- Tests/Phase1Tests มี 51 กรณี ทั้ง Tutorial, Charm ที่ห้อยคอ, สกิลบอส, การชิงไข่ 6 รัง, ด่าน 2 ข้ามรอบ, น้ำหนัก, Mutation, ราคาขาย และ DataStore จำลอง ตรวจในหน่วยความจำโดยไม่แก้ไฟล์ Studio ไม่ได้ทดสอบการบันทึกบนเซิร์ฟเวอร์จริง
