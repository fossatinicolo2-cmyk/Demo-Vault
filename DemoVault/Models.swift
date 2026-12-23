import Foundation
import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

struct DemoAlbum: Identifiable, Codable {
    var id = UUID()
    var name: String
    var cover: String? = nil
    var colorIndex: Int = 0
    var tracks: [DemoTrack] = []
    var created = Date()
}

struct DemoTrack: Identifiable, Codable {
    var id = UUID()
    var title: String
    var filename: String
    var duration: Double
}

@MainActor
final class Library: ObservableObject {
    @Published var albums: [DemoAlbum] = []
    @Published var error: String?
    private let root: URL
    private var player: AVAudioPlayer?
    @Published var playingID: UUID?
    @Published var isPlaying = false
    @Published var progress: Double = 0
    @Published var duration: Double = 0
    @Published var currentTitle = ""
    @Published var audioLevel: Double = 0
    private var timer: Timer?
    private let coverCache = NSCache<NSString, NSData>()

    var playingAlbum: DemoAlbum? {
        albums.first { $0.tracks.contains { $0.id == playingID } }
    }

    func stepTrack(_ offset: Int) {
        guard let tracks = playingAlbum?.tracks,
              let index = tracks.firstIndex(where: { $0.id == playingID }),
              tracks.indices.contains(index + offset) else { return }
        play(tracks[index + offset])
    }

    init() {
        root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("DemoVault", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let file = root.appendingPathComponent("library.json")
            if FileManager.default.fileExists(atPath: file.path) {
                albums = try JSONDecoder().decode([DemoAlbum].self, from: Data(contentsOf: file))
            }
        } catch { self.error = "Impossibile aprire la libreria: \(error.localizedDescription)" }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(albums)
            try data.write(to: root.appendingPathComponent("library.json"), options: .atomic)
        } catch { self.error = "Salvataggio non riuscito: \(error.localizedDescription)" }
    }

    func addAlbum(name: String, image: Data?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var album = DemoAlbum(name: trimmed, colorIndex: albums.count % 6)
        if let image { album.cover = storeCover(image) }
        albums.insert(album, at: 0)
        save()
    }

    private func storeCover(_ data: Data) -> String? {
        let name = UUID().uuidString + ".jpg"
        do {
            try data.write(to: root.appendingPathComponent(name), options: .atomic)
            return name
        } catch { self.error = error.localizedDescription; return nil }
    }

    func updateAlbum(_ id: UUID, name: String, image: Data?, removeCover: Bool) {
        guard let i = albums.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        albums[i].name = trimmed
        if let image, let filename = storeCover(image) {
            let old = albums[i].cover
            albums[i].cover = filename
            if let old { removeFile(old) }
        } else if removeCover {
            if let old = albums[i].cover { removeFile(old) }
            albums[i].cover = nil
        }
        save()
    }

    func coverData(_ filename: String?) -> Data? {
        guard let filename else { return nil }
        if let cached = coverCache.object(forKey: filename as NSString) { return cached as Data }
        guard let data = try? Data(contentsOf: root.appendingPathComponent(filename)) else { return nil }
        coverCache.setObject(data as NSData, forKey: filename as NSString)
        return data
    }

    private func removeFile(_ name: String) {
        coverCache.removeObject(forKey: name as NSString)
        try? FileManager.default.removeItem(at: root.appendingPathComponent(name))
    }

    func deleteAlbum(_ id: UUID) {
        guard let album = albums.first(where: { $0.id == id }) else { return }
        if album.tracks.contains(where: { $0.id == playingID }) { stop() }
        if let cover = album.cover { removeFile(cover) }
        for track in album.tracks { removeFile(track.filename) }
        albums.removeAll { $0.id == id }
        save()
    }

    func importTracks(_ urls: [URL], into albumID: UUID) {
        guard let i = albums.firstIndex(where: { $0.id == albumID }) else { return }
        var failures: [String] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let ext = url.pathExtension.isEmpty ? "m4a" : url.pathExtension
            let filename = UUID().uuidString + "." + ext
            let destination = root.appendingPathComponent(filename)
            do {
                try FileManager.default.copyItem(at: url, to: destination)
                let audio = try AVAudioPlayer(contentsOf: destination)
                albums[i].tracks.append(DemoTrack(title: url.deletingPathExtension().lastPathComponent, filename: filename, duration: audio.duration))
            } catch {
                removeFile(filename)
                failures.append(url.lastPathComponent)
            }
        }
        save()
        if !failures.isEmpty { error = "Impossibile importare: " + failures.joined(separator: ", ") }
    }

    func renameTrack(_ trackID: UUID, albumID: UUID, title: String) {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let i = albums.firstIndex(where: { $0.id == albumID }),
              let j = albums[i].tracks.firstIndex(where: { $0.id == trackID }) else { return }
        albums[i].tracks[j].title = name
        if playingID == trackID { currentTitle = name }
        save()
    }

    func deleteTrack(_ trackID: UUID, albumID: UUID) {
        guard let i = albums.firstIndex(where: { $0.id == albumID }),
              let track = albums[i].tracks.first(where: { $0.id == trackID }) else { return }
        if playingID == trackID { stop() }
        removeFile(track.filename)
        albums[i].tracks.removeAll { $0.id == trackID }
        save()
    }

    func play(_ track: DemoTrack) {
        if playingID == track.id { toggle(); return }
        stop()
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: root.appendingPathComponent(track.filename))
            player?.isMeteringEnabled = true
            player?.play()
            playingID = track.id
            currentTitle = track.title
            duration = player?.duration ?? 0
            isPlaying = true
            startTimer()
        } catch { self.error = "Riproduzione non riuscita: \(error.localizedDescription)" }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let player = self.player else { return }
                self.progress = player.currentTime
                player.updateMeters()
                self.audioLevel = max(0, min(1, (Double(player.averagePower(forChannel: 0)) + 55) / 55))
                if !player.isPlaying && self.isPlaying {
                    self.isPlaying = false
                    self.progress = self.duration
                    self.timer?.invalidate()
                }
            }
        }
    }

    func toggle() {
        guard let player else { return }
        if player.isPlaying {
            player.pause()
            isPlaying = false
            timer?.invalidate()
        } else {
            if player.currentTime >= player.duration - 0.1 { player.currentTime = 0 }
            player.play()
            isPlaying = true
            startTimer()
        }
    }

    func seek(_ time: Double) {
        player?.currentTime = min(max(time, 0), duration)
        progress = player?.currentTime ?? 0
    }

    func stop() {
        timer?.invalidate()
        player?.stop()
        player = nil
        playingID = nil
        isPlaying = false
        progress = 0
        duration = 0
        audioLevel = 0
    }
}

func timeLabel(_ seconds: Double) -> String {
    guard seconds.isFinite, seconds >= 0 else { return "0:00" }
    let value = Int(seconds)
    return String(format: "%d:%02d", value / 60, value % 60)
}
