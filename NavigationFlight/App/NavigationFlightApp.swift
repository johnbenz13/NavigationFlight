//
//  NavigationFlightApp.swift
//  NavigationFlight
//
//  Created by Jonathan Bensaid on 10/10/2026.
//

import SwiftUI
import UIKit

@MainActor
final class NavigationFlightAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
#if DEBUG && targetEnvironment(simulator)
        if ChartSnapshotUITestFixture.blocksNetwork {
            precondition(URLProtocol.registerClass(ChartUITestOfflineProtocol.self))
        }
#endif
#if DEBUG
        guard NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] == nil else {
            return true
        }
#endif
        CoreLocationAircraftLocationSource.shared.resumeBackgroundActivityIfNeeded()
        return true
    }

    func application(
        _ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        guard identifier == BackgroundNavigationMapTransfer.identifier else {
            completionHandler()
            return
        }
        NavigationFlightApp.navigationMaps.onBackgroundEvents(completionHandler)
    }

    func applicationProtectedDataDidBecomeAvailable(_ application: UIApplication) {
        NavigationFlightApp.navigationMaps.onProtectedDataAvailable()
    }
}

@main
struct NavigationFlightApp: App {
    @UIApplicationDelegateAdaptor(NavigationFlightAppDelegate.self) private var appDelegate

    static let navigationMaps: NavigationMapLibrary = {
        let catalog = (try? NavigationMapCatalog.bundled()) ?? NavigationMapCatalog(offers: [])
#if DEBUG && targetEnvironment(simulator)
        if let testID = NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] {
            if let scenario = NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION"],
               let fixture = try? NavigationMapSelectionFixture(catalog: catalog, testID: testID, scenario: scenario) {
                return fixture.library
            }
            return NavigationMapDownloadFixture.library(catalog: catalog, testID: testID)
        }
#endif
        let directory = URL.applicationSupportDirectory.appending(path: "NavigationMaps", directoryHint: .isDirectory)
        let paths = NavigationMapPaths(root: directory)
        return NavigationMapLibrary(
            catalog: catalog, store: NavigationMapArchiveStore(paths: paths),
            transport: BackgroundNavigationMapTransfer(paths: paths, catalog: catalog),
            protectedDataAvailable: { UIApplication.shared.isProtectedDataAvailable }
        )
    }()

    @State private var settingsController = SettingsController(store: Self.settingsStore())
    @State private var chartSelections = CockpitChartSelectionController(store: Self.chartSelectionStore())
    @State private var chartSnapshotStore: ChartSnapshotStore
    @State private var chartUpdates: AIPChartUpdates

    init() {
        let directory = Self.chartSnapshotDirectory
        let holdVerification = Self.holdsChartVerificationForReview
        let store = ChartSnapshotStore(directory: directory, bundledResources: Self.bundledCharts(in: directory)) {
            if holdVerification { Thread.sleep(forTimeInterval: 7) }
        }
        _chartSnapshotStore = State(initialValue: store)
        _chartUpdates = State(initialValue: AIPChartUpdates(
            store: store,
            service: Self.chartDownloadService(),
            cache: directory.appending(path: "update-index.json")
        ))
    }

    private static var holdsChartVerificationForReview: Bool {
#if DEBUG && targetEnvironment(simulator)
        let environment = NavigationFlightLaunch.environment
        return environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil
            && environment["NAVIGATION_FLIGHT_UI_TEST_DOWNLOADS"] == "held"
#else
        return false
#endif
    }

    private static func bundledCharts(in directory: URL) -> ChartResources {
#if DEBUG && targetEnvironment(simulator)
        let environment = NavigationFlightLaunch.environment
        if environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil,
           environment["NAVIGATION_FLIGHT_UI_TEST_NO_BUNDLED_CHARTS"] == "1" {
            return ChartResources(bundleRoot: directory.appending(path: "missing-chart-bundle"))
        }
#endif
        return .bundled
    }

    private static func chartDownloadService() -> AIPChartDownloadService {
#if DEBUG && targetEnvironment(simulator)
        if let service = AIPChartDownloadFixture.service() { return service }
#endif
        return AIPChartDownloadService()
    }

    private static var chartSnapshotDirectory: URL {
#if DEBUG
        if let id = NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] {
            return URL.temporaryDirectory.appending(path: "\(id)-charts", directoryHint: .isDirectory)
        }
#endif
        return (FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL.temporaryDirectory).appending(path: "AIPChartSnapshots", directoryHint: .isDirectory)
    }

    private static func settingsStore() -> any SettingsStore {
        let directory: URL
#if DEBUG
        if let id = NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] {
            directory = URL.temporaryDirectory.appending(path: "\(id)-settings", directoryHint: .isDirectory)
        } else {
            directory = settingsDirectory
        }
        return DiskSettingsStore(directory: directory, failNextSaves: NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE"] == "1" ? 1 : 0, beforeWrite: { _ in
            if NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE"] == "1" {
                throw CocoaError(.fileWriteNoPermission)
            }
        })
#else
        directory = settingsDirectory
        return DiskSettingsStore(directory: directory)
#endif
    }

    private static func chartSelectionStore() -> any CockpitChartSelectionStore {
        let directory: URL
#if DEBUG
        if let id = NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] {
            directory = URL.temporaryDirectory.appending(path: "\(id)-cockpit-chart-selections")
        } else {
            directory = settingsDirectory.deletingLastPathComponent().appending(path: "CockpitChartSelections")
        }
        return DiskCockpitChartSelectionStore(directory: directory,
            failNextSaves: NavigationFlightLaunch.environment["NAVIGATION_FLIGHT_UI_TEST_CHART_SELECTION_FAILURE_ONCE"] == "1" ? 1 : 0)
#else
        directory = settingsDirectory.deletingLastPathComponent().appending(path: "CockpitChartSelections")
        return DiskCockpitChartSelectionStore(directory: directory)
#endif
    }

    private static var settingsDirectory: URL {
        (FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL.temporaryDirectory).appending(path: "Settings", directoryHint: .isDirectory)
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                settingsController: settingsController, chartSnapshotStore: chartSnapshotStore,
                chartUpdates: chartUpdates, navigationMaps: Self.navigationMaps
            )
            .environment(chartSelections)
        }
    }
}
