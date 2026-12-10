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
    static let sidePadding: CGFloat = 8
    static func labelWidth(_ section: DockSection) -> CGFloat { section == .idle ? 28 : 48 }
    static func members(_ section: DockSection, sessions: [SessionTile], placements: [String: DockSection]) -> [SessionTile] {
        sessions.filter { (placements[$0.id] ?? DockSection.destination(for: $0)) == section }
    }
    static func sectionWidth(_ section: DockSection, sessions: [SessionTile], placements: [String: DockSection]) -> CGFloat {
        let count = members(section, sessions: sessions, placements: placements).count
        return labelWidth(section) + CGFloat(max(1, min(count, 6))) * 22 - 6 + (count > 6 ? 28 : 0) + 10
    }
    static func start(_ section: DockSection, sessions: [SessionTile], placements: [String: DockSection]) -> CGFloat {
        sidePadding + (section == .idle ? 0 : sectionWidth(.idle, sessions: sessions, placements: placements))
    }
    static func width(sessions: [SessionTile], placements: [String: DockSection] = [:]) -> CGFloat {
        sectionWidth(.idle, sessions: sessions, placements: placements) + sectionWidth(.running, sessions: sessions, placements: placements) + 26 + sidePadding * 2
    }
    static func tileX(_ id: String, in section: DockSection, placements: [String: DockSection], sessions: [SessionTile]) -> CGFloat {
        var destination = placements
        destination[id] = section
        let peers = members(section, sessions: sessions, placements: destination).sorted { $0.number < $1.number }
        let index = min(peers.firstIndex { $0.id == id } ?? 0, 6)
        return start(section, sessions: sessions, placements: destination) + labelWidth(section) + CGFloat(index) * 22
    }
}

@MainActor
final class DockMovement: ObservableObject {
    @Published var placements: [String: DockSection] = [:]
    @Published var dinosaurX: CGFloat = DockLayout.sidePadding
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
                } ?? DockLayout.sidePadding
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
            // Park at the end, leaving no empty dinosaur slot in the Idle section.
            withAnimation(.easeOut(duration: 0.25)) {
                self.dinosaurX = DockLayout.width(sessions: self.sessions, placements: self.placements) - 23 - DockLayout.sidePadding
            }
            self.travelling = false
            self.task = nil
        }
    }
    func stop() { task?.cancel(); task = nil }
}
