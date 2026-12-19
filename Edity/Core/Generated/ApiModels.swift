// Generated from the web repo by scripts/build-app-models.mjs. Do not edit by hand.

import Foundation

struct AgeGroup: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let n1317 = AgeGroup(rawValue: "13-17")
    static let n1824 = AgeGroup(rawValue: "18-24")
    static let n2534 = AgeGroup(rawValue: "25-34")
    static let n3544 = AgeGroup(rawValue: "35-44")
    static let n45 = AgeGroup(rawValue: "45+")
    static let all: [AgeGroup] = [.n1317, .n1824, .n2534, .n3544, .n45]
}

struct AiProvider: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let gemini = AiProvider(rawValue: "gemini")
    static let openai = AiProvider(rawValue: "openai")
    static let all: [AiProvider] = [.gemini, .openai]
}

struct AITier: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let pro = AITier(rawValue: "pro")
    static let balanced = AITier(rawValue: "balanced")
    static let all: [AITier] = [.pro, .balanced]
}

struct AnimationType: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let none = AnimationType(rawValue: "none")
    static let fade = AnimationType(rawValue: "fade")
    static let pop = AnimationType(rawValue: "pop")
    static let letterPop = AnimationType(rawValue: "letter-pop")
    static let wordPop = AnimationType(rawValue: "word-pop")
    static let wave = AnimationType(rawValue: "wave")
    static let elastic = AnimationType(rawValue: "elastic")
    static let stamp = AnimationType(rawValue: "stamp")
    static let scaleBounce = AnimationType(rawValue: "scale-bounce")
    static let trackingIn = AnimationType(rawValue: "tracking-in")
    static let riseBlur = AnimationType(rawValue: "rise-blur")
    static let blurIn = AnimationType(rawValue: "blur-in")
    static let typewriter = AnimationType(rawValue: "typewriter")
    static let slideUp = AnimationType(rawValue: "slide-up")
    static let slideDown = AnimationType(rawValue: "slide-down")
    static let slideLeft = AnimationType(rawValue: "slide-left")
    static let slideRight = AnimationType(rawValue: "slide-right")
    static let zoomIn = AnimationType(rawValue: "zoom-in")
    static let zoomOut = AnimationType(rawValue: "zoom-out")
    static let bounce = AnimationType(rawValue: "bounce")
    static let wipe = AnimationType(rawValue: "wipe")
    static let splitIn = AnimationType(rawValue: "split-in")
    static let flipIn = AnimationType(rawValue: "flip-in")
    static let swing = AnimationType(rawValue: "swing")
    static let drop = AnimationType(rawValue: "drop")
    static let glitchIn = AnimationType(rawValue: "glitch-in")
    static let shakeIn = AnimationType(rawValue: "shake-in")
    static let all: [AnimationType] = [.none, .fade, .pop, .letterPop, .wordPop, .wave, .elastic, .stamp, .scaleBounce, .trackingIn, .riseBlur, .blurIn, .typewriter, .slideUp, .slideDown, .slideLeft, .slideRight, .zoomIn, .zoomOut, .bounce, .wipe, .splitIn, .flipIn, .swing, .drop, .glitchIn, .shakeIn]
}

struct AspectRatio: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let n11 = AspectRatio(rawValue: "1:1")
    static let n34 = AspectRatio(rawValue: "3:4")
    static let n916 = AspectRatio(rawValue: "9:16")
    static let n45 = AspectRatio(rawValue: "4:5")
    static let n169 = AspectRatio(rawValue: "16:9")
    static let all: [AspectRatio] = [.n11, .n34, .n916, .n45, .n169]
}

struct BlendMode: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let overlay = BlendMode(rawValue: "overlay")
    static let normal = BlendMode(rawValue: "normal")
    static let screen = BlendMode(rawValue: "screen")
    static let multiply = BlendMode(rawValue: "multiply")
    static let softLight = BlendMode(rawValue: "soft-light")
    static let hardLight = BlendMode(rawValue: "hard-light")
    static let lighten = BlendMode(rawValue: "lighten")
    static let darken = BlendMode(rawValue: "darken")
    static let difference = BlendMode(rawValue: "difference")
    static let all: [BlendMode] = [.overlay, .normal, .screen, .multiply, .softLight, .hardLight, .lighten, .darken, .difference]
}

struct CampaignGoal: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let affiliate = CampaignGoal(rawValue: "affiliate")
    static let barter = CampaignGoal(rawValue: "barter")
    static let organic = CampaignGoal(rawValue: "organic")
    static let ugcAds = CampaignGoal(rawValue: "ugc_ads")
    static let all: [CampaignGoal] = [.affiliate, .barter, .organic, .ugcAds]
}

struct CampaignMemberStatus: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let posted = CampaignMemberStatus(rawValue: "posted")
    static let draftSubmitted = CampaignMemberStatus(rawValue: "draft_submitted")
    static let completed = CampaignMemberStatus(rawValue: "completed")
    static let invited = CampaignMemberStatus(rawValue: "invited")
    static let declined = CampaignMemberStatus(rawValue: "declined")
    static let applied = CampaignMemberStatus(rawValue: "applied")
    static let selected = CampaignMemberStatus(rawValue: "selected")
    static let shipped = CampaignMemberStatus(rawValue: "shipped")
    static let approved = CampaignMemberStatus(rawValue: "approved")
    static let all: [CampaignMemberStatus] = [.posted, .draftSubmitted, .completed, .invited, .declined, .applied, .selected, .shipped, .approved]
}

struct ClarifyInputType: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let choice = ClarifyInputType(rawValue: "choice")
    static let slider = ClarifyInputType(rawValue: "slider")
    static let toggle = ClarifyInputType(rawValue: "toggle")
    static let multi = ClarifyInputType(rawValue: "multi")
    static let all: [ClarifyInputType] = [.choice, .slider, .toggle, .multi]
}

struct ClipType: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let text = ClipType(rawValue: "text")
    static let sticker = ClipType(rawValue: "sticker")
    static let effect = ClipType(rawValue: "effect")
    static let image = ClipType(rawValue: "image")
    static let video = ClipType(rawValue: "video")
    static let audio = ClipType(rawValue: "audio")
    static let all: [ClipType] = [.text, .sticker, .effect, .image, .video, .audio]
}

struct ContentStyle: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let live = ContentStyle(rawValue: "live")
    static let honest = ContentStyle(rawValue: "honest")
    static let funny = ContentStyle(rawValue: "funny")
    static let story = ContentStyle(rawValue: "story")
    static let howto = ContentStyle(rawValue: "howto")
    static let aesthetic = ContentStyle(rawValue: "aesthetic")
    static let unbox = ContentStyle(rawValue: "unbox")
    static let voiceover = ContentStyle(rawValue: "voiceover")
    static let daily = ContentStyle(rawValue: "daily")
    static let beforeafter = ContentStyle(rawValue: "beforeafter")
    static let all: [ContentStyle] = [.live, .honest, .funny, .story, .howto, .aesthetic, .unbox, .voiceover, .daily, .beforeafter]
}

struct CreatorLevel: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let pro = CreatorLevel(rawValue: "pro")
    static let new = CreatorLevel(rawValue: "new")
    static let rising = CreatorLevel(rawValue: "rising")
    static let all: [CreatorLevel] = [.pro, .new, .rising]
}

struct CrmStage: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let lead = CrmStage(rawValue: "lead")
    static let quoted = CrmStage(rawValue: "quoted")
    static let waitingSample = CrmStage(rawValue: "waiting_sample")
    static let producing = CrmStage(rawValue: "producing")
    static let draftSent = CrmStage(rawValue: "draft_sent")
    static let waitingPay = CrmStage(rawValue: "waiting_pay")
    static let done = CrmStage(rawValue: "done")
    static let all: [CrmStage] = [.lead, .quoted, .waitingSample, .producing, .draftSent, .waitingPay, .done]
}

struct DealType: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let paid = DealType(rawValue: "paid")
    static let affiliate = DealType(rawValue: "affiliate")
    static let barter = DealType(rawValue: "barter")
    static let retainer = DealType(rawValue: "retainer")
    static let all: [DealType] = [.paid, .affiliate, .barter, .retainer]
}

struct EffectKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let shake = EffectKind(rawValue: "shake")
    static let flash = EffectKind(rawValue: "flash")
    static let blur = EffectKind(rawValue: "blur")
    static let zoomPulse = EffectKind(rawValue: "zoom-pulse")
    static let vignette = EffectKind(rawValue: "vignette")
    static let blackWhite = EffectKind(rawValue: "black-white")
    static let glow = EffectKind(rawValue: "glow")
    static let all: [EffectKind] = [.shake, .flash, .blur, .zoomPulse, .vignette, .blackWhite, .glow]
}

struct EmployerKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let brand = EmployerKind(rawValue: "brand")
    static let shop = EmployerKind(rawValue: "shop")
    static let agency = EmployerKind(rawValue: "agency")
    static let person = EmployerKind(rawValue: "person")
    static let all: [EmployerKind] = [.brand, .shop, .agency, .person]
}

struct EmployerPlanId: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let free = EmployerPlanId(rawValue: "free")
    static let pro = EmployerPlanId(rawValue: "pro")
    static let agency = EmployerPlanId(rawValue: "agency")
    static let all: [EmployerPlanId] = [.free, .pro, .agency]
}

struct HueRange: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let red = HueRange(rawValue: "red")
    static let yellow = HueRange(rawValue: "yellow")
    static let green = HueRange(rawValue: "green")
    static let cyan = HueRange(rawValue: "cyan")
    static let blue = HueRange(rawValue: "blue")
    static let magenta = HueRange(rawValue: "magenta")
    static let all: [HueRange] = [.red, .yellow, .green, .cyan, .blue, .magenta]
}

struct ImageFrame: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let none = ImageFrame(rawValue: "none")
    static let rounded = ImageFrame(rawValue: "rounded")
    static let outline = ImageFrame(rawValue: "outline")
    static let shadow = ImageFrame(rawValue: "shadow")
    static let torn = ImageFrame(rawValue: "torn")
    static let circle = ImageFrame(rawValue: "circle")
    static let polaroid = ImageFrame(rawValue: "polaroid")
    static let all: [ImageFrame] = [.none, .rounded, .outline, .shadow, .torn, .circle, .polaroid]
}

struct ImageLook: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let photoCutout = ImageLook(rawValue: "photo-cutout")
    static let realistic = ImageLook(rawValue: "realistic")
    static let cartoon = ImageLook(rawValue: "cartoon")
    static let painting = ImageLook(rawValue: "painting")
    static let n3d = ImageLook(rawValue: "3d")
    static let flatIcon = ImageLook(rawValue: "flat-icon")
    static let all: [ImageLook] = [.photoCutout, .realistic, .cartoon, .painting, .n3d, .flatIcon]
}

struct ImageProvider: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let gemini = ImageProvider(rawValue: "gemini")
    static let openai = ImageProvider(rawValue: "openai")
    static let all: [ImageProvider] = [.gemini, .openai]
}

struct ImageSource: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let gemini = ImageSource(rawValue: "gemini")
    static let openai = ImageSource(rawValue: "openai")
    static let library = ImageSource(rawValue: "library")
    static let all: [ImageSource] = [.gemini, .openai, .library]
}

struct ImageStudioAspect: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let n11 = ImageStudioAspect(rawValue: "1:1")
    static let n34 = ImageStudioAspect(rawValue: "3:4")
    static let n916 = ImageStudioAspect(rawValue: "9:16")
    static let n43 = ImageStudioAspect(rawValue: "4:3")
    static let all: [ImageStudioAspect] = [.n11, .n34, .n916, .n43]
}

struct ImageStudioStyle: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let editorialPhoto = ImageStudioStyle(rawValue: "editorial-photo")
    static let moodScene = ImageStudioStyle(rawValue: "mood-scene")
    static let productCutout = ImageStudioStyle(rawValue: "product-cutout")
    static let cuteSticker = ImageStudioStyle(rawValue: "cute-sticker")
    static let n3dClean = ImageStudioStyle(rawValue: "3d-clean")
    static let watercolor = ImageStudioStyle(rawValue: "watercolor")
    static let all: [ImageStudioStyle] = [.editorialPhoto, .moodScene, .productCutout, .cuteSticker, .n3dClean, .watercolor]
}

struct KeyEase: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let custom = KeyEase(rawValue: "custom")
    static let linear = KeyEase(rawValue: "linear")
    static let `in` = KeyEase(rawValue: "in")
    static let out = KeyEase(rawValue: "out")
    static let inOut = KeyEase(rawValue: "in-out")
    static let sineIn = KeyEase(rawValue: "sine-in")
    static let sineOut = KeyEase(rawValue: "sine-out")
    static let sineInOut = KeyEase(rawValue: "sine-in-out")
    static let quadIn = KeyEase(rawValue: "quad-in")
    static let quadOut = KeyEase(rawValue: "quad-out")
    static let quadInOut = KeyEase(rawValue: "quad-in-out")
    static let expoIn = KeyEase(rawValue: "expo-in")
    static let expoOut = KeyEase(rawValue: "expo-out")
    static let expoInOut = KeyEase(rawValue: "expo-in-out")
    static let backIn = KeyEase(rawValue: "back-in")
    static let backOut = KeyEase(rawValue: "back-out")
    static let backInOut = KeyEase(rawValue: "back-in-out")
    static let bounceOut = KeyEase(rawValue: "bounce-out")
    static let elasticOut = KeyEase(rawValue: "elastic-out")
    static let all: [KeyEase] = [.custom, .linear, .`in`, .out, .inOut, .sineIn, .sineOut, .sineInOut, .quadIn, .quadOut, .quadInOut, .expoIn, .expoOut, .expoInOut, .backIn, .backOut, .backInOut, .bounceOut, .elasticOut]
}

struct KeyProp: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let x = KeyProp(rawValue: "x")
    static let y = KeyProp(rawValue: "y")
    static let scale = KeyProp(rawValue: "scale")
    static let rotation = KeyProp(rawValue: "rotation")
    static let opacity = KeyProp(rawValue: "opacity")
    static let volume = KeyProp(rawValue: "volume")
    static let all: [KeyProp] = [.x, .y, .scale, .rotation, .opacity, .volume]
}

struct LoopMotionType: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let none = LoopMotionType(rawValue: "none")
    static let float = LoopMotionType(rawValue: "float")
    static let sway = LoopMotionType(rawValue: "sway")
    static let pulse = LoopMotionType(rawValue: "pulse")
    static let heartbeat = LoopMotionType(rawValue: "heartbeat")
    static let wiggle = LoopMotionType(rawValue: "wiggle")
    static let jitter = LoopMotionType(rawValue: "jitter")
    static let spin = LoopMotionType(rawValue: "spin")
    static let all: [LoopMotionType] = [.none, .float, .sway, .pulse, .heartbeat, .wiggle, .jitter, .spin]
}

struct MarketCategory: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let beauty = MarketCategory(rawValue: "beauty")
    static let fashion = MarketCategory(rawValue: "fashion")
    static let food = MarketCategory(rawValue: "food")
    static let travel = MarketCategory(rawValue: "travel")
    static let mom = MarketCategory(rawValue: "mom")
    static let pet = MarketCategory(rawValue: "pet")
    static let tech = MarketCategory(rawValue: "tech")
    static let home = MarketCategory(rawValue: "home")
    static let health = MarketCategory(rawValue: "health")
    static let ugc = MarketCategory(rawValue: "ugc")
    static let live = MarketCategory(rawValue: "live")
    static let all: [MarketCategory] = [.beauty, .fashion, .food, .travel, .mom, .pet, .tech, .home, .health, .ugc, .live]
}

struct MediaKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let image = MediaKind(rawValue: "image")
    static let video = MediaKind(rawValue: "video")
    static let audio = MediaKind(rawValue: "audio")
    static let all: [MediaKind] = [.image, .video, .audio]
}

struct MemoryEventKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let clarify = MemoryEventKind(rawValue: "clarify")
    static let revise = MemoryEventKind(rawValue: "revise")
    static let style = MemoryEventKind(rawValue: "style")
    static let template = MemoryEventKind(rawValue: "template")
    static let all: [MemoryEventKind] = [.clarify, .revise, .style, .template]
}

struct OpTool: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let music = OpTool(rawValue: "music")
    static let sfx = OpTool(rawValue: "sfx")
    static let text = OpTool(rawValue: "text")
    static let captions = OpTool(rawValue: "captions")
    static let zoom = OpTool(rawValue: "zoom")
    static let sticker = OpTool(rawValue: "sticker")
    static let effect = OpTool(rawValue: "effect")
    static let image = OpTool(rawValue: "image")
    static let overlay = OpTool(rawValue: "overlay")
    static let all: [OpTool] = [.music, .sfx, .text, .captions, .zoom, .sticker, .effect, .image, .overlay]
}

struct OrderAction: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let pay = OrderAction(rawValue: "pay")
    static let submitDraft = OrderAction(rawValue: "submit_draft")
    static let requestRevision = OrderAction(rawValue: "request_revision")
    static let approveDraft = OrderAction(rawValue: "approve_draft")
    static let submitPost = OrderAction(rawValue: "submit_post")
    static let confirmPost = OrderAction(rawValue: "confirm_post")
    static let cancel = OrderAction(rawValue: "cancel")
    static let dispute = OrderAction(rawValue: "dispute")
    static let setTracking = OrderAction(rawValue: "set_tracking")
    static let confirmReceived = OrderAction(rawValue: "confirm_received")
    static let submitSparkCode = OrderAction(rawValue: "submit_spark_code")
    static let handoffProject = OrderAction(rawValue: "handoff_project")
    static let acceptTerms = OrderAction(rawValue: "accept_terms")
    static let all: [OrderAction] = [.pay, .submitDraft, .requestRevision, .approveDraft, .submitPost, .confirmPost, .cancel, .dispute, .setTracking, .confirmReceived, .submitSparkCode, .handoffProject, .acceptTerms]
}

struct OrderParty: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let creator = OrderParty(rawValue: "creator")
    static let buyer = OrderParty(rawValue: "buyer")
    static let system = OrderParty(rawValue: "system")
    static let all: [OrderParty] = [.creator, .buyer, .system]
}

struct OrderStatus: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let posted = OrderStatus(rawValue: "posted")
    static let awaitingPayment = OrderStatus(rawValue: "awaiting_payment")
    static let inProgress = OrderStatus(rawValue: "in_progress")
    static let draftSubmitted = OrderStatus(rawValue: "draft_submitted")
    static let revisionRequested = OrderStatus(rawValue: "revision_requested")
    static let draftApproved = OrderStatus(rawValue: "draft_approved")
    static let completed = OrderStatus(rawValue: "completed")
    static let cancelled = OrderStatus(rawValue: "cancelled")
    static let disputed = OrderStatus(rawValue: "disputed")
    static let refunded = OrderStatus(rawValue: "refunded")
    static let all: [OrderStatus] = [.posted, .awaitingPayment, .inProgress, .draftSubmitted, .revisionRequested, .draftApproved, .completed, .cancelled, .disputed, .refunded]
}

struct OverlayLayout: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let pip = OverlayLayout(rawValue: "pip")
    static let cutaway = OverlayLayout(rawValue: "cutaway")
    static let split = OverlayLayout(rawValue: "split")
    static let all: [OverlayLayout] = [.pip, .cutaway, .split]
}

struct PackageTier: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let standard = PackageTier(rawValue: "standard")
    static let basic = PackageTier(rawValue: "basic")
    static let premium = PackageTier(rawValue: "premium")
    static let all: [PackageTier] = [.standard, .basic, .premium]
}

struct PatchField: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let x = PatchField(rawValue: "x")
    static let text = PatchField(rawValue: "text")
    static let effect = PatchField(rawValue: "effect")
    static let start = PatchField(rawValue: "start")
    static let end = PatchField(rawValue: "end")
    static let y = PatchField(rawValue: "y")
    static let scale = PatchField(rawValue: "scale")
    static let rotation = PatchField(rawValue: "rotation")
    static let opacity = PatchField(rawValue: "opacity")
    static let size = PatchField(rawValue: "size")
    static let sizeMul = PatchField(rawValue: "sizeMul")
    static let color = PatchField(rawValue: "color")
    static let font = PatchField(rawValue: "font")
    static let weight = PatchField(rawValue: "weight")
    static let background = PatchField(rawValue: "background")
    static let strokeColor = PatchField(rawValue: "strokeColor")
    static let strokeWidth = PatchField(rawValue: "strokeWidth")
    static let highlightColor = PatchField(rawValue: "highlightColor")
    static let highlights = PatchField(rawValue: "highlights")
    static let preset = PatchField(rawValue: "preset")
    static let animationIn = PatchField(rawValue: "animationIn")
    static let animationOut = PatchField(rawValue: "animationOut")
    static let volume = PatchField(rawValue: "volume")
    static let volumeMul = PatchField(rawValue: "volumeMul")
    static let muted = PatchField(rawValue: "muted")
    static let speed = PatchField(rawValue: "speed")
    static let emoji = PatchField(rawValue: "emoji")
    static let intensity = PatchField(rawValue: "intensity")
    static let aspectRatio = PatchField(rawValue: "aspectRatio")
    static let filterPreset = PatchField(rawValue: "filterPreset")
    static let motion = PatchField(rawValue: "motion")
    static let underline = PatchField(rawValue: "underline")
    static let arc = PatchField(rawValue: "arc")
    static let frame = PatchField(rawValue: "frame")
    static let all: [PatchField] = [.x, .text, .effect, .start, .end, .y, .scale, .rotation, .opacity, .size, .sizeMul, .color, .font, .weight, .background, .strokeColor, .strokeWidth, .highlightColor, .highlights, .preset, .animationIn, .animationOut, .volume, .volumeMul, .muted, .speed, .emoji, .intensity, .aspectRatio, .filterPreset, .motion, .underline, .arc, .frame]
}

struct PaymentKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let stylePack = PaymentKind(rawValue: "style_pack")
    static let credits = PaymentKind(rawValue: "credits")
    static let proPlan = PaymentKind(rawValue: "pro_plan")
    static let employerPro = PaymentKind(rawValue: "employer_pro")
    static let agencyPlan = PaymentKind(rawValue: "agency_plan")
    static let ugcPack = PaymentKind(rawValue: "ugc_pack")
    static let order = PaymentKind(rawValue: "order")
    static let campaign = PaymentKind(rawValue: "campaign")
    static let jobFeatured = PaymentKind(rawValue: "job_featured")
    static let profileBoost = PaymentKind(rawValue: "profile_boost")
    static let all: [PaymentKind] = [.stylePack, .credits, .proPlan, .employerPro, .agencyPlan, .ugcPack, .order, .campaign, .jobFeatured, .profileBoost]
}

struct PaymentMode: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let auto = PaymentMode(rawValue: "auto")
    static let manual = PaymentMode(rawValue: "manual")
    static let test = PaymentMode(rawValue: "test")
    static let closed = PaymentMode(rawValue: "closed")
    static let all: [PaymentMode] = [.auto, .manual, .test, .closed]
}

struct PaymentStatus: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let paid = PaymentStatus(rawValue: "paid")
    static let cancelled = PaymentStatus(rawValue: "cancelled")
    static let review = PaymentStatus(rawValue: "review")
    static let pending = PaymentStatus(rawValue: "pending")
    static let rejected = PaymentStatus(rawValue: "rejected")
    static let expired = PaymentStatus(rawValue: "expired")
    static let all: [PaymentStatus] = [.paid, .cancelled, .review, .pending, .rejected, .expired]
}

struct PayStatus: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let paid = PayStatus(rawValue: "paid")
    static let none = PayStatus(rawValue: "none")
    static let waiting = PayStatus(rawValue: "waiting")
    static let all: [PayStatus] = [.paid, .none, .waiting]
}

struct PictureKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let food = PictureKind(rawValue: "food")
    static let person = PictureKind(rawValue: "person")
    static let other = PictureKind(rawValue: "other")
    static let product = PictureKind(rawValue: "product")
    static let screenshot = PictureKind(rawValue: "screenshot")
    static let chart = PictureKind(rawValue: "chart")
    static let promo = PictureKind(rawValue: "promo")
    static let beforeAfter = PictureKind(rawValue: "before-after")
    static let logo = PictureKind(rawValue: "logo")
    static let scenery = PictureKind(rawValue: "scenery")
    static let document = PictureKind(rawValue: "document")
    static let all: [PictureKind] = [.food, .person, .other, .product, .screenshot, .chart, .promo, .beforeAfter, .logo, .scenery, .document]
}

struct PictureLayout: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let sticker = PictureLayout(rawValue: "sticker")
    static let full = PictureLayout(rawValue: "full")
    static let center = PictureLayout(rawValue: "center")
    static let packshot = PictureLayout(rawValue: "packshot")
    static let pip = PictureLayout(rawValue: "pip")
    static let side = PictureLayout(rawValue: "side")
    static let all: [PictureLayout] = [.sticker, .full, .center, .packshot, .pip, .side]
}

struct PlanId: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let free = PlanId(rawValue: "free")
    static let pro = PlanId(rawValue: "pro")
    static let all: [PlanId] = [.free, .pro]
}

struct PlannerKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let content = PlannerKind(rawValue: "content")
    static let job = PlannerKind(rawValue: "job")
    static let income = PlannerKind(rawValue: "income")
    static let all: [PlannerKind] = [.content, .job, .income]
}

struct PlannerStatus: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let idea = PlannerStatus(rawValue: "idea")
    static let script = PlannerStatus(rawValue: "script")
    static let shoot = PlannerStatus(rawValue: "shoot")
    static let edit = PlannerStatus(rawValue: "edit")
    static let ready = PlannerStatus(rawValue: "ready")
    static let posted = PlannerStatus(rawValue: "posted")
    static let all: [PlannerStatus] = [.idea, .script, .shoot, .edit, .ready, .posted]
}

struct RemovableTarget: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let template = RemovableTarget(rawValue: "template")
    static let job = RemovableTarget(rawValue: "job")
    static let message = RemovableTarget(rawValue: "message")
    static let service = RemovableTarget(rawValue: "service")
    static let review = RemovableTarget(rawValue: "review")
    static let stylePack = RemovableTarget(rawValue: "style_pack")
    static let all: [RemovableTarget] = [.template, .job, .message, .service, .review, .stylePack]
}

struct ReportOutcome: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let actionTaken = ReportOutcome(rawValue: "action_taken")
    static let noAction = ReportOutcome(rawValue: "no_action")
    static let all: [ReportOutcome] = [.actionTaken, .noAction]
}

struct ReportReason: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let scam = ReportReason(rawValue: "scam")
    static let harassment = ReportReason(rawValue: "harassment")
    static let sexual = ReportReason(rawValue: "sexual")
    static let danger = ReportReason(rawValue: "danger")
    static let fake = ReportReason(rawValue: "fake")
    static let copyright = ReportReason(rawValue: "copyright")
    static let spam = ReportReason(rawValue: "spam")
    static let other = ReportReason(rawValue: "other")
    static let all: [ReportReason] = [.scam, .harassment, .sexual, .danger, .fake, .copyright, .spam, .other]
}

struct ReportTarget: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let template = ReportTarget(rawValue: "template")
    static let job = ReportTarget(rawValue: "job")
    static let user = ReportTarget(rawValue: "user")
    static let message = ReportTarget(rawValue: "message")
    static let service = ReportTarget(rawValue: "service")
    static let review = ReportTarget(rawValue: "review")
    static let stylePack = ReportTarget(rawValue: "style_pack")
    static let all: [ReportTarget] = [.template, .job, .user, .message, .service, .review, .stylePack]
}

struct ReviewAccessMode: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let `public` = ReviewAccessMode(rawValue: "public")
    static let password = ReviewAccessMode(rawValue: "password")
    static let emails = ReviewAccessMode(rawValue: "emails")
    static let all: [ReviewAccessMode] = [.`public`, .password, .emails]
}

struct ReviewTag: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let music = ReviewTag(rawValue: "music")
    static let caption = ReviewTag(rawValue: "caption")
    static let pace = ReviewTag(rawValue: "pace")
    static let fda = ReviewTag(rawValue: "fda")
    static let visual = ReviewTag(rawValue: "visual")
    static let hook = ReviewTag(rawValue: "hook")
    static let all: [ReviewTag] = [.music, .caption, .pace, .fda, .visual, .hook]
}

struct ReviseTargetRole: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let music = ReviseTargetRole(rawValue: "music")
    static let sfx = ReviseTargetRole(rawValue: "sfx")
    static let caption = ReviseTargetRole(rawValue: "caption")
    static let label = ReviseTargetRole(rawValue: "label")
    static let sticker = ReviseTargetRole(rawValue: "sticker")
    static let effect = ReviseTargetRole(rawValue: "effect")
    static let overlay = ReviseTargetRole(rawValue: "overlay")
    static let title = ReviseTargetRole(rawValue: "title")
    static let cta = ReviseTargetRole(rawValue: "cta")
    static let price = ReviseTargetRole(rawValue: "price")
    static let allText = ReviseTargetRole(rawValue: "all-text")
    static let video = ReviseTargetRole(rawValue: "video")
    static let all: [ReviseTargetRole] = [.music, .sfx, .caption, .label, .sticker, .effect, .overlay, .title, .cta, .price, .allText, .video]
}

struct Role: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let creator = Role(rawValue: "creator")
    static let brand = Role(rawValue: "brand")
    static let all: [Role] = [.creator, .brand]
}

struct SiteEventKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let view = SiteEventKind(rawValue: "view")
    static let editorOpen = SiteEventKind(rawValue: "editor_open")
    static let export = SiteEventKind(rawValue: "export")
    static let templateUse = SiteEventKind(rawValue: "template_use")
    static let all: [SiteEventKind] = [.view, .editorOpen, .export, .templateUse]
}

struct SlotMotion: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let none = SlotMotion(rawValue: "none")
    static let punchIn = SlotMotion(rawValue: "punch-in")
    static let slowPush = SlotMotion(rawValue: "slow-push")
    static let shake = SlotMotion(rawValue: "shake")
    static let all: [SlotMotion] = [.none, .punchIn, .slowPush, .shake]
}

struct SocialPlatform: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let tiktok = SocialPlatform(rawValue: "tiktok")
    static let instagram = SocialPlatform(rawValue: "instagram")
    static let youtube = SocialPlatform(rawValue: "youtube")
    static let facebook = SocialPlatform(rawValue: "facebook")
    static let lemon8 = SocialPlatform(rawValue: "lemon8")
    static let shopee = SocialPlatform(rawValue: "shopee")
    static let x = SocialPlatform(rawValue: "x")
    static let all: [SocialPlatform] = [.tiktok, .instagram, .youtube, .facebook, .lemon8, .shopee, .x]
}

struct SoundKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let music = SoundKind(rawValue: "music")
    static let sfx = SoundKind(rawValue: "sfx")
    static let all: [SoundKind] = [.music, .sfx]
}

struct StickerCorner: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let center = StickerCorner(rawValue: "center")
    static let topLeft = StickerCorner(rawValue: "top-left")
    static let topRight = StickerCorner(rawValue: "top-right")
    static let bottomLeft = StickerCorner(rawValue: "bottom-left")
    static let bottomRight = StickerCorner(rawValue: "bottom-right")
    static let all: [StickerCorner] = [.center, .topLeft, .topRight, .bottomLeft, .bottomRight]
}

struct StylePreset: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let kolReview = StylePreset(rawValue: "kol-review")
    static let beautyGlam = StylePreset(rawValue: "beauty-glam")
    static let teenFast = StylePreset(rawValue: "teen-fast")
    static let tiktokShop = StylePreset(rawValue: "tiktok-shop")
    static let honestReview = StylePreset(rawValue: "honest-review")
    static let lemon8Minimal = StylePreset(rawValue: "lemon8-minimal")
    static let custom = StylePreset(rawValue: "custom")
    static let all: [StylePreset] = [.kolReview, .beautyGlam, .teenFast, .tiktokShop, .honestReview, .lemon8Minimal, .custom]
}

