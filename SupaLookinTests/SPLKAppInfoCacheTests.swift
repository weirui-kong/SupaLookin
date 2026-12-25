//
//  SPLKAppInfoCacheTests.swift
//  SupaLookinTests
//
//  Created by Weirui Kong on 2026/12/26.
//

import Foundation
import Testing
import SPLKProtocol
import SPLKServer
@testable import SupaLookin

@MainActor
struct SPLKAppInfoCacheTests {

    // Answers GetAppInfo as SPLKServer does, with a fixed identifier.
    private struct AppInfoHandler: SPLKRequestHandler {
        let name: String
        let identifier: UInt64

        func handle(_ request: SPLKV2Request, context: SPLKRequestContext) async throws -> SPLKHandlerResult {
            guard case .getAppInfo(let call) = request.call else {
                throw SPLKStatusError(.unimplemented, reason: "test")
            }
            var info = SPLKV2AppInfo()
            info.summary.identifier = identifier
            if call.cachedIdentifiers.contains(identifier) {
                info.shouldUseCache = true
            } else {
                info.summary.name = name
            }
            return .response(.appInfo(info))
        }
    }

    private func session(name: String, identifier: UInt64) async throws -> SPLKDeviceSession {
        let host = SPLKHost(
            configuration: SPLKHost.Configuration(serverVersion: "1.0.24", capabilities: [SPLKCapability.app]),
            handler: AppInfoHandler(name: name, identifier: identifier),
            appSummary: { SPLKV2AppSummary() }
        )
        let client = try await SPLKClientSession.connect(configuration: SPLKDeviceSession.configuration) { _ in
            let (client, server) = SPLKMemoryByteStream.pair()
            await host.accept(server)
            return client
        }
        return SPLKDeviceSession(client: client, target: .simulator(udid: ""))
    }

    private func app(of session: SPLKDeviceSession, localApps: [SPLKInspectableApp]) async throws -> SPLKInspectableApp {
        let app = SPLKInspectableApp()
        app.session = session
        app.appInfo = try await SPLKAppsManager.appInfo(of: session, withImages: true, localApps: localApps)
        return app
    }

    @Test func appsSharingAnIdentifierKeepTheirOwnInfo() async throws {
        let sessions = [try await session(name: "First", identifier: 7), try await session(name: "Second", identifier: 7)]
        var fetched: [SPLKInspectableApp] = []
        for session in sessions {
            fetched.append(try await app(of: session, localApps: []))
        }
        #expect(fetched.map(\.appInfo?.appName) == ["First", "Second"])

        for (session, previous) in zip(sessions, fetched) {
            let refreshed = try await app(of: session, localApps: fetched)
            #expect(refreshed.appInfo === previous.appInfo)
        }
    }

    @Test func expiredInfoIsFetchedAgain() async throws {
        let session = try await session(name: "First", identifier: 7)
        let previous = try await app(of: session, localApps: [])
        previous.appInfo?.cachedTimestamp -= 9

        let refreshed = try await app(of: session, localApps: [previous])
        #expect(refreshed.appInfo !== previous.appInfo)
        #expect(refreshed.appInfo?.appName == "First")
    }
}
