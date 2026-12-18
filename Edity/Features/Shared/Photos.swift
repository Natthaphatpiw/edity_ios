import SwiftUI

/// A picture of a post: one the server keeps, or one just picked that is still on its way there.
struct PostPhoto: Identifiable {
    let id: String
    var address: String?
    var picked: UIImage?
    init(address: String) { id = address; self.address = address }
    init(id: String, address: String? = nil, picked: UIImage?) { self.id = id; self.address = address; self.picked = picked }
}

/// The pictures of a post the way people know them from a feed: one in full, two side by side, one large with two small,
/// or two by two. A tap opens them over the whole screen.
struct Photos: View {
    let photos: [PostPhoto]
    /// what they are pictures of, for a screen reader
    let name: String
    @State private var open: Place?
    private struct Place: Identifiable { let id: Int }
    init(_ photos: [PostPhoto], of name: String) { self.photos = photos; self.name = name }
    init(_ addresses: [String], of name: String) { self.init(addresses.map(PostPhoto.init(address:)), of: name) }

    var body: some View {
        if !photos.isEmpty {
            Group {
                switch photos.count {
                case 1: OnePhoto(photo: photos[0]) { shot(0) }
                case 2: pair(0)
                case 3: HStack(spacing: 4) { shot(0); VStack(spacing: 4) { shot(1); shot(2) } }.aspectRatio(4 / 3, contentMode: .fit)
                default: VStack(spacing: 4) { pair(0); pair(2) }
                }
            }
            .frame(maxWidth: .infinity).clipShape(.rect(cornerRadius: Metrics.innerRadius, style: .continuous))
            .fullScreenCover(item: $open) { PhotoViewer(photos: photos, name: name, at: $0.id) }
        }
    }

    private func pair(_ i: Int) -> some View { HStack(spacing: 4) { ForEach(i..<i + 2, id: \.self) { shot($0).aspectRatio(1, contentMode: .fit) } } }
    private func shot(_ i: Int) -> some View {
        Button { open = Place(id: i) } label: { PhotoFace(photo: photos[i]).background(.n100).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("เปิดรูปที่ \(i + 1) จาก \(photos.count) ของ \(name)")
    }
}

/// fills its frame, or fits into it
struct PhotoFace: View {
    let photo: PostPhoto
    var fit = ContentMode.fill
    var body: some View {
        if let i = photo.picked { Color.clear.overlay { Image(uiImage: i).resizable().aspectRatio(contentMode: fit) }.clipped() } else { Picture(photo.address, fit: fit) }
    }
}

/// one picture in its own shape, as far as it is not much taller or wider than a feed has room for
private struct OnePhoto<Face: View>: View {
    let photo: PostPhoto
    @ViewBuilder let face: Face
    @State private var shape: CGFloat
    init(photo: PostPhoto, @ViewBuilder face: () -> Face) {
        self.photo = photo; self.face = face()
        _shape = State(initialValue: Self.shape(of: photo.picked ?? photo.address.flatMap { Pictures.shared.ready($0) }))
    }
    private static func shape(of i: UIImage?) -> CGFloat { i.map { $0.size.height > 0 ? min(2, max(0.8, $0.size.width / $0.size.height)) : 4 / 3 } ?? 4 / 3 }
    var body: some View {
        face.aspectRatio(shape, contentMode: .fit)
            .task(id: photo.id) { if photo.picked == nil, let a = photo.address { shape = Self.shape(of: await Pictures.shared.load(a)) } }
    }
}

/// The pictures one at a time on black: a swipe or the two buttons go on, two fingers look closer.
private struct PhotoViewer: View {
    let photos: [PostPhoto]
    let name: String
    @State var at: Int
    @GestureState private var pinch = Pinch()
    @Environment(\.dismiss) private var dismiss
    private struct Pinch { var size: CGFloat = 1; var from = UnitPoint.center }

    var body: some View {
        ZStack {
            Color.ink.ignoresSafeArea()
            TabView(selection: $at) {
                ForEach(photos.indices, id: \.self) { i in
                    PhotoFace(photo: photos[i], fit: .fit).scaleEffect(pinch.size, anchor: pinch.from)
                        .gesture(MagnifyGesture().updating($pinch) { v, p, _ in p = Pinch(size: max(1, v.magnification), from: v.startAnchor) })
                        .accessibilityElement().accessibilityAddTraits(.isImage).accessibilityLabel("รูปที่ \(i + 1) ของ \(name)").tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never)).animation(.move, value: pinch.size == 1)
            .padding(.vertical, 64)
        }
        .overlay(alignment: .topTrailing) { button("xmark", "ปิดรูป") { dismiss() }.padding(.horizontal, Metrics.gutter).padding(.top, 8) }
        .overlay(alignment: .bottom) {
            if photos.count > 1 {
                HStack(spacing: 16) {
                    button("chevron.left", "รูปก่อนหน้า") { step(-1) }
                    Text("\(at + 1) จาก \(photos.count)").font(.app(.small)).monospacedDigit().foregroundStyle(.white).frame(minWidth: 64)
                    button("chevron.right", "รูปถัดไป") { step(1) }
                }
                .padding(.bottom, 8)
            }
        }
        .dynamicTypeSize(...Metrics.barType)
        .statusBarHidden()
        .accessibilityAction(.escape) { dismiss() }
    }

    private func step(_ by: Int) { withAnimation(Motion.less ? nil : .move) { at = (at + by + photos.count) % photos.count } }
    private func button(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).frame(width: 48, height: 48).background(.white.opacity(0.16), in: .circle).contentShape(.circle) }.buttonStyle(Press()).accessibilityLabel(label)
    }
}
