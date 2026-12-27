import Foundation
import Photos
import UIKit

struct SavedVideo: Identifiable, Codable {
    var id: UUID = UUID()
    var filename: String
    var date: Date = Date()
    var bytes: Int64
}

@MainActor
final class DownloadLibrary: ObservableObject {
    @Published private(set) var videos: [SavedVideo] = []
    @Published var status: String = ""

    private let folder: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("FreeFetch", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    init() { refresh() }

    func refresh() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.fileSizeKey, .creationDateKey]
        )) ?? []
        videos = urls.filter { ["mp4", "mov", "m4v"].contains($0.pathExtension.lowercased()) }
            .map {
                let size = (try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                return SavedVideo(filename: $0.lastPathComponent, bytes: Int64(size))
            }.sorted { $0.filename.localizedCaseInsensitiveCompare($1.filename) == .orderedAscending }
    }

    func fileURL(for video: SavedVideo) -> URL { folder.appendingPathComponent(video.filename) }

    func download(_ url: URL) async {
        guard url.scheme == "https" || url.scheme == "http" else {
            status = "Enter a valid HTTP or HTTPS video URL."
            return
        }
        status = "Downloading…"
        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 120
            let (temporary, response) = try await URLSession.shared.download(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw NSError(domain: "FreeFetch", code: http.statusCode,
                              userInfo: [NSLocalizedDescriptionKey: "Server returned HTTP \(http.statusCode)."])
            }
            let ext = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
            guard ["mp4", "mov", "m4v"].contains(ext.lowercased()) else {
                throw NSError(domain: "FreeFetch", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: "This starter version saves MP4, MOV and M4V files."])
            }
            let name = "FreeFetch-\(Date().formatted(.dateTime.year().month().day().hour().minute().second)).\(ext)"
            let destination = folder.appendingPathComponent(name)
            try FileManager.default.moveItem(at: temporary, to: destination)
            refresh()
            await saveToPhotos(destination)
            status = "Saved to FreeFetch library" + (PHPhotoLibrary.authorizationStatus(for: .addOnly) == .authorized ? " and Photos." : ".")
        } catch {
            status = "Download failed: \(error.localizedDescription)"
        }
    }

    private func saveToPhotos(_ url: URL) async {
        let current = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        var permission = current
        if current == .notDetermined {
            permission = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        }
        guard permission == .authorized || permission == .limited else { return }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            }
        } catch {
            status = "Saved in app; Photos export failed: \(error.localizedDescription)"
        }
    }

    func delete(_ video: SavedVideo) {
        try? FileManager.default.removeItem(at: fileURL(for: video))
        refresh()
    }
}
