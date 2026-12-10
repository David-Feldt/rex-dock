import SwiftUI

enum DockSection: Int, CaseIterable {
    case idle, running
    var title: String { ["Idle", "Running"][rawValue] }
    static func destination(for tile: SessionTile) -> Self {
        if tile.phase == .running { return .running }
        return .idle
    }
}

enum DockLayout {
    static func sectionWidth(count: Int) -> CGFloat { max(110, 44 + CGFloat(min(count, 6)) * 22 + (count > 6 ? 28 : 0) + 24) }
    static func width(count: Int) -> CGFloat { sectionWidth(count: count) * 2 }
    static func tileX(_ id: String, in section: DockSection, placements: [String: DockSection], sessions: [SessionTile]) -> CGFloat {
        let peers = sessions.filter { $0.id == id || placements[$0.id] == section }.sorted { $0.number < $1.number }
        let index = min(peers.firstIndex { $0.id == id } ?? 0, 6)
        return CGFloat(section.rawValue) * sectionWidth(count: sessions.count) + 44 + CGFloat(index) * 22
    }
}

@MainActor
final class DockMovement: ObservableObject {
    @Published var placements: [String: DockSection] = [:]
    @Published var dinosaurX: CGFloat = 0
    @Published var carrying: String?
    @Published var travelling = false
    private var sessions: [SessionTile] = []
    private var task: Task<Void, Never>?

    func update(_ tiles: [SessionTile], reduceMotion: Bool) {
        sessions = tiles
        placements = placements.filter { id, _ in tiles.contains { $0.id == id } }
        if reduceMotion {
            task?.cancel()
            task = nil
            carrying = nil
            travelling = false
            placements = Dictionary(uniqueKeysWithValues: tiles.map { ($0.id, DockSection.destination(for: $0)) })
            return
        }
        guard task == nil else { return }
        task = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled, let tile = self.sessions.first(where: { self.placements[$0.id] != DockSection.destination(for: $0) }) {
                let target = DockSection.destination(for: tile)
                self.travelling = true
                // New sessions are collected at the left entrance; existing ones are picked up in place.
                let sourceX = self.placements[tile.id].map {
                    DockLayout.tileX(tile.id, in: $0, placements: self.placements, sessions: self.sessions) - 21
                } ?? 0
                withAnimation(.linear(duration: 0.35)) { self.dinosaurX = sourceX }
                do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
                guard self.sessions.contains(where: { $0.id == tile.id }) else { continue }
                self.carrying = tile.id
                let destinationX = DockLayout.tileX(tile.id, in: target, placements: self.placements, sessions: self.sessions) - 21
                withAnimation(.easeInOut(duration: 0.7)) { self.dinosaurX = destinationX }
                do { try await Task.sleep(for: .milliseconds(700)) } catch { return }
                if self.sessions.contains(where: { $0.id == tile.id }) {
                    withAnimation(.easeInOut(duration: 0.15)) { self.placements[tile.id] = target }
                    print("Dinosaur moved session \(tile.number) to \(target.title)")
                }
                self.carrying = nil
                // A status change during the trip is picked up on the next iteration.
            }
            // Rest in the clear space at the end of the last visited section.
            let sectionWidth = DockLayout.sectionWidth(count: self.sessions.count)
            let section = min(1, max(0, Int(self.dinosaurX / sectionWidth)))
            withAnimation(.easeOut(duration: 0.25)) {
                self.dinosaurX = CGFloat(section + 1) * sectionWidth - 22
            }
            self.travelling = false
            self.task = nil
        }
    }
    func stop() { task?.cancel(); task = nil }
}