struct TemplateCategory: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let beauty = TemplateCategory(rawValue: "beauty")
    static let fashion = TemplateCategory(rawValue: "fashion")
    static let food = TemplateCategory(rawValue: "food")
    static let travel = TemplateCategory(rawValue: "travel")
    static let home = TemplateCategory(rawValue: "home")
    static let shop = TemplateCategory(rawValue: "shop")
    static let review = TemplateCategory(rawValue: "review")
    static let perfume = TemplateCategory(rawValue: "perfume")
    static let skincare = TemplateCategory(rawValue: "skincare")
    static let supplement = TemplateCategory(rawValue: "supplement")
    static let gadget = TemplateCategory(rawValue: "gadget")
    static let tutorial = TemplateCategory(rawValue: "tutorial")
    static let vlog = TemplateCategory(rawValue: "vlog")
    static let meme = TemplateCategory(rawValue: "meme")
    static let all: [TemplateCategory] = [.beauty, .fashion, .food, .travel, .home, .shop, .review, .perfume, .skincare, .supplement, .gadget, .tutorial, .vlog, .meme]
}

struct TemplateSort: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let free = TemplateSort(rawValue: "free")
    static let recommended = TemplateSort(rawValue: "recommended")
    static let popular = TemplateSort(rawValue: "popular")
    static let new = TemplateSort(rawValue: "new")
    static let paid = TemplateSort(rawValue: "paid")
    static let all: [TemplateSort] = [.free, .recommended, .popular, .new, .paid]
}

struct TemplateSource: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let edity = TemplateSource(rawValue: "edity")
    static let community = TemplateSource(rawValue: "community")
    static let ai = TemplateSource(rawValue: "ai")
    static let all: [TemplateSource] = [.edity, .community, .ai]
}

struct TextPosition: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let top = TextPosition(rawValue: "top")
    static let upper = TextPosition(rawValue: "upper")
    static let middle = TextPosition(rawValue: "middle")
    static let lower = TextPosition(rawValue: "lower")
    static let bottom = TextPosition(rawValue: "bottom")
    static let all: [TextPosition] = [.top, .upper, .middle, .lower, .bottom]
}

struct TextRole: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let caption = TextRole(rawValue: "caption")
    static let cta = TextRole(rawValue: "cta")
    static let price = TextRole(rawValue: "price")
    static let headline = TextRole(rawValue: "headline")
    static let keyword = TextRole(rawValue: "keyword")
    static let productHeader = TextRole(rawValue: "product-header")
    static let badge = TextRole(rawValue: "badge")
    static let all: [TextRole] = [.caption, .cta, .price, .headline, .keyword, .productHeader, .badge]
}

struct TrackKind: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let text = TrackKind(rawValue: "text")
    static let effect = TrackKind(rawValue: "effect")
    static let overlay = TrackKind(rawValue: "overlay")
    static let video = TrackKind(rawValue: "video")
    static let audio = TrackKind(rawValue: "audio")
    static let all: [TrackKind] = [.text, .effect, .overlay, .video, .audio]
}

struct TransitionType: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let none = TransitionType(rawValue: "none")
    static let zoom = TransitionType(rawValue: "zoom")
    static let shake = TransitionType(rawValue: "shake")
    static let fade = TransitionType(rawValue: "fade")
    static let slideUp = TransitionType(rawValue: "slide-up")
    static let slideDown = TransitionType(rawValue: "slide-down")
    static let slideLeft = TransitionType(rawValue: "slide-left")
    static let slideRight = TransitionType(rawValue: "slide-right")
    static let zoomOut = TransitionType(rawValue: "zoom-out")
    static let spin = TransitionType(rawValue: "spin")
    static let circle = TransitionType(rawValue: "circle")
    static let flash = TransitionType(rawValue: "flash")
    static let whip = TransitionType(rawValue: "whip")
    static let blur = TransitionType(rawValue: "blur")
    static let dipBlack = TransitionType(rawValue: "dip-black")
    static let dipWhite = TransitionType(rawValue: "dip-white")
    static let wipeLeft = TransitionType(rawValue: "wipe-left")
    static let wipeRight = TransitionType(rawValue: "wipe-right")
    static let wipeUp = TransitionType(rawValue: "wipe-up")
    static let wipeDown = TransitionType(rawValue: "wipe-down")
    static let all: [TransitionType] = [.none, .zoom, .shake, .fade, .slideUp, .slideDown, .slideLeft, .slideRight, .zoomOut, .spin, .circle, .flash, .whip, .blur, .dipBlack, .dipWhite, .wipeLeft, .wipeRight, .wipeUp, .wipeDown]
}

struct UgcPackId: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let starter5 = UgcPackId(rawValue: "starter5")
    static let growth10 = UgcPackId(rawValue: "growth10")
    static let all: [UgcPackId] = [.starter5, .growth10]
}

struct UserStatus: LooseText {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    static let standard = UserStatus(rawValue: "standard")
    static let trial = UserStatus(rawValue: "trial")
    static let suspended = UserStatus(rawValue: "suspended")
    static let all: [UserStatus] = [.standard, .trial, .suspended]
}

struct AIJob: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    /// a stage name ("plan", "revise"…), "upload" (the hand-off of a clip), "image" or "hooks"
    var kind: String = ""
    var status: String = ""
    var runId: String?
    var step: String?
    var projectId: String?
    var createdAt: String = ""
    var updatedAt: String = ""
    /// the result is kept until then
    var expiresAt: String = ""
    /// where the finished result is: GET this path, as often as needed, at no cost
    var resultPath: String?
    /// whole credits taken for it; 0 while it runs and when it failed
    var credits: Double = 0
    /// nothing was taken from the account (trial account, free preview)
    var free: Bool = false
    var error: String?
    var errorStatus: Double?

    enum CodingKeys: String, CodingKey { case id, kind, status, runId, step, projectId, createdAt, updatedAt, expiresAt, resultPath, credits, free, error, errorStatus }
}

extension AIJob {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        status = c.loose(.status) ?? ""
        runId = c.loose(.runId)
        step = c.loose(.step)
        projectId = c.loose(.projectId)
        createdAt = c.loose(.createdAt) ?? ""
        updatedAt = c.loose(.updatedAt) ?? ""
        expiresAt = c.loose(.expiresAt) ?? ""
        resultPath = c.loose(.resultPath)
        credits = c.loose(.credits) ?? 0
        free = c.loose(.free) ?? false
        error = c.loose(.error)
        errorStatus = c.loose(.errorStatus)
    }
}

struct AIJobList: Codable, Hashable, Sendable {
    /// newest first
    var jobs: [AIJob] = []
    /// days a result is kept
    var keepDays: Double = 0
    /// pass as `before` for the next page; missing on the last one
    var nextBefore: String?

    enum CodingKeys: String, CodingKey { case jobs, keepDays, nextBefore }
}

extension AIJobList {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        jobs = c.loose(.jobs) ?? []
        keepDays = c.loose(.keepDays) ?? 0
        nextBefore = c.loose(.nextBefore)
    }
}

struct AppCatalog: Codable, Hashable, Sendable {
    /// also the ETag: send it back as If-None-Match and an unchanged catalog answers 304
    var version: String = ""
    /// value → Thai word, by the name of the list
    var labels: [String: [String: String]] = [:]
    var fees: [String: Double] = [:]
    var editor: AppCatalogEditor = AppCatalogEditor()
    /// file addresses are absolute here
    var library: AppCatalogLibrary = AppCatalogLibrary()

    enum CodingKeys: String, CodingKey { case version, labels, fees, editor, library }
}

extension AppCatalog {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = c.loose(.version) ?? ""
        labels = c.loose(.labels) ?? [:]
        fees = c.loose(.fees) ?? [:]
        editor = c.loose(.editor) ?? AppCatalogEditor()
        library = c.loose(.library) ?? AppCatalogLibrary()
    }
}

struct AppCatalogEditor: Codable, Hashable, Sendable {
    var aspects: [String: AppCatalogEditorAspects] = [:]
    var animations: [String: String] = [:]
    var transitions: [String: String] = [:]
    var motions: [String: String] = [:]
    var frames: [String: String] = [:]
    var effects: [String: String] = [:]
    /// font key → family name on Google Fonts
    var fonts: [String: String] = [:]
    var filterPresets: [String: AppFilterPreset] = [:]
    var textPresets: [String: AppTextPreset] = [:]
    /// retired preset id → the one that replaced it
    var legacyPresets: [String: String] = [:]

    enum CodingKeys: String, CodingKey { case aspects, animations, transitions, motions, frames, effects, fonts, filterPresets, textPresets, legacyPresets }
}

extension AppCatalogEditor {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        aspects = c.loose(.aspects) ?? [:]
        animations = c.loose(.animations) ?? [:]
        transitions = c.loose(.transitions) ?? [:]
        motions = c.loose(.motions) ?? [:]
        frames = c.loose(.frames) ?? [:]
        effects = c.loose(.effects) ?? [:]
        fonts = c.loose(.fonts) ?? [:]
        filterPresets = c.loose(.filterPresets) ?? [:]
        textPresets = c.loose(.textPresets) ?? [:]
        legacyPresets = c.loose(.legacyPresets) ?? [:]
    }
}

struct AppCatalogEditorAspects: Codable, Hashable, Sendable {
    var w: Double = 0
    var h: Double = 0
    var label: String = ""

    enum CodingKeys: String, CodingKey { case w, h, label }
}

extension AppCatalogEditorAspects {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        w = c.loose(.w) ?? 0
        h = c.loose(.h) ?? 0
        label = c.loose(.label) ?? ""
    }
}

struct AppCatalogLibrary: Codable, Hashable, Sendable {
    var music: [LibrarySound] = []
    var sfx: [LibrarySound] = []

    enum CodingKeys: String, CodingKey { case music, sfx }
}

extension AppCatalogLibrary {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        music = c.loose(.music) ?? []
        sfx = c.loose(.sfx) ?? []
    }
}

struct AppFilterPreset: Codable, Hashable, Sendable {
    var label: String = ""
    var desc: String = ""
    var values: AppFilterPresetValues = AppFilterPresetValues()

    enum CodingKeys: String, CodingKey { case label, desc, values }
}

extension AppFilterPreset {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.loose(.label) ?? ""
        desc = c.loose(.desc) ?? ""
        values = c.loose(.values) ?? AppFilterPresetValues()
    }
}

struct AppFilterPresetValues: Codable, Hashable, Sendable {
    /// -1..1: darkens or lifts the bright tones (0 = unchanged)
    var highlights: Double?
    /// 0..1, lifts the darkest tones for a washed film look
    var fade: Double?
    var blur: Double = 0
    var vignette: Double = 0
    var contrast: Double = 0
    var brightness: Double = 0
    var saturation: Double = 0
    var temperature: Double = 0
    /// colour wheel turn in degrees, -180..180 (0 = unchanged)
    var hue: Double?
    /// -1..1 (green..magenta), 0 = unchanged
    var tint: Double?
    /// -1..1: darkens or lifts the dark tones (0 = unchanged)
    var shadows: Double?
    /// 0..1
    var sharpen: Double?
    /// 0..1 film grain
    var grain: Double?
    /// master tone curve from (0,0) to (1,1), x ascending; absent = a straight line
    var curve: [CurvePoint]?
    /// shifts for one colour family at a time
    var hsl: [String: HueShift]?

    enum CodingKeys: String, CodingKey { case highlights, fade, blur, vignette, contrast, brightness, saturation, temperature, hue, tint, shadows, sharpen, grain, curve, hsl }
}

extension AppFilterPresetValues {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        highlights = c.loose(.highlights)
        fade = c.loose(.fade)
        blur = c.loose(.blur) ?? 0
        vignette = c.loose(.vignette) ?? 0
        contrast = c.loose(.contrast) ?? 0
        brightness = c.loose(.brightness) ?? 0
        saturation = c.loose(.saturation) ?? 0
        temperature = c.loose(.temperature) ?? 0
        hue = c.loose(.hue)
        tint = c.loose(.tint)
        shadows = c.loose(.shadows)
        sharpen = c.loose(.sharpen)
        grain = c.loose(.grain)
        curve = c.loose(.curve)
        hsl = c.loose(.hsl)
    }
}

struct AppSettings: Codable, Hashable, Sendable {
    /// "offer" = a newer version is out, "required" = this one no longer works with the server
    var update: String = ""
    /// empty until the app is in the store
    var storeUrl: String = ""
    /// shown as a notice when not empty
    var message: String = ""
    var webOrigin: String = ""
    /// host of /api/auth
    var authOrigin: String = ""
    var supportUrl: String = ""
    /// Native OAuth client IDs. Browser availability is advertised by the auth host separately.
    var google: AppSettingsGoogle = AppSettingsGoogle()
    var features: AppSettingsFeatures = AppSettingsFeatures()
    var uploads: UploadStatus = UploadStatus()

    enum CodingKeys: String, CodingKey { case update, storeUrl, message, webOrigin, authOrigin, supportUrl, google, features, uploads }
}

extension AppSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        update = c.loose(.update) ?? ""
        storeUrl = c.loose(.storeUrl) ?? ""
        message = c.loose(.message) ?? ""
        webOrigin = c.loose(.webOrigin) ?? ""
        authOrigin = c.loose(.authOrigin) ?? ""
        supportUrl = c.loose(.supportUrl) ?? ""
        google = c.loose(.google) ?? AppSettingsGoogle()
        features = c.loose(.features) ?? AppSettingsFeatures()
        uploads = c.loose(.uploads) ?? UploadStatus()
    }
}

struct AppSettingsFeatures: Codable, Hashable, Sendable {
    /// anything can be paid for at all
    var payments: Bool = false
    /// what the stores count as digital goods: credits, Pro, paid templates, style packs, boosts. Paying a creator is not
    var digitalSales: Bool = false
    var apple: Bool = false
    var push: Bool = false
    var styles: Bool = false

    enum CodingKeys: String, CodingKey { case payments, digitalSales, apple, push, styles }
}

extension AppSettingsFeatures {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        payments = c.loose(.payments) ?? false
        digitalSales = c.loose(.digitalSales) ?? false
        apple = c.loose(.apple) ?? false
        push = c.loose(.push) ?? false
        styles = c.loose(.styles) ?? false
    }
}

struct AppSettingsGoogle: Codable, Hashable, Sendable {
    var webClientId: String?
    var iosClientId: String?
    var androidClientId: String?

    enum CodingKeys: String, CodingKey { case webClientId, iosClientId, androidClientId }
}

extension AppSettingsGoogle {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        webClientId = c.loose(.webClientId)
        iosClientId = c.loose(.iosClientId)
        androidClientId = c.loose(.androidClientId)
    }
}

struct AppTextPreset: Codable, Hashable, Sendable {
    var label: String = ""
    var role: String = ""
    var desc: String = ""
    var style: TextStyle = TextStyle()

    enum CodingKeys: String, CodingKey { case label, role, desc, style }
}

extension AppTextPreset {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.loose(.label) ?? ""
        role = c.loose(.role) ?? ""
        desc = c.loose(.desc) ?? ""
        style = c.loose(.style) ?? TextStyle()
    }
}

struct AssetUnderstanding: Codable, Hashable, Sendable {
    var assetId: String = ""
    var assetName: String = ""
    var duration: Double = 0
    var chunks: [AssetUnderstandingChunk] = []
    /// deterministic signal pass
    var signalSilences: [AssetUnderstandingSignalSilence] = []
    var summary: String = ""
    /// true when the raw footage already has background music playing under the speech
    var hasExistingMusic: Bool?
    var transcript: [TimedText] = []
    var products: [ChunkProduct] = []
    var existingText: [ExistingTextRegion] = []
    var scenes: [AssetUnderstandingScene] = []
    var silenceReview: [AssetUnderstandingSilenceReview] = []
    var fillers: [TimedText] = []
    var retakes: [AssetUnderstandingRetake] = []
    var highlights: [AssetUnderstandingHighlight] = []
    var claims: [AssetUnderstandingClaim] = []

    enum CodingKeys: String, CodingKey { case assetId, assetName, duration, chunks, signalSilences, summary, hasExistingMusic, transcript, products, existingText, scenes, silenceReview, fillers, retakes, highlights, claims }
}

extension AssetUnderstanding {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assetId = c.loose(.assetId) ?? ""
        assetName = c.loose(.assetName) ?? ""
        duration = c.loose(.duration) ?? 0
        chunks = c.loose(.chunks) ?? []
        signalSilences = c.loose(.signalSilences) ?? []
        summary = c.loose(.summary) ?? ""
        hasExistingMusic = c.loose(.hasExistingMusic)
        transcript = c.loose(.transcript) ?? []
        products = c.loose(.products) ?? []
        existingText = c.loose(.existingText) ?? []
        scenes = c.loose(.scenes) ?? []
        silenceReview = c.loose(.silenceReview) ?? []
        fillers = c.loose(.fillers) ?? []
        retakes = c.loose(.retakes) ?? []
        highlights = c.loose(.highlights) ?? []
        claims = c.loose(.claims) ?? []
    }
}

struct AssetUnderstandingChunk: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var ok: Bool = false

    enum CodingKeys: String, CodingKey { case start, end, ok }
}

extension AssetUnderstandingChunk {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        ok = c.loose(.ok) ?? false
    }
}

struct AssetUnderstandingClaim: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var text: String = ""
    var risk: String = ""
    var note: String = ""

    enum CodingKeys: String, CodingKey { case start, end, text, risk, note }
}

extension AssetUnderstandingClaim {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        text = c.loose(.text) ?? ""
        risk = c.loose(.risk) ?? ""
        note = c.loose(.note) ?? ""
    }
}

struct AssetUnderstandingHighlight: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var why: String = ""
    var score: Double = 0
    var hook: Bool = false

    enum CodingKeys: String, CodingKey { case start, end, why, score, hook }
}

extension AssetUnderstandingHighlight {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        why = c.loose(.why) ?? ""
        score = c.loose(.score) ?? 0
        hook = c.loose(.hook) ?? false
    }
}

struct AssetUnderstandingRetake: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var reason: String = ""

    enum CodingKeys: String, CodingKey { case start, end, reason }
}

extension AssetUnderstandingRetake {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        reason = c.loose(.reason) ?? ""
    }
}

struct AssetUnderstandingScene: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var description: String = ""
    var shot: String = ""
    var productVisible: Bool = false
    var faceRegion: String = ""
    /// left and right edge of what has to stay on screen (face + the thing being held up), 0–1000 from the left of the picture. 0 and 0 = nothing in particular. Missing on analyses made before this was asked.
    var keepLeft: Double?
    var keepRight: Double?

    enum CodingKeys: String, CodingKey { case start, end, description, shot, productVisible, faceRegion, keepLeft, keepRight }
}

extension AssetUnderstandingScene {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        description = c.loose(.description) ?? ""
        shot = c.loose(.shot) ?? ""
        productVisible = c.loose(.productVisible) ?? false
        faceRegion = c.loose(.faceRegion) ?? ""
        keepLeft = c.loose(.keepLeft)
        keepRight = c.loose(.keepRight)
    }
}

struct AssetUnderstandingSignalSilence: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0

    enum CodingKeys: String, CodingKey { case start, end }
}

extension AssetUnderstandingSignalSilence {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
    }
}

struct AssetUnderstandingSilenceReview: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var verdict: String = ""
    var reason: String = ""

    enum CodingKeys: String, CodingKey { case start, end, verdict, reason }
}

extension AssetUnderstandingSilenceReview {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        verdict = c.loose(.verdict) ?? ""
        reason = c.loose(.reason) ?? ""
    }
}

struct BlockedPerson: Codable, Hashable, Sendable, Identifiable {
    /// of the block, for DELETE /v1/safety/blocks/:id
    var id: String = ""
    var name: String = ""
    var avatar: String?
    /// their creator profile's handle, when it is public
    var handle: String?
    var at: String = ""

    enum CodingKeys: String, CodingKey { case id, name, avatar, handle, at }
}

extension BlockedPerson {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        avatar = c.loose(.avatar)
        handle = c.loose(.handle)
        at = c.loose(.at) ?? ""
    }
}

struct BrandViewRadar: Codable, Hashable, Sendable {
    var isPro: Bool = false
    var views7d: Double = 0
    var views30d: Double = 0
    var rateCardClicks30d: Double = 0
    var clipClicks30d: Double = 0
    var inquiries30d: Double = 0
    var recentEvents: [BrandViewRadarRecentEvent]?
    var topTargets: [BrandViewRadarTopTarget]?
    /// what waits for an answer first; the first page of GET /v1/mediakit/hub/inquiries
    var inquiries: [MediaInquiry] = []
    var inquiriesPage: PageInfo = PageInfo()
    /// how many wait for an answer
    var inquiriesNew: Double = 0

    enum CodingKeys: String, CodingKey { case isPro, views7d, views30d, rateCardClicks30d, clipClicks30d, inquiries30d, recentEvents, topTargets, inquiries, inquiriesPage, inquiriesNew }
}

extension BrandViewRadar {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isPro = c.loose(.isPro) ?? false
        views7d = c.loose(.views7d) ?? 0
        views30d = c.loose(.views30d) ?? 0
        rateCardClicks30d = c.loose(.rateCardClicks30d) ?? 0
        clipClicks30d = c.loose(.clipClicks30d) ?? 0
        inquiries30d = c.loose(.inquiries30d) ?? 0
        recentEvents = c.loose(.recentEvents)
        topTargets = c.loose(.topTargets)
        inquiries = c.loose(.inquiries) ?? []
        inquiriesPage = c.loose(.inquiriesPage) ?? PageInfo()
        inquiriesNew = c.loose(.inquiriesNew) ?? 0
    }
}

struct BrandViewRadarRecentEvent: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var at: String = ""
    var action: String = ""
    var company: String = ""
    var category: String = ""
    var targetId: String?

    enum CodingKeys: String, CodingKey { case id, at, action, company, category, targetId }
}

extension BrandViewRadarRecentEvent {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        at = c.loose(.at) ?? ""
        action = c.loose(.action) ?? ""
        company = c.loose(.company) ?? ""
        category = c.loose(.category) ?? ""
        targetId = c.loose(.targetId)
    }
}

struct BrandViewRadarTopTarget: Codable, Hashable, Sendable {
    var targetId: String = ""
    var label: String = ""
    var clicks: Double = 0

    enum CodingKeys: String, CodingKey { case targetId, label, clicks }
}

extension BrandViewRadarTopTarget {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        targetId = c.loose(.targetId) ?? ""
        label = c.loose(.label) ?? ""
        clicks = c.loose(.clicks) ?? 0
    }
}

struct Campaign: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var employerUserId: String = ""
    var title: String = ""
    var goal: CampaignGoal = ""
    var productName: String = ""
    var category: MarketCategory = ""
    var platforms: [SocialPlatform] = []
    var brief: [String: JSONValue] = [:]
    var budgetPerCreator: Double = 0
    var creatorsWanted: Double = 0
    var evergreen: Bool = false
    var threeHooks: Bool = false
    var sparkAdsDays: Double = 0
    var editableHandoff: Bool = false
    var sendsProduct: Bool = false
    var agreementText: String = ""
    var status: String = ""
    /// which of the employer's brands this is for (agencies run several)
    var brandName: String = ""
    /// days to the first draft
    var days: Double = 0
    /// the public job post creators apply through
    var jobId: String?
    /// that post takes applications right now (GET /v1/employer/campaigns/:id only)
    var jobOpen: Bool?
    /// the Edity team took that post down: nobody new can be invited or hired (GET /v1/employer/campaigns/:id only)
    var jobRemoved: Bool?
    /// hires are paid from this prepaid pack
    var packOrderId: String?
    var memberCount: Double?
    var hiredCount: Double?
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, employerUserId, title, goal, productName, category, platforms, brief, budgetPerCreator, creatorsWanted, evergreen, threeHooks, sparkAdsDays, editableHandoff, sendsProduct, agreementText, status, brandName, days, jobId, jobOpen, jobRemoved, packOrderId, memberCount, hiredCount, createdAt }
}

extension Campaign {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        employerUserId = c.loose(.employerUserId) ?? ""
        title = c.loose(.title) ?? ""
        goal = c.loose(.goal) ?? ""
        productName = c.loose(.productName) ?? ""
        category = c.loose(.category) ?? ""
        platforms = c.loose(.platforms) ?? []
        brief = c.loose(.brief) ?? [:]
        budgetPerCreator = c.loose(.budgetPerCreator) ?? 0
        creatorsWanted = c.loose(.creatorsWanted) ?? 0
        evergreen = c.loose(.evergreen) ?? false
        threeHooks = c.loose(.threeHooks) ?? false
        sparkAdsDays = c.loose(.sparkAdsDays) ?? 0
        editableHandoff = c.loose(.editableHandoff) ?? false
        sendsProduct = c.loose(.sendsProduct) ?? false
        agreementText = c.loose(.agreementText) ?? ""
        status = c.loose(.status) ?? ""
        brandName = c.loose(.brandName) ?? ""
        days = c.loose(.days) ?? 0
        jobId = c.loose(.jobId)
        jobOpen = c.loose(.jobOpen)
        jobRemoved = c.loose(.jobRemoved)
        packOrderId = c.loose(.packOrderId)
        memberCount = c.loose(.memberCount)
        hiredCount = c.loose(.hiredCount)
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct CampaignInvite: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var status: CampaignMemberStatus = ""
    var note: String = ""
    var createdAt: String = ""
    var orderId: String?
    /// what this creator asked for when they said yes
    var price: Double?
    /// paid from a pack: the price is set and cannot be negotiated
    var fixedPrice: Bool = false
    var campaign: CampaignInviteCampaign = CampaignInviteCampaign()

    enum CodingKeys: String, CodingKey { case id, status, note, createdAt, orderId, price, fixedPrice, campaign }
}

extension CampaignInvite {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        status = c.loose(.status) ?? ""
        note = c.loose(.note) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
        orderId = c.loose(.orderId)
        price = c.loose(.price)
        fixedPrice = c.loose(.fixedPrice) ?? false
        campaign = c.loose(.campaign) ?? CampaignInviteCampaign()
    }
}

struct CampaignInviteCampaign: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var platforms: [SocialPlatform] = []
    var title: String = ""
    var goal: CampaignGoal = ""
    var productName: String = ""
    var category: MarketCategory = ""
    var budgetPerCreator: Double = 0
    var threeHooks: Bool = false
    var evergreen: Bool = false
    var sparkAdsDays: Double = 0
    var editableHandoff: Bool = false
    var sendsProduct: Bool = false
    var agreementText: String = ""
    /// which of the employer's brands this is for (agencies run several)
    var brandName: String = ""
    /// days to the first draft
    var days: Double = 0
    var brief: [String: JSONValue] = [:]
    /// the brief in plain lines
    var details: String = ""

    enum CodingKeys: String, CodingKey { case id, platforms, title, goal, productName, category, budgetPerCreator, threeHooks, evergreen, sparkAdsDays, editableHandoff, sendsProduct, agreementText, brandName, days, brief, details }
}

extension CampaignInviteCampaign {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        platforms = c.loose(.platforms) ?? []
        title = c.loose(.title) ?? ""
        goal = c.loose(.goal) ?? ""
        productName = c.loose(.productName) ?? ""
        category = c.loose(.category) ?? ""
        budgetPerCreator = c.loose(.budgetPerCreator) ?? 0
        threeHooks = c.loose(.threeHooks) ?? false
        evergreen = c.loose(.evergreen) ?? false
        sparkAdsDays = c.loose(.sparkAdsDays) ?? 0
        editableHandoff = c.loose(.editableHandoff) ?? false
        sendsProduct = c.loose(.sendsProduct) ?? false
        agreementText = c.loose(.agreementText) ?? ""
        brandName = c.loose(.brandName) ?? ""
        days = c.loose(.days) ?? 0
        brief = c.loose(.brief) ?? [:]
        details = c.loose(.details) ?? ""
    }
}

struct CampaignMember: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var campaignId: String = ""
    var creatorId: String = ""
    var creator: CreatorCard?
    /// before hiring: the invitation; after: follows the order
    var status: CampaignMemberStatus = ""
    /// what the creator asked for; missing = the campaign's budget
    var price: Double?
    /// the creator's message when they applied
    var message: String = ""
    var orderId: String?
    var order: CampaignMemberOrder?
    var note: String = ""
    var createdAt: String = ""
    var updatedAt: String = ""

    enum CodingKeys: String, CodingKey { case id, campaignId, creatorId, creator, status, price, message, orderId, order, note, createdAt, updatedAt }
}

extension CampaignMember {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        campaignId = c.loose(.campaignId) ?? ""
        creatorId = c.loose(.creatorId) ?? ""
        creator = c.loose(.creator)
        status = c.loose(.status) ?? ""
        price = c.loose(.price)
        message = c.loose(.message) ?? ""
        orderId = c.loose(.orderId)
        order = c.loose(.order)
        note = c.loose(.note) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
        updatedAt = c.loose(.updatedAt) ?? ""
    }
}

struct CampaignMemberOrder: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var status: OrderStatus = ""
    var price: Double = 0
    var trackingNo: String = ""
    var carrier: String = ""
    var sparkCode: String = ""
    var reviewToken: String?
    var postUrl: String = ""
    var dueAt: String?
    var stuck: Bool?

    enum CodingKeys: String, CodingKey { case id, status, price, trackingNo, carrier, sparkCode, reviewToken, postUrl, dueAt, stuck }
}

extension CampaignMemberOrder {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        status = c.loose(.status) ?? ""
        price = c.loose(.price) ?? 0
        trackingNo = c.loose(.trackingNo) ?? ""
        carrier = c.loose(.carrier) ?? ""
        sparkCode = c.loose(.sparkCode) ?? ""
        reviewToken = c.loose(.reviewToken)
        postUrl = c.loose(.postUrl) ?? ""
        dueAt = c.loose(.dueAt)
        stuck = c.loose(.stuck)
    }
}

struct ChannelClip: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var title: String = ""
    var url: String = ""
    var thumb: String?
    /// when it was posted
    var postedAt: String?
    var views: Double = 0
    var likes: Double = 0
    var comments: Double = 0
    var shares: Double = 0
    /// likes, comments and shares of every 100 views; missing without views
    var engagementPct: Double?
    var source: String = ""

    enum CodingKeys: String, CodingKey { case id, title, url, thumb, postedAt, views, likes, comments, shares, engagementPct, source }
}

extension ChannelClip {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        title = c.loose(.title) ?? ""
        url = c.loose(.url) ?? ""
        thumb = c.loose(.thumb)
        postedAt = c.loose(.postedAt)
        views = c.loose(.views) ?? 0
        likes = c.loose(.likes) ?? 0
        comments = c.loose(.comments) ?? 0
        shares = c.loose(.shares) ?? 0
        engagementPct = c.loose(.engagementPct)
        source = c.loose(.source) ?? ""
    }
}

struct ChannelClipInput: Codable, Hashable, Sendable {
    var url: String = ""
    var title: String?
    /// YYYY-MM-DD
    var postedAt: String?
    var views: Double?
    var likes: Double?
    var comments: Double?
    var shares: Double?

    enum CodingKeys: String, CodingKey { case url, title, postedAt, views, likes, comments, shares }
}

extension ChannelClipInput {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = c.loose(.url) ?? ""
        title = c.loose(.title)
        postedAt = c.loose(.postedAt)
        views = c.loose(.views)
        likes = c.loose(.likes)
        comments = c.loose(.comments)
        shares = c.loose(.shares)
    }
}

struct ChannelConnect: Codable, Hashable, Sendable {
    var url: String = ""

    enum CodingKeys: String, CodingKey { case url }
}

