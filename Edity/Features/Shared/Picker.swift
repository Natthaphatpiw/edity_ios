import PhotosUI
import SwiftUI

extension View {
    /// Photos first, Files as the second door. Picked files are copied into the app before `done` runs.
    ///
    ///     .mediaPicker($picking, kinds: [.video], limit: 6) { files in … }
    func mediaPicker(_ shown: Binding<Bool>, kinds: Set<MediaFile.Kind> = [.video], limit: Int = 1, fromFiles: Bool = false, done: @escaping @MainActor ([MediaFile]) -> Void) -> some View {
        modifier(MediaPicker(shown: shown, kinds: kinds, limit: limit, fromFiles: fromFiles, done: done))
    }
}

private struct MediaPicker: ViewModifier {
    @Binding var shown: Bool
    let kinds: Set<MediaFile.Kind>
    let limit: Int
    let fromFiles: Bool
    let done: @MainActor ([MediaFile]) -> Void
    @State private var items: [PhotosPickerItem] = []
    @State private var copying = false

    func body(content: Content) -> some View {
        content
            .photosPicker(isPresented: fromFiles ? .constant(false) : $shown, selection: $items, maxSelectionCount: limit, selectionBehavior: limit > 1 ? .ordered : .default, matching: filter, preferredItemEncoding: .current)
            .fileImporter(isPresented: fromFiles ? $shown : .constant(false), allowedContentTypes: types, allowsMultipleSelection: limit > 1) { r in
                if case .success(let urls) = r { take(urls.prefix(limit).map { u in { try await MediaFile.take(u) } }) }
            }
            .onChange(of: items) { _, now in
                guard !now.isEmpty else { return }
                items = []
                take(now.map { i in {
                    guard let p = try await i.loadTransferable(type: Picked.self) else { throw APIError(status: 400, message: "อ่านไฟล์ที่เลือกไม่ได้ ลองเลือกใหม่") }
                    return try await MediaFile.take(p.url, name: p.name, move: true)
                } })
            }
            .overlay { if copying { ProgressView("กำลังนำเข้า").font(.app(.small, .medium)).padding(24).background(.white, in: .rect(cornerRadius: 24, style: .continuous)).lift() } }
    }

    private var filter: PHPickerFilter { kinds == [.video] ? .videos : kinds == [.image] ? .images : .any(of: [.videos, .images]) }
    private var types: [UTType] { kinds.flatMap { k -> [UTType] in switch k { case .video: [.movie, .video]; case .image: [.image]; case .audio: [.audio] } } }

    private func take(_ jobs: [@MainActor () async throws -> MediaFile]) {
        copying = true
        Task {
            var files: [MediaFile] = []
            for j in jobs { do { files.append(try await j()) } catch { Problem.show(error) } }
            copying = false
            if !files.isEmpty { done(files) }
        }
    }
}

/// a file handed over by the photo library, kept under its own name
private struct Picked: Transferable {
    let url: URL
    let name: String
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { try keep($0.file) }
        FileRepresentation(importedContentType: .image) { try keep($0.file) }
    }
    private static func keep(_ f: URL) throws -> Picked {
        let to = URL.temporaryDirectory.appending(path: UUID().uuidString + "." + f.pathExtension)
        try FileManager.default.copyItem(at: f, to: to)
        return Picked(url: to, name: f.lastPathComponent)
    }
}
