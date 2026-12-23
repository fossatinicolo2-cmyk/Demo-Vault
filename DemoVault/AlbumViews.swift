import SwiftUI
import PhotosUI
import UIKit
import UniformTypeIdentifiers

struct AlbumEditor: View {
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    var album: DemoAlbum? = nil
    @State private var name = ""
    @State private var photo: PhotosPickerItem?
    @State private var image: Data?
    @State private var removeCover = false
    @State private var loading = false

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Artwork(index: album?.colorIndex ?? library.albums.count % 6,
                                data: image ?? (removeCover ? nil : library.coverData(album?.cover)))
                            .frame(height: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        PhotosPicker(selection: $photo, matching: .images) {
                            Label("Scegli una foto", systemImage: "photo")
                                .frame(maxWidth: .infinity)
                                .padding(14)
                                .background(Palette.panel, in: RoundedRectangle(cornerRadius: 14))
                        }
                        if image != nil || album?.cover != nil {
                            Button("Usa copertina predefinita") {
                                image = nil
                                photo = nil
                                removeCover = true
                            }
                            .font(.subheadline)
                        }
                        Text("Nome del progetto")
                            .font(.subheadline.bold())
                        TextField("Es. Sessione notturna", text: $name)
                            .padding(15)
                            .background(Palette.panel, in: RoundedRectangle(cornerRadius: 14))
                        Button {
                            if let album {
                                library.updateAlbum(album.id, name: name, image: image, removeCover: removeCover)
                            } else {
                                library.addAlbum(name: name, image: image)
                            }
                            dismiss()
                        } label: {
                            Text(album == nil ? "Crea album" : "Salva modifiche")
                        }
                        .buttonStyle(AccentButton())
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loading)
                        .opacity(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loading ? 0.5 : 1)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(album == nil ? "Nuovo album" : "Modifica album")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
            }
            .onAppear { name = album?.name ?? "" }
            .onChange(of: photo) { _, item in
                guard let item else { return }
                loading = true
                Task {
                    defer { loading = false }
                    do {
                        if let data = try await item.loadTransferable(type: Data.self),
                           let uiImage = UIImage(data: data) {
                            let maxSide: CGFloat = 1200
                            let scale = min(1, maxSide / max(uiImage.size.width, uiImage.size.height))
                            let size = CGSize(width: max(1, uiImage.size.width * scale), height: max(1, uiImage.size.height * scale))
                            let resized = UIGraphicsImageRenderer(size: size).image { _ in
                                uiImage.draw(in: CGRect(origin: .zero, size: size))
                            }
                            image = resized.jpegData(compressionQuality: 0.85)
                            removeCover = false
                        } else { library.error = "Impossibile leggere la foto." }
                    } catch { library.error = error.localizedDescription }
                }
            }
        }
        .tint(Palette.accent)
    }
}

struct AlbumView: View {
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    @State private var editing = false
    @State private var importing = false
    @State private var deleting = false
    @State private var renameTrack: DemoTrack?
    @State private var deleteTrack: DemoTrack?
    @State private var trackName = ""
    private var album: DemoAlbum? { library.albums.first { $0.id == id } }

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            if let album {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Artwork(index: album.colorIndex, data: library.coverData(album.cover))
                            .frame(height: 260)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                        VStack(alignment: .leading, spacing: 6) {
                            Text("PROGETTO")
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .tracking(2)
                                .foregroundStyle(Palette.accent)
                            Text(album.name)
                                .font(.system(size: 36, weight: .bold))
                                .tracking(-1.5)
                            Text("\(album.tracks.count) tracce")
                                .foregroundStyle(Palette.muted)
                        }
                        HStack {
                            Text("Tracce").font(.title2.bold())
                            Spacer()
                            Button { importing = true } label: {
                                Label("Importa", systemImage: "plus")
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(Palette.panel, in: Capsule())
                            }
                        }
                        if album.tracks.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: "music.note.list").font(.title2).foregroundStyle(Palette.accent)
                                Text("Nessuna traccia").font(.headline)
                                Text("Importa i file audio dall’app File per ascoltare le tue demo.")
                                    .font(.subheadline).foregroundStyle(Palette.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                            .background(Palette.panel, in: RoundedRectangle(cornerRadius: 18))
                        }
                        ForEach(album.tracks) { track in
                            HStack(spacing: 12) {
                                Button { library.play(track) } label: {
                                    Image(systemName: library.playingID == track.id && library.isPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 14, weight: .bold))
                                        .frame(width: 42, height: 42)
                                        .background(Palette.panel, in: Circle())
                                }
                                .accessibilityLabel("Riproduci o metti in pausa \(track.title)")
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(track.title).font(.headline).lineLimit(2)
                                    Text(timeLabel(track.duration))
                                        .font(.caption.monospacedDigit()).foregroundStyle(Palette.muted)
                                }
                                Spacer()
                                Menu {
                                    Button("Rinomina", systemImage: "pencil") {
                                        trackName = track.title
                                        renameTrack = track
                                    }
                                    Button("Elimina", systemImage: "trash", role: .destructive) { deleteTrack = track }
                                } label: {
                                    Image(systemName: "ellipsis").frame(width: 36, height: 42)
                                }
                            }
                            Divider().overlay(Color.white.opacity(0.08))
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
        }
        .toolbar(.visible, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) { MiniPlayer() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("DEMO VAULT").font(.system(size: 12, weight: .heavy, design: .monospaced)).tracking(2)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Modifica album", systemImage: "pencil") { editing = true }
                    Button("Elimina album", systemImage: "trash", role: .destructive) { deleting = true }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
        .sheet(isPresented: $editing) { if let album { AlbumEditor(album: album) } }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls): library.importTracks(urls, into: id)
            case .failure(let error): library.error = error.localizedDescription
            }
        }
        .confirmationDialog("Eliminare questo album e tutte le sue tracce?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Elimina album", role: .destructive) { library.deleteAlbum(id); dismiss() }
            Button("Annulla", role: .cancel) {}
        }
        .confirmationDialog("Eliminare la traccia?", isPresented: Binding(get: { deleteTrack != nil }, set: { if !$0 { deleteTrack = nil } }), titleVisibility: .visible) {
            Button("Elimina traccia", role: .destructive) {
                if let deleteTrack { library.deleteTrack(deleteTrack.id, albumID: id) }
                deleteTrack = nil
            }
            Button("Annulla", role: .cancel) { deleteTrack = nil }
        }
        .alert("Rinomina traccia", isPresented: Binding(get: { renameTrack != nil }, set: { if !$0 { renameTrack = nil } })) {
            TextField("Nome", text: $trackName)
            Button("Salva") {
                if let renameTrack { library.renameTrack(renameTrack.id, albumID: id, title: trackName) }
                renameTrack = nil
            }
            Button("Annulla", role: .cancel) { renameTrack = nil }
        }
        .alert("Demo Vault", isPresented: Binding(get: { library.error != nil }, set: { if !$0 { library.error = nil } })) {
            Button("OK", role: .cancel) { library.error = nil }
        } message: { Text(library.error ?? "") }
    }
}