extension ChannelConnect {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = c.loose(.url) ?? ""
    }
}

struct ChannelDay: Codable, Hashable, Sendable {
    /// YYYY-MM-DD, Thai time
    var day: String = ""
    var followers: Double?
    /// likes of all clips together
    var likes: Double?
    var videos: Double?
    /// manual: typed in by the creator. tiktok: read from TikTok with their permission
    var source: String = ""

    enum CodingKeys: String, CodingKey { case day, followers, likes, videos, source }
}

extension ChannelDay {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = c.loose(.day) ?? ""
        followers = c.loose(.followers)
        likes = c.loose(.likes)
        videos = c.loose(.videos)
        source = c.loose(.source) ?? ""
    }
}

struct ChannelInput: Codable, Hashable, Sendable {
    /// a profile link or a handle
    var account: String?
    var followers: Double?
    var likes: Double?
    var videos: Double?

    enum CodingKeys: String, CodingKey { case account, followers, likes, videos }
}

extension ChannelInput {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        account = c.loose(.account)
        followers = c.loose(.followers)
        likes = c.loose(.likes)
        videos = c.loose(.videos)
    }
}

struct ChannelStats: Codable, Hashable, Sendable {
    /// none: nothing given yet. manual: the creator types the numbers. tiktok: connected
    var source: String = ""
    /// this server has the keys to connect a TikTok account
    var canConnect: Bool = false
    /// without the @
    var handle: String?
    var url: String?
    /// the newest numbers, whichever day they are from
    var latest: ChannelDay?
    /// one row for each day that has numbers, oldest first, a year at most
    var days: [ChannelDay] = []
    /// newest first, 50 at most
    var clips: [ChannelClip] = []
    /// of the clips above
    var avgViews: Double?
    var engagementPct: Double?
    /// when TikTok was last read
    var syncedAt: String?
    /// TikTok no longer answers for this account: connect it again
    var expired: Bool?
    /// what the creator profile says about TikTok, to start the form with
    var profile: ChannelStatsProfile?

    enum CodingKeys: String, CodingKey { case source, canConnect, handle, url, latest, days, clips, avgViews, engagementPct, syncedAt, expired, profile }
}

extension ChannelStats {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        source = c.loose(.source) ?? ""
        canConnect = c.loose(.canConnect) ?? false
        handle = c.loose(.handle)
        url = c.loose(.url)
        latest = c.loose(.latest)
        days = c.loose(.days) ?? []
        clips = c.loose(.clips) ?? []
        avgViews = c.loose(.avgViews)
        engagementPct = c.loose(.engagementPct)
        syncedAt = c.loose(.syncedAt)
        expired = c.loose(.expired)
        profile = c.loose(.profile)
    }
}

struct ChannelStatsProfile: Codable, Hashable, Sendable {
    var url: String?
    var followers: Double?

    enum CodingKeys: String, CodingKey { case url, followers }
}

extension ChannelStatsProfile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = c.loose(.url)
        followers = c.loose(.followers)
    }
}

struct ChromaKey: Codable, Hashable, Sendable {
    var color: String = ""
    /// 0..1, how far from the key colour still counts as background
    var tolerance: Double = 0
    /// 0..1, width of the soft edge
    var softness: Double = 0
    /// 0..1, how much of the key colour's cast is taken out of what stays
    var spill: Double = 0

    enum CodingKeys: String, CodingKey { case color, tolerance, softness, spill }
}

extension ChromaKey {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        color = c.loose(.color) ?? ""
        tolerance = c.loose(.tolerance) ?? 0
        softness = c.loose(.softness) ?? 0
        spill = c.loose(.spill) ?? 0
    }
}

struct ChunkAnalysis: Codable, Hashable, Sendable {
    var summary: String = ""
    /// true when the raw footage already has background music playing under the speech
    var hasExistingMusic: Bool?
    var transcript: [TimedText] = []
    var products: [ChunkProduct] = []
    var existingText: [ExistingTextRegion] = []
    var scenes: [ChunkAnalysisScene] = []
    var silenceReview: [ChunkAnalysisSilenceReview] = []
    var fillers: [TimedText] = []
    var retakes: [ChunkAnalysisRetake] = []
    var highlights: [ChunkAnalysisHighlight] = []
    var claims: [ChunkAnalysisClaim] = []

    enum CodingKeys: String, CodingKey { case summary, hasExistingMusic, transcript, products, existingText, scenes, silenceReview, fillers, retakes, highlights, claims }
}

extension ChunkAnalysis {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        summary = c.loose(.summary) ?? ""
        hasExistingMusic = c.loose(.hasExistingMusic)
        transcript = c.loose(.transcript) ?? []
        products = c.loose(.products) ?? []
        existingText = c.loose(.existingText) ?? []
        scenes = c.loose(.scenes) ?? []
        silenceReview = c.loose(.silenceReview) ?? []
        fillers = c.loose(.fillers) ?? []
        retakes = c.loose(.retakes) ?? []
        highlights = c.loose(.highlights) ?? []
        claims = c.loose(.claims) ?? []
    }
}

struct ChunkAnalysisClaim: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var text: String = ""
    var risk: String = ""
    var note: String = ""

    enum CodingKeys: String, CodingKey { case start, end, text, risk, note }
}

extension ChunkAnalysisClaim {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        text = c.loose(.text) ?? ""
        risk = c.loose(.risk) ?? ""
        note = c.loose(.note) ?? ""
    }
}

struct ChunkAnalysisHighlight: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var why: String = ""
    var score: Double = 0
    var hook: Bool = false

    enum CodingKeys: String, CodingKey { case start, end, why, score, hook }
}

extension ChunkAnalysisHighlight {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        why = c.loose(.why) ?? ""
        score = c.loose(.score) ?? 0
        hook = c.loose(.hook) ?? false
    }
}

struct ChunkAnalysisRetake: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var reason: String = ""

    enum CodingKeys: String, CodingKey { case start, end, reason }
}

extension ChunkAnalysisRetake {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        reason = c.loose(.reason) ?? ""
    }
}

struct ChunkAnalysisScene: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var description: String = ""
    var shot: String = ""
    var productVisible: Bool = false
    var faceRegion: String = ""
    /// left and right edge of what has to stay on screen (face + the thing being held up), 0–1000 from the left of the picture. 0 and 0 = nothing in particular. Missing on analyses made before this was asked.
    var keepLeft: Double?
    var keepRight: Double?

    enum CodingKeys: String, CodingKey { case start, end, description, shot, productVisible, faceRegion, keepLeft, keepRight }
}

extension ChunkAnalysisScene {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        description = c.loose(.description) ?? ""
        shot = c.loose(.shot) ?? ""
        productVisible = c.loose(.productVisible) ?? false
        faceRegion = c.loose(.faceRegion) ?? ""
        keepLeft = c.loose(.keepLeft)
        keepRight = c.loose(.keepRight)
    }
}

struct ChunkAnalysisSilenceReview: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var verdict: String = ""
    var reason: String = ""

    enum CodingKeys: String, CodingKey { case start, end, verdict, reason }
}

extension ChunkAnalysisSilenceReview {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        verdict = c.loose(.verdict) ?? ""
        reason = c.loose(.reason) ?? ""
    }
}

struct ChunkProduct: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var index: Double = 0
    var brand: String = ""
    var name: String = ""
    var notes: [String] = []
    var verdict: String = ""
    var note: String = ""

    enum CodingKeys: String, CodingKey { case start, end, index, brand, name, notes, verdict, note }
}

extension ChunkProduct {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        index = c.loose(.index) ?? 0
        brand = c.loose(.brand) ?? ""
        name = c.loose(.name) ?? ""
        notes = c.loose(.notes) ?? []
        verdict = c.loose(.verdict) ?? ""
        note = c.loose(.note) ?? ""
    }
}

struct ClarifyCondition: Codable, Hashable, Sendable {
    var question: String = ""
    var `in`: [String]?
    var notIn: [String]?

    enum CodingKeys: String, CodingKey { case question, `in`, notIn }
}

extension ClarifyCondition {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        question = c.loose(.question) ?? ""
        `in` = c.loose(.`in`)
        notIn = c.loose(.notIn)
    }
}

struct ClarifyOption: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var label: String = ""
    var desc: String = ""
    var recommended: Bool = false
    /// a small picture of what this option looks like
    var preview: String?
    /// pictures per answer of another question (see ClarifyQuestion.previewFrom)
    var previews: [String: String]?
    /// only offered while this holds
    var showWhen: ClarifyCondition?

    enum CodingKeys: String, CodingKey { case id, label, desc, recommended, preview, previews, showWhen }
}

extension ClarifyOption {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        label = c.loose(.label) ?? ""
        desc = c.loose(.desc) ?? ""
        recommended = c.loose(.recommended) ?? false
        preview = c.loose(.preview)
        previews = c.loose(.previews)
        showWhen = c.loose(.showWhen)
    }
}

struct ClarifyPayload: Codable, Hashable, Sendable {
    var intro: String = ""
    var questions: [ClarifyQuestion] = []

    enum CodingKeys: String, CodingKey { case intro, questions }
}

extension ClarifyPayload {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        intro = c.loose(.intro) ?? ""
        questions = c.loose(.questions) ?? []
    }
}

struct ClarifyQuestion: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var topic: String = ""
    var question: String = ""
    var hint: String = ""
    var inputType: ClarifyInputType = ""
    /// Used for inputType "choice" | "toggle" | "multi"
    var options: [ClarifyOption]?
    /// Used for inputType "slider"
    var slider: ClarifySliderConfig?
    /// only asked while this holds (e.g. how often, only when pictures are wanted at all)
    var showWhen: ClarifyCondition?
    /// option pictures follow this question's answer (option.previews[answer])
    var previewFrom: String?

    enum CodingKeys: String, CodingKey { case id, topic, question, hint, inputType, options, slider, showWhen, previewFrom }
}

extension ClarifyQuestion {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        topic = c.loose(.topic) ?? ""
        question = c.loose(.question) ?? ""
        hint = c.loose(.hint) ?? ""
        inputType = c.loose(.inputType) ?? ""
        options = c.loose(.options)
        slider = c.loose(.slider)
        showWhen = c.loose(.showWhen)
        previewFrom = c.loose(.previewFrom)
    }
}

struct ClarifySliderConfig: Codable, Hashable, Sendable {
    var min: Double = 0
    var max: Double = 0
    var step: Double = 0
    var defaultValue: Double = 0
    var unit: String = ""
    var zones: [ClarifySliderZone] = []

    enum CodingKeys: String, CodingKey { case min, max, step, defaultValue, unit, zones }
}

extension ClarifySliderConfig {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        min = c.loose(.min) ?? 0
        max = c.loose(.max) ?? 0
        step = c.loose(.step) ?? 0
        defaultValue = c.loose(.defaultValue) ?? 0
        unit = c.loose(.unit) ?? ""
        zones = c.loose(.zones) ?? []
    }
}

struct ClarifySliderZone: Codable, Hashable, Sendable {
    var min: Double = 0
    var max: Double = 0
    var label: String = ""
    var desc: String = ""
    var recommended: Bool = false

    enum CodingKeys: String, CodingKey { case min, max, label, desc, recommended }
}

extension ClarifySliderZone {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        min = c.loose(.min) ?? 0
        max = c.loose(.max) ?? 0
        label = c.loose(.label) ?? ""
        desc = c.loose(.desc) ?? ""
        recommended = c.loose(.recommended) ?? false
    }
}

struct Clip: Codable, Hashable, Sendable, Identifiable {
    var type: String = ""
    var transform: LayerTransform?
    var fit: String?
    var filter: FilterSettings?
    var transition: ClipTransition?
    var animationIn: ClipAnimation?
    var animationOut: ClipAnimation?
    var zoom: [ZoomKey]?
    /// mirror left-right / top-bottom
    var flipH: Bool?
    var flipV: Bool?
    var crop: CropRect?
    /// default "normal"
    var blend: BlendMode?
    /// optional card/border frame when placed on an overlay track (e.g. PiP)
    var frame: ImageFrame?
    var motion: LoopMotion?
    var chroma: ChromaKey?
    var mask: ClipMask?
    var id: String = ""
    var trackId: String = ""
    /// timeline start (s)
    var start: Double = 0
    /// timeline duration (s)
    var duration: Double = 0
    var name: String?
    /// set by the AI so the user can see why it was added
    var aiNote: String?
    /// keyframes (optional: clips saved before keyframes have none)
    var keys: [String: [PropKey]]?
    var assetId: String?
    /// source in-point (s)
    var trimStart: Double?
    var speed: Double?
    var volume: Double?
    var muted: Bool?
    var fadeIn: Double?
    var fadeOut: Double?
    var role: String?
    /// lower this clip while any video clip has speech audio
    var duck: Bool?
    /// repeat the source when the clip is longer than the file (music beds)
    var loop: Bool?
    var text: String?
    var style: TextStyle?
    /// words (substrings) drawn in style.highlightColor
    var highlights: [String]?
    var emoji: String?
    var size: Double?
    var effect: EffectKind?
    var intensity: Double?

    enum CodingKeys: String, CodingKey { case type, transform, fit, filter, transition, animationIn, animationOut, zoom, flipH, flipV, crop, blend, frame, motion, chroma, mask, id, trackId, start, duration, name, aiNote, keys, assetId, trimStart, speed, volume, muted, fadeIn, fadeOut, role, duck, loop, text, style, highlights, emoji, size, effect, intensity }
}

extension Clip {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = c.loose(.type) ?? ""
        transform = c.loose(.transform)
        fit = c.loose(.fit)
        filter = c.loose(.filter)
        transition = c.loose(.transition)
        animationIn = c.loose(.animationIn)
        animationOut = c.loose(.animationOut)
        zoom = c.loose(.zoom)
        flipH = c.loose(.flipH)
        flipV = c.loose(.flipV)
        crop = c.loose(.crop)
        blend = c.loose(.blend)
        frame = c.loose(.frame)
        motion = c.loose(.motion)
        chroma = c.loose(.chroma)
        mask = c.loose(.mask)
        id = c.loose(.id) ?? ""
        trackId = c.loose(.trackId) ?? ""
        start = c.loose(.start) ?? 0
        duration = c.loose(.duration) ?? 0
        name = c.loose(.name)
        aiNote = c.loose(.aiNote)
        keys = c.loose(.keys)
        assetId = c.loose(.assetId)
        trimStart = c.loose(.trimStart)
        speed = c.loose(.speed)
        volume = c.loose(.volume)
        muted = c.loose(.muted)
        fadeIn = c.loose(.fadeIn)
        fadeOut = c.loose(.fadeOut)
        role = c.loose(.role)
        duck = c.loose(.duck)
        loop = c.loose(.loop)
        text = c.loose(.text)
        style = c.loose(.style)
        highlights = c.loose(.highlights)
        emoji = c.loose(.emoji)
        size = c.loose(.size)
        effect = c.loose(.effect)
        intensity = c.loose(.intensity)
    }
}

struct ClipAnimation: Codable, Hashable, Sendable {
    var type: AnimationType = ""
    var duration: Double = 0

    enum CodingKeys: String, CodingKey { case type, duration }
}

extension ClipAnimation {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = c.loose(.type) ?? ""
        duration = c.loose(.duration) ?? 0
    }
}

struct ClipMask: Codable, Hashable, Sendable {
    var shape: String = ""
    var x: Double = 0
    var y: Double = 0
    var w: Double = 0
    var h: Double = 0
    /// 0..1 soft edge
    var feather: Double = 0
    /// show everything except the shape
    var invert: Bool?

    enum CodingKeys: String, CodingKey { case shape, x, y, w, h, feather, invert }
}

extension ClipMask {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        shape = c.loose(.shape) ?? ""
        x = c.loose(.x) ?? 0
        y = c.loose(.y) ?? 0
        w = c.loose(.w) ?? 0
        h = c.loose(.h) ?? 0
        feather = c.loose(.feather) ?? 0
        invert = c.loose(.invert)
    }
}

struct ClipTemplate: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var title: String = ""
    var description: String = ""
    var category: TemplateCategory = ""
    var tags: [String] = []
    var aspectRatio: AspectRatio = ""
    var duration: Double = 0
    var slotCount: Double = 0
    var spec: TemplateSpec = TemplateSpec()
    /// image URL (absolute, relative to the frontend, or data URL)
    var cover: String = ""
    var previewVideo: String?
    var author: TemplateAuthor = TemplateAuthor()
    /// baht; 0 = free
    var price: Double = 0
    var uses: Double = 0
    var saves: Double = 0
    var source: TemplateSource = ""
    var status: String = ""
    /// Pro Pass usage count (royalty metric for template creators)
    var proUses: Double?
    /// credit cost for Free users to unlock a paid template without Pro
    var creditPrice: Double?
    var createdAt: String = ""
    /// the Edity team took it down: its author, and whoever opened it with credits before, still get it
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case id, title, description, category, tags, aspectRatio, duration, slotCount, spec, cover, previewVideo, author, price, uses, saves, source, status, proUses, creditPrice, createdAt, removedAt }
}

extension ClipTemplate {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        title = c.loose(.title) ?? ""
        description = c.loose(.description) ?? ""
        category = c.loose(.category) ?? ""
        tags = c.loose(.tags) ?? []
        aspectRatio = c.loose(.aspectRatio) ?? ""
        duration = c.loose(.duration) ?? 0
        slotCount = c.loose(.slotCount) ?? 0
        spec = c.loose(.spec) ?? TemplateSpec()
        cover = c.loose(.cover) ?? ""
        previewVideo = c.loose(.previewVideo)
        author = c.loose(.author) ?? TemplateAuthor()
        price = c.loose(.price) ?? 0
        uses = c.loose(.uses) ?? 0
        saves = c.loose(.saves) ?? 0
        source = c.loose(.source) ?? ""
        status = c.loose(.status) ?? ""
        proUses = c.loose(.proUses)
        creditPrice = c.loose(.creditPrice)
        createdAt = c.loose(.createdAt) ?? ""
        removedAt = c.loose(.removedAt)
    }
}

struct ClipTransition: Codable, Hashable, Sendable {
    var type: TransitionType = ""
    var duration: Double = 0

    enum CodingKeys: String, CodingKey { case type, duration }
}

extension ClipTransition {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = c.loose(.type) ?? ""
        duration = c.loose(.duration) ?? 0
    }
}

struct CloudProject: Codable, Hashable, Sendable, Identifiable {
    /// the project's own id
    var id: String = ""
    var name: String = ""
    var aspectRatio: AspectRatio = ""
    /// seconds
    var duration: Double = 0
    /// a small picture (data URL) for lists
    var thumb: String?
    /// goes up by one with every save
    var version: Double = 0
    /// the device that saved it last, e.g. "iPhone"
    var device: String = ""
    /// the save that made this version: a device that never heard back finds its own save here, and it is no conflict
    var saveId: String = ""
    var keepFiles: Bool = false
    /// the user's own files it uses, and how many of them are kept here
    var files: Double = 0
    var filesKept: Double = 0
    var createdAt: String = ""
    var updatedAt: String = ""

    enum CodingKeys: String, CodingKey { case id, name, aspectRatio, duration, thumb, version, device, saveId, keepFiles, files, filesKept, createdAt, updatedAt }
}

extension CloudProject {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        aspectRatio = c.loose(.aspectRatio) ?? ""
        duration = c.loose(.duration) ?? 0
        thumb = c.loose(.thumb)
        version = c.loose(.version) ?? 0
        device = c.loose(.device) ?? ""
        saveId = c.loose(.saveId) ?? ""
        keepFiles = c.loose(.keepFiles) ?? false
        files = c.loose(.files) ?? 0
        filesKept = c.loose(.filesKept) ?? 0
        createdAt = c.loose(.createdAt) ?? ""
        updatedAt = c.loose(.updatedAt) ?? ""
    }
}

struct CloudProjectDetail: Codable, Hashable, Sendable {
    var project: CloudProject = CloudProject()
    /// as it was saved: uploads have no `url`, no thumbnail and no AI upload in it. Left out when `have` is the version it is at
    var data: Project?
    var files: [ProjectFile] = []

    enum CodingKeys: String, CodingKey { case project, data, files }
}

extension CloudProjectDetail {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? CloudProject()
        data = c.loose(.data)
        files = c.loose(.files) ?? []
    }
}

struct CloudProjects: Codable, Hashable, Sendable {
    /// how many the plan keeps
    var max: Double = 0
    var items: [CloudProject] = []
    /// null when there is nothing after this page
    var nextCursor: String?
    /// how many there are in all, on every page
    var total: Double = 0

    enum CodingKeys: String, CodingKey { case max, items, nextCursor, total }
}

extension CloudProjects {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        max = c.loose(.max) ?? 0
        items = c.loose(.items) ?? []
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? 0
    }
}

struct CompileStats: Codable, Hashable, Sendable {
    var originalDuration: Double = 0
    var finalDuration: Double = 0
    var segments: Double = 0
    var captions: Double = 0
    var texts: Double = 0
    var sfx: Double = 0
    var music: Double = 0
    var zooms: Double = 0
    var stickers: Double = 0
    var effects: Double = 0
    var images: Double?
    /// how many of those are the user's own pictures
    var ownPictures: Double?
    /// secondary overlay video clips placed (PiP / cutaway / split)
    var overlays: Double?

    enum CodingKeys: String, CodingKey { case originalDuration, finalDuration, segments, captions, texts, sfx, music, zooms, stickers, effects, images, ownPictures, overlays }
}

extension CompileStats {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        originalDuration = c.loose(.originalDuration) ?? 0
        finalDuration = c.loose(.finalDuration) ?? 0
        segments = c.loose(.segments) ?? 0
        captions = c.loose(.captions) ?? 0
        texts = c.loose(.texts) ?? 0
        sfx = c.loose(.sfx) ?? 0
        music = c.loose(.music) ?? 0
        zooms = c.loose(.zooms) ?? 0
        stickers = c.loose(.stickers) ?? 0
        effects = c.loose(.effects) ?? 0
        images = c.loose(.images)
        ownPictures = c.loose(.ownPictures)
        overlays = c.loose(.overlays)
    }
}

struct ConfirmProduct: Codable, Hashable, Sendable {
    var key: String = ""
    var brand: String = ""
    var name: String = ""
    /// seconds into the source where it is first talked about
    var at: Double = 0

    enum CodingKeys: String, CodingKey { case key, brand, name, at }
}

extension ConfirmProduct {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        key = c.loose(.key) ?? ""
        brand = c.loose(.brand) ?? ""
        name = c.loose(.name) ?? ""
        at = c.loose(.at) ?? 0
    }
}

struct CreativeBrief: Codable, Hashable, Sendable {
    var refinedPrompt: String = ""
    var contentType: String = ""
    var product: CreativeBriefProduct = CreativeBriefProduct()
    var audience: String = ""
    var platform: String = ""
    var aspectRatio: AspectRatio = ""
    var tone: String = ""
    var stylePreset: StylePreset = ""
    var pacing: CreativeBriefPacing = CreativeBriefPacing()
    var hook: CreativeBriefHook = CreativeBriefHook()
    var captions: CreativeBriefCaptions = CreativeBriefCaptions()
    var overlays: CreativeBriefOverlays = CreativeBriefOverlays()
    var audio: CreativeBriefAudio = CreativeBriefAudio()
    var visual: CreativeBriefVisual = CreativeBriefVisual()
    var compliance: CreativeBriefCompliance = CreativeBriefCompliance()
    var assumptions: [String] = []

    enum CodingKeys: String, CodingKey { case refinedPrompt, contentType, product, audience, platform, aspectRatio, tone, stylePreset, pacing, hook, captions, overlays, audio, visual, compliance, assumptions }
}

extension CreativeBrief {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        refinedPrompt = c.loose(.refinedPrompt) ?? ""
        contentType = c.loose(.contentType) ?? ""
        product = c.loose(.product) ?? CreativeBriefProduct()
        audience = c.loose(.audience) ?? ""
        platform = c.loose(.platform) ?? ""
        aspectRatio = c.loose(.aspectRatio) ?? ""
        tone = c.loose(.tone) ?? ""
        stylePreset = c.loose(.stylePreset) ?? ""
        pacing = c.loose(.pacing) ?? CreativeBriefPacing()
        hook = c.loose(.hook) ?? CreativeBriefHook()
        captions = c.loose(.captions) ?? CreativeBriefCaptions()
        overlays = c.loose(.overlays) ?? CreativeBriefOverlays()
        audio = c.loose(.audio) ?? CreativeBriefAudio()
        visual = c.loose(.visual) ?? CreativeBriefVisual()
        compliance = c.loose(.compliance) ?? CreativeBriefCompliance()
        assumptions = c.loose(.assumptions) ?? []
    }
}

struct CreativeBriefAudio: Codable, Hashable, Sendable {
    var music: String = ""
    var musicVolume: Double = 0
    var sfxDensity: String = ""

    enum CodingKeys: String, CodingKey { case music, musicVolume, sfxDensity }
}

extension CreativeBriefAudio {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        music = c.loose(.music) ?? ""
        musicVolume = c.loose(.musicVolume) ?? 0
        sfxDensity = c.loose(.sfxDensity) ?? ""
    }
}

struct CreativeBriefCaptions: Codable, Hashable, Sendable {
    var enabled: Bool = false
    var mode: String = ""
    var preset: String = ""
    var highlightKeywords: [String] = []
    var maxCharsPerLine: Double = 0

    enum CodingKeys: String, CodingKey { case enabled, mode, preset, highlightKeywords, maxCharsPerLine }
}

extension CreativeBriefCaptions {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = c.loose(.enabled) ?? false
        mode = c.loose(.mode) ?? ""
        preset = c.loose(.preset) ?? ""
        highlightKeywords = c.loose(.highlightKeywords) ?? []
        maxCharsPerLine = c.loose(.maxCharsPerLine) ?? 0
    }
}

struct CreativeBriefCompliance: Codable, Hashable, Sendable {
    var disclosure: Bool = false
    var riskyClaimsToAvoid: [String] = []

    enum CodingKeys: String, CodingKey { case disclosure, riskyClaimsToAvoid }
}

extension CreativeBriefCompliance {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        disclosure = c.loose(.disclosure) ?? false
        riskyClaimsToAvoid = c.loose(.riskyClaimsToAvoid) ?? []
    }
}

struct CreativeBriefHook: Codable, Hashable, Sendable {
    var strategy: String = ""
    var titleIdeas: [String] = []

    enum CodingKeys: String, CodingKey { case strategy, titleIdeas }
}

extension CreativeBriefHook {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        strategy = c.loose(.strategy) ?? ""
        titleIdeas = c.loose(.titleIdeas) ?? []
    }
}

struct CreativeBriefOverlays: Codable, Hashable, Sendable {
    var titlePreset: String = ""
    var productHeaderPreset: String = ""
    var showPrice: Bool = false
    var cta: String = ""

    enum CodingKeys: String, CodingKey { case titlePreset, productHeaderPreset, showPrice, cta }
}

extension CreativeBriefOverlays {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        titlePreset = c.loose(.titlePreset) ?? ""
        productHeaderPreset = c.loose(.productHeaderPreset) ?? ""
        showPrice = c.loose(.showPrice) ?? false
        cta = c.loose(.cta) ?? ""
    }
}

struct CreativeBriefPacing: Codable, Hashable, Sendable {
    var targetDurationSec: Double = 0
    var cutAggressiveness: String = ""
    var minSilenceToCutSec: Double = 0
    var removeFillers: Bool = false
    var retakes: String = ""

    enum CodingKeys: String, CodingKey { case targetDurationSec, cutAggressiveness, minSilenceToCutSec, removeFillers, retakes }
}

extension CreativeBriefPacing {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        targetDurationSec = c.loose(.targetDurationSec) ?? 0
        cutAggressiveness = c.loose(.cutAggressiveness) ?? ""
        minSilenceToCutSec = c.loose(.minSilenceToCutSec) ?? 0
        removeFillers = c.loose(.removeFillers) ?? false
        retakes = c.loose(.retakes) ?? ""
    }
}

struct CreativeBriefProduct: Codable, Hashable, Sendable {
    var name: String = ""
    var category: String = ""
    var keyBenefits: [String] = []
    var price: String = ""
    var promo: String = ""

    enum CodingKeys: String, CodingKey { case name, category, keyBenefits, price, promo }
}

extension CreativeBriefProduct {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = c.loose(.name) ?? ""
        category = c.loose(.category) ?? ""
        keyBenefits = c.loose(.keyBenefits) ?? []
        price = c.loose(.price) ?? ""
        promo = c.loose(.promo) ?? ""
    }
}

struct CreativeBriefVisual: Codable, Hashable, Sendable {
    var filterPreset: String = ""
    var zoomFrequency: String = ""
    var transitions: String = ""

    enum CodingKeys: String, CodingKey { case filterPreset, zoomFrequency, transitions }
}

extension CreativeBriefVisual {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        filterPreset = c.loose(.filterPreset) ?? ""
        zoomFrequency = c.loose(.zoomFrequency) ?? ""
        transitions = c.loose(.transitions) ?? ""
    }
}

struct CreatorCard: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var handle: String = ""
    var name: String = ""
    var avatar: String?
    /// one line under the name, e.g. "รีวิวสกินแคร์ผิวแพ้ง่าย พูดตรง"
    var tagline: String = ""
    var bio: String = ""
    var city: String = ""
    var categories: [MarketCategory] = []
    var platforms: [PlatformStat] = []
    var rating: Double = 0
    var reviewCount: Double = 0
    var completedOrders: Double = 0
    /// median hours to first reply
    var responseHours: Double = 0
    var verified: Bool = false
    var level: CreatorLevel = ""
    var styles: [ContentStyle] = []
    var dealTypes: [DealType] = []
    /// lowest price for one clip, baht; 0 = not stated
    var rateFrom: Double = 0
    /// open: taking work · limited: a few slots · closed: not now
    var availability: String = ""
    /// seed data shown before real creators sign up
    var demo: Bool = false
    /// up to three portfolio thumbnails
    var samples: [String] = []
    /// 0-100 from finished orders on Edity; missing until there are enough of them (SCORE_MIN_ORDERS)
    var score: Double?
    /// the creator paid to be shown first; always labelled
    var boosted: Bool?
    var serviceCount: Double = 0
    /// the signed-in employer saved this creator
    var saved: Bool?

    enum CodingKeys: String, CodingKey { case id, handle, name, avatar, tagline, bio, city, categories, platforms, rating, reviewCount, completedOrders, responseHours, verified, level, styles, dealTypes, rateFrom, availability, demo, samples, score, boosted, serviceCount, saved }
}

extension CreatorCard {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        handle = c.loose(.handle) ?? ""
        name = c.loose(.name) ?? ""
        avatar = c.loose(.avatar)
        tagline = c.loose(.tagline) ?? ""
        bio = c.loose(.bio) ?? ""
        city = c.loose(.city) ?? ""
        categories = c.loose(.categories) ?? []
        platforms = c.loose(.platforms) ?? []
        rating = c.loose(.rating) ?? 0
        reviewCount = c.loose(.reviewCount) ?? 0
        completedOrders = c.loose(.completedOrders) ?? 0
        responseHours = c.loose(.responseHours) ?? 0
        verified = c.loose(.verified) ?? false
        level = c.loose(.level) ?? ""
        styles = c.loose(.styles) ?? []
        dealTypes = c.loose(.dealTypes) ?? []
        rateFrom = c.loose(.rateFrom) ?? 0
        availability = c.loose(.availability) ?? ""
        demo = c.loose(.demo) ?? false
        samples = c.loose(.samples) ?? []
        score = c.loose(.score)
        boosted = c.loose(.boosted)
        serviceCount = c.loose(.serviceCount) ?? 0
        saved = c.loose(.saved)
    }
}

