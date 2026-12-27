import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var library: DownloadLibrary
    @State private var address = "https://"
    @State private var detectedVideoURL: URL?
    @State private var tab = 0
    @State private var showShare: URL?
    @State private var downloading = false

    private let accent = Color(red: 0.12, green: 0.88, blue: 0.78)
    private var cleanURL: URL? {
        if let detectedVideoURL { return detectedVideoURL }
        return URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if tab == 0 { browser } else { libraryView }
            if !library.status.isEmpty {
                Text(library.status).font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.vertical, 8)
            }
            tabBar
        }
        .background(Color(red: 0.035, green: 0.055, blue: 0.065))
        .tint(accent)
        .sheet(item: $showShare) { url in ActivityView(activityItems: [url]) }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.circle.fill").font(.system(size: 27, weight: .semibold)).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 0) {
                Text("FreeFetch").font(.title3.bold())
                Text("YOUR VIDEOS. YOUR LIBRARY.").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.2).foregroundStyle(.secondary)
            }
            Spacer()
            if tab == 0 {
                Button { Task { await downloadCurrent() } } label: {
                    Image(systemName: "arrow.down.to.line").font(.headline).frame(width: 42, height: 42)
                        .background(accent.opacity(0.16), in: Circle())
                }.disabled(cleanURL == nil || downloading)
            }
        }.padding(.horizontal, 18).padding(.vertical, 12)
    }

    private var browser: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Paste a video URL or enter a website", text: $address)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                    .submitLabel(.go)
                    .onSubmit { detectedVideoURL = nil }
                Button { detectedVideoURL = nil } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
            }
            .padding(12).background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
            .padding(.horizontal, 14)

            if let video = detectedVideoURL {
                HStack {
                    Image(systemName: "film").foregroundStyle(accent)
                    VStack(alignment: .leading) {
                        Text("Video detected").font(.subheadline.bold())
                        Text(video.lastPathComponent.isEmpty ? video.absoluteString : video.lastPathComponent)
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button("Download") { Task { await downloadCurrent() } }
                        .buttonStyle(.borderedProminent)
                }.padding(12).background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14)).padding(.horizontal, 14)
            }

            BrowserView(address: $address, detectedVideoURL: $detectedVideoURL)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 8)
            Text("Downloads work with direct, unprotected video files. Some sites block saving or use DRM.")
                .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal, 20)
        }.padding(.top, 4)
    }

    private var libraryView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("My Library").font(.title2.bold())
                Spacer()
                Text("\(library.videos.count) VIDEOS").font(.caption.bold()).foregroundStyle(.secondary)
            }.padding(.horizontal, 18).padding(.top, 10)
            if library.videos.isEmpty {
                Spacer()
                Image(systemName: "film.stack").font(.system(size: 46)).foregroundStyle(accent.opacity(0.7))
                Text("Nothing saved yet").font(.headline)
                Text("Videos you download will appear here.").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
            } else {
                List {
                    ForEach(library.videos) { video in
                        HStack(spacing: 12) {
                            Image(systemName: "video.fill").foregroundStyle(accent).frame(width: 38, height: 38)
                                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading) {
                                Text(video.filename).lineLimit(1).font(.subheadline.weight(.medium))
                                Text(ByteCountFormatter.string(fromByteCount: video.bytes, countStyle: .file))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { showShare = library.fileURL(for: video) } label: { Image(systemName: "square.and.arrow.up") }
                            Button(role: .destructive) { library.delete(video) } label: { Image(systemName: "trash") }
                        }.listRowBackground(Color.white.opacity(0.045))
                    }
                }.scrollContentBackground(.hidden)
            }
        }
    }

    private var tabBar: some View {
        HStack {
            tabButton("globe", "Browse", 0)
            tabButton("square.stack", "Library", 1)
        }.padding(.top, 10).padding(.bottom, 5)
            .background(Color.black.opacity(0.25))
    }

    private func tabButton(_ icon: String, _ title: String, _ value: Int) -> some View {
        Button { tab = value; if value == 1 { library.refresh() } } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 19))
                Text(title).font(.caption2.weight(.semibold))
            }.foregroundStyle(tab == value ? accent : .secondary).frame(maxWidth: .infinity)
        }
    }

    @MainActor private func downloadCurrent() async {
        guard let url = cleanURL else { library.status = "Enter a valid video URL."; return }
        downloading = true
        await library.download(url)
        downloading = false
        detectedVideoURL = nil
    }
}

struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    init(activityItems: [Any]) { self.activityItems = activityItems }
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}
