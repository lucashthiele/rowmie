import SwiftUI

/// State of the Apple Watch link as seen from the iPhone (screens 19 and 25, ADR 0001).
struct WatchPairingStatus: Equatable {
    var isPaired: Bool
    var isAppInstalled: Bool
    var isReachable: Bool
    var heartRatePermission: WatchPairingPermission
    /// Last "Test connection" result, nil before the first test.
    var testResult: WatchPairingTestResult?
}

enum WatchPairingPermission: Equatable { case unknown, granted, denied }

enum WatchPairingTestResult: Equatable {
    case success(bpm: Int)
    case failure(WatchPairingError)
}

enum WatchPairingError: Equatable {
    case notReachable, noPermission, noReading

    var title: String {
        switch self {
        case .notReachable: String(localized: "Apple Watch out of range")
        case .noPermission: String(localized: "No HR permission")
        case .noReading: String(localized: "No HR reading")
        }
    }
    var message: String {
        switch self {
        case .notReachable: String(localized: "Open the Rowmie app on the Watch and keep the iPhone nearby.")
        case .noPermission: String(localized: "Allow access to heart rate in Settings > Health.")
        case .noReading: String(localized: "Adjust the watch on your wrist and try again.")
        }
    }
}

@MainActor @Observable
final class WatchPairingViewModel {
    var status: WatchPairingStatus
    var isTesting = false

    init(status: WatchPairingStatus = .mockReady) { self.status = status }

    /// Overall state used by the header card.
    var headline: String {
        if !status.isPaired { return String(localized: "Apple Watch not paired") }
        if !status.isAppInstalled { return String(localized: "Rowmie app not installed") }
        return status.isReachable ? String(localized: "Ready to train") : String(localized: "Watch out of range")
    }
    var canTest: Bool { status.isPaired && status.isAppInstalled && !isTesting }

    /// Mock connection test: no real WatchConnectivity yet.
    func testConnection() async {
        isTesting = true
        status.testResult = nil
        try? await Task.sleep(for: .seconds(1.2))
        if !status.isReachable { status.testResult = .failure(.notReachable) }
        else if status.heartRatePermission == .denied { status.testResult = .failure(.noPermission) }
        else { status.testResult = .success(bpm: 64) }
        isTesting = false
    }
}

extension WatchPairingStatus {
    static let mockReady = WatchPairingStatus(isPaired: true, isAppInstalled: true, isReachable: true,
                                              heartRatePermission: .granted, testResult: nil)
    static let mockUnreachable = WatchPairingStatus(isPaired: true, isAppInstalled: true, isReachable: false,
                                                    heartRatePermission: .granted, testResult: .failure(.notReachable))
    static let mockNoApp = WatchPairingStatus(isPaired: true, isAppInstalled: false, isReachable: false,
                                              heartRatePermission: .unknown, testResult: nil)
    static let mockNotPaired = WatchPairingStatus(isPaired: false, isAppInstalled: false, isReachable: false,
                                                  heartRatePermission: .unknown, testResult: nil)
    static let mockNoPermission = WatchPairingStatus(isPaired: true, isAppInstalled: true, isReachable: true,
                                                     heartRatePermission: .denied, testResult: .failure(.noPermission))
}
