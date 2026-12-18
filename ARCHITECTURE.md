# Edity for iPhone

Follow the [Edity UX/UI plan](https://github.com/Natthaphatpiw/edity/blob/feat/redesign-float/docs/UX_UI_Phone_plan.md) in the web repository for Phase 1 results, the feature audit checklist, sign-in and push setup, and the shared progress log.

SwiftUI, iOS 18 and up, no third-party code. What the app must do and how it must look is decided elsewhere; read these first:

| Read | For |
|---|---|
| `../etidy/docs/APPS.md` | the plan: places, screens, editor, hosts, selling flags, writing rules |
| `../etidy/DESIGN.md` | look and words |
| `../edity_backend/docs/MOBILE_API.md` | every call; the AI cut; types |
| `../etidy/docs/EDITOR_FORMAT.md` | the project file, drawing, sound, export |
| `../etidy/src/` | the web page that does the same job: wording, order, states |

## Folders

| Folder | Holds |
|---|---|
| `App` | entry, `RootView`, tab bar, `Router`, `Route` (every pushed screen, cover and sheet), `Destination` (which view draws which route) |
| `Core` | API, sign-in, keychain, session, config, waiting counts, formats, loader, upload, media files, projects on the device |
| `Core/Generated` | models and Thai labels written by `npx tsx scripts/build-app-models.mjs` in the web repo. Never edit |
| `Design` | colours, type, icons, cards, controls, screens. The only place with hex values, font names and corner sizes |
| `Features/<area>` | one small file per screen or piece |
| `Features/Safety` | report and block: `SafetyMenu` (the dots), the two sheets, the blocked list. Use these on anything another person wrote. `Removed.swift`: what an admin took down reaches only its owner, with `RemovedNote` or `RemovedTag` beside it. Ask `.removed`, not `status` |
| `Editor` | the video editor |

The Xcode project takes every file in `Edity/` by itself: adding a file needs no project change. File names must be unique in the whole app.

`./build.sh <build folder>` compiles and prints only errors.

## How a screen is written

```swift
struct FinanceScreen: View {
    @State private var data = Loader<FinanceData> { try await API.get("/v1/hub/finance") }
    var body: some View {
        Screen("การเงินและภาษี", refresh: { await data.load() }) {
            Load(data) { d in
                Card(.sky) { Pair("สุทธิเดือนนี้", Fmt.baht(d.net), strong: true) }
                Card { CardHead("ช่องทางรับเงิน"); … }
            }
        } trailing: { RoundButton("plus", "เพิ่มรายการ", ink: true) { … } } bottom: { ActionButton("บันทึก") { try await … } }
    }
}
```

- **Moving:** `Router.shared.go(.order(id))`, `.go(to: .chats)`, `.cover = .editor(.project(id: …))`, `.sheet = .checkout(.order, itemId: …)`, `.open(path: "/orders/…")` for addresses in server text. New screens go into `Route` and `Destination`.
- **Accounts:** `Session.shared.user`; `Router.shared.needAccount { … }` asks a guest to sign in and goes on afterwards. A 401 signs out by itself.
- **Calls:** `API.get/send/tell`. Errors already carry a Thai sentence: `Problem.show(error)` shows it, or opens sign-in or the top-up sheet. `ActionButton` does both for its own work.
- **Lists** come in pages: `@State private var list = Pages<Paged<JobPost>>("/v1/market/jobs", ["q": q])`, shown with the same `Load`, `HowMany(list.total, "ประกาศ")` above and `MoreRows(list)` under the rows. `MoreRows` reads on by itself as the end comes near; `taps: true` puts a button there instead, for a list with other things below it, and `across: true` is for a strip that scrolls sideways. Count and filter with what the server sends (`total`, `counts`, `waiting`, a query), never by looking through `items`: they are only the rows that were read. `list.ask(query)` changes the question, `change { }` edits rows on the spot, `all()` reads every row for a file or a menu. A conversation reads backwards: `ChatLog`.
- **After a change** that moves money, credits or a waiting count: `Session.shared.refresh()`, `Waiting.shared.load(force: true)`.
- **Numbers and dates:** `Fmt`. Labels: `Labels.<list>[key]`, `Labels.<list>.items` in the website's order.
- **Pictures:** `Picture(address)`. People: `Avatar`. Files: `.mediaPicker`, `MediaFile`, `Upload.file`.
- **Words on the way:** `Toast.show("บันทึกแล้ว")`.
- **Surfaces:** `Card` on the ground, never a card in a card; `Rows` + `Row` for lists inside one card; `plate()` for a quiet block in a card; `Note`, `Tag`, `EmptyNote`, `Trouble`, `RowSkeleton`/`Bone`.
- **Sheets:** `Panel("หัวข้อ") { … }` inside `.sheet`; for long forms a `Screen(…, closes: true)` in a `NavigationStack`.
- **Deleting:** `.confirmationDialog` or a `Panel` that names the thing and the consequence, button `.deleteLarge`.
- Selling flags: `AppConfig.shared.payments`, `.digitalSales`.

All models are forgiving: an unknown value stays as text (`LooseText`), a missing field gets its empty value. Compare with the static members (`order.status == .review`).

`edity://gallery` opens every shared piece on one screen in a debug build; any web address works the same way (`edity://orders/ord_1`).

## AI edits outlive the app

`Cut` and `EditorChat` write each request down as a `HeldCut` beside the account's projects: one for the studio, one per project. Opening the app or the project goes on with it. Every AI call names its step (MOBILE_API 5.5), and the server does and charges a step of a run once, so going on means asking the same steps again under the same run id. Two rules keep it from charging twice: a new request always gets a new `AIRun`, and whatever a step returned is put in `CutWork.Kept` before the next one starts. `HeldState` holds the wording for every place that shows it.

The smaller tools (a picture, a template, the openings of a clip) use `HeldTool`: one request at a time, kept as a small file in the account's `drafts/…/tools` folder (`ToolShelf`) and asked again under its run when the tool opens. What came back but was not used yet (a drawn-up template, picked openings, filmed takes) lies in the same folder. `ToolStopped`, `ToolWorking` and `MayClose` are the views for it. What was heard in a clip is kept under the clip's own run, so it is paid for once whoever needs it.

## Servers

A debug build talks to `localhost:8787` (API), `localhost:3000` (sign-in) and `localhost:8798` (files) on this Mac; a release build to the live ones. See `Core/Hosts.swift`.

### Mobile login and remote notifications

`GoogleSignIn.browserLogin` uses the web client through ASWebAuthenticationSession when there is no native client ID. A one-time code is bound to a verifier and exchanged on the auth origin. Provider secrets stay on that server. Apple is gated by `features.apple`. Enable Sign in with Apple only on a provisioned team with the corresponding entitlement.

Remote notifications go directly through APNs. `Edity-Push.entitlements` is a development template for the provisioned target. Keep unsigned builds independent. When ready, enable Push Notifications under Signing & Capabilities and merge the entitlement with the target's existing ones. Check the signed build's `aps-environment` against the API environment. APNs keys belong only on the backend. Account settings request permission when the user opts in. `NoticeTaps` also handles the planner's local requests, which do not require APNs. Test foreground, background, cold start, device rotation, permissions and logout on a signed device.