struct CreatorContact: Codable, Hashable, Sendable {
    var line: String = ""
    var phone: String = ""
    var email: String = ""

    enum CodingKeys: String, CodingKey { case line, phone, email }
}

extension CreatorContact {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        line = c.loose(.line) ?? ""
        phone = c.loose(.phone) ?? ""
        email = c.loose(.email) ?? ""
    }
}

struct CreatorMemory: Codable, Hashable, Sendable {
    var styles: [StyleProfile] = []
    /// running tallies from finished edits; the AI reads these as defaults
    var habits: CreatorMemoryHabits = CreatorMemoryHabits()
    /// things the user told us directly ("ไม่ชอบเพลงดัง")
    var notes: [String] = []
    var events: [MemoryEvent] = []
    var updatedAt: String = ""
    /// false = paused: the AI neither reads this memory nor adds to it, so edits come out as if the creator were new. What is stored stays, and switching back on brings it all back.
    var enabled: Bool = false

    enum CodingKeys: String, CodingKey { case styles, habits, notes, events, updatedAt, enabled }
}

extension CreatorMemory {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        styles = c.loose(.styles) ?? []
        habits = c.loose(.habits) ?? CreatorMemoryHabits()
        notes = c.loose(.notes) ?? []
        events = c.loose(.events) ?? []
        updatedAt = c.loose(.updatedAt) ?? ""
        enabled = c.loose(.enabled) ?? false
    }
}

struct CreatorMemoryHabits: Codable, Hashable, Sendable {
    var edits: Double = 0
    var avgSfxPct: Double?
    var captionModes: [String: Double] = [:]
    var musicModes: [String: Double] = [:]
    var pacing: [String: Double] = [:]

    enum CodingKeys: String, CodingKey { case edits, avgSfxPct, captionModes, musicModes, pacing }
}

extension CreatorMemoryHabits {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        edits = c.loose(.edits) ?? 0
        avgSfxPct = c.loose(.avgSfxPct)
        captionModes = c.loose(.captionModes) ?? [:]
        musicModes = c.loose(.musicModes) ?? [:]
        pacing = c.loose(.pacing) ?? [:]
    }
}

struct CreatorProfile: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var userId: String?
    var handle: String = ""
    var name: String = ""
    var bio: String = ""
    var city: String = ""
    var categories: [MarketCategory] = []
    var platforms: [PlatformStat] = []
    var rating: Double = 0
    var reviewCount: Double = 0
    var completedOrders: Double = 0
    /// clients who hired this creator more than once
    var repeatClients: Double = 0
    /// median hours to first reply
    var responseHours: Double = 0
    var onTimePct: Double = 0
    var verified: Bool = false
    var level: CreatorLevel = ""
    var portfolio: [PortfolioItem] = []
    var joinedAt: String = ""
    /// seed data shown before real creators sign up
    var demo: Bool = false
    /// draft: only its owner sees it · published: employers can find it
    var status: String = ""
    var avatar: String?
    /// one line under the name, e.g. "รีวิวสกินแคร์ผิวแพ้ง่าย พูดตรง"
    var tagline: String = ""
    var styles: [ContentStyle] = []
    var dealTypes: [DealType] = []
    /// lowest price for one clip, baht; 0 = not stated
    var rateFrom: Double = 0
    /// open: taking work · limited: a few slots · closed: not now
    var availability: String = ""
    /// who watches: the creator fills this in from their own channel analytics
    var audience: CreatorProfileAudience = CreatorProfileAudience()
    /// customizable Live Media Kit settings
    var mediaKit: MediaKitConfig?
    /// Edity Score 0-100, sent once there are SCORE_MIN_ORDERS finished orders and a rating
    var score: Double?

    enum CodingKeys: String, CodingKey { case id, userId, handle, name, bio, city, categories, platforms, rating, reviewCount, completedOrders, repeatClients, responseHours, onTimePct, verified, level, portfolio, joinedAt, demo, status, avatar, tagline, styles, dealTypes, rateFrom, availability, audience, mediaKit, score }
}

extension CreatorProfile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        userId = c.loose(.userId)
        handle = c.loose(.handle) ?? ""
        name = c.loose(.name) ?? ""
        bio = c.loose(.bio) ?? ""
        city = c.loose(.city) ?? ""
        categories = c.loose(.categories) ?? []
        platforms = c.loose(.platforms) ?? []
        rating = c.loose(.rating) ?? 0
        reviewCount = c.loose(.reviewCount) ?? 0
        completedOrders = c.loose(.completedOrders) ?? 0
        repeatClients = c.loose(.repeatClients) ?? 0
        responseHours = c.loose(.responseHours) ?? 0
        onTimePct = c.loose(.onTimePct) ?? 0
        verified = c.loose(.verified) ?? false
        level = c.loose(.level) ?? ""
        portfolio = c.loose(.portfolio) ?? []
        joinedAt = c.loose(.joinedAt) ?? ""
        demo = c.loose(.demo) ?? false
        status = c.loose(.status) ?? ""
        avatar = c.loose(.avatar)
        tagline = c.loose(.tagline) ?? ""
        styles = c.loose(.styles) ?? []
        dealTypes = c.loose(.dealTypes) ?? []
        rateFrom = c.loose(.rateFrom) ?? 0
        availability = c.loose(.availability) ?? ""
        audience = c.loose(.audience) ?? CreatorProfileAudience()
        mediaKit = c.loose(.mediaKit)
        score = c.loose(.score)
    }
}

struct CreatorProfileAudience: Codable, Hashable, Sendable {
    var femalePct: Double?
    var ages: [AgeGroup]?
    var note: String?

    enum CodingKeys: String, CodingKey { case femalePct, ages, note }
}

extension CreatorProfileAudience {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        femalePct = c.loose(.femalePct)
        ages = c.loose(.ages)
        note = c.loose(.note)
    }
}

struct CreatorService: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var creatorId: String = ""
    var title: String = ""
    var category: MarketCategory = ""
    var platforms: [SocialPlatform] = []
    var cover: String = ""
    var description: String = ""
    var packages: [ServicePackage] = []
    var faq: [CreatorServiceFaq] = []
    var rating: Double = 0
    var reviewCount: Double = 0
    var orders: Double = 0
    var createdAt: String = ""
    /// draft: only its owner sees it · paused: hidden for now · published: listed
    var status: String = ""
    /// the Edity team took it down, whatever `status` says: only its owner still gets it (REMOVED_NOTES)
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case id, creatorId, title, category, platforms, cover, description, packages, faq, rating, reviewCount, orders, createdAt, status, removedAt }
}

extension CreatorService {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        creatorId = c.loose(.creatorId) ?? ""
        title = c.loose(.title) ?? ""
        category = c.loose(.category) ?? ""
        platforms = c.loose(.platforms) ?? []
        cover = c.loose(.cover) ?? ""
        description = c.loose(.description) ?? ""
        packages = c.loose(.packages) ?? []
        faq = c.loose(.faq) ?? []
        rating = c.loose(.rating) ?? 0
        reviewCount = c.loose(.reviewCount) ?? 0
        orders = c.loose(.orders) ?? 0
        createdAt = c.loose(.createdAt) ?? ""
        status = c.loose(.status) ?? ""
        removedAt = c.loose(.removedAt)
    }
}

struct CreatorServiceFaq: Codable, Hashable, Sendable {
    var q: String = ""
    var a: String = ""

    enum CodingKeys: String, CodingKey { case q, a }
}

extension CreatorServiceFaq {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        q = c.loose(.q) ?? ""
        a = c.loose(.a) ?? ""
    }
}

struct CreatorTaxInfo: Codable, Hashable, Sendable {
    var fullName: String = ""
    var taxId: String = ""
    var address: String = ""
    var promptPayId: String = ""
    var bankName: String = ""
    var bankAccount: String = ""

    enum CodingKeys: String, CodingKey { case fullName, taxId, address, promptPayId, bankName, bankAccount }
}

extension CreatorTaxInfo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fullName = c.loose(.fullName) ?? ""
        taxId = c.loose(.taxId) ?? ""
        address = c.loose(.address) ?? ""
        promptPayId = c.loose(.promptPayId) ?? ""
        bankName = c.loose(.bankName) ?? ""
        bankAccount = c.loose(.bankAccount) ?? ""
    }
}

struct CreatorVideo: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var title: String = ""
    var url: String = ""
    /// poster image
    var thumb: String?
    var bytes: Double = 0
    /// seconds
    var duration: Double = 0
    var width: Double = 0
    var height: Double = 0
    /// upload: sent from the device · edity: saved from the Edity editor / AI Studio
    var source: String = ""
    /// the Edity project behind the clip (only in GET /v1/hub/videos/:id; lists carry `hasProject`)
    var projectJson: [String: JSONValue]?
    var hasProject: Bool?
    var aspectRatio: String?
    var parentVideoId: String?
    var variantLabel: String?
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, title, url, thumb, bytes, duration, width, height, source, projectJson, hasProject, aspectRatio, parentVideoId, variantLabel, createdAt }
}

extension CreatorVideo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        title = c.loose(.title) ?? ""
        url = c.loose(.url) ?? ""
        thumb = c.loose(.thumb)
        bytes = c.loose(.bytes) ?? 0
        duration = c.loose(.duration) ?? 0
        width = c.loose(.width) ?? 0
        height = c.loose(.height) ?? 0
        source = c.loose(.source) ?? ""
        projectJson = c.loose(.projectJson)
        hasProject = c.loose(.hasProject)
        aspectRatio = c.loose(.aspectRatio)
        parentVideoId = c.loose(.parentVideoId)
        variantLabel = c.loose(.variantLabel)
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct CreditEntry: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var at: String = ""
    /// "clip" | "revise" | "image" | "template" | "style" | "match" | "script" | "hooks" | "lemon8" | "writing" | "grant" | "other"
    var what: String = ""
    /// whole credits: negative = used, positive = added
    var credits: Double = 0
    /// trial account: counted but not taken
    var free: Bool = false
    var note: String?

    enum CodingKeys: String, CodingKey { case id, at, what, credits, free, note }
}

extension CreditEntry {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        at = c.loose(.at) ?? ""
        what = c.loose(.what) ?? ""
        credits = c.loose(.credits) ?? 0
        free = c.loose(.free) ?? false
        note = c.loose(.note)
    }
}

struct CreditPack: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var priceThb: Double = 0
    /// all the credits the buyer gets, bonus included
    var credits: Double = 0
    var bonus: Double = 0

    enum CodingKeys: String, CodingKey { case id, name, priceThb, credits, bonus }
}

extension CreditPack {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        priceThb = c.loose(.priceThb) ?? 0
        credits = c.loose(.credits) ?? 0
        bonus = c.loose(.bonus) ?? 0
    }
}

struct CreditSummary: Codable, Hashable, Sendable {
    var credits: Double = 0
    var status: UserStatus = ""
    /// trial accounts use the AI without credits
    var free: Bool = false
    /// what typical work costs, in credits (measured averages, for "about N credits" hints)
    var typical: CreditSummaryTypical = CreditSummaryTypical()
    /// percentage discount active Pro Plan members get on Pro-mode AI runs (0–50)
    var proDiscountPct: Double?
    /// set when the request named a run: whole credits that run has used so far
    var runSpent: Double?

    enum CodingKeys: String, CodingKey { case credits, status, free, typical, proDiscountPct, runSpent }
}

extension CreditSummary {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        credits = c.loose(.credits) ?? 0
        status = c.loose(.status) ?? ""
        free = c.loose(.free) ?? false
        typical = c.loose(.typical) ?? CreditSummaryTypical()
        proDiscountPct = c.loose(.proDiscountPct)
        runSpent = c.loose(.runSpent)
    }
}

struct CreditSummaryTypical: Codable, Hashable, Sendable {
    var clip: Double = 0
    var clipWithReference: Double = 0
    var revise: Double = 0
    var image: Double = 0
    var template: Double = 0
    var tiers: [String: TierTypicalCredits]?

    enum CodingKeys: String, CodingKey { case clip, clipWithReference, revise, image, template, tiers }
}

extension CreditSummaryTypical {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clip = c.loose(.clip) ?? 0
        clipWithReference = c.loose(.clipWithReference) ?? 0
        revise = c.loose(.revise) ?? 0
        image = c.loose(.image) ?? 0
        template = c.loose(.template) ?? 0
        tiers = c.loose(.tiers)
    }
}

struct CropRect: Codable, Hashable, Sendable {
    var left: Double = 0
    var top: Double = 0
    var right: Double = 0
    var bottom: Double = 0

    enum CodingKeys: String, CodingKey { case left, top, right, bottom }
}

extension CropRect {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        left = c.loose(.left) ?? 0
        top = c.loose(.top) ?? 0
        right = c.loose(.right) ?? 0
        bottom = c.loose(.bottom) ?? 0
    }
}

struct CurvePoint: Codable, Hashable, Sendable {
    var x: Double = 0
    var y: Double = 0

    enum CodingKeys: String, CodingKey { case x, y }
}

extension CurvePoint {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        x = c.loose(.x) ?? 0
        y = c.loose(.y) ?? 0
    }
}

struct DealInvite: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var token: String = ""
    var title: String = ""
    var clientName: String = ""
    var price: Double = 0
    var days: Double = 0
    var revisions: Double = 0
    var deliverables: [String] = []
    var note: String = ""
    var sparkAdsDays: Double = 0
    var editableHandoff: Bool = false
    var sendsProduct: Bool = false
    var termsText: String = ""
    var status: String = ""
    var orderId: String?
    var expiresAt: String = ""
    var createdAt: String = ""
    var creator: CreatorCard?

    enum CodingKeys: String, CodingKey { case id, token, title, clientName, price, days, revisions, deliverables, note, sparkAdsDays, editableHandoff, sendsProduct, termsText, status, orderId, expiresAt, createdAt, creator }
}

extension DealInvite {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        token = c.loose(.token) ?? ""
        title = c.loose(.title) ?? ""
        clientName = c.loose(.clientName) ?? ""
        price = c.loose(.price) ?? 0
        days = c.loose(.days) ?? 0
        revisions = c.loose(.revisions) ?? 0
        deliverables = c.loose(.deliverables) ?? []
        note = c.loose(.note) ?? ""
        sparkAdsDays = c.loose(.sparkAdsDays) ?? 0
        editableHandoff = c.loose(.editableHandoff) ?? false
        sendsProduct = c.loose(.sendsProduct) ?? false
        termsText = c.loose(.termsText) ?? ""
        status = c.loose(.status) ?? ""
        orderId = c.loose(.orderId)
        expiresAt = c.loose(.expiresAt) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
        creator = c.loose(.creator)
    }
}

struct DeletedProject: Codable, Hashable, Sendable {
    var ok: Bool = false
    /// asset ids the clips in the video library were cut from: these files stay on the device, so a clip still opens as a project
    var inClips: [String] = []

    enum CodingKeys: String, CodingKey { case ok, inClips }
}

extension DeletedProject {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ok = c.loose(.ok) ?? false
        inClips = c.loose(.inClips) ?? []
    }
}

struct EditApplyAnswer: Codable, Hashable, Sendable {
    var project: Project = Project()
    /// 0 = nothing matched
    var applied: Double = 0
    var warnings: [String] = []

    enum CodingKeys: String, CodingKey { case project, applied, warnings }
}

extension EditApplyAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        applied = c.loose(.applied) ?? 0
        warnings = c.loose(.warnings) ?? []
    }
}

struct EditApplyRequest: Codable, Hashable, Sendable {
    var project: Project = Project()
    var patches: [RevisePatch] = []

    enum CodingKeys: String, CodingKey { case project, patches }
}

extension EditApplyRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        patches = c.loose(.patches) ?? []
    }
}

struct EditCheckAnswer: Codable, Hashable, Sendable {
    /// the plan without what the editor cannot run
    var script: EditScript = EditScript()
    /// what was taken out
    var errors: [String] = []
    /// everything a reviewer should look at, `errors` included
    var findings: [String] = []
    /// for the user, when the review is skipped
    var warnings: [String] = []
    /// whether to send the plan to /v1/ai/review
    var review: Bool = false

    enum CodingKeys: String, CodingKey { case script, errors, findings, warnings, review }
}

extension EditCheckAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        script = c.loose(.script) ?? EditScript()
        errors = c.loose(.errors) ?? []
        findings = c.loose(.findings) ?? []
        warnings = c.loose(.warnings) ?? []
        review = c.loose(.review) ?? false
    }
}

struct EditCheckRequest: Codable, Hashable, Sendable {
    var project: Project = Project()
    var script: EditScript = EditScript()
    var understanding: [AssetUnderstanding]?
    var brief: CreativeBrief?
    var preferences: UserPreferences?
    var pictures: [EditPicture]?
    var overlays: [EditOverlay]?
    var tier: AITier?

    enum CodingKeys: String, CodingKey { case project, script, understanding, brief, preferences, pictures, overlays, tier }
}

extension EditCheckRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        script = c.loose(.script) ?? EditScript()
        understanding = c.loose(.understanding)
        brief = c.loose(.brief)
        preferences = c.loose(.preferences)
        pictures = c.loose(.pictures)
        overlays = c.loose(.overlays)
        tier = c.loose(.tier)
    }
}

struct EditCompileAnswer: Codable, Hashable, Sendable {
    var project: Project = Project()
    /// what was really compiled
    var script: EditScript = EditScript()
    var stats: CompileStats = CompileStats()
    var errors: [String] = []
    var warnings: [String] = []
    /// the product name stays up the whole clip: send it with the next cut
    var holdCards: Bool = false

    enum CodingKeys: String, CodingKey { case project, script, stats, errors, warnings, holdCards }
}

extension EditCompileAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        script = c.loose(.script) ?? EditScript()
        stats = c.loose(.stats) ?? CompileStats()
        errors = c.loose(.errors) ?? []
        warnings = c.loose(.warnings) ?? []
        holdCards = c.loose(.holdCards) ?? false
    }
}

struct EditCompileRequest: Codable, Hashable, Sendable {
    var project: Project = Project()
    /// main clips in order, used when the main track is empty
    var assetIds: [String]?
    var script: EditScript = EditScript()
    var understanding: [AssetUnderstanding]?
    var brief: CreativeBrief = CreativeBrief()
    var style: StyleDNA?
    /// the user's own words, answers they typed included
    var prompt: String?
    /// `holdCards` of the cut before this one
    var holdCards: Bool?
    var pictures: [EditPicture]?
    var overlays: [EditOverlay]?

    enum CodingKeys: String, CodingKey { case project, assetIds, script, understanding, brief, style, prompt, holdCards, pictures, overlays }
}

extension EditCompileRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        assetIds = c.loose(.assetIds)
        script = c.loose(.script) ?? EditScript()
        understanding = c.loose(.understanding)
        brief = c.loose(.brief) ?? CreativeBrief()
        style = c.loose(.style)
        prompt = c.loose(.prompt)
        holdCards = c.loose(.holdCards)
        pictures = c.loose(.pictures)
        overlays = c.loose(.overlays)
    }
}

struct EditContextAnswer: Codable, Hashable, Sendable {
    var context: JSONValue = .null

    enum CodingKeys: String, CodingKey { case context }
}

extension EditContextAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        context = c.loose(.context) ?? .null
    }
}

struct EditFillRequest: Codable, Hashable, Sendable {
    var project: Project = Project()
    var fills: [EditFillRequestFill] = []

    enum CodingKeys: String, CodingKey { case project, fills }
}

extension EditFillRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        fills = c.loose(.fills) ?? []
    }
}

struct EditFillRequestFill: Codable, Hashable, Sendable {
    var clipId: String = ""
    var asset: MediaAsset = MediaAsset()

    enum CodingKeys: String, CodingKey { case clipId, asset }
}

extension EditFillRequestFill {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clipId = c.loose(.clipId) ?? ""
        asset = c.loose(.asset) ?? MediaAsset()
    }
}

struct EditLocalAnswer: Codable, Hashable, Sendable {
    var brief: CreativeBrief = CreativeBrief()
    var script: EditScript = EditScript()

    enum CodingKeys: String, CodingKey { case brief, script }
}

extension EditLocalAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        brief = c.loose(.brief) ?? CreativeBrief()
        script = c.loose(.script) ?? EditScript()
    }
}

struct EditOpeningsRequest: Codable, Hashable, Sendable {
    var clip: MediaAsset = MediaAsset()
    /// the editable project of the clip, for picks that only change the words
    var project: Project?
    /// `to` ≤ `from`: no line of the clip is moved to the front
    var picks: [EditOpeningsRequestPick] = []

    enum CodingKeys: String, CodingKey { case clip, project, picks }
}

extension EditOpeningsRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clip = c.loose(.clip) ?? MediaAsset()
        project = c.loose(.project)
        picks = c.loose(.picks) ?? []
    }
}

struct EditOpeningsRequestPick: Codable, Hashable, Sendable {
    var headline: String = ""
    var from: Double = 0
    var to: Double = 0
    var name: String = ""

    enum CodingKeys: String, CodingKey { case headline, from, to, name }
}

extension EditOpeningsRequestPick {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        headline = c.loose(.headline) ?? ""
        from = c.loose(.from) ?? 0
        to = c.loose(.to) ?? 0
        name = c.loose(.name) ?? ""
    }
}

struct EditOverlay: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var duration: Double = 0
    var userPrompt: String?
    var info: OverlayClipInfo?

    enum CodingKeys: String, CodingKey { case id, name, duration, userPrompt, info }
}

extension EditOverlay {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        duration = c.loose(.duration) ?? 0
        userPrompt = c.loose(.userPrompt)
        info = c.loose(.info)
    }
}

struct EditPicture: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var userPrompt: String?
    var info: PictureInfo?

    enum CodingKeys: String, CodingKey { case id, name, userPrompt, info }
}

extension EditPicture {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        userPrompt = c.loose(.userPrompt)
        info = c.loose(.info)
    }
}

struct EditProjectAnswer: Codable, Hashable, Sendable {
    var project: Project = Project()

    enum CodingKeys: String, CodingKey { case project }
}

extension EditProjectAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
    }
}

struct EditProjectsAnswer: Codable, Hashable, Sendable {
    var projects: [Project] = []

    enum CodingKeys: String, CodingKey { case projects }
}

extension EditProjectsAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        projects = c.loose(.projects) ?? []
    }
}

struct EditScript: Codable, Hashable, Sendable {
    var version: Double = 0
    var summary: String = ""
    var aspectRatio: AspectRatio = ""
    var filterPreset: String = ""
    var sourceVolume: Double = 0
    var segments: [PlanSegment] = []
    var ops: [PlanOp] = []
    /// texts burned into the footage that may not be in the cut; the compiler takes their time out (cut-text.ts)
    var cutTexts: [EditScriptCutText]?
    var review: EditScriptReview?
    /// the user's pictures the plan leaves out, each with a reason the creator will read
    var skippedPictures: [EditScriptSkippedPicture]?
    /// secondary overlay video clips the plan leaves out, each with a reason
    var skippedOverlays: [EditScriptSkippedOverlay]?

    enum CodingKeys: String, CodingKey { case version, summary, aspectRatio, filterPreset, sourceVolume, segments, ops, cutTexts, review, skippedPictures, skippedOverlays }
}

extension EditScript {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = c.loose(.version) ?? 0
        summary = c.loose(.summary) ?? ""
        aspectRatio = c.loose(.aspectRatio) ?? ""
        filterPreset = c.loose(.filterPreset) ?? ""
        sourceVolume = c.loose(.sourceVolume) ?? 0
        segments = c.loose(.segments) ?? []
        ops = c.loose(.ops) ?? []
        cutTexts = c.loose(.cutTexts)
        review = c.loose(.review)
        skippedPictures = c.loose(.skippedPictures)
        skippedOverlays = c.loose(.skippedOverlays)
    }
}

struct EditScriptCutText: Codable, Hashable, Sendable {
    var assetId: String = ""
    var start: Double = 0
    var end: Double = 0
    var text: String = ""

    enum CodingKeys: String, CodingKey { case assetId, start, end, text }
}

extension EditScriptCutText {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assetId = c.loose(.assetId) ?? ""
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        text = c.loose(.text) ?? ""
    }
}

struct EditScriptReview: Codable, Hashable, Sendable {
    var issues: [String] = []
    var fixes: [String] = []
    var warnings: [String] = []

    enum CodingKeys: String, CodingKey { case issues, fixes, warnings }
}

extension EditScriptReview {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        issues = c.loose(.issues) ?? []
        fixes = c.loose(.fixes) ?? []
        warnings = c.loose(.warnings) ?? []
    }
}

struct EditScriptSkippedOverlay: Codable, Hashable, Sendable {
    var overlayId: String = ""
    var reason: String = ""

    enum CodingKeys: String, CodingKey { case overlayId, reason }
}

extension EditScriptSkippedOverlay {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        overlayId = c.loose(.overlayId) ?? ""
        reason = c.loose(.reason) ?? ""
    }
}

struct EditScriptSkippedPicture: Codable, Hashable, Sendable {
    var pictureId: String = ""
    var reason: String = ""

    enum CodingKeys: String, CodingKey { case pictureId, reason }
}

extension EditScriptSkippedPicture {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pictureId = c.loose(.pictureId) ?? ""
        reason = c.loose(.reason) ?? ""
    }
}

struct EditTakesAnswer: Codable, Hashable, Sendable {
    var ranges: [EditTakesAnswerRange] = []
    var projects: [Project] = []

    enum CodingKeys: String, CodingKey { case ranges, projects }
}

extension EditTakesAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ranges = c.loose(.ranges) ?? []
        projects = c.loose(.projects) ?? []
    }
}

struct EditTakesAnswerRange: Codable, Hashable, Sendable {
    var from: Double = 0
    var to: Double = 0

    enum CodingKeys: String, CodingKey { case from, to }
}

extension EditTakesAnswerRange {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        from = c.loose(.from) ?? 0
        to = c.loose(.to) ?? 0
    }
}

struct EditTakesRequest: Codable, Hashable, Sendable {
    var take: MediaAsset = MediaAsset()
    /// where the takes are in the file; left out = three takes, split at the longest pauses in `silences`
    var ranges: [EditTakesRequestRange]?
    var silences: [TimeSpan]?
    /// what is said in `take`, for captions
    var lines: [SpokenLine]?
    var headlines: [String]?
    var body: MediaAsset = MediaAsset()
    var bodyFrom: Double = 0
    var name: String = ""

    enum CodingKeys: String, CodingKey { case take, ranges, silences, lines, headlines, body, bodyFrom, name }
}

extension EditTakesRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        take = c.loose(.take) ?? MediaAsset()
        ranges = c.loose(.ranges)
        silences = c.loose(.silences)
        lines = c.loose(.lines)
        headlines = c.loose(.headlines)
        body = c.loose(.body) ?? MediaAsset()
        bodyFrom = c.loose(.bodyFrom) ?? 0
        name = c.loose(.name) ?? ""
    }
}

struct EditTakesRequestRange: Codable, Hashable, Sendable {
    var from: Double = 0
    var to: Double = 0

    enum CodingKeys: String, CodingKey { case from, to }
}

extension EditTakesRequestRange {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        from = c.loose(.from) ?? 0
        to = c.loose(.to) ?? 0
    }
}

struct EditTemplateAnswer: Codable, Hashable, Sendable {
    var project: Project = Project()
    var slots: [EmptySlot] = []

    enum CodingKeys: String, CodingKey { case project, slots }
}

extension EditTemplateAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? Project()
        slots = c.loose(.slots) ?? []
    }
}

struct EditTimelineAnswer: Codable, Hashable, Sendable {
    var timeline: JSONValue = .null

    enum CodingKeys: String, CodingKey { case timeline }
}

extension EditTimelineAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        timeline = c.loose(.timeline) ?? .null
    }
}

struct EditUnderstandingAnswer: Codable, Hashable, Sendable {
    var understanding: [AssetUnderstanding] = []
    var products: [ConfirmProduct] = []

    enum CodingKeys: String, CodingKey { case understanding, products }
}

extension EditUnderstandingAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        understanding = c.loose(.understanding) ?? []
        products = c.loose(.products) ?? []
    }
}

struct EditUnderstandingRequest: Codable, Hashable, Sendable {
    var assets: [EditUnderstandingRequestAsset] = []
    /// the products as the user corrected them, `key` unchanged
    var productFixes: [ConfirmProduct]?

    enum CodingKeys: String, CodingKey { case assets, productFixes }
}

extension EditUnderstandingRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assets = c.loose(.assets) ?? []
        productFixes = c.loose(.productFixes)
    }
}

struct EditUnderstandingRequestAsset: Codable, Hashable, Sendable {
    var assetId: String = ""
    var assetName: String = ""
    var duration: Double = 0
    /// quiet stretches the app measured
    var signalSilences: [TimeSpan] = []
    /// one per analysed window; null = that window failed
    var parts: [EditUnderstandingRequestAssetPart] = []

    enum CodingKeys: String, CodingKey { case assetId, assetName, duration, signalSilences, parts }
}

extension EditUnderstandingRequestAsset {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assetId = c.loose(.assetId) ?? ""
        assetName = c.loose(.assetName) ?? ""
        duration = c.loose(.duration) ?? 0
        signalSilences = c.loose(.signalSilences) ?? []
        parts = c.loose(.parts) ?? []
    }
}

struct EditUnderstandingRequestAssetPart: Codable, Hashable, Sendable {
    var win: TimeSpan = TimeSpan()
    var analysis: ChunkAnalysis?

    enum CodingKeys: String, CodingKey { case win, analysis }
}

extension EditUnderstandingRequestAssetPart {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        win = c.loose(.win) ?? TimeSpan()
        analysis = c.loose(.analysis)
    }
}

struct EmployerOverview: Codable, Hashable, Sendable {
    var jobsOpen: Double = 0
    /// offers on the employer's open posts that are still unanswered
    var proposalsNew: Double = 0
    var ordersActive: Double = 0
    /// orders waiting for the employer (pay, check a draft, confirm a post)
    var ordersToDo: Double = 0
    var saved: Double = 0

    enum CodingKeys: String, CodingKey { case jobsOpen, proposalsNew, ordersActive, ordersToDo, saved }
}

extension EmployerOverview {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        jobsOpen = c.loose(.jobsOpen) ?? 0
        proposalsNew = c.loose(.proposalsNew) ?? 0
        ordersActive = c.loose(.ordersActive) ?? 0
        ordersToDo = c.loose(.ordersToDo) ?? 0
        saved = c.loose(.saved) ?? 0
    }
}

struct EmployerPlanInfo: Codable, Hashable, Sendable, Identifiable {
    var id: EmployerPlanId = ""
    var name: String = ""
    var priceThb: Double = 0
    var buyerFeePct: Double = 0
    var aiMatchesPerMonth: Double = 0
    var maxCreatorsPerCampaign: Double = 0
    var features: [String] = []

    enum CodingKeys: String, CodingKey { case id, name, priceThb, buyerFeePct, aiMatchesPerMonth, maxCreatorsPerCampaign, features }
}

extension EmployerPlanInfo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        priceThb = c.loose(.priceThb) ?? 0
        buyerFeePct = c.loose(.buyerFeePct) ?? 0
        aiMatchesPerMonth = c.loose(.aiMatchesPerMonth) ?? 0
        maxCreatorsPerCampaign = c.loose(.maxCreatorsPerCampaign) ?? 0
        features = c.loose(.features) ?? []
    }
}

struct EmployerProfile: Codable, Hashable, Sendable, Identifiable {
    var contactName: String = ""
    var contactLine: String = ""
    var contactPhone: String = ""
    var plan: EmployerPlanId?
    var planUntil: String?
    var taxId: String?
    var taxAddress: String?
    var id: String = ""
    var name: String = ""
    var kind: EmployerKind = ""
    var logo: String?
    var about: String = ""
    var categories: [MarketCategory] = []
    var website: String = ""
    /// link to the shop: TikTok Shop, Shopee, Lazada, LINE OA…
    var shopUrl: String = ""
    var city: String = ""
    var verified: Bool = false
    var createdAt: String = ""
    var jobsPosted: Double = 0
    var hires: Double = 0

