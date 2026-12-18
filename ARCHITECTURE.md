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
| `Core` | API, sign-in, keychain, session, config, waiting counts, formats, loader, upload, media files |
| `Core/Sync` | the editor projects on this phone and in the account (below) |
| `Core/Generated` | models and Thai labels written by `npx tsx scripts/build-app-models.mjs` in the web repo. Never edit |
| `Design` | colours, type, icons, cards, controls, screens. The only place with hex values, font names and corner sizes |
| `Features/<area>` | one small file per screen or piece |
| `Features/Safety` | report and block: `SafetyMenu` (the dots), the two sheets, the blocked list. Use these on anything another person wrote; with `page:` the same menu shares it. `Removed.swift`: what an admin took down reaches only its owner, with `RemovedNote` or `RemovedTag` beside it. Ask `.removed`, not `status`. `Notices` tells that owner on top of both workspaces until they say they read it |
| `Features/Shared` | pieces more than one area uses: pickers, form cards, `Photos`, sharing, text checks |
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
- **Lists** come in pages: `@State private var list = Pages<Paged<JobPost>>("/v1/market/jobs", ["q": q])`, shown with the same `Load`, `HowMany(list.total, "ประกาศ")` above and `MoreRows(list)` under the rows. `MoreRows` reads on by itself as the end comes near; `taps: true` puts a button there instead, for a list with other things below it, and `across: true` is for a strip that scrolls sideways. Count and filter with what the server sends (`total`, `counts`, `waiting`, a query), never by looking through `items`: they are only the rows that were read. `list.ask(query)` changes the question, `change { }` edits rows on the spot, `all()` reads every row for a file or a menu, and `everyRow(path)` does it without a list on the screen. A conversation reads backwards: `ChatLog`.
- **After a change** that moves money, credits or a waiting count: `Session.shared.refresh()`, `Waiting.shared.load(force: true)`.
- **Numbers and dates:** `Fmt`. Labels: `Labels.<list>[key]`, `Labels.<list>.items` in the website's order.
- **Pictures:** `Picture(address)`. People: `Avatar`. Files: `.mediaPicker`, `MediaFile`, `Upload.file`.
- **Pictures of a post:** `Photos(list)` lays out one to four and opens them in full. Check the words of an ad with `ComplianceHints` right under its field.
- **Length of a text:** `text.length` and `text.cut(n)` count as the server does (UTF-16). Never `count` against a limit of the server: Thai vowels and tone marks are units there and not characters here, and the end of the text would be cut off without a word.
- **Sharing a page:** `ShareRound(path, title)` in the bar, or `page:` of `SafetyMenu` where the bar has no room. Pages only people with a right to them can open are never shared.
- **Words on the way:** `Toast.show("บันทึกแล้ว")`.
- **Surfaces:** `Card` on the ground, never a card in a card; `Rows` + `Row` for lists inside one card; `plate()` for a quiet block in a card; `Note`, `Tag`, `EmptyNote`, `Trouble`, `RowSkeleton`/`Bone`.
- **Sheets:** `Panel("หัวข้อ") { … }` inside `.sheet`; for long forms a `Screen(…, closes: true)` in a `NavigationStack`.
- **Deleting:** what is easy to bring back goes at once with `Undo.shared.offer("ลบ “…” แล้ว") { put back } send: { delete }`, and the screen gets `.settlesUndo()`. Work or a file that cannot come back gets an `AskPanel` that names the thing and the consequence, with a `HoldButton`. Anything with money or another person in it keeps its question.
- Selling flags: `AppConfig.shared.payments`, `.digitalSales`.

## Answers to a finger

One piece each, so the whole app reacts alike. They stand still or only fade when `Motion.less` says so, and each gesture has a button or a menu line that does the same.

| Piece | What it does |
|---|---|
| `.sinks(pressed)` | the press itself; every pill, row and tile has it already |
| `ActionButton(ticks: true)` | a tick on the button for a second, where the screen stays |
| `SavingSwitch` | moves at once, says "บันทึกแล้ว", goes back with the reason when the server says no |
| `CopyButton`, `CopyIcon`, `Copier` | say "คัดลอกแล้ว" on the spot |
| `HoldButton` | the ring of 900 ms. A quick tap must never reach the work: read the notes in the file before changing it |
| `Undo` | the line with "เลิกทำ" for five seconds; the real delete goes out after it, or when the screen is left. `await settle()` sends it at once and waits for the answer: before the same thing is written again, or the page is read again |
| `.swipes([SwipeAction])` | buttons behind a row, one row open at a time |
| `StepInput` | a small count between minus and plus; money is typed |
| `PasswordMeter` | advice under a new password, the website's own count |
| `Count` | a waiting number; it jumps only when it goes up |
| `WalkingMascot` | น้อง Edity on a card; `WalkPlan` holds where it goes |

## Wide windows

There is one question, `Router.shared.wide`: is the WINDOW 840 or wider (`Metrics.twoColumns`). `RootView` measures it. Never ask for the device, the idiom or the orientation. Below 840 nothing differs from the phone. Crossing it while the app is open keeps the tab, its pages, the place on the page, an open sheet and what is typed, so no view may be thrown away for another one when `wide` changes.

