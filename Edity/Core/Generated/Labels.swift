// Generated from the web repo by scripts/build-app-models.mjs. Do not edit by hand.

import Foundation

/// Thai words for the values the server sends, in the order the website shows them.
enum Labels {
    static let campaignGoals = LabelMap([
        ("organic", "รีวิวลงช่องครีเอเตอร์"),
        ("ugc_ads", "คลิปไว้ยิงแอด"),
        ("affiliate", "ปักตะกร้า แบ่งค่าคอม"),
        ("barter", "ส่งสินค้าแลกรีวิว"),
    ])
    static let campaignMemberStatus = LabelMap([
        ("invited", "รอตอบรับ"),
        ("declined", "ไม่สะดวกรับ"),
        ("applied", "พร้อมรับงาน"),
        ("selected", "จ้างแล้ว"),
        ("shipped", "ส่งสินค้าแล้ว"),
        ("draft_submitted", "รอตรวจร่าง"),
        ("approved", "อนุมัติแล้ว"),
        ("posted", "โพสต์แล้ว"),
        ("completed", "ปิดงาน"),
    ])
    static let contentStyles = LabelMap([
        ("honest", "รีวิวตรง ๆ"),
        ("funny", "ตลก"),
        ("story", "เล่าเรื่อง"),
        ("howto", "สอนใช้ ทีละขั้น"),
        ("aesthetic", "ภาพสวย มินิมอล"),
        ("unbox", "แกะกล่อง"),
        ("voiceover", "พากย์เสียง ไม่ออกหน้า"),
        ("daily", "ชีวิตประจำวัน"),
        ("live", "ไลฟ์ขายของ"),
        ("beforeafter", "ก่อน-หลังใช้"),
    ])
    static let crmStages = LabelMap([
        ("lead", "ทักมา/สนใจ"),
        ("quoted", "ส่งเรตการ์ด"),
        ("waiting_sample", "รอสินค้าตัวอย่าง"),
        ("producing", "กำลังถ่าย/ตัด"),
        ("draft_sent", "ส่งร่างแล้ว"),
        ("waiting_pay", "รอโอนเงิน"),
        ("done", "จบงาน"),
    ])
    static let dealTypes = LabelMap([
        ("paid", "ค่าจ้างต่อชิ้น"),
        ("affiliate", "ค่าคอมมิชชัน"),
        ("barter", "สินค้าแลกรีวิว"),
        ("retainer", "จ้างรายเดือน"),
    ])
    static let employerKinds = LabelMap([
        ("shop", "ร้านค้าออนไลน์"),
        ("brand", "แบรนด์"),
        ("agency", "เอเจนซี"),
        ("person", "บุคคลทั่วไป"),
    ])
    static let marketCategories = LabelMap([
        ("beauty", "บิวตี้/สกินแคร์"),
        ("fashion", "แฟชั่น"),
        ("food", "อาหาร/คาเฟ่"),
        ("travel", "ท่องเที่ยว/ที่พัก"),
        ("mom", "แม่และเด็ก"),
        ("pet", "สัตว์เลี้ยง"),
        ("tech", "ไอที/แกดเจ็ต"),
        ("home", "บ้านและของใช้"),
        ("health", "สุขภาพ/ฟิตเนส"),
        ("ugc", "UGC ไม่ลงช่อง"),
        ("live", "ไลฟ์ขายของ"),
    ])
    static let paymentKinds = LabelMap([
        ("credits", "เติมเครดิต"),
        ("pro_plan", "แพ็กเกจ Pro"),
        ("employer_pro", "Employer Pro"),
        ("agency_plan", "Agency"),
        ("ugc_pack", "แพ็กคลิป UGC"),
        ("style_pack", "Style Pack"),
        ("order", "ค่าจ้างงาน"),
        ("campaign", "ค่าจ้างทั้งแคมเปญ"),
        ("job_featured", "ดันประกาศงาน"),
        ("profile_boost", "ดันโปรไฟล์"),
    ])
    static let plannerStatus = LabelMap([
        ("idea", "ไอเดีย"),
        ("script", "เขียนสคริปต์"),
        ("shoot", "ถ่าย"),
        ("edit", "ตัดต่อ"),
        ("ready", "รอโพสต์"),
        ("posted", "โพสต์แล้ว"),
    ])
    static let platforms = LabelMap([
        ("tiktok", "TikTok"),
        ("instagram", "Instagram"),
        ("youtube", "YouTube"),
        ("facebook", "Facebook"),
        ("lemon8", "Lemon8"),
        ("shopee", "Shopee Video"),
        ("x", "X"),
    ])
    static let removedNotes = LabelMap([
        ("message", "ทีม Edity นำข้อความนี้ออกแล้ว มีแค่คุณที่ยังเห็น"),
        ("job", "ทีม Edity นำประกาศนี้ออกแล้ว มีแค่คุณที่ยังเห็น และจ้างจากประกาศนี้ไม่ได้ งานที่จ่ายเงินแล้วทำต่อได้ตามเดิม"),
        ("service", "ทีม Edity นำบริการนี้ออกแล้ว มีแค่คุณที่ยังเห็น แก้ไขหรือเปิดขายไม่ได้ งานที่จ่ายเงินแล้วทำต่อได้ตามเดิม"),
        ("review", "ทีม Edity นำรีวิวนี้ออกแล้ว มีแค่คุณที่ยังเห็น"),
        ("template", "ทีม Edity นำเทมเพลตนี้ออกแล้ว มีแค่คุณที่ยังเห็น แก้ไขหรือเผยแพร่ไม่ได้"),
        ("style_pack", "ทีม Edity นำ Style Pack นี้ออกแล้ว มีแค่คุณที่ยังเห็น แก้ไขหรือเปิดขายไม่ได้ คนที่มีอยู่แล้วใช้ต่อได้"),
    ])
    static let reportOutcomes = LabelMap([
        ("action_taken", "ผิดกฎ จัดการแล้ว"),
        ("no_action", "ไม่พบว่าผิดกฎ"),
    ])
    static let reportReasons = LabelMap([
        ("scam", "หลอกลวง หรือชวนโอนเงินนอก Edity"),
        ("harassment", "คุกคาม ดูหมิ่น หรือข่มขู่"),
        ("sexual", "เนื้อหาทางเพศ"),
        ("danger", "รุนแรง อันตราย หรือผิดกฎหมาย"),
        ("fake", "แอบอ้าง หรือให้ข้อมูลเท็จ"),
        ("copyright", "ใช้ผลงานคนอื่นโดยไม่ได้รับอนุญาต"),
        ("spam", "สแปม หรือโพสต์ซ้ำ ๆ"),
        ("other", "เรื่องอื่น"),
    ])
    static let reportTargets = LabelMap([
        ("user", "ผู้ใช้"),
        ("message", "ข้อความในแชต"),
        ("job", "ประกาศงาน"),
        ("service", "บริการ"),
        ("review", "รีวิว"),
        ("template", "เทมเพลต"),
        ("style_pack", "Style Pack"),
    ])
    static let reviewTags = LabelMap([
        ("caption", "แก้ข้อความ/ซับ"),
        ("pace", "ตัดให้ไวขึ้น"),
        ("music", "ลดเสียงเพลง"),
        ("fda", "แก้คำเสี่ยง อย."),
        ("visual", "ปรับภาพ/สินค้า"),
        ("hook", "ปรับ Hook เปิด"),
    ])
    static let sourceRemoved = LabelMap([
        ("service", "ไปต่อไม่ได้เพราะทีม Edity นำบริการนี้ออกแล้ว ยกเลิกออเดอร์นี้ได้"),
        ("job", "ไปต่อไม่ได้เพราะทีม Edity นำประกาศงานนี้ออกแล้ว ยกเลิกออเดอร์นี้ได้"),
    ])
    static let imageLooks = LabelMap([
        ("photo-cutout", "ภาพถ่ายจริงแบบไดคัท พื้นหลังโปร่ง เหมือนสติกเกอร์ตัดขอบ"),
        ("realistic", "ภาพสมจริงเต็มกรอบ"),
        ("cartoon", "การ์ตูนลายเส้นสดใส"),
        ("painting", "ภาพวาดสีน้ำ / สีไม้"),
        ("3d", "3D น่ารัก แบบของเล่น"),
        ("flat-icon", "ไอคอนแบนเรียบง่าย"),
    ])
    static let imageStudioStyles = LabelMap([
        ("editorial-photo", "ภาพถ่าย Editorial คลีน"),
        ("mood-scene", "ภาพบุคคล / ฟีลลิ่ง / ฉาก"),
        ("product-cutout", "ไดคัทพื้นหลังโปร่ง"),
        ("cute-sticker", "ภาพวาดน่ารัก (ไดคัท)"),
        ("3d-clean", "3D คลีน (ไดคัท)"),
        ("watercolor", "สีน้ำละมุน"),
    ])
    static let imageStudioStylesDesc = LabelMap([
        ("editorial-photo", "ภาพถ่ายสมจริง แสงธรรมชาติ โทนมินิมอลเหมือนภาพ Pinterest / นิตยสาร"),
        ("mood-scene", "ภาพคน ฉาก หรือบรรยากาศตามที่เล่าในคลิป เช่น หนุ่มเสื้อลินินริมทะเล"),
        ("product-cutout", "วัตถุ ส่วนผสม หรือโน้ตกลิ่นถ่ายสตูดิโอชัด พื้นหลังโปร่งพร้อมแปะบนคลิป"),
        ("cute-sticker", "ลายเส้นสะอาดน่ารัก สไตล์สติกเกอร์ครีเอเตอร์ พื้นหลังโปร่ง"),
        ("3d-clean", "โมเดล 3D เงาสวยสไตล์มินิมอล พื้นหลังโปร่ง"),
        ("watercolor", "ภาพวาดสีน้ำโทนอุ่นนุ่มนวล เหมาะคลิปรีวิวบิวตี้/Lemon8"),
    ])
    static let imageStudioStylesLook = LabelMap([
        ("editorial-photo", "realistic"),
        ("mood-scene", "realistic"),
        ("product-cutout", "photo-cutout"),
        ("cute-sticker", "cartoon"),
        ("3d-clean", "3d"),
        ("watercolor", "painting"),
    ])
    static let lookNames = LabelMap([
        ("photo-cutout", "ภาพจริงไดคัท"),
        ("realistic", "ภาพถ่ายเต็มกรอบ"),
        ("cartoon", "การ์ตูน"),
        ("painting", "ภาพวาดสีน้ำ"),
        ("3d", "3D น่ารัก"),
        ("flat-icon", "ไอคอนแบน"),
    ])
    static let stylePresets = LabelMap([
        ("kol-review", "รีวิว/ป้ายยาสไตล์ KOL มือโปร — การ์ดชื่อสินค้า 3 ชั้นด้านบน (เลข+แบรนด์+รุ่น), โน้ตสั้นไร้กล่องด้านล่าง (*เนื้อบางเบา* / #ซ้ำแน่นอน), ฮุกเหลืองอุ่น, เสียงพูดชัดนำ เอฟเฟกต์คมเฉพาะจังหวะสำคัญ"),
        ("beauty-glam", "บิวตี้/น้ำหอมคลีน Editorial — ตัวหนังสือขาวบางสะอาด เงานุ่ม ไร้กล่อง ไร้ขอบหนา แค่หัวเรื่องและป้ายชื่อแบรนด์/สีแบบไม่บังหน้า เสียงจริงคมชัด ลื่นหู"),
        ("teen-fast", "วัยรุ่นจังหวะสนุก — ตัดช่วงเงียบกระชับกำลังดี ฮุกเหลืองคม คำเน้นสั้นเด้งจังหวะมุก ซูมเน้นช็อตเด็ด เอฟเฟกต์พอสนุก"),
        ("tiktok-shop", "ขายของ TikTok Shop — ฮุกชัดใน 3 วิแรก หัวข้อสินค้า ป้ายราคา ปุ่ม CTA กดตะกร้า ตรวจคำเคลม อย./TikTok Shop"),
        ("honest-review", "รีวิวจริงใจ/ลิสต์รันข้อ — ตัดเฉพาะเดดแอร์ยาว เก็บจังหวะเล่าเรื่องธรรมชาติ ลิสต์รันข้อหรือโน้ตสะอาด ฟังสบายไม่ยัดเอฟเฟกต์"),
        ("lemon8-minimal", "มินิมอล Lemon8 — 3:4 ฟอนต์สะอาดบางหรือลายมือ เงานุ่มไร้กล่อง ไม่มีเสียงเอฟเฟกต์รก โทนภาพนุ่มนวล"),
        ("custom", "กำหนดเองตามคำสั่ง"),
    ])
    static let templateCategories = LabelMap([
        ("perfume", "น้ำหอม"),
        ("skincare", "สกินแคร์"),
        ("beauty", "เมคอัพ"),
        ("supplement", "อาหารเสริม"),
        ("food", "อาหาร/เครื่องดื่ม"),
        ("fashion", "แฟชั่น"),
        ("home", "ของใช้ในบ้าน"),
        ("gadget", "แกดเจ็ต"),
        ("shop", "โปร/ลดราคา"),
        ("review", "รีวิวทั่วไป"),
        ("tutorial", "สอน/ทีละขั้น"),
        ("vlog", "วล็อก"),
        ("travel", "ท่องเที่ยว"),
        ("meme", "มีม/ตลก"),
    ])
    static let actionLabel = LabelMap([
        ("pay", "ชำระเงินเข้า Safe Pay"),
        ("submit_draft", "ส่งร่างให้ตรวจ"),
        ("request_revision", "ขอแก้ร่าง"),
        ("approve_draft", "อนุมัติร่าง"),
        ("submit_post", "แนบลิงก์โพสต์"),
        ("confirm_post", "ยืนยันโพสต์และปล่อยเงิน"),
        ("cancel", "ยกเลิกออเดอร์"),
        ("dispute", "แจ้งปัญหา"),
        ("set_tracking", "บันทึกเลขพัสดุ"),
        ("confirm_received", "ยืนยันรับสินค้าแล้ว"),
        ("submit_spark_code", "ส่งรหัส Spark Ads"),
        ("handoff_project", "ส่งไฟล์โปรเจกต์ Edity"),
        ("accept_terms", "ตกลงเงื่อนไขงาน"),
    ])
    static let availability = LabelMap([
        ("open", "รับงานอยู่"),
        ("limited", "รับได้อีกไม่กี่งาน"),
        ("closed", "ปิดรับงานชั่วคราว"),
    ])
    static let availabilityMark = LabelMap([
        ("open", "tick"),
        ("limited", "now"),
        ("closed", "strike"),
    ])
    static let captionMode = LabelMap([
        ("selective-focus", "ขึ้นเฉพาะคำสำคัญ"),
        ("full-punchy", "ซับทุกประโยค จังหวะเร็ว"),
        ("full-clean", "ซับเต็ม เรียบ"),
        ("none", "ไม่มีซับ"),
    ])
    static let jobGoal = LabelMap([
        ("organic", "รีวิวลงช่องครีเอเตอร์"),
        ("ugc_ads", "คลิปไว้ยิงแอด"),
        ("affiliate", "ปักตะกร้า แบ่งค่าคอม"),
        ("barter", "ส่งสินค้าแลกรีวิว"),
    ])
    static let jobGoalSub = LabelMap([
        ("organic", "ครีเอเตอร์ลงคลิปในช่องของตัวเอง"),
        ("ugc_ads", "แบรนด์ได้ไฟล์คลิปไปใช้เอง ครีเอเตอร์ไม่ต้องลงโพสต์"),
        ("affiliate", "ครีเอเตอร์ได้ค่าคอมจากยอดขาย จะมีค่าจ้างเพิ่มด้วยหรือไม่ก็ได้"),
        ("barter", "ให้สินค้าแทนค่าจ้าง"),
    ])
    static let levelLabel = LabelMap([
        ("new", "ครีเอเตอร์ใหม่"),
        ("rising", "กำลังมาแรง"),
        ("pro", "มือโปร"),
    ])
    static let musicMode = LabelMap([
        ("none", "ไม่ใส่เพลง"),
        ("subtle-bed", "เพลงเบา ๆ หลังเสียงพูด"),
        ("upbeat", "เพลงจังหวะสนุก"),
    ])
    static let orderStatus = LabelMap([
        ("awaiting_payment", "รอชำระเงิน"),
        ("in_progress", "กำลังทำงาน"),
        ("draft_submitted", "ส่งร่างแล้ว รอตรวจ"),
        ("revision_requested", "ขอแก้ร่าง"),
        ("draft_approved", "อนุมัติร่างแล้ว รอโพสต์"),
        ("posted", "โพสต์แล้ว รอยืนยัน"),
        ("completed", "เสร็จสิ้น"),
        ("cancelled", "ยกเลิก"),
        ("disputed", "แจ้งปัญหา"),
        ("refunded", "คืนเงินแล้ว"),
    ])
    static let orderStatusMark = LabelMap([
        ("awaiting_payment", "wait"),
        ("in_progress", "now"),
        ("draft_submitted", "now"),
        ("revision_requested", "now"),
        ("draft_approved", "now"),
        ("posted", "now"),
        ("completed", "tick"),
        ("cancelled", "strike"),
        ("disputed", "strike"),
        ("refunded", "strike"),
    ])
    static let orderStatusHint = LabelMap([
        ("awaiting_payment", "ชำระเข้า Safe Pay แล้วครีเอเตอร์จึงเริ่มงาน"),
        ("in_progress", "ครีเอเตอร์กำลังถ่ายและตัด"),
        ("draft_submitted", "แบรนด์ตรวจร่าง อนุมัติหรือขอแก้"),
        ("revision_requested", "ครีเอเตอร์แก้ตามที่ขอแล้วส่งใหม่"),
        ("draft_approved", "ครีเอเตอร์ลงโพสต์จริงแล้วแนบลิงก์"),
        ("posted", "แบรนด์ยืนยันโพสต์ แล้ว Safe Pay ปล่อยเงิน"),
        ("completed", "ปล่อยเงินให้ครีเอเตอร์แล้ว"),
        ("cancelled", ""),
        ("disputed", "ทีม Edity กำลังตรวจสอบ"),
        ("refunded", ""),
    ])
    static let pacing = LabelMap([
        ("jump-tight", "ตัดถี่ ไม่เว้นช่วง"),
        ("natural", "จังหวะธรรมชาติ"),
        ("montage", "ตัดแบบมอนทาจ"),
    ])
    static let payStatus = LabelMap([
        ("none", "ไม่มีค่าตอบแทน"),
        ("waiting", "รอรับเงิน"),
        ("paid", "ได้รับแล้ว"),
    ])
    static let plannerKind = LabelMap([
        ("content", "คลิปของตัวเอง"),
        ("job", "งานจ้าง"),
        ("income", "รายรับ"),
    ])
    static let profileField = LabelMap([
        ("name", "ชื่อที่ใช้ในวงการ"),
        ("bio", "แนะนำตัว (อย่างน้อย 40 ตัวอักษร)"),
        ("categories", "หมวดที่ทำ"),
        ("platforms", "ช่องทางที่ลงงาน"),
    ])
    static let serviceStatus = LabelMap([
        ("published", "เปิดขายอยู่"),
        ("paused", "ปิดการขายชั่วคราว"),
        ("draft", "ฉบับร่าง"),
    ])
    static let serviceStatusMark = LabelMap([
        ("published", "tick"),
        ("paused", "strike"),
        ("draft", "wait"),
    ])
    static let animationLabels = LabelMap([
        ("none", "ไม่มี"),
        ("fade", "เฟด"),
        ("pop", "ป๊อป"),
        ("elastic", "ยืดหยุ่นเด้ง"),
        ("scale-bounce", "ขยายเด้งใหญ่"),
        ("bounce", "เด้งสปริง"),
        ("stamp", "ปั๊มกระแทก"),
        ("letter-pop", "เด้งทีละตัว"),
        ("word-pop", "เด้งทีละคำ"),
        ("wave", "คลื่นทีละตัว"),
        ("typewriter", "พิมพ์ทีละตัว"),
        ("tracking-in", "บีบช่องไฟหรู"),
        ("rise-blur", "ลอยชัดขึ้น"),
        ("blur-in", "ชัดขึ้นจากเบลอ"),
        ("slide-up", "สไลด์ขึ้น"),
        ("slide-down", "สไลด์ลง"),
        ("slide-left", "สไลด์ซ้าย"),
        ("slide-right", "สไลด์ขวา"),
        ("zoom-in", "ซูมเข้า"),
        ("zoom-out", "ซูมออก"),
        ("wipe", "ปาดเข้า"),
        ("split-in", "แยกกลางเข้า"),
        ("flip-in", "พลิกขึ้น"),
        ("swing", "แกว่งเข้า"),
        ("drop", "ตกลงมา"),
        ("glitch-in", "กลิตช์เข้า"),
        ("shake-in", "สั่นกระตุกเข้า"),
    ])
    static let effectLabels = LabelMap([
        ("flash", "แฟลช"),
        ("shake", "สั่น"),
        ("zoom-pulse", "ซูมเต้น"),
        ("vignette", "ขอบมืด"),
        ("blur", "เบลอ"),
        ("black-white", "ขาวดำ"),
        ("glow", "เรืองแสงนุ่ม"),
    ])
    static let filterPresets = LabelMap([
        ("none", "ปกติ"),
        ("bright", "สว่างใส"),
        ("warm", "อุ่น"),
        ("cool", "เย็น"),
        ("vivid", "สีสด"),
        ("pastel", "พาสเทล"),
        ("vintage", "วินเทจ"),
        ("mono", "ขาวดำ"),
        ("cinematic", "ซีเนมาติก"),
    ])
    static let filterPresetsDesc = LabelMap([
        ("none", "ไม่ปรับสี"),
        ("bright", "สว่าง ใส ผิวดูดี เหมาะบิวตี้/สกินแคร์"),
        ("warm", "โทนอุ่น ละมุน อาหาร คาเฟ่ น้ำหอม"),
        ("cool", "โทนเย็น เทค แกดเจ็ต สดชื่น"),
        ("vivid", "สีจัด ป๊อป วัยรุ่น ขายของ"),
        ("pastel", "นุ่ม จาง Lemon8 มินิมอล"),
        ("vintage", "ฟิล์มเก่า อบอุ่น"),
        ("mono", "ขาวดำ ดราม่า"),
        ("cinematic", "คอนทราสต์ลึก หรูหรา พรีเมียม"),
    ])
    static let frameLabels = LabelMap([
        ("none", "ไม่มีกรอบ"),
        ("rounded", "มุมโค้งมน (PiP)"),
        ("outline", "ขอบขาวไดคัท"),
        ("shadow", "เงานุ่ม"),
        ("torn", "กระดาษฉีก"),
        ("circle", "วงกลม"),
        ("polaroid", "โพลารอยด์"),
    ])
    static let legacyPresets = LabelMap([
        ("caption-classic", "caption-kol-clean"),
        ("caption-bold-yellow", "caption-punchy"),
        ("title-luxury", "editorial-title"),
        ("title-pastel", "title-tiktok"),
        ("title-lime", "kol-hook-yellow"),
        ("product-header", "kol-card"),
        ("product-luxury", "editorial-tag"),
        ("badge-note", "kol-note"),
    ])
    static let motionLabels = LabelMap([
        ("none", "นิ่ง"),
        ("float", "ลอยขึ้นลง"),
        ("sway", "โยกซ้ายขวา"),
        ("pulse", "ตุ้บ ๆ"),
        ("heartbeat", "เต้นเป็นจังหวะ"),
        ("wiggle", "ดุ๊กดิ๊ก"),
        ("jitter", "สั่นมือวาด"),
        ("spin", "หมุนช้า ๆ"),
    ])
    static let textPresets = LabelMap([
        ("caption-kol-clean", "ซับขาวขอบบาง"),
        ("caption-minimal", "ซับมินิมอลไร้ขอบ"),
        ("caption-punchy", "ซับสั้นจังหวะเร็ว"),
        ("caption-box", "ซับบนแถบโปร่ง"),
        ("title-tiktok", "หัวข้อขาวหนา"),
        ("editorial-title", "หัวข้อมีเชิงคลีน"),
        ("kol-hook-yellow", "คำเน้นสีเหลือง"),
        ("title-handwrite", "ลายมือนุ่มนวล"),
        ("kol-card", "ป้ายชื่อสินค้า 3 ชั้น"),
        ("editorial-tag", "ป้ายชื่อสินค้ามินิมอล"),
        ("kol-note", "โน้ตสั้นล่างจอ"),
        ("kol-aside", "โน้ตแซวลายมือ"),
        ("kol-list", "ลิสต์รันข้อสะสม"),
        ("corner-tag", "ป้ายเล็กค้างทั้งคลิป"),
        ("keyword-pop", "คำเน้นสั้นขาว"),
        ("verdict-yes", "คำตัดสิน: ซ้ำ/ผ่าน"),
        ("verdict-no", "คำตัดสิน: ไม่ซ้ำ/เตือน"),
        ("label-chip", "ป้ายเล็กสีขาว"),
        ("price-tag", "ป้ายราคา"),
        ("cta-basket", "ปุ่มกดตะกร้า"),
    ])
    static let textPresetsRole = LabelMap([
        ("caption-kol-clean", "caption"),
        ("caption-minimal", "caption"),
        ("caption-punchy", "caption"),
        ("caption-box", "caption"),
        ("title-tiktok", "title"),
        ("editorial-title", "title"),
        ("kol-hook-yellow", "title"),
        ("title-handwrite", "title"),
        ("kol-card", "label"),
        ("editorial-tag", "label"),
        ("kol-note", "label"),
        ("kol-aside", "label"),
        ("kol-list", "label"),
        ("corner-tag", "label"),
        ("keyword-pop", "label"),
        ("verdict-yes", "label"),
        ("verdict-no", "label"),
        ("label-chip", "label"),
        ("price-tag", "price"),
        ("cta-basket", "cta"),
    ])
    static let textPresetsDesc = LabelMap([
        ("caption-kol-clean", "ซับขาวขอบบาง มีเงานุ่ม อ่านง่าย ไม่รกจอ แบบมือตัดต่อ KOL ไทย"),
        ("caption-minimal", "ตัวขาวบาง ไม่มีขอบ มีแค่เงานุ่ม เหมาะคลิปบิวตี้คลีนและ Lemon8"),
        ("caption-punchy", "ซับคำสั้น ตัวหนาขอบคม เน้นคำสำคัญสีเหลือง เหมาะคลิปสนุกและขายของ"),
        ("caption-box", "ตัวขาวบนแถบดำโปร่ง ใช้เมื่อฉากหลังสว่างหรือลายตาจนอ่านยาก"),
        ("title-tiktok", "ตัวขาวหนาขอบเข้มบาง ไม่มีกล่อง อ่านทันทีใน 3 วิแรก เช่น 'เปิดกรุคุชชั่น'"),
        ("editorial-title", "ฟอนต์มีเชิงสีขาว เงานุ่ม ไม่มีกล่องและขอบ เหมาะบิวตี้ น้ำหอม และงานดูแพง เช่น 'Lip combo'"),
        ("kol-hook-yellow", "ตัวเหลืองอุ่นขอบดำบาง ใช้กับคำเน้นหรือมุกสั้น 1 ถึง 3 คำ เช่น 'นะคะ' 'โคตรแพง'"),
        ("title-handwrite", "ฟอนต์ลายมือสีครีม เงานุ่ม ไม่มีกล่อง เหมาะโน้ตน่ารักและ Lemon8"),
        ("kol-card", "ขึ้นด้านบนตอนเปิดตัวสินค้าแต่ละชิ้น: แบรนด์ / *หมวด* สีเหลือง / ชื่อรุ่นและเบอร์สี เช่น 'ชื่อแบรนด์\\n*บลัชออน*\\nชื่อรุ่น #เบอร์สี' ใส่เลขลำดับหน้าแบรนด์เฉพาะคลิปที่มีหลายชิ้น"),
        ("editorial-tag", "ชื่อแบรนด์และรุ่นตัวขาวบาง เงานุ่ม ไม่มีขอบและกล่อง วางมุมบนซ้ายหรือขวา หรือข้างสินค้า"),
        ("kol-note", "คำสรุปสั้น 2 ถึง 6 คำ ไม่มีกล่อง สีตามรูปคำ: ปกติขาว '#ไม่กวนเมคอัพ' ชมพู '*ควรมี*' '(จะหมดละ)' เหลือง"),
        ("kol-aside", "ลายมือเหลืองเอียงนิด ๆ เหมือนเจ้าของคลิปเขียนแซวเอง ใช้กับมุกหรือคำบ่นสั้น เช่น 'หมดเกลี้ยงจ้าา' '(ตุนไว้แล้วด้วย)'"),
        ("kol-list", "รายการเลขข้อเรียงลงมา เพิ่มทีละข้อเมื่อพูดถึงชิ้นใหม่ เช่น '1.ดินสอลบขอบปาก\\n2.คอลเลคเตอร์สีสว่าง'"),
        ("corner-tag", "ข้อความเล็กค้างตลอดคลิป เช่น '#No sponsor' '[fav] [no sponsor]' หรือชื่อผู้พูดสองคน"),
        ("keyword-pop", "คำสั้น 1 ถึง 3 คำเน้นจังหวะ เช่น 'เริ่ด!!!' 'หอมสะอาด' ตัวขาวขอบบางคม ไม่มีกล่อง"),
        ("verdict-yes", "คำตัดสินสั้นชัดโทนชมพู เช่น 'ซ้ำแน่นอน' 'ผ่าน!'"),
        ("verdict-no", "คำตัดสินสั้นชัดสีเหลืองครีม เช่น 'ไม่ซ้ำ' 'ข้ามก่อน'"),
        ("label-chip", "ป้ายเล็กพื้นขาว เช่น 'ก่อนใช้' 'หลังใช้'"),
        ("price-tag", "ป้ายราคาแดง อ่านง่าย สำหรับคลิปขายของ TikTok Shop"),
        ("cta-basket", "ปุ่มโทนเหลืองอุ่น ชวนกดตะกร้าท้ายคลิปขายของ"),
    ])
    static let transitionLabels = LabelMap([
        ("none", "ตัดตรง"),
        ("fade", "ละลาย"),
        ("flash", "แฟลชขาว"),
        ("zoom", "ซูมเข้า"),
        ("slide-left", "ดันไปซ้าย"),
        ("slide-up", "ดันขึ้น"),
        ("whip", "วิปแพน"),
        ("blur", "เบลอ"),
        ("dip-black", "จางดำ"),
        ("dip-white", "จางขาว"),
        ("slide-right", "ดันไปขวา"),
        ("slide-down", "ดันลง"),
        ("zoom-out", "ซูมออก"),
        ("spin", "หมุน"),
        ("wipe-left", "ปาดไปซ้าย"),
        ("wipe-right", "ปาดไปขวา"),
        ("wipe-up", "ปาดขึ้น"),
        ("wipe-down", "ปาดลง"),
        ("circle", "วงกลมเปิด"),
        ("shake", "สั่นกระแทก"),
    ])
    static let fontMeta = LabelMap([
        ("noto-sans-thai", "Noto Sans Thai"),
        ("kanit", "Kanit"),
        ("prompt", "Prompt"),
        ("mitr", "Mitr"),
        ("itim", "Itim"),
        ("sriracha", "Sriracha"),
        ("chakra-petch", "Chakra Petch"),
        ("pridi", "Pridi"),
    ])
    static let fontMetaMood = LabelMap([
        ("noto-sans-thai", "อ่านง่าย กลาง ๆ ใช้กับซับได้ทุกแนว"),
        ("kanit", "หนา ชัด วัยรุ่น เฮดไลน์ TikTok"),
        ("prompt", "โมเดิร์น สะอาด รีวิวสินค้า"),
        ("mitr", "กลมมน เป็นมิตร น่ารัก"),
        ("itim", "ลายมือน่ารัก Lemon8 พาสเทล"),
        ("sriracha", "ลายมือสนุก ขี้เล่น"),
        ("chakra-petch", "เทค เกมมิ่ง แกดเจ็ต"),
        ("pridi", "หรูหรา มีเชิง น้ำหอม/แบรนด์พรีเมียม"),
    ])
}