    enum CodingKeys: String, CodingKey { case contactName, contactLine, contactPhone, plan, planUntil, taxId, taxAddress, id, name, kind, logo, about, categories, website, shopUrl, city, verified, createdAt, jobsPosted, hires }
}

extension EmployerProfile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        contactName = c.loose(.contactName) ?? ""
        contactLine = c.loose(.contactLine) ?? ""
        contactPhone = c.loose(.contactPhone) ?? ""
        plan = c.loose(.plan)
        planUntil = c.loose(.planUntil)
        taxId = c.loose(.taxId)
        taxAddress = c.loose(.taxAddress)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        kind = c.loose(.kind) ?? ""
        logo = c.loose(.logo)
        about = c.loose(.about) ?? ""
        categories = c.loose(.categories) ?? []
        website = c.loose(.website) ?? ""
        shopUrl = c.loose(.shopUrl) ?? ""
        city = c.loose(.city) ?? ""
        verified = c.loose(.verified) ?? false
        createdAt = c.loose(.createdAt) ?? ""
        jobsPosted = c.loose(.jobsPosted) ?? 0
        hires = c.loose(.hires) ?? 0
    }
}

struct EmployerPublic: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var kind: EmployerKind = ""
    var logo: String?
    var about: String = ""
    var categories: [MarketCategory] = []
    var website: String = ""
    /// link to the shop: TikTok Shop, Shopee, Lazada, LINE OA…
    var shopUrl: String = ""
    var city: String = ""
    var verified: Bool = false
    var createdAt: String = ""
    var jobsPosted: Double = 0
    var hires: Double = 0

    enum CodingKeys: String, CodingKey { case id, name, kind, logo, about, categories, website, shopUrl, city, verified, createdAt, jobsPosted, hires }
}

extension EmployerPublic {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        kind = c.loose(.kind) ?? ""
        logo = c.loose(.logo)
        about = c.loose(.about) ?? ""
        categories = c.loose(.categories) ?? []
        website = c.loose(.website) ?? ""
        shopUrl = c.loose(.shopUrl) ?? ""
        city = c.loose(.city) ?? ""
        verified = c.loose(.verified) ?? false
        createdAt = c.loose(.createdAt) ?? ""
        jobsPosted = c.loose(.jobsPosted) ?? 0
        hires = c.loose(.hires) ?? 0
    }
}

struct EmptySlot: Codable, Hashable, Sendable {
    var clipId: String = ""
    var index: Double = 0
    var label: String = ""
    var hint: String = ""
    var duration: Double = 0

    enum CodingKeys: String, CodingKey { case clipId, index, label, hint, duration }
}

extension EmptySlot {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clipId = c.loose(.clipId) ?? ""
        index = c.loose(.index) ?? 0
        label = c.loose(.label) ?? ""
        hint = c.loose(.hint) ?? ""
        duration = c.loose(.duration) ?? 0
    }
}

struct ExistingTextRegion: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var text: String = ""
    var region: String = ""

    enum CodingKeys: String, CodingKey { case start, end, text, region }
}

extension ExistingTextRegion {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        text = c.loose(.text) ?? ""
        region = c.loose(.region) ?? ""
    }
}

struct FilterSettings: Codable, Hashable, Sendable {
    var preset: String = ""
    var brightness: Double = 0
    var contrast: Double = 0
    var saturation: Double = 0
    var temperature: Double = 0
    var blur: Double = 0
    var vignette: Double = 0
    /// colour wheel turn in degrees, -180..180 (0 = unchanged)
    var hue: Double?
    /// -1..1 (green..magenta), 0 = unchanged
    var tint: Double?
    /// 0..1, lifts the darkest tones for a washed film look
    var fade: Double?
    /// -1..1: darkens or lifts the bright tones (0 = unchanged)
    var highlights: Double?
    /// -1..1: darkens or lifts the dark tones (0 = unchanged)
    var shadows: Double?
    /// 0..1
    var sharpen: Double?
    /// 0..1 film grain
    var grain: Double?
    /// master tone curve from (0,0) to (1,1), x ascending; absent = a straight line
    var curve: [CurvePoint]?
    /// shifts for one colour family at a time
    var hsl: [String: HueShift]?

    enum CodingKeys: String, CodingKey { case preset, brightness, contrast, saturation, temperature, blur, vignette, hue, tint, fade, highlights, shadows, sharpen, grain, curve, hsl }
}

extension FilterSettings {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        preset = c.loose(.preset) ?? ""
        brightness = c.loose(.brightness) ?? 0
        contrast = c.loose(.contrast) ?? 0
        saturation = c.loose(.saturation) ?? 0
        temperature = c.loose(.temperature) ?? 0
        blur = c.loose(.blur) ?? 0
        vignette = c.loose(.vignette) ?? 0
        hue = c.loose(.hue)
        tint = c.loose(.tint)
        fade = c.loose(.fade)
        highlights = c.loose(.highlights)
        shadows = c.loose(.shadows)
        sharpen = c.loose(.sharpen)
        grain = c.loose(.grain)
        curve = c.loose(.curve)
        hsl = c.loose(.hsl)
    }
}

struct FinanceSummary: Codable, Hashable, Sendable {
    var year: Double = 0
    /// years that have at least one item, newest first
    var years: [Double] = []
    var isPro: Bool = false
    var grossThb: Double = 0
    var whtThb: Double = 0
    var netThb: Double = 0
    var pendingThb: Double = 0
    var paidCount: Double = 0
    var pendingCount: Double = 0
    /// the year's items that carry money, newest first
    var items: [PlannerItem] = []
    /// posted 15-29 days ago and still not paid
    var overdue15: [PlannerItem] = []
    /// 30 days or more
    var overdue30: [PlannerItem] = []
    /// Pro only (empty on the free plan)
    var byMonth: [FinanceSummaryByMonth] = []
    var byBrand: [FinanceSummaryByBrand] = []
    var taxInfo: CreatorTaxInfo = CreatorTaxInfo()
    /// what Edity owes now and what it paid in `year`, newest first; the first page of GET /v1/hub/finance/payouts?year=
    var payouts: [Payout] = []
    var payoutsPage: PageInfo = PageInfo()
    /// what Edity paid into the account in `year`, after tax
    var fromEdityThb: Double = 0

    enum CodingKeys: String, CodingKey { case year, years, isPro, grossThb, whtThb, netThb, pendingThb, paidCount, pendingCount, items, overdue15, overdue30, byMonth, byBrand, taxInfo, payouts, payoutsPage, fromEdityThb }
}

extension FinanceSummary {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        year = c.loose(.year) ?? 0
        years = c.loose(.years) ?? []
        isPro = c.loose(.isPro) ?? false
        grossThb = c.loose(.grossThb) ?? 0
        whtThb = c.loose(.whtThb) ?? 0
        netThb = c.loose(.netThb) ?? 0
        pendingThb = c.loose(.pendingThb) ?? 0
        paidCount = c.loose(.paidCount) ?? 0
        pendingCount = c.loose(.pendingCount) ?? 0
        items = c.loose(.items) ?? []
        overdue15 = c.loose(.overdue15) ?? []
        overdue30 = c.loose(.overdue30) ?? []
        byMonth = c.loose(.byMonth) ?? []
        byBrand = c.loose(.byBrand) ?? []
        taxInfo = c.loose(.taxInfo) ?? CreatorTaxInfo()
        payouts = c.loose(.payouts) ?? []
        payoutsPage = c.loose(.payoutsPage) ?? PageInfo()
        fromEdityThb = c.loose(.fromEdityThb) ?? 0
    }
}

struct FinanceSummaryByBrand: Codable, Hashable, Sendable {
    var brand: String = ""
    var deals: Double = 0
    var total: Double = 0
    var paid: Double = 0
    var waiting: Double = 0
    var lastAt: String = ""
    var avgPayDays: Double?

    enum CodingKeys: String, CodingKey { case brand, deals, total, paid, waiting, lastAt, avgPayDays }
}

extension FinanceSummaryByBrand {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        brand = c.loose(.brand) ?? ""
        deals = c.loose(.deals) ?? 0
        total = c.loose(.total) ?? 0
        paid = c.loose(.paid) ?? 0
        waiting = c.loose(.waiting) ?? 0
        lastAt = c.loose(.lastAt) ?? ""
        avgPayDays = c.loose(.avgPayDays)
    }
}

struct FinanceSummaryByMonth: Codable, Hashable, Sendable {
    var month: String = ""
    var gross: Double = 0
    var wht: Double = 0
    var net: Double = 0

    enum CodingKeys: String, CodingKey { case month, gross, wht, net }
}

extension FinanceSummaryByMonth {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        month = c.loose(.month) ?? ""
        gross = c.loose(.gross) ?? 0
        wht = c.loose(.wht) ?? 0
        net = c.loose(.net) ?? 0
    }
}

struct HandleCheck: Codable, Hashable, Sendable {
    var ok: Bool = false
    /// why not, in words to show beside the field
    var message: String?

    enum CodingKeys: String, CodingKey { case ok, message }
}

extension HandleCheck {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ok = c.loose(.ok) ?? false
        message = c.loose(.message)
    }
}

struct HookPick: Codable, Hashable, Sendable {
    var label: String = ""
    /// why this moment stops the scroll
    var reason: String = ""
    var from: Double = 0
    var to: Double = 0
    /// words for the first seconds, on screen
    var headline: String = ""

    enum CodingKeys: String, CodingKey { case label, reason, from, to, headline }
}

extension HookPick {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.loose(.label) ?? ""
        reason = c.loose(.reason) ?? ""
        from = c.loose(.from) ?? 0
        to = c.loose(.to) ?? 0
        headline = c.loose(.headline) ?? ""
    }
}

struct HookPicks: Codable, Hashable, Sendable {
    var picks: [HookPick] = []

    enum CodingKeys: String, CodingKey { case picks }
}

extension HookPicks {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        picks = c.loose(.picks) ?? []
    }
}

struct HubOverview: Codable, Hashable, Sendable {
    var profile: HubOverviewProfile = HubOverviewProfile()
    var services: HubOverviewServices = HubOverviewServices()
    /// offers sent to job posts that have no answer yet
    var proposalsWaiting: Double = 0
    /// orders in progress where this account is the creator
    var ordersActive: Double = 0
    /// of those, the ones waiting for the creator (send a draft, fix it, post)
    var ordersToDo: Double = 0
    /// open job posts in the creator's categories
    var jobsForMe: Double = 0
    /// campaigns that asked this creator to join and are waiting for an answer
    var invitesNew: Double = 0
    /// brands that wrote through the media kit and have not been answered
    var inquiriesNew: Double = 0
    /// posted work that is 15 days or more past its date and still not paid
    var overduePayments: Double = 0

    enum CodingKeys: String, CodingKey { case profile, services, proposalsWaiting, ordersActive, ordersToDo, jobsForMe, invitesNew, inquiriesNew, overduePayments }
}

extension HubOverview {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        profile = c.loose(.profile) ?? HubOverviewProfile()
        services = c.loose(.services) ?? HubOverviewServices()
        proposalsWaiting = c.loose(.proposalsWaiting) ?? 0
        ordersActive = c.loose(.ordersActive) ?? 0
        ordersToDo = c.loose(.ordersToDo) ?? 0
        jobsForMe = c.loose(.jobsForMe) ?? 0
        invitesNew = c.loose(.invitesNew) ?? 0
        inquiriesNew = c.loose(.inquiriesNew) ?? 0
        overduePayments = c.loose(.overduePayments) ?? 0
    }
}

struct HubOverviewProfile: Codable, Hashable, Sendable {
    var status: String = ""
    var missing: [String] = []
    var handle: String?

    enum CodingKeys: String, CodingKey { case status, missing, handle }
}

extension HubOverviewProfile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        status = c.loose(.status) ?? ""
        missing = c.loose(.missing) ?? []
        handle = c.loose(.handle)
    }
}

struct HubOverviewServices: Codable, Hashable, Sendable {
    var published: Double = 0
    var draft: Double = 0

    enum CodingKeys: String, CodingKey { case published, draft }
}

extension HubOverviewServices {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        published = c.loose(.published) ?? 0
        draft = c.loose(.draft) ?? 0
    }
}

struct HubProfile: Codable, Hashable, Sendable {
    /// absent until the account starts a creator profile
    var creator: CreatorProfile?
    var contact: CreatorContact = CreatorContact()
    /// fields still needed before publishing: "name" | "bio" | "categories" | "platforms"
    var missing: [String] = []

    enum CodingKeys: String, CodingKey { case creator, contact, missing }
}

extension HubProfile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creator = c.loose(.creator)
        contact = c.loose(.contact) ?? CreatorContact()
        missing = c.loose(.missing) ?? []
    }
}

struct HueShift: Codable, Hashable, Sendable {
    /// -1..1, turns the colour toward its neighbours (1 = 30 degrees)
    var hue: Double = 0
    /// -1..1
    var sat: Double = 0
    /// -1..1
    var lum: Double = 0

    enum CodingKeys: String, CodingKey { case hue, sat, lum }
}

extension HueShift {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hue = c.loose(.hue) ?? 0
        sat = c.loose(.sat) ?? 0
        lum = c.loose(.lum) ?? 0
    }
}

struct IllustrationPrefs: Codable, Hashable, Sendable {
    var use: Bool = false
    var look: ImageLook = ""
    var frame: ImageFrame = ""
    /// how often: few = 1-3 per clip, some = when a new thing is named, many = most talking points
    var density: String = ""
    /// kinds of things to illustrate, e.g. ingredient, product
    var subjects: [String] = []

    enum CodingKeys: String, CodingKey { case use, look, frame, density, subjects }
}

extension IllustrationPrefs {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        use = c.loose(.use) ?? false
        look = c.loose(.look) ?? ""
        frame = c.loose(.frame) ?? ""
        density = c.loose(.density) ?? ""
        subjects = c.loose(.subjects) ?? []
    }
}

struct ImageCredit: Codable, Hashable, Sendable {
    var source: String = ""
    var title: String = ""
    var creator: String = ""
    /// e.g. "CC BY 4.0", "CC0", or "AI-generated"
    var license: String = ""
    var licenseUrl: String?
    var pageUrl: String?
    /// what the AI was asked to draw, or what was searched for
    var query: String?
    /// the look it was made in (photo-cutout, cartoon…)
    var look: String?

    enum CodingKeys: String, CodingKey { case source, title, creator, license, licenseUrl, pageUrl, query, look }
}

extension ImageCredit {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        source = c.loose(.source) ?? ""
        title = c.loose(.title) ?? ""
        creator = c.loose(.creator) ?? ""
        license = c.loose(.license) ?? ""
        licenseUrl = c.loose(.licenseUrl)
        pageUrl = c.loose(.pageUrl)
        query = c.loose(.query)
        look = c.loose(.look)
    }
}

struct JobPost: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var ownerId: String = ""
    var brandName: String = ""
    var title: String = ""
    var body: String = ""
    var category: MarketCategory = ""
    var platforms: [SocialPlatform] = []
    var budgetMin: Double = 0
    var budgetMax: Double = 0
    var deliverables: [String] = []
    var followerMin: Double = 0
    /// YYYY-MM-DD
    var due: String = ""
    var status: String = ""
    var proposalCount: Double = 0
    var createdAt: String = ""
    /// pictures of the post, up to JOB_IMAGES_MAX, in the order the poster put them (POST /v1/uploads kind "image")
    var images: [String] = []
    /// who is hiring, for the head of the post
    var employer: JobPostEmployer?
    /// the signed-in creator already sent an offer
    var applied: Bool?
    var dealType: DealType = ""
    /// a clip showing the kind of work wanted
    var referenceUrl: String?
    var creatorsWanted: Double = 0
    /// how the brand will reuse the clip, e.g. "ยิงแอด 30 วัน"; empty = organic post only
    var usageRights: String = ""
    /// the brand sends the product to the creator
    var sendsProduct: Bool = false
    var goal: CampaignGoal?
    var smartBrief: [String: JSONValue]?
    var evergreen: Bool?
    var threeHooks: Bool?
    var sparkAdsDays: Double?
    var editableHandoff: Bool?
    var agreementText: String?
    /// paid to be shown first (7 days); always labelled
    var featured: Bool?
    var featuredUntil: String?
    /// set when the post recruits for a campaign: everyone who applies joins its tracker
    var campaignId: String?
    /// the campaign runs on a prepaid pack: every creator gets this much, and an offer cannot change it (GET /jobs/:id)
    var fixedPrice: Double?
    /// the Edity team took it down, whatever `status` says: only its owner still gets it, and nobody can be hired from it
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case id, ownerId, brandName, title, body, category, platforms, budgetMin, budgetMax, deliverables, followerMin, due, status, proposalCount, createdAt, images, employer, applied, dealType, referenceUrl, creatorsWanted, usageRights, sendsProduct, goal, smartBrief, evergreen, threeHooks, sparkAdsDays, editableHandoff, agreementText, featured, featuredUntil, campaignId, fixedPrice, removedAt }
}

extension JobPost {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        ownerId = c.loose(.ownerId) ?? ""
        brandName = c.loose(.brandName) ?? ""
        title = c.loose(.title) ?? ""
        body = c.loose(.body) ?? ""
        category = c.loose(.category) ?? ""
        platforms = c.loose(.platforms) ?? []
        budgetMin = c.loose(.budgetMin) ?? 0
        budgetMax = c.loose(.budgetMax) ?? 0
        deliverables = c.loose(.deliverables) ?? []
        followerMin = c.loose(.followerMin) ?? 0
        due = c.loose(.due) ?? ""
        status = c.loose(.status) ?? ""
        proposalCount = c.loose(.proposalCount) ?? 0
        createdAt = c.loose(.createdAt) ?? ""
        images = c.loose(.images) ?? []
        employer = c.loose(.employer)
        applied = c.loose(.applied)
        dealType = c.loose(.dealType) ?? ""
        referenceUrl = c.loose(.referenceUrl)
        creatorsWanted = c.loose(.creatorsWanted) ?? 0
        usageRights = c.loose(.usageRights) ?? ""
        sendsProduct = c.loose(.sendsProduct) ?? false
        goal = c.loose(.goal)
        smartBrief = c.loose(.smartBrief)
        evergreen = c.loose(.evergreen)
        threeHooks = c.loose(.threeHooks)
        sparkAdsDays = c.loose(.sparkAdsDays)
        editableHandoff = c.loose(.editableHandoff)
        agreementText = c.loose(.agreementText)
        featured = c.loose(.featured)
        featuredUntil = c.loose(.featuredUntil)
        campaignId = c.loose(.campaignId)
        fixedPrice = c.loose(.fixedPrice)
        removedAt = c.loose(.removedAt)
    }
}

struct JobPostEmployer: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var verified: Bool = false
    var kind: EmployerKind = ""
    var logo: String?

    enum CodingKeys: String, CodingKey { case id, name, verified, kind, logo }
}

extension JobPostEmployer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        verified = c.loose(.verified) ?? false
        kind = c.loose(.kind) ?? ""
        logo = c.loose(.logo)
    }
}

struct JobTextDraft: Codable, Hashable, Sendable {
    var title: String = ""
    var body: String = ""
    var category: MarketCategory?
    var platforms: [SocialPlatform] = []
    var deliverables: [String] = []
    var budgetMin: Double?
    var budgetMax: Double?
    var creatorsWanted: Double?
    var followerMin: Double?
    /// YYYY-MM-DD
    var due: String?
    var dealType: DealType?
    var sendsProduct: Bool?

    enum CodingKeys: String, CodingKey { case title, body, category, platforms, deliverables, budgetMin, budgetMax, creatorsWanted, followerMin, due, dealType, sendsProduct }
}

extension JobTextDraft {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = c.loose(.title) ?? ""
        body = c.loose(.body) ?? ""
        category = c.loose(.category)
        platforms = c.loose(.platforms) ?? []
        deliverables = c.loose(.deliverables) ?? []
        budgetMin = c.loose(.budgetMin)
        budgetMax = c.loose(.budgetMax)
        creatorsWanted = c.loose(.creatorsWanted)
        followerMin = c.loose(.followerMin)
        due = c.loose(.due)
        dealType = c.loose(.dealType)
        sendsProduct = c.loose(.sendsProduct)
    }
}

struct KeepFileRequest: Codable, Hashable, Sendable {
    var assetId: String = ""
    /// the address the upload answered with
    var url: String = ""
    var name: String?

    enum CodingKeys: String, CodingKey { case assetId, url, name }
}

extension KeepFileRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assetId = c.loose(.assetId) ?? ""
        url = c.loose(.url) ?? ""
        name = c.loose(.name)
    }
}

struct LayerTransform: Codable, Hashable, Sendable {
    var x: Double = 0
    var y: Double = 0
    var scale: Double = 0
    var rotation: Double = 0
    var opacity: Double = 0

    enum CodingKeys: String, CodingKey { case x, y, scale, rotation, opacity }
}

extension LayerTransform {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        x = c.loose(.x) ?? 0
        y = c.loose(.y) ?? 0
        scale = c.loose(.scale) ?? 0
        rotation = c.loose(.rotation) ?? 0
        opacity = c.loose(.opacity) ?? 0
    }
}

struct Lemon8Copy: Codable, Hashable, Sendable {
    var coverTitle: String = ""
    var caption: String = ""
    var tags: [String] = []

    enum CodingKeys: String, CodingKey { case coverTitle, caption, tags }
}

extension Lemon8Copy {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        coverTitle = c.loose(.coverTitle) ?? ""
        caption = c.loose(.caption) ?? ""
        tags = c.loose(.tags) ?? []
    }
}

struct LibrarySound: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var kind: SoundKind = ""
    var label: String = ""
    var url: String = ""
    var duration: Double = 0
    /// what it sounds like + when an editor would use it — the AI planner reads this
    var use: String = ""
    var tags: [String] = []
    /// music only
    var bpm: Double?
    var energy: String?

    enum CodingKeys: String, CodingKey { case id, kind, label, url, duration, use, tags, bpm, energy }
}

extension LibrarySound {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        label = c.loose(.label) ?? ""
        url = c.loose(.url) ?? ""
        duration = c.loose(.duration) ?? 0
        use = c.loose(.use) ?? ""
        tags = c.loose(.tags) ?? []
        bpm = c.loose(.bpm)
        energy = c.loose(.energy)
    }
}

struct LoopMotion: Codable, Hashable, Sendable {
    var type: LoopMotionType = ""
    /// 0..1, how far it moves
    var amount: Double = 0
    /// cycles per second
    var speed: Double = 0

    enum CodingKeys: String, CodingKey { case type, amount, speed }
}

extension LoopMotion {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = c.loose(.type) ?? ""
        amount = c.loose(.amount) ?? 0
        speed = c.loose(.speed) ?? 0
    }
}

struct Marker: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    /// seconds
    var t: Double = 0
    var label: String?

    enum CodingKeys: String, CodingKey { case id, t, label }
}

extension Marker {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        t = c.loose(.t) ?? 0
        label = c.loose(.label)
    }
}

struct MatchRequest: Codable, Hashable, Sendable {
    var brief: String = ""
    var category: MarketCategory?
    var platform: SocialPlatform?
    /// most the employer will pay one creator, baht
    var budgetMax: Double?
    var followerMin: Double?
    var dealType: DealType?

    enum CodingKeys: String, CodingKey { case brief, category, platform, budgetMax, followerMin, dealType }
}

extension MatchRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        brief = c.loose(.brief) ?? ""
        category = c.loose(.category)
        platform = c.loose(.platform)
        budgetMax = c.loose(.budgetMax)
        followerMin = c.loose(.followerMin)
        dealType = c.loose(.dealType)
    }
}

struct MatchResponse: Codable, Hashable, Sendable {
    var results: [MatchResult] = []
    /// how many published creators were compared
    var considered: Double = 0
    /// ai: the model read the brief · rules: ranked by category, platform, followers and price only
    var by: String = ""
    /// how the brief was understood, in one sentence
    var summary: String?
    /// why the model did not read the brief: out of credits, or the AI could not be reached
    var fallback: String?

    enum CodingKeys: String, CodingKey { case results, considered, by, summary, fallback }
}

extension MatchResponse {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        results = c.loose(.results) ?? []
        considered = c.loose(.considered) ?? 0
        by = c.loose(.by) ?? ""
        summary = c.loose(.summary)
        fallback = c.loose(.fallback)
    }
}

struct MatchResult: Codable, Hashable, Sendable {
    var creator: CreatorCard = CreatorCard()
    /// 0–100: how well this creator fits the brief
    var score: Double = 0
    /// two or three short reasons, each tied to something in the profile
    var reasons: [String] = []
    /// something to check before hiring, when there is one
    var caution: String?

    enum CodingKeys: String, CodingKey { case creator, score, reasons, caution }
}

extension MatchResult {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creator = c.loose(.creator) ?? CreatorCard()
        score = c.loose(.score) ?? 0
        reasons = c.loose(.reasons) ?? []
        caution = c.loose(.caution)
    }
}

struct MediaAsset: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var kind: MediaKind = ""
    var name: String = ""
    /// object URL (uploads) or /public path (library)
    var url: String = ""
    /// seconds; 0 for images
    var duration: Double = 0
    var width: Double?
    var height: Double?
    var hasAudio: Bool?
    /// "placeholder" = an empty template slot waiting for the user's footage
    var source: String = ""
    /// template slot this placeholder stands for
    var slot: MediaAssetSlot?
    /// library id for SFX / music, so plans can refer to it
    var libraryId: String?
    /// small JPEG data URL used in the media bin
    var thumbnail: String?
    /// set when the file has been uploaded to Gemini for analysis
    var gemini: MediaAssetGemini?
    /// pictures found by the image tool: where they came from and how to credit them
    var credit: ImageCredit?
    /// a picture the user gave Edity to place: what was read from it (kept, so planning again reads nothing again)
    var picture: PictureInfo?
    /// a secondary overlay video clip the user gave Edity to place: what was read from it
    var overlay: OverlayClipInfo?
    /// optional placement/usage instruction typed by the user when uploading this picture or overlay video
    var userPrompt: String?

    enum CodingKeys: String, CodingKey { case id, kind, name, url, duration, width, height, hasAudio, source, slot, libraryId, thumbnail, gemini, credit, picture, overlay, userPrompt }
}

extension MediaAsset {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        name = c.loose(.name) ?? ""
        url = c.loose(.url) ?? ""
        duration = c.loose(.duration) ?? 0
        width = c.loose(.width)
        height = c.loose(.height)
        hasAudio = c.loose(.hasAudio)
        source = c.loose(.source) ?? ""
        slot = c.loose(.slot)
        libraryId = c.loose(.libraryId)
        thumbnail = c.loose(.thumbnail)
        gemini = c.loose(.gemini)
        credit = c.loose(.credit)
        picture = c.loose(.picture)
        overlay = c.loose(.overlay)
        userPrompt = c.loose(.userPrompt)
    }
}

struct MediaAssetGemini: Codable, Hashable, Sendable {
    var uri: String = ""
    var mimeType: String = ""
    var name: String = ""
    var uploadedAt: Double = 0

    enum CodingKeys: String, CodingKey { case uri, mimeType, name, uploadedAt }
}

extension MediaAssetGemini {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        uri = c.loose(.uri) ?? ""
        mimeType = c.loose(.mimeType) ?? ""
        name = c.loose(.name) ?? ""
        uploadedAt = c.loose(.uploadedAt) ?? 0
    }
}

struct MediaAssetSlot: Codable, Hashable, Sendable {
    var index: Double = 0
    var label: String = ""
    var hint: String = ""

    enum CodingKeys: String, CodingKey { case index, label, hint }
}

extension MediaAssetSlot {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        index = c.loose(.index) ?? 0
        label = c.loose(.label) ?? ""
        hint = c.loose(.hint) ?? ""
    }
}

struct MediaInquiry: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var creatorId: String = ""
    var brandName: String = ""
    var contact: String = ""
    var budget: Double = 0
    var message: String = ""
    var status: String = ""
    var plannerItemId: String?
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, creatorId, brandName, contact, budget, message, status, plannerItemId, createdAt }
}

extension MediaInquiry {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        creatorId = c.loose(.creatorId) ?? ""
        brandName = c.loose(.brandName) ?? ""
        contact = c.loose(.contact) ?? ""
        budget = c.loose(.budget) ?? 0
        message = c.loose(.message) ?? ""
        status = c.loose(.status) ?? ""
        plannerItemId = c.loose(.plannerItemId)
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct MediaKitConfig: Codable, Hashable, Sendable {
    var theme: String = ""
    var accent: String = ""
    var layout: String = ""
    var headline: String = ""
    var showRateCard: Bool = false
    var showStats: Bool = false
    var showInquiry: Bool = false
    var featuredIds: [String] = []

    enum CodingKeys: String, CodingKey { case theme, accent, layout, headline, showRateCard, showStats, showInquiry, featuredIds }
}

extension MediaKitConfig {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        theme = c.loose(.theme) ?? ""
        accent = c.loose(.accent) ?? ""
        layout = c.loose(.layout) ?? ""
        headline = c.loose(.headline) ?? ""
        showRateCard = c.loose(.showRateCard) ?? false
        showStats = c.loose(.showStats) ?? false
        showInquiry = c.loose(.showInquiry) ?? false
        featuredIds = c.loose(.featuredIds) ?? []
    }
}

struct MemoryEvent: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var at: String = ""
    var kind: MemoryEventKind = ""
    var text: String = ""

    enum CodingKeys: String, CodingKey { case id, at, kind, text }
}

extension MemoryEvent {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        at = c.loose(.at) ?? ""
        kind = c.loose(.kind) ?? ""
        text = c.loose(.text) ?? ""
    }
}

struct Notice: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var at: String = ""
    /// takedown: taken down. restore: put back after the owner had read that it was taken down
    var kind: String = ""
    var target: RemovableTarget = ""
    /// what it was called
    var title: String = ""
    var reason: ReportReason?
    /// where its owner finds it in the web app
    var path: String?

    enum CodingKeys: String, CodingKey { case id, at, kind, target, title, reason, path }
}

extension Notice {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        at = c.loose(.at) ?? ""
        kind = c.loose(.kind) ?? ""
        target = c.loose(.target) ?? ""
        title = c.loose(.title) ?? ""
        reason = c.loose(.reason)
        path = c.loose(.path)
    }
}

