//
//  SPLKOptimizeMemoryLiveTests.swift
//  SupaLookinTests
//
//  Created by Weirui Kong on 2026/12/25.
//

import Cocoa
import Testing
import SPLKModelBridge
import SPLKProtocol
import SPLKServer
@testable import SupaLookin

// 20261225-optimize-memory.md. Runs against SPLK Chat on one connected device or simulator. Run with TEST_RUNNER_SPLK_MEMORY_LIVE=off
// or =on, one process each, since what the system frameworks cache would carry over from one to the other.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["SPLK_MEMORY_LIVE"] != nil))
@MainActor
struct SPLKOptimizeMemoryLiveTests {

    private static let reloads = 10

    private func footprint() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        _ = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return Double(info.phys_footprint) / 1_048_576
    }

    private func draw(_ view: SPLKPreviewView) async throws {
        for _ in 0..<3 {
            autoreleasepool { _ = view.snapshot() }
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    @Test func footprintAcrossReloads() async throws {
        let isOn = ProcessInfo.processInfo.environment["SPLK_MEMORY_LIVE"] == "on"
        // The test host's own launch discovery would replace sessions opened before it finishes.
        try await Task.sleep(for: .seconds(3))
        let apps = await SPLKAppsManager.sharedInstance.fetchAppInfos(withImage: false, localInfos: nil)
        let chats = apps.filter { $0.appInfo?.appBundleIdentifier == "icu.retrouvailles.splkchat" }
        try #require(chats.count == 1, "found \(chats.count) SPLK Chat apps")
        let app = chats[0]
        let session = try #require(app.session)

        let suiteName = "SPLKOptimizeMemoryLiveTests.\(UUID().uuidString)"
        let userDefaults = try #require(UserDefaults(suiteName: suiteName))
        defer { userDefaults.removePersistentDomain(forName: suiteName) }
        let manager = SPLKPreferenceManager(userDefaults: userDefaults)
        manager.optimizeMemory.setBOOLValue(isOn, ignoreSubscriber: nil)
        let dataSource = SPLKReadHierarchyDataSource(file: nil, preferenceManager: manager)
        let view = SPLKPreviewView(dataSource: dataSource)
        view.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
        view.preferenceManager = manager

        let base = footprint()
        var afterReload: [Double] = []
        for _ in 0..<Self.reloads {
            let info = try #require(try await app.fetchHierarchyData())
            view.appScreenSize = CGSize(width: info.appInfo?.screenWidth ?? 0, height: info.appInfo?.screenHeight ?? 0)
            dataSource.reload(with: info, keepState: false)
            view.render(withDisplayItems: dataSource.flatItems, discardCache: true)

            let packages = [SPLKStaticAsyncUpdateTaskType.groupScreenshot, .soloScreenshot].flatMap { type in
                let tasks = dataSource.flatItems.filter { !$0.isUserCustom && (type == .groupScreenshot || $0.isExpandable) }.map { item in
                    let task = SPLKStaticAsyncUpdateTask()
                    task.oid = item.layerObject?.oid ?? 0
                    task.taskType = type
                    task.frameSize = item.frame.size
                    return task
                }
                return stride(from: 0, to: tasks.count, by: 20).map { start in
                    let package = SPLKStaticAsyncUpdateTasksPackage()
                    package.tasks = Array(tasks[start..<min(start + 20, tasks.count)])
                    return package
                }
            }
            for try await streamItem in try await session.details(packages) {
                guard case .nodeDetail(let message) = streamItem.item else { continue }
                autoreleasepool {
                    let detail = SPLKBridge.detail(message, decodesScreenshotsOnDemand: isOn)
                    let item = dataSource.displayItem(withOid: detail.displayItemOid)
                    if let image = detail.groupScreenshot { item?.groupScreenshot = image }
                    if let image = detail.soloScreenshot { item?.soloScreenshot = image }

                    // What the readers get has to match a decoded screenshot.
                    if isOn, afterReload.isEmpty {
                        let decoded = SPLKBridge.detail(message)
                        #expect(SPLKMCPPayload.png(of: detail.groupScreenshot) == SPLKMCPPayload.png(of: decoded.groupScreenshot))
                        #expect(SPLKMCPPayload.png(of: detail.soloScreenshot) == SPLKMCPPayload.png(of: decoded.soloScreenshot))
                    }
                }
            }
            try await draw(view)
            afterReload.append(footprint() - base)
        }

        let images = dataSource.flatItems.flatMap { [$0.groupScreenshot, $0.soloScreenshot] }.compactMap { $0 }
        let raw = images.reduce(0.0) { $0 + Double(($1.representations.first?.pixelsWide ?? 0) * ($1.representations.first?.pixelsHigh ?? 0) * 4) } / 1_048_576
        print("MEMORY \(isOn ? "on" : "off"): \(dataSource.flatItems.count) items, \(dataSource.displayingFlatItems.count) displayed, \(images.count) screenshots, \(Int(raw)) MB decoded")
        print("MEMORY after each reload, MB:", afterReload.map { Int($0) })

        dataSource.flatItems.forEach { if $0.isExpandable { $0.isExpanded = true } }
        view.updateZPosition()
        try await draw(view)
        print("MEMORY all expanded: \(Int(footprint() - base)) MB")
        #expect(!images.isEmpty)
        if isOn {
            let exported = SPLKExportManager.sharedInstance.data(from: dataSource.rawHierarchyInfo, imageCompression: 0.5).data
            #expect((exported?.count ?? 0) > 0)
            print("MEMORY after export: \(Int(footprint() - base)) MB")
        }
    }
}
