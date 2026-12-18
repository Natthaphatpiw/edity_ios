import SwiftUI

/// The view for every pushed screen. Each one lives in its feature folder under the name used here.
struct Destination: View {
    let route: Route
    var body: some View {
        switch route {
        case .tools: ToolsScreen()
        case .images: ImagesScreen()
        case .stylePacks: StylePacksScreen()
        case .myStyles: MyStylesScreen()
        case .templates(let category): TemplatesScreen(category: category)
        case .template(let id): TemplateScreen(id: id)
        case .templateNew: TemplateNewScreen()

        case .job(let id): JobScreen(id: id)
        case .jobNew: JobFormScreen(job: nil)
        case .jobEdit(let job): JobFormScreen(job: job)
        case .service(let id): ServiceScreen(id: id)
        case .creator(let id): CreatorScreen(id: id)
        case .mediaKit(let handle): MediaKitScreen(handle: handle)
        case .forBrands: ForBrandsScreen()
        case .forCreators: ForCreatorsScreen()
        case .order(let id): OrderScreen(id: id)
        case .deal(let token): DealScreen(token: token)
        case .review(let token): ReviewScreen(token: token)

        case .planner: HubGate { PlannerScreen() }
        case .plannerItem(let id): HubGate { PlannerItemScreen(id: id) }
        case .videos: HubGate { VideosScreen() }
        case .videosFor(let order): HubGate { VideosScreen(orderId: order) }
        case .videoLinks: HubGate { VideosScreen(links: true) }
        case .video(let id): HubGate { VideoScreen(id: id) }
        case .videoFor(let id, let order): HubGate { VideoScreen(id: id, orderId: order) }
        case .portfolio: HubGate { PortfolioScreen() }
        case .portfolioWith(let video): HubGate { PortfolioScreen(videoId: video) }
        case .channel: HubGate { ChannelScreen() }
        case .hubProfile: HubGate { HubProfileScreen() }
        case .services: HubGate { ServicesScreen() }
        case .serviceEdit(let id): HubGate { ServiceFormScreen(id: id) }
        case .deals: HubGate { DealsScreen() }
        case .kitSettings: HubGate { KitSettingsScreen() }
        case .kitBrands: HubGate { KitSettingsScreen(part: .brands) }
        case .finance: HubGate { FinanceScreen() }
        case .hubPlan: HubGate { HubPlanScreen() }

        case .employer: EmployerScreen()
        case .employerFind: EmployerFindScreen()
        case .employerMatch: MatchResultsScreen()
        case .employerSaved: EmployerSavedScreen()
        case .employerJobs: EmployerJobsScreen()
        case .campaigns: CampaignsScreen()
        case .campaign(let id): CampaignScreen(id: id)
        case .campaignNew(let pack): CampaignFormScreen(pack: pack)
        case .campaignEdit(let id): CampaignFormScreen(id: id)
        case .packs: PacksScreen()
        case .employerOrders: EmployerOrdersScreen()
        case .employerPlan: EmployerPlanScreen()
        case .employerProfile: EmployerProfileScreen()

        case .credits: CreditsScreen()
        case .memory: MemoryScreen()
        case .myTemplates: MyTemplatesScreen()
        case .settings: SettingsScreen()
        case .accountName: NameScreen()
        case .accountEmail: EmailScreen()
        case .accountPassword: PasswordScreen()
        case .accountDevices: DevicesScreen()
        case .accountLinks: LinksScreen()
        case .accountBlocked: BlockedScreen()
        case .accountDelete: DeleteAccountScreen()
        case .terms: TermsScreen()
        case .privacy: PrivacyScreen()
        case .support: SupportScreen()
        #if DEBUG
        case .gallery: GalleryScreen()
        #endif
        }
    }
}

struct CoverView: View {
    let cover: Cover
    var body: some View {
        switch cover {
        case .editor(let start): EditorScreen(start: start)
        case .studio(let start): StudioFlow(start: start)
        }
    }
}

struct SheetView: View {
    let sheet: Sheet
    var body: some View {
        switch sheet {
        case .signIn: SignInSheet()
        case .waiting: WaitingSheet()
        case .topUp: TopUpSheet()
        case .checkout(let kind, let itemId): CheckoutSheet(kind: kind, itemId: itemId)
        }
    }
}