struct Order: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var buyerId: String = ""
    var buyerName: String = ""
    var creatorId: String = ""
    var creatorName: String = ""
    var serviceId: String?
    var jobId: String?
    var proposalId: String?
    var title: String = ""
    var packageName: String = ""
    var deliverables: [String] = []
    /// agreed price the creator quoted
    var price: Double = 0
    /// service fee added for the buyer
    var buyerFee: Double = 0
    /// service fee deducted from the creator's payout
    var creatorFee: Double = 0
    var days: Double = 0
    var revisionsAllowed: Double = 0
    var revisionsUsed: Double = 0
    var status: OrderStatus = ""
    /// when the next automatic step happens if the buyer does nothing
    var autoAt: String?
    var events: [OrderEvent] = []
    var deliveries: [OrderDelivery] = []
    var messages: [OrderMessage] = []
    /// `removedAt`: the Edity team took it down, and only the buyer who wrote it still gets it
    var review: OrderReview?
    /// contact details unlock once the order is paid (like Fastwork)
    var contactUnlocked: Bool = false
    /// the creator brought this client to Edity (FEES.byocPct instead of the normal fees)
    var isByoc: Bool?
    /// the buyer also gets the editable Edity project (+FEES.editableHandoffThb)
    var editableHandoff: Bool?
    /// the project itself; only in GET /orders/:id, and for the buyer only once the draft is approved
    var editableProject: [String: JSONValue]?
    /// a project is attached (also while the buyer cannot open it yet)
    var hasProject: Bool?
    /// how long the brand may run the clip as an ad, days; 0 = no ad rights
    var sparkAdsDays: Double?
    /// TikTok Spark Ads authorization code submitted by creator
    var sparkCode: String?
    /// linked Client Draft Review Portal token
    var reviewToken: String?
    /// product shipment tracking number & carrier
    var trackingNo: String?
    var carrier: String?
    var productReceivedAt: String?
    /// the buyer sends a product first: the deadline starts when the creator has it
    var sendsProduct: Bool?
    /// when the first draft is due; set once the clock has started
    var dueAt: String?
    /// the one-page agreement both sides accept before work starts
    var termsText: String?
    var buyerAgreedAt: String?
    var creatorAgreedAt: String?
    /// the payment that holds this order's money; missing on sample orders
    var paymentId: String?
    /// false = an ad-only clip: approving the draft finishes the work, no post link needed
    var needsPost: Bool?
    /// number of the tax invoice Edity's accounts issued for it, once there is one
    var taxInvoiceNo: String?
    var campaignId: String?
    /// one side blocked the other: `messages` is empty and nobody can write; the work itself goes on
    var chatClosed: Bool?
    /// the block is the viewer's own: DELETE /v1/safety/blocks/:id opens the chat again
    var blockId: String?
    /// not paid yet, and the service or job post it came from was taken down by the Edity team: it can only be cancelled
    var sourceRemoved: Bool?
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, buyerId, buyerName, creatorId, creatorName, serviceId, jobId, proposalId, title, packageName, deliverables, price, buyerFee, creatorFee, days, revisionsAllowed, revisionsUsed, status, autoAt, events, deliveries, messages, review, contactUnlocked, isByoc, editableHandoff, editableProject, hasProject, sparkAdsDays, sparkCode, reviewToken, trackingNo, carrier, productReceivedAt, sendsProduct, dueAt, termsText, buyerAgreedAt, creatorAgreedAt, paymentId, needsPost, taxInvoiceNo, campaignId, chatClosed, blockId, sourceRemoved, createdAt }
}

extension Order {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        buyerId = c.loose(.buyerId) ?? ""
        buyerName = c.loose(.buyerName) ?? ""
        creatorId = c.loose(.creatorId) ?? ""
        creatorName = c.loose(.creatorName) ?? ""
        serviceId = c.loose(.serviceId)
        jobId = c.loose(.jobId)
        proposalId = c.loose(.proposalId)
        title = c.loose(.title) ?? ""
        packageName = c.loose(.packageName) ?? ""
        deliverables = c.loose(.deliverables) ?? []
        price = c.loose(.price) ?? 0
        buyerFee = c.loose(.buyerFee) ?? 0
        creatorFee = c.loose(.creatorFee) ?? 0
        days = c.loose(.days) ?? 0
        revisionsAllowed = c.loose(.revisionsAllowed) ?? 0
        revisionsUsed = c.loose(.revisionsUsed) ?? 0
        status = c.loose(.status) ?? ""
        autoAt = c.loose(.autoAt)
        events = c.loose(.events) ?? []
        deliveries = c.loose(.deliveries) ?? []
        messages = c.loose(.messages) ?? []
        review = c.loose(.review)
        contactUnlocked = c.loose(.contactUnlocked) ?? false
        isByoc = c.loose(.isByoc)
        editableHandoff = c.loose(.editableHandoff)
        editableProject = c.loose(.editableProject)
        hasProject = c.loose(.hasProject)
        sparkAdsDays = c.loose(.sparkAdsDays)
        sparkCode = c.loose(.sparkCode)
        reviewToken = c.loose(.reviewToken)
        trackingNo = c.loose(.trackingNo)
        carrier = c.loose(.carrier)
        productReceivedAt = c.loose(.productReceivedAt)
        sendsProduct = c.loose(.sendsProduct)
        dueAt = c.loose(.dueAt)
        termsText = c.loose(.termsText)
        buyerAgreedAt = c.loose(.buyerAgreedAt)
        creatorAgreedAt = c.loose(.creatorAgreedAt)
        paymentId = c.loose(.paymentId)
        needsPost = c.loose(.needsPost)
        taxInvoiceNo = c.loose(.taxInvoiceNo)
        campaignId = c.loose(.campaignId)
        chatClosed = c.loose(.chatClosed)
        blockId = c.loose(.blockId)
        sourceRemoved = c.loose(.sourceRemoved)
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct OrderCounts: Codable, Hashable, Sendable {
    /// the next step is theirs
    var waiting: Double = 0
    /// running, and the next step is the other side's or Edity's
    var moving: Double = 0
    /// completed, cancelled or refunded, with nothing left to hand over
    var done: Double = 0
    var buying: Double = 0
    var selling: Double = 0

    enum CodingKeys: String, CodingKey { case waiting, moving, done, buying, selling }
}

extension OrderCounts {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        waiting = c.loose(.waiting) ?? 0
        moving = c.loose(.moving) ?? 0
        done = c.loose(.done) ?? 0
        buying = c.loose(.buying) ?? 0
        selling = c.loose(.selling) ?? 0
    }
}

struct OrderDelivery: Codable, Hashable, Sendable {
    var at: String = ""
    var kind: String = ""
    var link: String = ""
    var note: String = ""

    enum CodingKeys: String, CodingKey { case at, kind, link, note }
}

extension OrderDelivery {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        at = c.loose(.at) ?? ""
        kind = c.loose(.kind) ?? ""
        link = c.loose(.link) ?? ""
        note = c.loose(.note) ?? ""
    }
}

struct OrderEvent: Codable, Hashable, Sendable {
    var at: String = ""
    var status: OrderStatus = ""
    var by: OrderParty = ""
    var note: String?

    enum CodingKeys: String, CodingKey { case at, status, by, note }
}

extension OrderEvent {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        at = c.loose(.at) ?? ""
        status = c.loose(.status) ?? ""
        by = c.loose(.by) ?? ""
        note = c.loose(.note)
    }
}

struct OrderMessage: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var at: String = ""
    var from: OrderParty = ""
    var text: String = ""
    /// the Edity team took it down: the other side does not get it any more, only whoever wrote it
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case id, at, from, text, removedAt }
}

extension OrderMessage {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        at = c.loose(.at) ?? ""
        from = c.loose(.from) ?? ""
        text = c.loose(.text) ?? ""
        removedAt = c.loose(.removedAt)
    }
}

struct OrderReview: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var orderId: String = ""
    var serviceId: String?
    var creatorId: String = ""
    var buyerName: String = ""
    var rating: Double = 0
    /// the four sub-scores buyers give (1–5)
    var scores: OrderReviewScores = OrderReviewScores()
    var text: String = ""
    var at: String = ""
    /// the Edity team took it down: only whoever wrote it still gets it, and it counts in no average
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case id, orderId, serviceId, creatorId, buyerName, rating, scores, text, at, removedAt }
}

extension OrderReview {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        orderId = c.loose(.orderId) ?? ""
        serviceId = c.loose(.serviceId)
        creatorId = c.loose(.creatorId) ?? ""
        buyerName = c.loose(.buyerName) ?? ""
        rating = c.loose(.rating) ?? 0
        scores = c.loose(.scores) ?? OrderReviewScores()
        text = c.loose(.text) ?? ""
        at = c.loose(.at) ?? ""
        removedAt = c.loose(.removedAt)
    }
}

struct OrderReviewScores: Codable, Hashable, Sendable {
    var response: Double = 0
    var service: Double = 0
    var skill: Double = 0
    var value: Double = 0

    enum CodingKeys: String, CodingKey { case response, service, skill, value }
}

extension OrderReviewScores {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        response = c.loose(.response) ?? 0
        service = c.loose(.service) ?? 0
        skill = c.loose(.skill) ?? 0
        value = c.loose(.value) ?? 0
    }
}

struct OrdersPage: Codable, Hashable, Sendable {
    var counts: OrderCounts = OrderCounts()
    var items: [Order] = []
    /// null when there is nothing after this page
    var nextCursor: String?
    /// how many there are in all, on every page
    var total: Double = 0

    enum CodingKeys: String, CodingKey { case counts, items, nextCursor, total }
}

extension OrdersPage {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        counts = c.loose(.counts) ?? OrderCounts()
        items = c.loose(.items) ?? []
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? 0
    }
}

struct OverlayClipInfo: Codable, Hashable, Sendable {
    /// one line a creator can read: what this clip shows (< 60 chars, no emoji)
    var description: String = ""
    /// concrete action/scenes visible in the clip (1-2 sentences)
    var shows: String = ""
    /// best highlight start inside the overlay clip (seconds)
    var bestStart: Double = 0
    /// best highlight end inside the overlay clip (seconds)
    var bestEnd: Double = 0
    var orientation: String = ""
    var suggestedPlacement: OverlayLayout = ""
    /// short Thai cue of when it could fit
    var suggestedMoment: String = ""
    /// optional placement/usage instruction typed by the user on upload (highest priority!)
    var userPrompt: String?

    enum CodingKeys: String, CodingKey { case description, shows, bestStart, bestEnd, orientation, suggestedPlacement, suggestedMoment, userPrompt }
}

extension OverlayClipInfo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        description = c.loose(.description) ?? ""
        shows = c.loose(.shows) ?? ""
        bestStart = c.loose(.bestStart) ?? 0
        bestEnd = c.loose(.bestEnd) ?? 0
        orientation = c.loose(.orientation) ?? ""
        suggestedPlacement = c.loose(.suggestedPlacement) ?? ""
        suggestedMoment = c.loose(.suggestedMoment) ?? ""
        userPrompt = c.loose(.userPrompt)
    }
}

struct PageInfo: Codable, Hashable, Sendable {
    /// null when there is nothing after this page
    var nextCursor: String?
    /// how many there are in all, on every page
    var total: Double = 0

    enum CodingKeys: String, CodingKey { case nextCursor, total }
}

extension PageInfo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? 0
    }
}

struct PaymentCatalog: Codable, Hashable, Sendable {
    var mode: PaymentMode = ""
    var accountName: String = ""
    var creditPacks: [CreditPack] = []
    var proPlan: PlanInfo = PlanInfo()
    var employerPlans: [EmployerPlanInfo] = []
    var ugcPacks: [UgcPackDef] = []
    var addons: [PaymentCatalogAddon] = []
    /// set only when the company behind Edity can issue a Thai tax invoice
    var taxInvoice: Bool = false

    enum CodingKeys: String, CodingKey { case mode, accountName, creditPacks, proPlan, employerPlans, ugcPacks, addons, taxInvoice }
}

extension PaymentCatalog {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = c.loose(.mode) ?? ""
        accountName = c.loose(.accountName) ?? ""
        creditPacks = c.loose(.creditPacks) ?? []
        proPlan = c.loose(.proPlan) ?? PlanInfo()
        employerPlans = c.loose(.employerPlans) ?? []
        ugcPacks = c.loose(.ugcPacks) ?? []
        addons = c.loose(.addons) ?? []
        taxInvoice = c.loose(.taxInvoice) ?? false
    }
}

struct PaymentCatalogAddon: Codable, Hashable, Sendable {
    var kind: String = ""
    var name: String = ""
    var priceThb: Double = 0
    var days: Double = 0

    enum CodingKeys: String, CodingKey { case kind, name, priceThb, days }
}

extension PaymentCatalogAddon {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = c.loose(.kind) ?? ""
        name = c.loose(.name) ?? ""
        priceThb = c.loose(.priceThb) ?? 0
        days = c.loose(.days) ?? 0
    }
}

struct PaymentOrder: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var kind: PaymentKind = ""
    var itemId: String = ""
    var label: String = ""
    var amountThb: Double = 0
    var creditsGrant: Double = 0
    var status: PaymentStatus = ""
    var provider: String = ""
    var mode: PaymentMode = ""
    /// PromptPay QR text; empty when there is nothing to scan (test, closed, already paid)
    var qrPayload: String = ""
    /// the name the bank app should show before the buyer confirms
    var accountName: String = ""
    var createdAt: String = ""
    /// the QR should not be paid after this
    var expiresAt: String?
    var paidAt: String?
    /// why a slip was turned down
    var note: String?

    enum CodingKeys: String, CodingKey { case id, kind, itemId, label, amountThb, creditsGrant, status, provider, mode, qrPayload, accountName, createdAt, expiresAt, paidAt, note }
}

extension PaymentOrder {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        itemId = c.loose(.itemId) ?? ""
        label = c.loose(.label) ?? ""
        amountThb = c.loose(.amountThb) ?? 0
        creditsGrant = c.loose(.creditsGrant) ?? 0
        status = c.loose(.status) ?? ""
        provider = c.loose(.provider) ?? ""
        mode = c.loose(.mode) ?? ""
        qrPayload = c.loose(.qrPayload) ?? ""
        accountName = c.loose(.accountName) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
        expiresAt = c.loose(.expiresAt)
        paidAt = c.loose(.paidAt)
        note = c.loose(.note)
    }
}

struct Payout: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var source: String = ""
    var ref: String = ""
    var label: String = ""
    var grossThb: Double = 0
    var feeThb: Double = 0
    var netThb: Double = 0
    /// withheld tax, filled in when it is paid
    var whtThb: Double = 0
    var status: String = ""
    var createdAt: String = ""
    var paidAt: String?
    var transferRef: String?

    enum CodingKeys: String, CodingKey { case id, source, ref, label, grossThb, feeThb, netThb, whtThb, status, createdAt, paidAt, transferRef }
}

extension Payout {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        source = c.loose(.source) ?? ""
        ref = c.loose(.ref) ?? ""
        label = c.loose(.label) ?? ""
        grossThb = c.loose(.grossThb) ?? 0
        feeThb = c.loose(.feeThb) ?? 0
        netThb = c.loose(.netThb) ?? 0
        whtThb = c.loose(.whtThb) ?? 0
        status = c.loose(.status) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
        paidAt = c.loose(.paidAt)
        transferRef = c.loose(.transferRef)
    }
}

struct PictureInfo: Codable, Hashable, Sendable {
    /// one line a creator can read: what this picture is
    var description: String = ""
    /// what is in it, concretely
    var shows: String = ""
    /// words readable in the picture, "" when there are none
    var text: String = ""
    var kind: PictureKind = ""
    /// from the pixel size, not from the model
    var orientation: String = ""
    /// still clear at a fifth of the screen width (one plain subject, no small print)
    var readsSmall: Bool = false
    /// where the subject is inside the picture, 0-100 from the left / from the top (crops keep it in view)
    var focusX: Double = 0
    var focusY: Double = 0
    /// optional placement/usage instruction typed by the user on upload (highest priority!)
    var userPrompt: String?

    enum CodingKeys: String, CodingKey { case description, shows, text, kind, orientation, readsSmall, focusX, focusY, userPrompt }
}

extension PictureInfo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        description = c.loose(.description) ?? ""
        shows = c.loose(.shows) ?? ""
        text = c.loose(.text) ?? ""
        kind = c.loose(.kind) ?? ""
        orientation = c.loose(.orientation) ?? ""
        readsSmall = c.loose(.readsSmall) ?? false
        focusX = c.loose(.focusX) ?? 0
        focusY = c.loose(.focusY) ?? 0
        userPrompt = c.loose(.userPrompt)
    }
}

struct PlanInfo: Codable, Hashable, Sendable, Identifiable {
    var id: PlanId = ""
    var name: String = ""
    /// baht per month; 0 = free
    var priceThb: Double = 0
    /// credits added at the start of every paid month
    var monthlyCredits: Double = 0
    /// video storage, bytes
    var storageBytes: Double = 0
    /// largest single video, bytes
    var maxVideoBytes: Double = 0
    /// max clips kept in video library
    var maxVideos: Double?
    /// max saved StyleDNA profiles (purchased Style Packs do not count against this)
    var styleLimit: Double?
    /// marketplace creator fee percentage
    var creatorFeePct: Double?
    /// Pro AI mode discount percentage
    var proAiDiscountPct: Double?
    /// Client Draft Review links allowed per month (-1 = unlimited)
    var reviewLinksPerMonth: Double?
    /// AI script + compliance checks per month (-1 = unlimited)
    var scriptsPerMonth: Double?
    /// editor projects kept in the account (/v1/projects)
    var maxProjects: Double?

    enum CodingKeys: String, CodingKey { case id, name, priceThb, monthlyCredits, storageBytes, maxVideoBytes, maxVideos, styleLimit, creatorFeePct, proAiDiscountPct, reviewLinksPerMonth, scriptsPerMonth, maxProjects }
}

extension PlanInfo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        priceThb = c.loose(.priceThb) ?? 0
        monthlyCredits = c.loose(.monthlyCredits) ?? 0
        storageBytes = c.loose(.storageBytes) ?? 0
        maxVideoBytes = c.loose(.maxVideoBytes) ?? 0
        maxVideos = c.loose(.maxVideos)
        styleLimit = c.loose(.styleLimit)
        creatorFeePct = c.loose(.creatorFeePct)
        proAiDiscountPct = c.loose(.proAiDiscountPct)
        reviewLinksPerMonth = c.loose(.reviewLinksPerMonth)
        scriptsPerMonth = c.loose(.scriptsPerMonth)
        maxProjects = c.loose(.maxProjects)
    }
}

struct PlannerAssessment: Codable, Hashable, Sendable {
    var videoInsightSummary: String = ""
    var needs: [PlannerAssessmentNeed] = []

    enum CodingKeys: String, CodingKey { case videoInsightSummary, needs }
}

extension PlannerAssessment {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        videoInsightSummary = c.loose(.videoInsightSummary) ?? ""
        needs = c.loose(.needs) ?? []
    }
}

struct PlannerAssessmentNeed: Codable, Hashable, Sendable {
    var topic: String = ""
    var reason: String = ""
    var plannerQuestionGoal: String = ""
    var suggestedDefault: String = ""

    enum CodingKeys: String, CodingKey { case topic, reason, plannerQuestionGoal, suggestedDefault }
}

extension PlannerAssessmentNeed {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        topic = c.loose(.topic) ?? ""
        reason = c.loose(.reason) ?? ""
        plannerQuestionGoal = c.loose(.plannerQuestionGoal) ?? ""
        suggestedDefault = c.loose(.suggestedDefault) ?? ""
    }
}

struct PlannerCheck: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var text: String = ""
    var done: Bool = false

    enum CodingKeys: String, CodingKey { case id, text, done }
}

extension PlannerCheck {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        text = c.loose(.text) ?? ""
        done = c.loose(.done) ?? false
    }
}

struct PlannerData: Codable, Hashable, Sendable {
    var items: [PlannerItem] = []
    var orders: [PlannerOrder] = []
    /// more orders than these: go on with GET /v1/hub/planner/orders?cursor= (Paged<PlannerOrder>)
    var ordersPage: PageInfo?

    enum CodingKeys: String, CodingKey { case items, orders, ordersPage }
}

extension PlannerData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = c.loose(.items) ?? []
        orders = c.loose(.orders) ?? []
        ordersPage = c.loose(.ordersPage)
    }
}

struct PlannerItem: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var kind: PlannerKind = ""
    var title: String = ""
    var status: PlannerStatus = ""
    /// YYYY-MM-DD: the day it is due to be posted (or, for income, the day the money counts)
    var date: String?
    /// HH:MM
    var time: String?
    var platforms: [SocialPlatform] = []
    /// brand or shop the work is for
    var brand: String = ""
    var dealType: DealType?
    /// baht: the agreed fee (job) or the amount (income)
    var amount: Double = 0
    var pay: PayStatus = ""
    var notes: String = ""
    var checklist: [PlannerCheck] = []
    var draftUrl: String?
    var postUrl: String?
    /// views after posting, typed in by the creator
    var views: Double?
    /// Deal CRM stage for brand jobs
    var crmStage: CrmStage?
    /// AI-generated script + hooks + compliance checks (used by Teleprompter & Studio)
    var scriptData: ScriptData?
    /// TikTok Shop affiliate GMV / sales generated, baht
    var gmv: Double?
    /// withholding tax the client takes off this payment, percent; missing = not set (counted as 0)
    var whtPct: Double?
    /// uploaded 50 ทวิ (ทวิ 50) tax document URL
    var taxDocUrl: String?
    /// Thai tax year (e.g. 2569 / 2026)
    var taxYear: Double?
    /// invoice / quotation reference number
    var invoiceNo: String?
    /// when the clip went live (used for 15d/30d overdue payment alerts)
    var postedAt: String?
    /// when the client's money came in
    var paidAt: String?
    var clientContact: String?
    var clientTaxId: String?
    var clientAddress: String?
    var createdAt: String = ""
    var updatedAt: String = ""

    enum CodingKeys: String, CodingKey { case id, kind, title, status, date, time, platforms, brand, dealType, amount, pay, notes, checklist, draftUrl, postUrl, views, crmStage, scriptData, gmv, whtPct, taxDocUrl, taxYear, invoiceNo, postedAt, paidAt, clientContact, clientTaxId, clientAddress, createdAt, updatedAt }
}

extension PlannerItem {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        title = c.loose(.title) ?? ""
        status = c.loose(.status) ?? ""
        date = c.loose(.date)
        time = c.loose(.time)
        platforms = c.loose(.platforms) ?? []
        brand = c.loose(.brand) ?? ""
        dealType = c.loose(.dealType)
        amount = c.loose(.amount) ?? 0
        pay = c.loose(.pay) ?? ""
        notes = c.loose(.notes) ?? ""
        checklist = c.loose(.checklist) ?? []
        draftUrl = c.loose(.draftUrl)
        postUrl = c.loose(.postUrl)
        views = c.loose(.views)
        crmStage = c.loose(.crmStage)
        scriptData = c.loose(.scriptData)
        gmv = c.loose(.gmv)
        whtPct = c.loose(.whtPct)
        taxDocUrl = c.loose(.taxDocUrl)
        taxYear = c.loose(.taxYear)
        invoiceNo = c.loose(.invoiceNo)
        postedAt = c.loose(.postedAt)
        paidAt = c.loose(.paidAt)
        clientContact = c.loose(.clientContact)
        clientTaxId = c.loose(.clientTaxId)
        clientAddress = c.loose(.clientAddress)
        createdAt = c.loose(.createdAt) ?? ""
        updatedAt = c.loose(.updatedAt) ?? ""
    }
}

struct PlannerOrder: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var title: String = ""
    var brand: String = ""
    var status: OrderStatus = ""
    /// YYYY-MM-DD the work is due
    var date: String = ""
    /// what the creator receives after Edity's fee
    var net: Double = 0
    /// money released to the creator
    var paid: Bool = false

    enum CodingKeys: String, CodingKey { case id, title, brand, status, date, net, paid }
}

extension PlannerOrder {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        title = c.loose(.title) ?? ""
        brand = c.loose(.brand) ?? ""
        status = c.loose(.status) ?? ""
        date = c.loose(.date) ?? ""
        net = c.loose(.net) ?? 0
        paid = c.loose(.paid) ?? false
    }
}

struct PlanOp: Codable, Hashable, Sendable {
    var tool: OpTool = ""
    var why: String = ""
    var timeRef: String = ""
    var assetId: String = ""
    var start: Double = 0
    var end: Double = 0
    var text: String?
    var preset: String?
    var position: String?
    var x: Double?
    var y: Double?
    var rotation: Double?
    var font: String?
    var size: Double?
    var color: String?
    var background: String?
    var highlights: [String]?
    var animationIn: String?
    var animationOut: String?
    var captionLines: [TimedText]?
    var maxCharsPerLine: Double?
    var soundId: String?
    var volume: Double?
    var duck: Bool?
    var scale: Double?
    var focusX: Double?
    var focusY: Double?
    var emoji: String?
    var effect: String?
    var intensity: Double?
    /// text / sticker / image: movement that keeps going while it is on screen
    var motion: String?
    /// text: a thin line under the last line
    var underline: Bool?
    /// text: bend a single line along an arc, degrees (+ arches up)
    var arc: Double?
    /// short English search terms for a free-to-use photo, e.g. "raspberry fruit isolated"
    var imageQuery: String?
    /// English description to draw when AI pictures are allowed
    var imagePrompt: String?
    var imageSubject: String?
    var imageLook: String?
    var frame: String?
    /// filled by the client after it found or made the picture (not by the model)
    var imageAssetId: String?
    /// id from userPictures: place that picture (no imageQuery / imagePrompt needed)
    var pictureId: String?
    /// how it sits in the frame (PICTURE_LAYOUTS)
    var layout: String?
    /// id from userOverlays: place that video clip on an overlay track
    var overlayId: String?
    /// pip = in-frame layer, cutaway = full-screen B-roll over speaker voice, split = upper split screen
    var overlayMode: OverlayLayout?
    /// source in-point inside the overlay video clip (seconds)
    var clipFrom: Double?
    /// source out-point inside the overlay video clip (seconds)
    var clipTo: Double?
    /// mute the overlay clip audio so the main speaker's voice stays clear (default true)
    var muteOverlay: Bool?

    enum CodingKeys: String, CodingKey { case tool, why, timeRef, assetId, start, end, text, preset, position, x, y, rotation, font, size, color, background, highlights, animationIn, animationOut, captionLines, maxCharsPerLine, soundId, volume, duck, scale, focusX, focusY, emoji, effect, intensity, motion, underline, arc, imageQuery, imagePrompt, imageSubject, imageLook, frame, imageAssetId, pictureId, layout, overlayId, overlayMode, clipFrom, clipTo, muteOverlay }
}

extension PlanOp {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tool = c.loose(.tool) ?? ""
        why = c.loose(.why) ?? ""
        timeRef = c.loose(.timeRef) ?? ""
        assetId = c.loose(.assetId) ?? ""
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        text = c.loose(.text)
        preset = c.loose(.preset)
        position = c.loose(.position)
        x = c.loose(.x)
        y = c.loose(.y)
        rotation = c.loose(.rotation)
        font = c.loose(.font)
        size = c.loose(.size)
        color = c.loose(.color)
        background = c.loose(.background)
        highlights = c.loose(.highlights)
        animationIn = c.loose(.animationIn)
        animationOut = c.loose(.animationOut)
        captionLines = c.loose(.captionLines)
        maxCharsPerLine = c.loose(.maxCharsPerLine)
        soundId = c.loose(.soundId)
        volume = c.loose(.volume)
        duck = c.loose(.duck)
        scale = c.loose(.scale)
        focusX = c.loose(.focusX)
        focusY = c.loose(.focusY)
        emoji = c.loose(.emoji)
        effect = c.loose(.effect)
        intensity = c.loose(.intensity)
        motion = c.loose(.motion)
        underline = c.loose(.underline)
        arc = c.loose(.arc)
        imageQuery = c.loose(.imageQuery)
        imagePrompt = c.loose(.imagePrompt)
        imageSubject = c.loose(.imageSubject)
        imageLook = c.loose(.imageLook)
        frame = c.loose(.frame)
        imageAssetId = c.loose(.imageAssetId)
        pictureId = c.loose(.pictureId)
        layout = c.loose(.layout)
        overlayId = c.loose(.overlayId)
        overlayMode = c.loose(.overlayMode)
        clipFrom = c.loose(.clipFrom)
        clipTo = c.loose(.clipTo)
        muteOverlay = c.loose(.muteOverlay)
    }
}

struct PlanSegment: Codable, Hashable, Sendable {
    var assetId: String = ""
    var from: Double = 0
    var to: Double = 0
    var speed: Double = 0
    var transition: String = ""
    var why: String = ""

    enum CodingKeys: String, CodingKey { case assetId, from, to, speed, transition, why }
}

extension PlanSegment {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assetId = c.loose(.assetId) ?? ""
        from = c.loose(.from) ?? 0
        to = c.loose(.to) ?? 0
        speed = c.loose(.speed) ?? 0
        transition = c.loose(.transition) ?? ""
        why = c.loose(.why) ?? ""
    }
}

struct PlanState: Codable, Hashable, Sendable {
    var plan: PlanId = ""
    var until: String?
    var plans: [String: PlanInfo] = [:]
    /// `usedBytes` is everything that counts: the video library, and `projectBytes` of files kept with projects
    var storage: PlanStateStorage = PlanStateStorage()
    /// when the next monthly credits arrive (paid plans)
    var nextCreditsAt: String?
    /// this server lets an account switch plans without paying (test mode); otherwise use PromptPay checkout
    var selfServe: Bool = false
    /// active Pro-mode AI discount percentage (10%)
    var proDiscountPct: Double?
    /// live marketplace fee savings math based on recent orders
    var feeMath: PlanStateFeeMath?

    enum CodingKeys: String, CodingKey { case plan, until, plans, storage, nextCreditsAt, selfServe, proDiscountPct, feeMath }
}

extension PlanState {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        plan = c.loose(.plan) ?? ""
        until = c.loose(.until)
        plans = c.loose(.plans) ?? [:]
        storage = c.loose(.storage) ?? PlanStateStorage()
        nextCreditsAt = c.loose(.nextCreditsAt)
        selfServe = c.loose(.selfServe) ?? false
        proDiscountPct = c.loose(.proDiscountPct)
        feeMath = c.loose(.feeMath)
    }
}

struct PlanStateFeeMath: Codable, Hashable, Sendable {
    var monthlyOrderVolume: Double = 0
    var proSavingsThb: Double = 0
    var creatorFeePct: Double = 0
    var proFeePct: Double = 0

    enum CodingKeys: String, CodingKey { case monthlyOrderVolume, proSavingsThb, creatorFeePct, proFeePct }
}

extension PlanStateFeeMath {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        monthlyOrderVolume = c.loose(.monthlyOrderVolume) ?? 0
        proSavingsThb = c.loose(.proSavingsThb) ?? 0
        creatorFeePct = c.loose(.creatorFeePct) ?? 0
        proFeePct = c.loose(.proFeePct) ?? 0
    }
}

struct PlanStateStorage: Codable, Hashable, Sendable {
    var usedBytes: Double = 0
    var limitBytes: Double = 0
    var videos: Double = 0
    var maxVideos: Double?
    var projectBytes: Double?
    var projects: Double?
    var maxProjects: Double?

    enum CodingKeys: String, CodingKey { case usedBytes, limitBytes, videos, maxVideos, projectBytes, projects, maxProjects }
}

extension PlanStateStorage {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        usedBytes = c.loose(.usedBytes) ?? 0
        limitBytes = c.loose(.limitBytes) ?? 0
        videos = c.loose(.videos) ?? 0
        maxVideos = c.loose(.maxVideos)
        projectBytes = c.loose(.projectBytes)
        projects = c.loose(.projects)
        maxProjects = c.loose(.maxProjects)
    }
}

struct PlatformStat: Codable, Hashable, Sendable {
    var platform: SocialPlatform = ""
    var followers: Double = 0
    var avgViews: Double = 0
    /// link to the channel, so an employer can check it
    var url: String?

    enum CodingKeys: String, CodingKey { case platform, followers, avgViews, url }
}

extension PlatformStat {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        platform = c.loose(.platform) ?? ""
        followers = c.loose(.followers) ?? 0
        avgViews = c.loose(.avgViews) ?? 0
        url = c.loose(.url)
    }
}

struct PortfolioItem: Codable, Hashable, Sendable {
    /// absent on older rows
    var id: String?
    var title: String = ""
    var platform: SocialPlatform = ""
    var views: Double = 0
    /// image URL; empty when the item only has a link
    var thumb: String = ""
    /// link to the post
    var url: String?
    /// a clip from the creator's video library (Pro)
    var videoUrl: String?
    /// who it was made for, when it was paid work
    var brand: String?

    enum CodingKeys: String, CodingKey { case id, title, platform, views, thumb, url, videoUrl, brand }
}

