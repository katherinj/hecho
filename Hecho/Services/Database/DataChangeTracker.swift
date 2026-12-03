import Observation

/// Lightweight change signal. Repositories bump `version` after any write;
/// screens reload with `.task(id: changes.version)` so every tab stays in sync.
@MainActor
@Observable
final class DataChangeTracker {
    private(set) var version = 0
    func bump() { version &+= 1 }
}
