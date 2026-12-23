import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var library: Library
    @State private var creating = false
    @State private var query = ""
    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
    private var filtered: [DemoAlbum] {
        guard !query.isEmpty else { return library.albums }
        return library.albums.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        HStack(spacing: 10) {
                            Image(systemName: "waveform")
                                .font(.system(size: 21, weight: .bold))
                                .foregroundStyle(Palette.accent)
                                .frame(width: 38, height: 38)
                                .background(Palette.panel, in: RoundedRectangle(cornerRadius: 12))
                            Text("[demo vault]")
                                .font(.system(size: 23, weight: .bold))
                                .tracking(-1.5)
                            Spacer()
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Libreria")
                                .font(.system(size: 48, weight: .bold))
                                .tracking(-2.5)
                            Text("Le tue idee, tutte in un posto.")
                                .font(.subheadline)
                                .foregroundStyle(Palette.muted)
                        }
                        if library.albums.isEmpty {
                            emptyState
                        } else {
                            HStack {
                                Text("Album")
                                    .font(.title2.bold())
                                Text("\(library.albums.count)")
                                    .font(.caption.monospacedDigit().bold())
                                    .foregroundStyle(Palette.accent)
                                    .padding(7)
                                    .background(Palette.panel, in: Capsule())
                                Spacer()
                                Button { creating = true } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(Palette.background)
                                        .frame(width: 38, height: 38)
                                        .background(Palette.accent, in: Circle())
                                }
                                .accessibilityLabel("Nuovo album")
                            }
                            HStack {
                                Image(systemName: "magnifyingglass").foregroundStyle(Palette.muted)
                                TextField("Cerca album", text: $query)
                                    .textInputAutocapitalization(.never)
                                if !query.isEmpty {
                                    Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                                        .foregroundStyle(Palette.muted)
                                }
                            }
                            .padding(12)
                            .background(Palette.panel, in: RoundedRectangle(cornerRadius: 14))
                            if filtered.isEmpty {
                                Text("Nessun album trovato.").foregroundStyle(Palette.muted)
                            }
                            LazyVGrid(columns: columns, alignment: .leading, spacing: 24) {
                                ForEach(filtered) { album in
                                    NavigationLink(value: album.id) {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Artwork(index: album.colorIndex, data: library.coverData(album.cover))
                                                .aspectRatio(1, contentMode: .fit)
                                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                            Text(album.name)
                                                .font(.headline)
                                                .lineLimit(1)
                                            Text("\(album.tracks.count) tracce")
                                                .font(.caption)
                                                .foregroundStyle(Palette.muted)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarHidden(true)
            .navigationDestination(for: UUID.self) { id in AlbumView(id: id) }
            .sheet(isPresented: $creating) { AlbumEditor() }
            .safeAreaInset(edge: .bottom, spacing: 0) { MiniPlayer() }
            .alert("Demo Vault", isPresented: Binding(get: { library.error != nil }, set: { if !$0 { library.error = nil } })) {
                Button("OK", role: .cancel) { library.error = nil }
            } message: { Text(library.error ?? "") }
        }
        .tint(Palette.accent)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 18) {
            ZStack(alignment: .bottomLeading) {
                Artwork(index: 0)
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                Text("01 / SESSIONI")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(.white)
                    .padding(16)
            }
            Text("Dai spazio alle tue demo.")
                .font(.system(size: 26, weight: .bold))
                .tracking(-0.8)
            Text("Crea un album, scegli una copertina e raccogli le tracce del tuo progetto.")
                .font(.subheadline)
                .foregroundStyle(Palette.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button { creating = true } label: {
                Label("Crea il primo album", systemImage: "plus")
            }
            .buttonStyle(AccentButton())
        }
    }
}

struct AccentButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Palette.background)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Palette.accent.opacity(configuration.isPressed ? 0.75 : 1), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct MiniPlayer: View {
    @EnvironmentObject private var library: Library
    @State private var expanded = false
    var body: some View {
        if library.playingID != nil {
            VStack(spacing: 0) {
                GeometryReader { geo in
                    Rectangle().fill(Palette.accent)
                        .frame(width: geo.size.width * min(1, library.progress / max(library.duration, 0.01)), height: 2)
                }
                .frame(height: 2)
                HStack(spacing: 12) {
                    Button { expanded = true } label: {
                        HStack(spacing: 12) {
                            if let album = library.playingAlbum {
                                Artwork(index: album.colorIndex, data: library.coverData(album.cover))
                                    .frame(width: 46, height: 46)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(library.currentTitle).font(.subheadline.bold()).lineLimit(1)
                                Text(library.playingAlbum?.name ?? "Demo Vault")
                                    .font(.caption).foregroundStyle(Palette.muted).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button { library.toggle() } label: {
                        Image(systemName: library.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Palette.background)
                            .frame(width: 42, height: 42)
                            .background(.white, in: Circle())
                    }
                    .accessibilityLabel(library.isPlaying ? "Pausa" : "Riproduci")
                }
                .padding(9)
            }
            .background(Palette.panel, in: RoundedRectangle(cornerRadius: 18))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .fullScreenCover(isPresented: $expanded) { NowPlayingView() }
        }
    }
}

struct NowPlayingView: View {
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Palette.background.ignoresSafeArea()
                if let album = library.playingAlbum {
                    Artwork(index: album.colorIndex, data: library.coverData(album.cover))
                        .blur(radius: 65)
                        .opacity(0.42)
                        .scaleEffect(breathe && library.isPlaying && !reduceMotion ? 1.2 : 1)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
                VStack(spacing: 18) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.down").frame(width: 44, height: 44)
                                .background(.white.opacity(0.1), in: Circle())
                        }
                        .accessibilityLabel("Chiudi lettore")
                        Spacer()
                        Text("IN RIPRODUZIONE")
                            .font(.system(size: 10, weight: .heavy)).tracking(2)
                        Spacer()
                        Button {
                            dismiss()
                            library.stop()
                        } label: {
                            Image(systemName: "xmark").frame(width: 44, height: 44)
                                .background(.white.opacity(0.1), in: Circle())
                        }
                        .accessibilityLabel("Ferma riproduzione")
                    }
                    Spacer(minLength: 0)
                    if let album = library.playingAlbum {
                        Artwork(index: album.colorIndex, data: library.coverData(album.cover))
                            .frame(width: min(geo.size.width - 48, geo.size.height * 0.42),
                                   height: min(geo.size.width - 48, geo.size.height * 0.42))
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                            .shadow(color: .black.opacity(0.4), radius: 22, y: 12)
                            .scaleEffect(breathe && library.isPlaying && !reduceMotion ? 1.015 : 1)
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("DEMO VAULT").font(.system(size: 10, weight: .heavy)).tracking(2)
                            .foregroundStyle(Palette.accent)
                        HStack(alignment: .center) {
                            Text(library.currentTitle).font(.system(size: 32, weight: .bold))
                                .tracking(-1.5).lineLimit(2)
                            Spacer(minLength: 4)
                            AudioMeter(level: library.isPlaying ? library.audioLevel : 0)
                                .frame(width: 46, height: 28)
                                .accessibilityHidden(true)
                        }
                        Text(library.playingAlbum?.name ?? "")
                            .foregroundStyle(Palette.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Slider(value: Binding(get: { library.progress }, set: { library.seek($0) }),
                           in: 0...max(library.duration, 0.01))
                        .tint(Palette.accent)
                    HStack {
                        Text(timeLabel(library.progress))
                        Spacer()
                        Text(timeLabel(library.duration))
                    }
                    .font(.caption.monospacedDigit()).foregroundStyle(Palette.muted)
                    .padding(.top, -15)
                    HStack(spacing: 26) {
                        Button { library.stepTrack(-1) } label: {
                            Image(systemName: "backward.end.fill").font(.title2)
                                .frame(width: 48, height: 48)
                        }
                        Button { library.toggle() } label: {
                            Image(systemName: library.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundStyle(Palette.background)
                                .frame(width: 72, height: 72)
                                .background(.white, in: Circle())
                        }
                        .accessibilityLabel(library.isPlaying ? "Pausa" : "Riproduci")
                        Button { library.stepTrack(1) } label: {
                            Image(systemName: "forward.end.fill").font(.title2)
                                .frame(width: 48, height: 48)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .padding(24)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .foregroundStyle(.white)
        .onAppear {
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { breathe = true }
            }
        }
    }
}

struct AudioMeter: View {
    let level: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let weights: [Double] = [0.45, 0.8, 1, 0.65, 0.9, 0.4]
    var body: some View {
        HStack(spacing: 3) {
            ForEach(weights.indices, id: \.self) { i in
                Capsule()
                    .fill(Palette.accent)
                    .frame(width: 4, height: 4 + 24 * level * weights[i])
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: level)
    }
}