extension PortfolioItem {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id)
        title = c.loose(.title) ?? ""
        platform = c.loose(.platform) ?? ""
        views = c.loose(.views) ?? 0
        thumb = c.loose(.thumb) ?? ""
        url = c.loose(.url)
        videoUrl = c.loose(.videoUrl)
        brand = c.loose(.brand)
    }
}

struct PricingRates: Codable, Hashable, Sendable {
    var creditsPerUsd: Double = 0
    var tierMultipliers: PricingRatesTierMultipliers = PricingRatesTierMultipliers()
    /// Pro-plan discount on Pro-mode work, percent
    var proDiscountPct: Double = 0

    enum CodingKeys: String, CodingKey { case creditsPerUsd, tierMultipliers, proDiscountPct }
}

extension PricingRates {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creditsPerUsd = c.loose(.creditsPerUsd) ?? 0
        tierMultipliers = c.loose(.tierMultipliers) ?? PricingRatesTierMultipliers()
        proDiscountPct = c.loose(.proDiscountPct) ?? 0
    }
}

struct PricingRatesTierMultipliers: Codable, Hashable, Sendable {
    var balanced: Double = 0
    var pro: Double = 0

    enum CodingKeys: String, CodingKey { case balanced, pro }
}

extension PricingRatesTierMultipliers {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        balanced = c.loose(.balanced) ?? 0
        pro = c.loose(.pro) ?? 0
    }
}

struct Project: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var aspectRatio: AspectRatio = ""
    var fps: Double = 0
    var background: String = ""
    /// Tracks in display order: index 0 is the TOP track (drawn last / on top).
    var tracks: [TimelineTrack] = []
    var clips: [Clip] = []
    var assets: [MediaAsset] = []
    /// named points on the ruler (optional: older saved projects have none)
    var markers: [Marker]?
    /// the template this project was started from: an export of it counts for the template's maker
    var templateId: String?

    enum CodingKeys: String, CodingKey { case id, name, aspectRatio, fps, background, tracks, clips, assets, markers, templateId }
}

extension Project {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        aspectRatio = c.loose(.aspectRatio) ?? ""
        fps = c.loose(.fps) ?? 0
        background = c.loose(.background) ?? ""
        tracks = c.loose(.tracks) ?? []
        clips = c.loose(.clips) ?? []
        assets = c.loose(.assets) ?? []
        markers = c.loose(.markers)
        templateId = c.loose(.templateId)
    }
}

struct ProjectFile: Codable, Hashable, Sendable {
    var assetId: String = ""
    var name: String = ""
    var contentType: String = ""
    var bytes: Double = 0
    /// opens for 12 to 24 hours, reads by Range
    var url: String = ""

    enum CodingKeys: String, CodingKey { case assetId, name, contentType, bytes, url }
}

extension ProjectFile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        assetId = c.loose(.assetId) ?? ""
        name = c.loose(.name) ?? ""
        contentType = c.loose(.contentType) ?? ""
        bytes = c.loose(.bytes) ?? 0
        url = c.loose(.url) ?? ""
    }
}

struct PropKey: Codable, Hashable, Sendable {
    var t: Double = 0
    var v: Double = 0
    var ease: KeyEase?
    /// only with `ease: "custom"`
    var curve: [Double]?

    enum CodingKeys: String, CodingKey { case t, v, ease, curve }
}

extension PropKey {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        t = c.loose(.t) ?? 0
        v = c.loose(.v) ?? 0
        ease = c.loose(.ease)
        curve = c.loose(.curve)
    }
}

struct Proposal: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var jobId: String = ""
    var creatorId: String = ""
    var creator: ProposalCreator?
    /// may be empty: the creator's profile goes along with every offer
    var message: String = ""
    var price: Double = 0
    var days: Double = 0
    var status: String = ""
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, jobId, creatorId, creator, message, price, days, status, createdAt }
}

extension Proposal {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        jobId = c.loose(.jobId) ?? ""
        creatorId = c.loose(.creatorId) ?? ""
        creator = c.loose(.creator)
        message = c.loose(.message) ?? ""
        price = c.loose(.price) ?? 0
        days = c.loose(.days) ?? 0
        status = c.loose(.status) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct ProposalCreator: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var handle: String = ""
    var name: String = ""
    var avatar: String?
    /// one line under the name, e.g. "รีวิวสกินแคร์ผิวแพ้ง่าย พูดตรง"
    var tagline: String = ""
    var platforms: [PlatformStat] = []
    var rating: Double = 0
    var reviewCount: Double = 0
    var completedOrders: Double = 0
    var verified: Bool = false
    var level: CreatorLevel = ""

    enum CodingKeys: String, CodingKey { case id, handle, name, avatar, tagline, platforms, rating, reviewCount, completedOrders, verified, level }
}

extension ProposalCreator {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        handle = c.loose(.handle) ?? ""
        name = c.loose(.name) ?? ""
        avatar = c.loose(.avatar)
        tagline = c.loose(.tagline) ?? ""
        platforms = c.loose(.platforms) ?? []
        rating = c.loose(.rating) ?? 0
        reviewCount = c.loose(.reviewCount) ?? 0
        completedOrders = c.loose(.completedOrders) ?? 0
        verified = c.loose(.verified) ?? false
        level = c.loose(.level) ?? ""
    }
}

struct PublicMediaKit: Codable, Hashable, Sendable {
    var creator: PublicMediaKitCreator = PublicMediaKitCreator()
    var services: [ServiceCard] = []
    /// average views, and what it was worked out from; 0 = not shown
    var avgViewsComputed: Double = 0
    var avgViewsFrom: String = ""
    var postsCounted: Double = 0
    var totalFollowers: Double = 0
    var topClips: [PortfolioItem] = []
    var hideBranding: Bool = false

    enum CodingKeys: String, CodingKey { case creator, services, avgViewsComputed, avgViewsFrom, postsCounted, totalFollowers, topClips, hideBranding }
}

extension PublicMediaKit {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creator = c.loose(.creator) ?? PublicMediaKitCreator()
        services = c.loose(.services) ?? []
        avgViewsComputed = c.loose(.avgViewsComputed) ?? 0
        avgViewsFrom = c.loose(.avgViewsFrom) ?? ""
        postsCounted = c.loose(.postsCounted) ?? 0
        totalFollowers = c.loose(.totalFollowers) ?? 0
        topClips = c.loose(.topClips) ?? []
        hideBranding = c.loose(.hideBranding) ?? false
    }
}

struct PublicMediaKitCreator: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var handle: String = ""
    var name: String = ""
    var avatar: String?
    /// one line under the name, e.g. "รีวิวสกินแคร์ผิวแพ้ง่าย พูดตรง"
    var tagline: String = ""
    var bio: String = ""
    var city: String = ""
    var categories: [MarketCategory] = []
    var platforms: [PlatformStat] = []
    var rating: Double = 0
    var reviewCount: Double = 0
    var completedOrders: Double = 0
    /// median hours to first reply
    var responseHours: Double = 0
    var verified: Bool = false
    var level: CreatorLevel = ""
    var styles: [ContentStyle] = []
    var dealTypes: [DealType] = []
    /// lowest price for one clip, baht; 0 = not stated
    var rateFrom: Double = 0
    /// open: taking work · limited: a few slots · closed: not now
    var availability: String = ""
    /// seed data shown before real creators sign up
    var demo: Bool = false
    /// up to three portfolio thumbnails
    var samples: [String] = []
    /// 0-100 from finished orders on Edity; missing until there are enough of them (SCORE_MIN_ORDERS)
    var score: Double?
    /// the creator paid to be shown first; always labelled
    var boosted: Bool?
    var serviceCount: Double = 0
    /// the signed-in employer saved this creator
    var saved: Bool?
    var portfolio: [PortfolioItem] = []
    /// customizable Live Media Kit settings
    var mediaKit: MediaKitConfig?
    var onTimePct: Double = 0

    enum CodingKeys: String, CodingKey { case id, handle, name, avatar, tagline, bio, city, categories, platforms, rating, reviewCount, completedOrders, responseHours, verified, level, styles, dealTypes, rateFrom, availability, demo, samples, score, boosted, serviceCount, saved, portfolio, mediaKit, onTimePct }
}

extension PublicMediaKitCreator {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        handle = c.loose(.handle) ?? ""
        name = c.loose(.name) ?? ""
        avatar = c.loose(.avatar)
        tagline = c.loose(.tagline) ?? ""
        bio = c.loose(.bio) ?? ""
        city = c.loose(.city) ?? ""
        categories = c.loose(.categories) ?? []
        platforms = c.loose(.platforms) ?? []
        rating = c.loose(.rating) ?? 0
        reviewCount = c.loose(.reviewCount) ?? 0
        completedOrders = c.loose(.completedOrders) ?? 0
        responseHours = c.loose(.responseHours) ?? 0
        verified = c.loose(.verified) ?? false
        level = c.loose(.level) ?? ""
        styles = c.loose(.styles) ?? []
        dealTypes = c.loose(.dealTypes) ?? []
        rateFrom = c.loose(.rateFrom) ?? 0
        availability = c.loose(.availability) ?? ""
        demo = c.loose(.demo) ?? false
        samples = c.loose(.samples) ?? []
        score = c.loose(.score)
        boosted = c.loose(.boosted)
        serviceCount = c.loose(.serviceCount) ?? 0
        saved = c.loose(.saved)
        portfolio = c.loose(.portfolio) ?? []
        mediaKit = c.loose(.mediaKit)
        onTimePct = c.loose(.onTimePct) ?? 0
    }
}

struct ReferralSummary: Codable, Hashable, Sendable {
    var code: String = ""
    var link: String = ""
    var bonusCredits: Double = 0
    var maxReferrals: Double = 0
    var rewardedCount: Double = 0
    var pendingCount: Double = 0
    var totalCreditsEarned: Double = 0

    enum CodingKeys: String, CodingKey { case code, link, bonusCredits, maxReferrals, rewardedCount, pendingCount, totalCreditsEarned }
}

extension ReferralSummary {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = c.loose(.code) ?? ""
        link = c.loose(.link) ?? ""
        bonusCredits = c.loose(.bonusCredits) ?? 0
        maxReferrals = c.loose(.maxReferrals) ?? 0
        rewardedCount = c.loose(.rewardedCount) ?? 0
        pendingCount = c.loose(.pendingCount) ?? 0
        totalCreditsEarned = c.loose(.totalCreditsEarned) ?? 0
    }
}

struct ReportAnswer: Codable, Hashable, Sendable {
    var ok: Bool = false
    /// the person behind it is blocked now; false when that was not asked for, or there is no account to block (sample profiles)
    var blocked: Bool = false

    enum CodingKeys: String, CodingKey { case ok, blocked }
}

extension ReportAnswer {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ok = c.loose(.ok) ?? false
        blocked = c.loose(.blocked) ?? false
    }
}

struct ReportRequest: Codable, Hashable, Sendable, Identifiable {
    var target: ReportTarget = ""
    /// user: the id of a creator profile or an account (Order.creatorId, Order.buyerId, JobPost.ownerId). message: OrderMessage.id
    var id: String = ""
    /// with target "message"
    var orderId: String?
    var reason: ReportReason = ""
    var note: String?
    /// also block the person behind it
    var block: Bool?

    enum CodingKeys: String, CodingKey { case target, id, orderId, reason, note, block }
}

extension ReportRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        target = c.loose(.target) ?? ""
        id = c.loose(.id) ?? ""
        orderId = c.loose(.orderId)
        reason = c.loose(.reason) ?? ""
        note = c.loose(.note)
        block = c.loose(.block)
    }
}

struct ReviewComment: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var reviewId: String = ""
    var timeSec: Double = 0
    var authorName: String = ""
    /// only the owner of the link sees it
    var authorEmail: String?
    var authorRole: String = ""
    /// which version of the draft it was written on
    var round: Double = 0
    var tag: String = ""
    var text: String = ""
    var resolved: Bool = false
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, reviewId, timeSec, authorName, authorEmail, authorRole, round, tag, text, resolved, createdAt }
}

extension ReviewComment {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        reviewId = c.loose(.reviewId) ?? ""
        timeSec = c.loose(.timeSec) ?? 0
        authorName = c.loose(.authorName) ?? ""
        authorEmail = c.loose(.authorEmail)
        authorRole = c.loose(.authorRole) ?? ""
        round = c.loose(.round) ?? 0
        tag = c.loose(.tag) ?? ""
        text = c.loose(.text) ?? ""
        resolved = c.loose(.resolved) ?? false
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct ReviewLink: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var token: String = ""
    var videoId: String?
    var title: String = ""
    var accessMode: ReviewAccessMode = ""
    var allowedEmails: [String] = []
    var expiresAt: String?
    /// the order this draft was sent for
    var orderId: String?
    /// 1 for the first draft, +1 each time a new version replaces it
    var round: Double = 0
    var approvedAt: String?
    var approvedBy: String?
    var changesRequestedAt: String?
    /// viewers may download the clean file
    var released: Bool = false
    /// viewers get a copy with the watermark burned in, never the real file
    var watermarked: Bool = false
    var hideBranding: Bool = false
    var createdAt: String = ""
    var commentCount: Double?
    var openCount: Double?

    enum CodingKeys: String, CodingKey { case id, token, videoId, title, accessMode, allowedEmails, expiresAt, orderId, round, approvedAt, approvedBy, changesRequestedAt, released, watermarked, hideBranding, createdAt, commentCount, openCount }
}

extension ReviewLink {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        token = c.loose(.token) ?? ""
        videoId = c.loose(.videoId)
        title = c.loose(.title) ?? ""
        accessMode = c.loose(.accessMode) ?? ""
        allowedEmails = c.loose(.allowedEmails) ?? []
        expiresAt = c.loose(.expiresAt)
        orderId = c.loose(.orderId)
        round = c.loose(.round) ?? 0
        approvedAt = c.loose(.approvedAt)
        approvedBy = c.loose(.approvedBy)
        changesRequestedAt = c.loose(.changesRequestedAt)
        released = c.loose(.released) ?? false
        watermarked = c.loose(.watermarked) ?? false
        hideBranding = c.loose(.hideBranding) ?? false
        createdAt = c.loose(.createdAt) ?? ""
        commentCount = c.loose(.commentCount)
        openCount = c.loose(.openCount)
    }
}

struct ReviewRoomData: Codable, Hashable, Sendable {
    var locked: String?
    var ownerName: String = ""
    var ownerHandle: String?
    var review: ReviewLink?
    var comments: [ReviewComment] = []
    /// owner: made the link · buyer: hired them for the linked order · guest: anyone else
    var role: String = ""
    /// what the player loads: the watermarked copy for viewers, the real clip for the owner
    var streamUrl: String?
    /// the clean file; only for the owner, or once it is released
    var downloadUrl: String?
    var order: ReviewRoomDataOrder?

    enum CodingKeys: String, CodingKey { case locked, ownerName, ownerHandle, review, comments, role, streamUrl, downloadUrl, order }
}

extension ReviewRoomData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        locked = c.loose(.locked)
        ownerName = c.loose(.ownerName) ?? ""
        ownerHandle = c.loose(.ownerHandle)
        review = c.loose(.review)
        comments = c.loose(.comments) ?? []
        role = c.loose(.role) ?? ""
        streamUrl = c.loose(.streamUrl)
        downloadUrl = c.loose(.downloadUrl)
        order = c.loose(.order)
    }
}

struct ReviewRoomDataOrder: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var title: String = ""
    var status: OrderStatus = ""
    var revisionsLeft: Double = 0

    enum CodingKeys: String, CodingKey { case id, title, status, revisionsLeft }
}

extension ReviewRoomDataOrder {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        title = c.loose(.title) ?? ""
        status = c.loose(.status) ?? ""
        revisionsLeft = c.loose(.revisionsLeft) ?? 0
    }
}

struct RevisePatch: Codable, Hashable, Sendable {
    var op: String = ""
    var why: String = ""
    /// What the model sends for update/global: one entry per changed field, values as text. (A flat object with ~30 optional keys made the model fill defaults everywhere, and with schema-ordered decoding it could not go back to `x`/`y` after writing `size`.) `normalizePatch` turns this into the flat fields below.
    var set: [RevisePatchSet]?
    /// filled by normalizePatch: the only fields an update/global may change
    var fields: [PatchField]?
    /// update/delete: explicit clip ids from the timeline
    var clipIds: [String]?
    /// update/delete: every clip of this kind (e.g. all captions)
    var targetRole: ReviseTargetRole?
    var text: String?
    var start: Double?
    var end: Double?
    var x: Double?
    var y: Double?
    var scale: Double?
    var rotation: Double?
    var opacity: Double?
    var size: Double?
    var sizeMul: Double?
    var color: String?
    var font: String?
    var weight: Double?
    var background: String?
    var strokeColor: String?
    var strokeWidth: Double?
    var highlightColor: String?
    var highlights: [String]?
    var preset: String?
    var animationIn: String?
    var animationOut: String?
    var volume: Double?
    var volumeMul: Double?
    var muted: Bool?
    var speed: Double?
    var emoji: String?
    var effect: String?
    var intensity: Double?
    var motion: String?
    var underline: Bool?
    var arc: Double?
    var frame: String?
    var add: PlanOp?
    var aspectRatio: AspectRatio?
    var filterPreset: String?

    enum CodingKeys: String, CodingKey { case op, why, set, fields, clipIds, targetRole, text, start, end, x, y, scale, rotation, opacity, size, sizeMul, color, font, weight, background, strokeColor, strokeWidth, highlightColor, highlights, preset, animationIn, animationOut, volume, volumeMul, muted, speed, emoji, effect, intensity, motion, underline, arc, frame, add, aspectRatio, filterPreset }
}

extension RevisePatch {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        op = c.loose(.op) ?? ""
        why = c.loose(.why) ?? ""
        set = c.loose(.set)
        fields = c.loose(.fields)
        clipIds = c.loose(.clipIds)
        targetRole = c.loose(.targetRole)
        text = c.loose(.text)
        start = c.loose(.start)
        end = c.loose(.end)
        x = c.loose(.x)
        y = c.loose(.y)
        scale = c.loose(.scale)
        rotation = c.loose(.rotation)
        opacity = c.loose(.opacity)
        size = c.loose(.size)
        sizeMul = c.loose(.sizeMul)
        color = c.loose(.color)
        font = c.loose(.font)
        weight = c.loose(.weight)
        background = c.loose(.background)
        strokeColor = c.loose(.strokeColor)
        strokeWidth = c.loose(.strokeWidth)
        highlightColor = c.loose(.highlightColor)
        highlights = c.loose(.highlights)
        preset = c.loose(.preset)
        animationIn = c.loose(.animationIn)
        animationOut = c.loose(.animationOut)
        volume = c.loose(.volume)
        volumeMul = c.loose(.volumeMul)
        muted = c.loose(.muted)
        speed = c.loose(.speed)
        emoji = c.loose(.emoji)
        effect = c.loose(.effect)
        intensity = c.loose(.intensity)
        motion = c.loose(.motion)
        underline = c.loose(.underline)
        arc = c.loose(.arc)
        frame = c.loose(.frame)
        add = c.loose(.add)
        aspectRatio = c.loose(.aspectRatio)
        filterPreset = c.loose(.filterPreset)
    }
}

struct RevisePatchSet: Codable, Hashable, Sendable {
    var field: PatchField = ""
    var value: String = ""

    enum CodingKeys: String, CodingKey { case field, value }
}

extension RevisePatchSet {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        field = c.loose(.field) ?? ""
        value = c.loose(.value) ?? ""
    }
}

struct ReviseResult: Codable, Hashable, Sendable {
    var action: String = ""
    var reply: String = ""
    var patches: [RevisePatch] = []

    enum CodingKeys: String, CodingKey { case action, reply, patches }
}

extension ReviseResult {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        action = c.loose(.action) ?? ""
        reply = c.loose(.reply) ?? ""
        patches = c.loose(.patches) ?? []
    }
}

struct SavedProject: Codable, Hashable, Sendable {
    var project: CloudProject = CloudProject()
    /// asset ids whose files are not kept here yet; empty when `keepFiles` is off
    var missing: [String] = []

    enum CodingKeys: String, CodingKey { case project, missing }
}

extension SavedProject {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        project = c.loose(.project) ?? CloudProject()
        missing = c.loose(.missing) ?? []
    }
}

struct SavedVideo: Codable, Hashable, Sendable {
    var video: CreatorVideo = CreatorVideo()
    /// Legacy servers may keep a video only. New servers reject snapshots over 3,500,000 UTF-8 bytes with 413.
    var projectSaved: Bool?

    enum CodingKeys: String, CodingKey { case video, projectSaved }
}

extension SavedVideo {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        video = c.loose(.video) ?? CreatorVideo()
        projectSaved = c.loose(.projectSaved)
    }
}

struct SaveProjectRequest: Codable, Hashable, Sendable {
    /// 0 for one that was never saved here, otherwise the version this device had
    var baseVersion: Double = 0
    var data: Project = Project()
    var device: String = ""
    var thumb: String?
    var keepFiles: Bool?
    /// made new for every save: sending the same save again changes nothing
    var saveId: String = ""

    enum CodingKeys: String, CodingKey { case baseVersion, data, device, thumb, keepFiles, saveId }
}

extension SaveProjectRequest {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        baseVersion = c.loose(.baseVersion) ?? 0
        data = c.loose(.data) ?? Project()
        device = c.loose(.device) ?? ""
        thumb = c.loose(.thumb)
        keepFiles = c.loose(.keepFiles)
        saveId = c.loose(.saveId) ?? ""
    }
}

struct ScriptComplianceFlag: Codable, Hashable, Sendable {
    var phrase: String = ""
    var risk: String = ""
    var reason: String = ""
    var safeAlternative: String = ""

    enum CodingKeys: String, CodingKey { case phrase, risk, reason, safeAlternative }
}

extension ScriptComplianceFlag {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        phrase = c.loose(.phrase) ?? ""
        risk = c.loose(.risk) ?? ""
        reason = c.loose(.reason) ?? ""
        safeAlternative = c.loose(.safeAlternative) ?? ""
    }
}

struct ScriptData: Codable, Hashable, Sendable {
    var product: String = ""
    var goal: String = ""
    var hooks: [ScriptHook] = []
    var lines: [ScriptLine] = []
    var directorTips: [String] = []
    var compliance: [ScriptComplianceFlag] = []
    var safeScore: Double = 0
    var generatedAt: String = ""

    enum CodingKeys: String, CodingKey { case product, goal, hooks, lines, directorTips, compliance, safeScore, generatedAt }
}

extension ScriptData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        product = c.loose(.product) ?? ""
        goal = c.loose(.goal) ?? ""
        hooks = c.loose(.hooks) ?? []
        lines = c.loose(.lines) ?? []
        directorTips = c.loose(.directorTips) ?? []
        compliance = c.loose(.compliance) ?? []
        safeScore = c.loose(.safeScore) ?? 0
        generatedAt = c.loose(.generatedAt) ?? ""
    }
}

struct ScriptHook: Codable, Hashable, Sendable {
    var label: String = ""
    var angle: String = ""
    var text: String = ""
    var visualTip: String = ""

    enum CodingKeys: String, CodingKey { case label, angle, text, visualTip }
}

extension ScriptHook {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.loose(.label) ?? ""
        angle = c.loose(.angle) ?? ""
        text = c.loose(.text) ?? ""
        visualTip = c.loose(.visualTip) ?? ""
    }
}

struct ScriptLine: Codable, Hashable, Sendable {
    var timeRange: String = ""
    var section: String = ""
    var spoken: String = ""
    var visual: String = ""
    var onScreenText: String?

    enum CodingKeys: String, CodingKey { case timeRange, section, spoken, visual, onScreenText }
}

extension ScriptLine {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        timeRange = c.loose(.timeRange) ?? ""
        section = c.loose(.section) ?? ""
        spoken = c.loose(.spoken) ?? ""
        visual = c.loose(.visual) ?? ""
        onScreenText = c.loose(.onScreenText)
    }
}

struct ServiceCard: Codable, Hashable, Sendable, Identifiable {
    var creator: ServiceCardCreator = ServiceCardCreator()
    var startingPrice: Double = 0
    /// the creator paid to be shown first; always labelled
    var boosted: Bool?
    var id: String = ""
    var creatorId: String = ""
    var title: String = ""
    var category: MarketCategory = ""
    var platforms: [SocialPlatform] = []
    var cover: String = ""
    var description: String = ""
    var packages: [ServicePackage] = []
    var faq: [ServiceCardFaq] = []
    var rating: Double = 0
    var reviewCount: Double = 0
    var orders: Double = 0
    var createdAt: String = ""
    /// draft: only its owner sees it · paused: hidden for now · published: listed
    var status: String = ""
    /// the Edity team took it down, whatever `status` says: only its owner still gets it (REMOVED_NOTES)
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case creator, startingPrice, boosted, id, creatorId, title, category, platforms, cover, description, packages, faq, rating, reviewCount, orders, createdAt, status, removedAt }
}

extension ServiceCard {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creator = c.loose(.creator) ?? ServiceCardCreator()
        startingPrice = c.loose(.startingPrice) ?? 0
        boosted = c.loose(.boosted)
        id = c.loose(.id) ?? ""
        creatorId = c.loose(.creatorId) ?? ""
        title = c.loose(.title) ?? ""
        category = c.loose(.category) ?? ""
        platforms = c.loose(.platforms) ?? []
        cover = c.loose(.cover) ?? ""
        description = c.loose(.description) ?? ""
        packages = c.loose(.packages) ?? []
        faq = c.loose(.faq) ?? []
        rating = c.loose(.rating) ?? 0
        reviewCount = c.loose(.reviewCount) ?? 0
        orders = c.loose(.orders) ?? 0
        createdAt = c.loose(.createdAt) ?? ""
        status = c.loose(.status) ?? ""
        removedAt = c.loose(.removedAt)
    }
}

struct ServiceCardCreator: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var handle: String = ""
    var name: String = ""
    var avatar: String?
    var platforms: [PlatformStat] = []
    /// median hours to first reply
    var responseHours: Double = 0
    var verified: Bool = false
    var level: CreatorLevel = ""
    /// seed data shown before real creators sign up
    var demo: Bool = false

    enum CodingKeys: String, CodingKey { case id, handle, name, avatar, platforms, responseHours, verified, level, demo }
}

extension ServiceCardCreator {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        handle = c.loose(.handle) ?? ""
        name = c.loose(.name) ?? ""
        avatar = c.loose(.avatar)
        platforms = c.loose(.platforms) ?? []
        responseHours = c.loose(.responseHours) ?? 0
        verified = c.loose(.verified) ?? false
        level = c.loose(.level) ?? ""
        demo = c.loose(.demo) ?? false
    }
}

struct ServiceCardFaq: Codable, Hashable, Sendable {
    var q: String = ""
    var a: String = ""

    enum CodingKeys: String, CodingKey { case q, a }
}

extension ServiceCardFaq {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        q = c.loose(.q) ?? ""
        a = c.loose(.a) ?? ""
    }
}

struct ServicePackage: Codable, Hashable, Sendable {
    var tier: PackageTier = ""
    var name: String = ""
    var description: String = ""
    var price: Double = 0
    var days: Double = 0
    var revisions: Double = 0
    var deliverables: [String] = []
    /// how long the brand may reuse the clip in ads, e.g. "30 วัน" or "ไม่รวม"
    var usageRights: String = ""

    enum CodingKeys: String, CodingKey { case tier, name, description, price, days, revisions, deliverables, usageRights }
}

extension ServicePackage {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tier = c.loose(.tier) ?? ""
        name = c.loose(.name) ?? ""
        description = c.loose(.description) ?? ""
        price = c.loose(.price) ?? 0
        days = c.loose(.days) ?? 0
        revisions = c.loose(.revisions) ?? 0
        deliverables = c.loose(.deliverables) ?? []
        usageRights = c.loose(.usageRights) ?? ""
    }
}

struct SmartBriefDraft: Codable, Hashable, Sendable {
    var title: String = ""
    var body: String = ""
    var deliverables: [String] = []
    var recommendedBudgetMin: Double = 0
    var recommendedBudgetMax: Double = 0
    var complianceWarnings: [String] = []
    var hookSuggestions: [String] = []
    var agreementText: String = ""

    enum CodingKeys: String, CodingKey { case title, body, deliverables, recommendedBudgetMin, recommendedBudgetMax, complianceWarnings, hookSuggestions, agreementText }
}

extension SmartBriefDraft {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = c.loose(.title) ?? ""
        body = c.loose(.body) ?? ""
        deliverables = c.loose(.deliverables) ?? []
        recommendedBudgetMin = c.loose(.recommendedBudgetMin) ?? 0
        recommendedBudgetMax = c.loose(.recommendedBudgetMax) ?? 0
        complianceWarnings = c.loose(.complianceWarnings) ?? []
        hookSuggestions = c.loose(.hookSuggestions) ?? []
        agreementText = c.loose(.agreementText) ?? ""
    }
}

struct Sound: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var kind: SoundKind = ""
    /// the name its author gave it
    var title: String = ""
    /// what the editor shows
    var label: String = ""
    var category: String = ""
    var tags: [String] = []
    /// seconds
    var duration: Double = 0
    var url: String = ""
    var licence: String = ""
    var author: String = ""
    var sourceName: String = ""
    var sourceUrl: String = ""

    enum CodingKeys: String, CodingKey { case id, kind, title, label, category, tags, duration, url, licence, author, sourceName, sourceUrl }
}

extension Sound {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        title = c.loose(.title) ?? ""
        label = c.loose(.label) ?? ""
        category = c.loose(.category) ?? ""
        tags = c.loose(.tags) ?? []
        duration = c.loose(.duration) ?? 0
        url = c.loose(.url) ?? ""
        licence = c.loose(.licence) ?? ""
        author = c.loose(.author) ?? ""
        sourceName = c.loose(.sourceName) ?? ""
        sourceUrl = c.loose(.sourceUrl) ?? ""
    }
}

struct SpokenLine: Codable, Hashable, Sendable {
    var from: Double = 0
    var to: Double = 0
    var text: String = ""

    enum CodingKeys: String, CodingKey { case from, to, text }
}

extension SpokenLine {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        from = c.loose(.from) ?? 0
        to = c.loose(.to) ?? 0
        text = c.loose(.text) ?? ""
    }
}

struct StyleDNA: Codable, Hashable, Sendable {
    /// every on-screen text / picture the reader saw, in time order (optional on styles saved before this existed)
    var observations: [StyleObservation]?
    var textRoles: [TextRoleStyle]?
    var illustrations: StyleIllustrations?
    /// what the creator will read back, plain Thai, no emoji
    var summary: String = ""
    var tone: String = ""
    var contentFormat: String = ""
    var stylePreset: StylePreset = ""
    var aspectRatio: AspectRatio = ""
    var pacing: StyleDNAPacing = StyleDNAPacing()
    var captions: StyleDNACaptions = StyleDNACaptions()
    var text: StyleDNAText = StyleDNAText()
    var overlays: StyleDNAOverlays = StyleDNAOverlays()
    var audio: StyleDNAAudio = StyleDNAAudio()
    var visual: StyleDNAVisual = StyleDNAVisual()
    var hook: String = ""
    var cta: String = ""
    var structure: [String] = []
    var avoid: [String] = []
    var plannerDirectives: [String] = []
    /// 0..1 — how sure the model is; low when the reference is short or unedited
    var confidence: Double = 0

    enum CodingKeys: String, CodingKey { case observations, textRoles, illustrations, summary, tone, contentFormat, stylePreset, aspectRatio, pacing, captions, text, overlays, audio, visual, hook, cta, structure, avoid, plannerDirectives, confidence }
}