| Piece | What it does |
|---|---|
| `TabBar(upright:)` | the same tabs at the left edge. The root gets `Metrics.rail` as safe area there, and `TabBarRoom` takes nothing at the bottom |
| `Screen(…, wide: true)`, `TabScreen(…, wide: true)` | a page up to `Metrics.page`, for lists in columns. Every other page keeps the reading column of 640 |
| `.reading()` | a part of such a page that keeps the reading column: a switch, a form, a feed, an empty list |
| `CardGrid`, `TileGrid` | the number of columns comes from the room left and the smallest card at the reader's text size |
| `.fillsRow()` | the part of a card that grows when its neighbour is higher, so the edges of a row line up |
| `KeepsPlace` | in both kinds of screen: the card at the top stays at the top when one column becomes three |
| `HomeDesk`, `HomePair` | the home screen in two columns |
| `ChatPanes`, `RoomMove` | the list of chats and the open room side by side. `Router.paired` says that they are drawn so; it follows `wide` a moment later when a sheet, a clip or writing in the room must end first. Unsent words and the line at the top go along |

A tile in a row has no swipe; its menu has the same commands.

In a window that does not fill the screen, iPadOS lays its three buttons over the top left corner. A new bar with something at its left takes `.clearOfWindowButtons()`; `Screen` and `TabScreen` have it.

All models are forgiving: an unknown value stays as text (`LooseText`), a missing field gets its empty value. Compare with the static members (`order.status == .review`).

`edity://gallery` opens every shared piece on one screen in a debug build; any web address works the same way (`edity://orders/ord_1`).

## Editor projects and the account

The rules are in the website's `docs/EDITOR_FORMAT.md`, 7.7, and are the same in the Android app. `Projects` is the list and the files on this phone, one shelf per account and one for a guest. `ProjectSync` compares it with `/v1/projects` in rounds: after signing in, when the app comes to the front, when the list is opened, and shortly after a save. `ProjectAccount` holds the calls, and the tests put an account of their own in its place.

- Nothing is merged. The newer version replaces one nobody touched; work made on an older version is kept beside it as a copy that says in its name why it is one (`Project.named`).
- Every call names the account the projects belong to (`X-Edity-Account`), because the person may change while a round is on its way. A new call in `ProjectAccount` needs it too. Uploads for a project name it as well, and the round stops when the answer is that another account is signed in.
- The editor writes straight to the stored file. Before an answer replaces or removes a project, the sync asks whether it changed here or is open; a finished AI cut asks the same.
- What a newer Edity wrote and this app does not know lies in `Unread` and goes back where it was with every save.
- Footage goes up and down only for a project with `keepFiles`, in pieces, on Wi-Fi unless the person allows mobile data. `ProjectStanding` has the words for how far a project has come.

## AI edits outlive the app

`Cut` and `EditorChat` write each request down as a `HeldCut` beside the account's projects: one for the studio, one per project. Opening the app or the project goes on with it. Every AI call names its step (MOBILE_API 5.5), and the server does and charges a step of a run once, so going on means asking the same steps again under the same run id. Two rules keep it from charging twice: a new request always gets a new `AIRun`, and whatever a step returned is put in `CutWork.Kept` before the next one starts. `HeldState` holds the wording for every place that shows it.

A cut that comes back while its project is open never replaces what the person did meanwhile. It waits until a finger or the typing rests, is built on what was changed by hand since the request, and goes in as one step that can be undone. If footage of it was taken out, or the project never stands still, the cut becomes a project of its own.

The smaller tools (a picture, a template, the openings of a clip) use `HeldTool`: one request at a time, kept as a small file in the account's `drafts/…/tools` folder (`ToolShelf`) and asked again under its run when the tool opens. What came back but was not used yet (a drawn-up template, picked openings, filmed takes) lies in the same folder. `ToolStopped`, `ToolWorking` and `MayClose` are the views for it. What was heard in a clip is kept under the clip's own run, so it is paid for once whoever needs it.

## Servers

A debug build talks to `localhost:8787` (API), `localhost:3000` (sign-in) and `localhost:8798` (files) on this Mac; a release build to the live ones. See `Core/Hosts.swift`.

### Mobile login and remote notifications

`GoogleSignIn.browserLogin` uses the web client through ASWebAuthenticationSession when there is no native client ID. A one-time code is bound to a verifier and exchanged on the auth origin. Provider secrets stay on that server. Apple is gated by `features.apple`. Enable Sign in with Apple only on a provisioned team with the corresponding entitlement.

Remote notifications go directly through APNs. `Edity-Push.entitlements` is a development template for the provisioned target. Keep unsigned builds independent. When ready, enable Push Notifications under Signing & Capabilities and merge the entitlement with the target's existing ones. Check the signed build's `aps-environment` against the API environment. APNs keys belong only on the backend. Account settings request permission when the user opts in. `NoticeTaps` also handles the planner's local requests, which do not require APNs. Test foreground, background, cold start, device rotation, permissions and logout on a signed device.
