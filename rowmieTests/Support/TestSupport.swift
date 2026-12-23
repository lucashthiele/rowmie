import Foundation
import Testing
@testable import rowmie

/// Start of a day in the calendar (and time zone) the app uses, so tests do not depend on the machine's zone.
func day(_ year: Int, _ month: Int, _ day: Int) -> Date { PlanActionsCalendar.date(year, month, day) }

struct StoreFailure: LocalizedError {
    var errorDescription: String? { "sem conexão" }
}

/// In-memory `DocumentStore`. Values go through JSON, like in the real stores, and either side can be made to fail.
final class MemoryDocumentStore: DocumentStore {
    private var documents: [DocumentRef: Data] = [:]
    var failsLoading = false
    /// Documents whose reading fails while the others still load.
    var unreadable: Set<DocumentRef> = []
    var failsWriting = false

    func load<T: Codable>(_ type: T.Type, from ref: DocumentRef) async throws -> T? {
        if failsLoading || unreadable.contains(ref) { throw StoreFailure() }
        return try documents[ref].map { try JSONDecoder().decode(T.self, from: $0) }
    }

    func save<T: Codable>(_ value: T, to ref: DocumentRef) async throws {
        if failsWriting { throw StoreFailure() }
        documents[ref] = try JSONEncoder().encode(value)
    }

    func delete(_ ref: DocumentRef) async throws {
        if failsWriting { throw StoreFailure() }
        documents[ref] = nil
    }

    func loadAll<T: Codable>(_ type: T.Type, in collection: String) async throws -> [T] {
        if failsLoading { throw StoreFailure() }
        return try documents.filter { $0.key.collection == collection }
            .map { try JSONDecoder().decode(T.self, from: $0.value) }
    }
}

/// Waits for work the app does in the background (debounced writes, simulated delays).
func eventually(timeout: Duration = .seconds(20), _ condition: () async throws -> Bool,
                sourceLocation: SourceLocation = #_sourceLocation) async throws {
    let deadline = ContinuousClock.now + timeout
    while ContinuousClock.now < deadline {
        if try await condition() { return }
        try await Task.sleep(for: .milliseconds(20))
    }
    Issue.record("The condition was not met in time", sourceLocation: sourceLocation)
}

func makeRecord(date: Date = day(2026, 10, 29), name: String? = "Rodagem 30 min", meters: Int = 5000,
                seconds: Double = 1250, status: WorkoutRecordStatus = .completed) -> WorkoutRecord {
    WorkoutRecord(id: UUID(), date: date, sessionID: nil, name: name, status: status, durationSeconds: seconds,
                  distanceMeters: meters, averagePace: seconds / Double(meters) * 500, averageStrokeRate: nil,
                  averageHeartRate: nil, maxHeartRate: nil, zoneSeconds: [], targetFast: nil, targetSlow: nil,
                  blocks: [], paceSeries: [], heartRateSeries: [], strokeRateSeries: [], recordsBroken: [])
}