extension StyleDNA {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        observations = c.loose(.observations)
        textRoles = c.loose(.textRoles)
        illustrations = c.loose(.illustrations)
        summary = c.loose(.summary) ?? ""
        tone = c.loose(.tone) ?? ""
        contentFormat = c.loose(.contentFormat) ?? ""
        stylePreset = c.loose(.stylePreset) ?? ""
        aspectRatio = c.loose(.aspectRatio) ?? ""
        pacing = c.loose(.pacing) ?? StyleDNAPacing()
        captions = c.loose(.captions) ?? StyleDNACaptions()
        text = c.loose(.text) ?? StyleDNAText()
        overlays = c.loose(.overlays) ?? StyleDNAOverlays()
        audio = c.loose(.audio) ?? StyleDNAAudio()
        visual = c.loose(.visual) ?? StyleDNAVisual()
        hook = c.loose(.hook) ?? ""
        cta = c.loose(.cta) ?? ""
        structure = c.loose(.structure) ?? []
        avoid = c.loose(.avoid) ?? []
        plannerDirectives = c.loose(.plannerDirectives) ?? []
        confidence = c.loose(.confidence) ?? 0
    }
}

struct StyleDNAAudio: Codable, Hashable, Sendable {
    var musicMode: String = ""
    var musicMood: String = ""
    var sfxIntensityPct: Double = 0
    var sfxTypes: [String] = []
    var voiceFirst: Bool = false

    enum CodingKeys: String, CodingKey { case musicMode, musicMood, sfxIntensityPct, sfxTypes, voiceFirst }
}

extension StyleDNAAudio {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        musicMode = c.loose(.musicMode) ?? ""
        musicMood = c.loose(.musicMood) ?? ""
        sfxIntensityPct = c.loose(.sfxIntensityPct) ?? 0
        sfxTypes = c.loose(.sfxTypes) ?? []
        voiceFirst = c.loose(.voiceFirst) ?? false
    }
}

struct StyleDNACaptions: Codable, Hashable, Sendable {
    var mode: String = ""
    var position: String = ""
    var maxWordsPerLine: Double = 0
    var emphasisStyle: String = ""

    enum CodingKeys: String, CodingKey { case mode, position, maxWordsPerLine, emphasisStyle }
}

extension StyleDNACaptions {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = c.loose(.mode) ?? ""
        position = c.loose(.position) ?? ""
        maxWordsPerLine = c.loose(.maxWordsPerLine) ?? 0
        emphasisStyle = c.loose(.emphasisStyle) ?? ""
    }
}

struct StyleDNAOverlays: Codable, Hashable, Sendable {
    var productHeaders: Bool = false
    var keywordPops: Bool = false
    var badges: Bool = false
    var priceTags: Bool = false
    var stickers: Bool = false

    enum CodingKeys: String, CodingKey { case productHeaders, keywordPops, badges, priceTags, stickers }
}

extension StyleDNAOverlays {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        productHeaders = c.loose(.productHeaders) ?? false
        keywordPops = c.loose(.keywordPops) ?? false
        badges = c.loose(.badges) ?? false
        priceTags = c.loose(.priceTags) ?? false
        stickers = c.loose(.stickers) ?? false
    }
}

struct StyleDNAPacing: Codable, Hashable, Sendable {
    var avgShotSeconds: Double = 0
    var cutStyle: String = ""
    var keepsPauses: Bool = false

    enum CodingKeys: String, CodingKey { case avgShotSeconds, cutStyle, keepsPauses }
}

extension StyleDNAPacing {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        avgShotSeconds = c.loose(.avgShotSeconds) ?? 0
        cutStyle = c.loose(.cutStyle) ?? ""
        keepsPauses = c.loose(.keepsPauses) ?? false
    }
}

struct StyleDNAText: Codable, Hashable, Sendable {
    var font: String = ""
    var primaryColor: String = ""
    var highlightColor: String = ""
    var strokeColor: String = ""
    var backgroundBox: Bool = false
    var animationIn: String = ""
    var headerStyle: String = ""
    var emojiUse: String = ""

    enum CodingKeys: String, CodingKey { case font, primaryColor, highlightColor, strokeColor, backgroundBox, animationIn, headerStyle, emojiUse }
}

extension StyleDNAText {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        font = c.loose(.font) ?? ""
        primaryColor = c.loose(.primaryColor) ?? ""
        highlightColor = c.loose(.highlightColor) ?? ""
        strokeColor = c.loose(.strokeColor) ?? ""
        backgroundBox = c.loose(.backgroundBox) ?? false
        animationIn = c.loose(.animationIn) ?? ""
        headerStyle = c.loose(.headerStyle) ?? ""
        emojiUse = c.loose(.emojiUse) ?? ""
    }
}

struct StyleDNAVisual: Codable, Hashable, Sendable {
    var zoomPunchIns: String = ""
    var transitions: [String] = []
    var filterPreset: String = ""
    var colorLook: String = ""

    enum CodingKeys: String, CodingKey { case zoomPunchIns, transitions, filterPreset, colorLook }
}

extension StyleDNAVisual {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        zoomPunchIns = c.loose(.zoomPunchIns) ?? ""
        transitions = c.loose(.transitions) ?? []
        filterPreset = c.loose(.filterPreset) ?? ""
        colorLook = c.loose(.colorLook) ?? ""
    }
}

struct StyleIllustrations: Codable, Hashable, Sendable {
    var used: Bool = false
    var look: ImageLook = ""
    var frame: ImageFrame = ""
    var subjects: [String] = []
    var placement: String = ""
    /// when pictures show up, e.g. "every time a scent note is named"
    var trigger: String = ""
    var perMinute: Double = 0
    var animationIn: String = ""
    var motion: String = ""
    var holdSeconds: Double = 0

    enum CodingKeys: String, CodingKey { case used, look, frame, subjects, placement, trigger, perMinute, animationIn, motion, holdSeconds }
}

extension StyleIllustrations {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        used = c.loose(.used) ?? false
        look = c.loose(.look) ?? ""
        frame = c.loose(.frame) ?? ""
        subjects = c.loose(.subjects) ?? []
        placement = c.loose(.placement) ?? ""
        trigger = c.loose(.trigger) ?? ""
        perMinute = c.loose(.perMinute) ?? 0
        animationIn = c.loose(.animationIn) ?? ""
        motion = c.loose(.motion) ?? ""
        holdSeconds = c.loose(.holdSeconds) ?? 0
    }
}

struct StyleObservation: Codable, Hashable, Sendable {
    var at: Double = 0
    var kind: String = ""
    var content: String = ""
    var role: String = ""
    var position: String = ""
    var entrance: String = ""
    var idle: String = ""
    var rotation: Double = 0
    var curved: Bool = false
    var underline: Bool = false
    var look: String = ""

    enum CodingKeys: String, CodingKey { case at, kind, content, role, position, entrance, idle, rotation, curved, underline, look }
}

extension StyleObservation {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        at = c.loose(.at) ?? 0
        kind = c.loose(.kind) ?? ""
        content = c.loose(.content) ?? ""
        role = c.loose(.role) ?? ""
        position = c.loose(.position) ?? ""
        entrance = c.loose(.entrance) ?? ""
        idle = c.loose(.idle) ?? ""
        rotation = c.loose(.rotation) ?? 0
        curved = c.loose(.curved) ?? false
        underline = c.loose(.underline) ?? false
        look = c.loose(.look) ?? ""
    }
}

struct StylePack: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var authorId: String = ""
    var authorName: String = ""
    var authorHandle: String = ""
    var title: String = ""
    var description: String = ""
    var category: String = ""
    /// 0 = free, else STYLE_PACK_PRICE
    var price: Double = 0
    /// only for people who have the pack
    var dna: StyleDNA?
    /// one line about the style, for the feed
    var summary: String?
    var sampleBefore: String?
    var sampleAfter: String?
    var sales: Double = 0
    var status: String = ""
    var createdAt: String = ""
    var owned: Bool?
    /// the Edity team took it down: its author and whoever has it already still get it
    var removedAt: String?

    enum CodingKeys: String, CodingKey { case id, authorId, authorName, authorHandle, title, description, category, price, dna, summary, sampleBefore, sampleAfter, sales, status, createdAt, owned, removedAt }
}

extension StylePack {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        authorId = c.loose(.authorId) ?? ""
        authorName = c.loose(.authorName) ?? ""
        authorHandle = c.loose(.authorHandle) ?? ""
        title = c.loose(.title) ?? ""
        description = c.loose(.description) ?? ""
        category = c.loose(.category) ?? ""
        price = c.loose(.price) ?? 0
        dna = c.loose(.dna)
        summary = c.loose(.summary)
        sampleBefore = c.loose(.sampleBefore)
        sampleAfter = c.loose(.sampleAfter)
        sales = c.loose(.sales) ?? 0
        status = c.loose(.status) ?? ""
        createdAt = c.loose(.createdAt) ?? ""
        owned = c.loose(.owned)
        removedAt = c.loose(.removedAt)
    }
}

struct StyleProfile: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    /// file name of the reference clip it came from
    var sourceName: String = ""
    var dna: StyleDNA = StyleDNA()
    var isDefault: Bool = false
    /// set when unlocked via AI Style Pack marketplace (exempt from Free 1-style limit)
    var packId: String?
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, name, sourceName, dna, isDefault, packId, createdAt }
}

extension StyleProfile {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        sourceName = c.loose(.sourceName) ?? ""
        dna = c.loose(.dna) ?? StyleDNA()
        isDefault = c.loose(.isDefault) ?? false
        packId = c.loose(.packId)
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct TemplateAuthor: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var handle: String = ""

    enum CodingKeys: String, CodingKey { case id, name, handle }
}

extension TemplateAuthor {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        handle = c.loose(.handle) ?? ""
    }
}

struct TemplateSfx: Codable, Hashable, Sendable, Identifiable {
    var slot: Double = 0
    var offset: Double = 0
    var id: String = ""

    enum CodingKeys: String, CodingKey { case slot, offset, id }
}

extension TemplateSfx {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slot = c.loose(.slot) ?? 0
        offset = c.loose(.offset) ?? 0
        id = c.loose(.id) ?? ""
    }
}

struct TemplateSlot: Codable, Hashable, Sendable {
    /// what to film for this slot, shown on the placeholder
    var label: String = ""
    var hint: String = ""
    var duration: Double = 0
    var transition: String = ""
    var motion: SlotMotion = ""

    enum CodingKeys: String, CodingKey { case label, hint, duration, transition, motion }
}

extension TemplateSlot {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = c.loose(.label) ?? ""
        hint = c.loose(.hint) ?? ""
        duration = c.loose(.duration) ?? 0
        transition = c.loose(.transition) ?? ""
        motion = c.loose(.motion) ?? ""
    }
}

struct TemplateSpec: Codable, Hashable, Sendable {
    var title: String = ""
    var description: String = ""
    var category: TemplateCategory = ""
    var tags: [String] = []
    var aspectRatio: AspectRatio = ""
    var mood: String = ""
    var music: String = ""
    var filterPreset: String = ""
    var slots: [TemplateSlot] = []
    var texts: [TemplateText] = []
    var sfx: [TemplateSfx] = []
    var stickers: [TemplateSticker] = []

    enum CodingKeys: String, CodingKey { case title, description, category, tags, aspectRatio, mood, music, filterPreset, slots, texts, sfx, stickers }
}

extension TemplateSpec {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = c.loose(.title) ?? ""
        description = c.loose(.description) ?? ""
        category = c.loose(.category) ?? ""
        tags = c.loose(.tags) ?? []
        aspectRatio = c.loose(.aspectRatio) ?? ""
        mood = c.loose(.mood) ?? ""
        music = c.loose(.music) ?? ""
        filterPreset = c.loose(.filterPreset) ?? ""
        slots = c.loose(.slots) ?? []
        texts = c.loose(.texts) ?? []
        sfx = c.loose(.sfx) ?? []
        stickers = c.loose(.stickers) ?? []
    }
}

struct TemplateSticker: Codable, Hashable, Sendable {
    var slot: Double = 0
    var offset: Double = 0
    var duration: Double = 0
    var emoji: String = ""
    var corner: StickerCorner = ""

    enum CodingKeys: String, CodingKey { case slot, offset, duration, emoji, corner }
}

extension TemplateSticker {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slot = c.loose(.slot) ?? 0
        offset = c.loose(.offset) ?? 0
        duration = c.loose(.duration) ?? 0
        emoji = c.loose(.emoji) ?? ""
        corner = c.loose(.corner) ?? ""
    }
}

struct TemplateText: Codable, Hashable, Sendable {
    var slot: Double = 0
    var offset: Double = 0
    var duration: Double = 0
    var text: String = ""
    var preset: String = ""
    var position: TextPosition = ""
    var animationIn: String = ""
    var highlights: [String] = []

    enum CodingKeys: String, CodingKey { case slot, offset, duration, text, preset, position, animationIn, highlights }
}

extension TemplateText {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slot = c.loose(.slot) ?? 0
        offset = c.loose(.offset) ?? 0
        duration = c.loose(.duration) ?? 0
        text = c.loose(.text) ?? ""
        preset = c.loose(.preset) ?? ""
        position = c.loose(.position) ?? ""
        animationIn = c.loose(.animationIn) ?? ""
        highlights = c.loose(.highlights) ?? []
    }
}

struct TextRoleStyle: Codable, Hashable, Sendable {
    var role: TextRole = ""
    /// closest editor preset
    var preset: String = ""
    var font: String = ""
    var color: String = ""
    var highlightColor: String = ""
    var strokeColor: String = ""
    /// "none" or #RRGGBB
    var background: String = ""
    var size: String = ""
    var position: String = ""
    /// typical tilt in degrees (absolute)
    var rotation: Double = 0
    /// tilt changes from one appearance to the next (left / right)
    var rotationVaries: Bool = false
    var animationIn: String = ""
    var animationOut: String = ""
    var motion: String = ""
    var underline: Bool = false
    var arc: Double = 0
    var letterSpacing: String = ""
    var example: String = ""

    enum CodingKeys: String, CodingKey { case role, preset, font, color, highlightColor, strokeColor, background, size, position, rotation, rotationVaries, animationIn, animationOut, motion, underline, arc, letterSpacing, example }
}

extension TextRoleStyle {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        role = c.loose(.role) ?? ""
        preset = c.loose(.preset) ?? ""
        font = c.loose(.font) ?? ""
        color = c.loose(.color) ?? ""
        highlightColor = c.loose(.highlightColor) ?? ""
        strokeColor = c.loose(.strokeColor) ?? ""
        background = c.loose(.background) ?? ""
        size = c.loose(.size) ?? ""
        position = c.loose(.position) ?? ""
        rotation = c.loose(.rotation) ?? 0
        rotationVaries = c.loose(.rotationVaries) ?? false
        animationIn = c.loose(.animationIn) ?? ""
        animationOut = c.loose(.animationOut) ?? ""
        motion = c.loose(.motion) ?? ""
        underline = c.loose(.underline) ?? false
        arc = c.loose(.arc) ?? 0
        letterSpacing = c.loose(.letterSpacing) ?? ""
        example = c.loose(.example) ?? ""
    }
}

struct TextStyle: Codable, Hashable, Sendable {
    var font: String = ""
    var size: Double = 0
    var weight: Double = 0
    var color: String = ""
    var strokeColor: String = ""
    var strokeWidth: Double = 0
    var background: String?
    var backgroundPadding: Double = 0
    var backgroundRadius: Double = 0
    var shadow: Bool = false
    var align: String = ""
    var lineHeight: Double = 0
    var maxWidth: Double = 0
    var highlightColor: String = ""
    var italic: Bool = false
    var letterSpacing: Double = 0
    /// optional scale multiplier for line 1 (e.g. 0.68 for Brand\n*Category*\nModel product header cards)
    var secondLineScale: Double?
    /// optional scale multiplier for line 2+ (e.g. 0.54 for 3-tier Thai KOL product cards: Brand / Category / Shade)
    var thirdLineScale: Double?
    /// a line under the last line, drawn in as the text arrives
    var underline: Bool?
    /// bend single-line text along an arc: degrees of arc, + arches up, - dips down (0 = straight)
    var arc: Double?

    enum CodingKeys: String, CodingKey { case font, size, weight, color, strokeColor, strokeWidth, background, backgroundPadding, backgroundRadius, shadow, align, lineHeight, maxWidth, highlightColor, italic, letterSpacing, secondLineScale, thirdLineScale, underline, arc }
}

extension TextStyle {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        font = c.loose(.font) ?? ""
        size = c.loose(.size) ?? 0
        weight = c.loose(.weight) ?? 0
        color = c.loose(.color) ?? ""
        strokeColor = c.loose(.strokeColor) ?? ""
        strokeWidth = c.loose(.strokeWidth) ?? 0
        background = c.loose(.background)
        backgroundPadding = c.loose(.backgroundPadding) ?? 0
        backgroundRadius = c.loose(.backgroundRadius) ?? 0
        shadow = c.loose(.shadow) ?? false
        align = c.loose(.align) ?? ""
        lineHeight = c.loose(.lineHeight) ?? 0
        maxWidth = c.loose(.maxWidth) ?? 0
        highlightColor = c.loose(.highlightColor) ?? ""
        italic = c.loose(.italic) ?? false
        letterSpacing = c.loose(.letterSpacing) ?? 0
        secondLineScale = c.loose(.secondLineScale)
        thirdLineScale = c.loose(.thirdLineScale)
        underline = c.loose(.underline)
        arc = c.loose(.arc)
    }
}

struct TierTypicalCredits: Codable, Hashable, Sendable {
    var clip: Double = 0
    var clipWithReference: Double = 0
    var revise: Double = 0
    var template: Double = 0

    enum CodingKeys: String, CodingKey { case clip, clipWithReference, revise, template }
}

extension TierTypicalCredits {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clip = c.loose(.clip) ?? 0
        clipWithReference = c.loose(.clipWithReference) ?? 0
        revise = c.loose(.revise) ?? 0
        template = c.loose(.template) ?? 0
    }
}

struct TierTypicalUsd: Codable, Hashable, Sendable {
    var clip: Double = 0
    var clipWithReference: Double = 0
    var revise: Double = 0
    var template: Double = 0

    enum CodingKeys: String, CodingKey { case clip, clipWithReference, revise, template }
}

extension TierTypicalUsd {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clip = c.loose(.clip) ?? 0
        clipWithReference = c.loose(.clipWithReference) ?? 0
        revise = c.loose(.revise) ?? 0
        template = c.loose(.template) ?? 0
    }
}

struct TimedText: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0
    var text: String = ""

    enum CodingKeys: String, CodingKey { case start, end, text }
}

extension TimedText {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
        text = c.loose(.text) ?? ""
    }
}

struct TimelineTrack: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var kind: TrackKind = ""
    var name: String = ""
    var muted: Bool = false
    var hidden: Bool = false
    var locked: Bool = false

    enum CodingKeys: String, CodingKey { case id, kind, name, muted, hidden, locked }
}

extension TimelineTrack {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        kind = c.loose(.kind) ?? ""
        name = c.loose(.name) ?? ""
        muted = c.loose(.muted) ?? false
        hidden = c.loose(.hidden) ?? false
        locked = c.loose(.locked) ?? false
    }
}

struct TimeSpan: Codable, Hashable, Sendable {
    var start: Double = 0
    var end: Double = 0

    enum CodingKeys: String, CodingKey { case start, end }
}

extension TimeSpan {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = c.loose(.start) ?? 0
        end = c.loose(.end) ?? 0
    }
}

struct UgcPackDef: Codable, Hashable, Sendable, Identifiable {
    var id: UgcPackId = ""
    var name: String = ""
    var clips: Double = 0
    var priceThb: Double = 0
    var perClipThb: Double = 0
    /// what the creator is offered per clip
    var creatorThb: Double = 0
    var adDays: Double = 0
    var editableHandoff: Bool = false
    var includes: [String] = []

    enum CodingKeys: String, CodingKey { case id, name, clips, priceThb, perClipThb, creatorThb, adDays, editableHandoff, includes }
}

extension UgcPackDef {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        clips = c.loose(.clips) ?? 0
        priceThb = c.loose(.priceThb) ?? 0
        perClipThb = c.loose(.perClipThb) ?? 0
        creatorThb = c.loose(.creatorThb) ?? 0
        adDays = c.loose(.adDays) ?? 0
        editableHandoff = c.loose(.editableHandoff) ?? false
        includes = c.loose(.includes) ?? []
    }
}

struct UgcPackOrder: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var employerUserId: String = ""
    var packId: UgcPackId = ""
    var clipsTotal: Double = 0
    var clipsUsed: Double = 0
    var priceThb: Double = 0
    var status: String = ""
    var campaignId: String?
    var createdAt: String = ""

    enum CodingKeys: String, CodingKey { case id, employerUserId, packId, clipsTotal, clipsUsed, priceThb, status, campaignId, createdAt }
}

extension UgcPackOrder {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        employerUserId = c.loose(.employerUserId) ?? ""
        packId = c.loose(.packId) ?? ""
        clipsTotal = c.loose(.clipsTotal) ?? 0
        clipsUsed = c.loose(.clipsUsed) ?? 0
        priceThb = c.loose(.priceThb) ?? 0
        status = c.loose(.status) ?? ""
        campaignId = c.loose(.campaignId)
        createdAt = c.loose(.createdAt) ?? ""
    }
}

struct UploadFinish: Codable, Hashable, Sendable {
    var url: String = ""
    var left: [UploadPart] = []

    enum CodingKeys: String, CodingKey { case url, left }
}

extension UploadFinish {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = c.loose(.url) ?? ""
        left = c.loose(.left) ?? []
    }
}

struct UploadPart: Codable, Hashable, Sendable {
    var n: Double = 0
    var url: String = ""

    enum CodingKeys: String, CodingKey { case n, url }
}

extension UploadPart {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        n = c.loose(.n) ?? 0
        url = c.loose(.url) ?? ""
    }
}

struct UploadParts: Codable, Hashable, Sendable {
    /// names this upload to POST /v1/uploads/finish, for a day
    var ticket: String = ""
    /// bytes in every part but the last
    var partSize: Double = 0
    var left: [UploadPart] = []

    enum CodingKeys: String, CodingKey { case ticket, partSize, left }
}

extension UploadParts {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ticket = c.loose(.ticket) ?? ""
        partSize = c.loose(.partSize) ?? 0
        left = c.loose(.left) ?? []
    }
}

struct UploadPut: Codable, Hashable, Sendable {
    var url: String = ""
    var headers: [String: String] = [:]

    enum CodingKeys: String, CodingKey { case url, headers }
}

extension UploadPut {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = c.loose(.url) ?? ""
        headers = c.loose(.headers) ?? [:]
    }
}

struct UploadStatus: Codable, Hashable, Sendable {
    var ready: Bool = false
    var maxBytes: Double = 0

    enum CodingKeys: String, CodingKey { case ready, maxBytes }
}

extension UploadStatus {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ready = c.loose(.ready) ?? false
        maxBytes = c.loose(.maxBytes) ?? 0
    }
}

struct UploadTarget: Codable, Hashable, Sendable {
    /// the file's address once it is there: this goes into the profile, the order, the project
    var url: String = ""
    /// one request for the whole file, sent as it is with the file as the body
    var put: UploadPut?
    /// a larger file: PUT each part of it to its own link, then ask POST /v1/uploads/finish
    var parts: UploadParts?

    enum CodingKeys: String, CodingKey { case url, put, parts }
}

extension UploadTarget {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = c.loose(.url) ?? ""
        put = c.loose(.put)
        parts = c.loose(.parts)
    }
}

struct User: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var email: String = ""
    var role: Role = ""
    /// creator profile id when role = creator
    var creatorId: String?
    var createdAt: String = ""
    /// a sample account from the seed data
    var demo: Bool = false
    var emailVerified: Bool = false
    /// profile picture (from Google, or uploaded)
    var image: String?
    var status: UserStatus = ""
    /// whole credits left for AI work; can be a little below 0 right after a run that used the last of them
    var credits: Double = 0
    /// Creator Hub plan in effect now (a paid plan past its end date reads as "free")
    var plan: PlanId = ""
    /// when the paid period ends
    var planUntil: String?
    /// may open the admin console (/admin). Set by hand in the database (users.is_admin)
    var isAdmin: Bool?
    /// unique Gamma-style referral code
    var referralCode: String?

    enum CodingKeys: String, CodingKey { case id, name, email, role, creatorId, createdAt, demo, emailVerified, image, status, credits, plan, planUntil, isAdmin, referralCode }
}

extension User {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        email = c.loose(.email) ?? ""
        role = c.loose(.role) ?? ""
        creatorId = c.loose(.creatorId)
        createdAt = c.loose(.createdAt) ?? ""
        demo = c.loose(.demo) ?? false
        emailVerified = c.loose(.emailVerified) ?? false
        image = c.loose(.image)
        status = c.loose(.status) ?? ""
        credits = c.loose(.credits) ?? 0
        plan = c.loose(.plan) ?? ""
        planUntil = c.loose(.planUntil)
        isAdmin = c.loose(.isAdmin)
        referralCode = c.loose(.referralCode)
    }
}

struct UserOverlay: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var duration: Double = 0
    var width: Double = 0
    var height: Double = 0
    /// one line a creator can read: what this clip shows (< 60 chars, no emoji)
    var description: String = ""
    /// concrete action/scenes visible in the clip (1-2 sentences)
    var shows: String = ""
    /// best highlight start inside the overlay clip (seconds)
    var bestStart: Double = 0
    /// best highlight end inside the overlay clip (seconds)
    var bestEnd: Double = 0
    var orientation: String = ""
    var suggestedPlacement: OverlayLayout = ""
    /// short Thai cue of when it could fit
    var suggestedMoment: String = ""
    /// optional placement/usage instruction typed by the user on upload (highest priority!)
    var userPrompt: String?

    enum CodingKeys: String, CodingKey { case id, name, duration, width, height, description, shows, bestStart, bestEnd, orientation, suggestedPlacement, suggestedMoment, userPrompt }
}

extension UserOverlay {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        duration = c.loose(.duration) ?? 0
        width = c.loose(.width) ?? 0
        height = c.loose(.height) ?? 0
        description = c.loose(.description) ?? ""
        shows = c.loose(.shows) ?? ""
        bestStart = c.loose(.bestStart) ?? 0
        bestEnd = c.loose(.bestEnd) ?? 0
        orientation = c.loose(.orientation) ?? ""
        suggestedPlacement = c.loose(.suggestedPlacement) ?? ""
        suggestedMoment = c.loose(.suggestedMoment) ?? ""
        userPrompt = c.loose(.userPrompt)
    }
}

struct UserPicture: Codable, Hashable, Sendable, Identifiable {
    var id: String = ""
    var name: String = ""
    var width: Double = 0
    var height: Double = 0
    /// one line a creator can read: what this picture is
    var description: String = ""
    /// what is in it, concretely
    var shows: String = ""
    /// words readable in the picture, "" when there are none
    var text: String = ""
    var kind: PictureKind = ""
    /// from the pixel size, not from the model
    var orientation: String = ""
    /// still clear at a fifth of the screen width (one plain subject, no small print)
    var readsSmall: Bool = false
    /// where the subject is inside the picture, 0-100 from the left / from the top (crops keep it in view)
    var focusX: Double = 0
    var focusY: Double = 0
    /// optional placement/usage instruction typed by the user on upload (highest priority!)
    var userPrompt: String?

    enum CodingKeys: String, CodingKey { case id, name, width, height, description, shows, text, kind, orientation, readsSmall, focusX, focusY, userPrompt }
}

extension UserPicture {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.loose(.id) ?? ""
        name = c.loose(.name) ?? ""
        width = c.loose(.width) ?? 0
        height = c.loose(.height) ?? 0
        description = c.loose(.description) ?? ""
        shows = c.loose(.shows) ?? ""
        text = c.loose(.text) ?? ""
        kind = c.loose(.kind) ?? ""
        orientation = c.loose(.orientation) ?? ""
        readsSmall = c.loose(.readsSmall) ?? false
        focusX = c.loose(.focusX) ?? 0
        focusY = c.loose(.focusY) ?? 0
        userPrompt = c.loose(.userPrompt)
    }
}

struct UserPreferences: Codable, Hashable, Sendable {
    var summaryForUser: String = ""
    var summaryForPlanner: String = ""
    var captionMode: String = ""
    /// Thai KOL visual text archetype chosen by user
    var textArchetype: String?
    /// text animation energy: minimal-clean, balanced-kol, or lively-kinetic
    var textEnergy: String?
    var sfxIntensityPct: Double = 0
    var sfxStyle: String = ""
    var textSfxSync: String = ""
    var musicMode: String = ""
    /// 0 = ปล่อยไหลธรรมชาติไม่ตัดเงียบ, 25 = ตัดเฉพาะเดดแอร์ยาว, 55 = กระชับกำลังดี, 85-100 = กระชับไวมาก (ห้ามตัดกลางประโยค)
    var pacingTightnessPct: Double?
    var pacingStyle: String = ""
    var keepFunnyMoments: Bool = false
    var directives: [String] = []
    /// illustrations: only when the user said yes (questions step) or the reference clip uses them
    var illustrations: IllustrationPrefs?

    enum CodingKeys: String, CodingKey { case summaryForUser, summaryForPlanner, captionMode, textArchetype, textEnergy, sfxIntensityPct, sfxStyle, textSfxSync, musicMode, pacingTightnessPct, pacingStyle, keepFunnyMoments, directives, illustrations }
}

extension UserPreferences {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        summaryForUser = c.loose(.summaryForUser) ?? ""
        summaryForPlanner = c.loose(.summaryForPlanner) ?? ""
        captionMode = c.loose(.captionMode) ?? ""
        textArchetype = c.loose(.textArchetype)
        textEnergy = c.loose(.textEnergy)
        sfxIntensityPct = c.loose(.sfxIntensityPct) ?? 0
        sfxStyle = c.loose(.sfxStyle) ?? ""
        textSfxSync = c.loose(.textSfxSync) ?? ""
        musicMode = c.loose(.musicMode) ?? ""
        pacingTightnessPct = c.loose(.pacingTightnessPct)
        pacingStyle = c.loose(.pacingStyle) ?? ""
        keepFunnyMoments = c.loose(.keepFunnyMoments) ?? false
        directives = c.loose(.directives) ?? []
        illustrations = c.loose(.illustrations)
    }
}

struct WaitingCounts: Codable, Hashable, Sendable {
    /// orders to work on as a creator
    var hub: Double = 0
    /// as an employer: the two below together
    var employer: Double = 0
    /// orders to pay, or a draft or post to check
    var employerOrders: Double = 0
    /// offers on open jobs with no answer yet
    var employerOffers: Double = 0
    /// open invites from employers
    var invites: Double = 0
    /// new messages from the media kit
    var inquiries: Double = 0
    /// what the Edity team told them and they have not read: GET /v1/me/notices
    var notices: Double = 0

    enum CodingKeys: String, CodingKey { case hub, employer, employerOrders, employerOffers, invites, inquiries, notices }
}

extension WaitingCounts {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hub = c.loose(.hub) ?? 0
        employer = c.loose(.employer) ?? 0
        employerOrders = c.loose(.employerOrders) ?? 0
        employerOffers = c.loose(.employerOffers) ?? 0
        invites = c.loose(.invites) ?? 0
        inquiries = c.loose(.inquiries) ?? 0
        notices = c.loose(.notices) ?? 0
    }
}

struct ZoomKey: Codable, Hashable, Sendable {
    var t: Double = 0
    var scale: Double = 0
    var x: Double = 0
    var y: Double = 0

    enum CodingKeys: String, CodingKey { case t, scale, x, y }
}

extension ZoomKey {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        t = c.loose(.t) ?? 0
        scale = c.loose(.scale) ?? 0
        x = c.loose(.x) ?? 0
        y = c.loose(.y) ?? 0
    }
}

