//
//  SPLKOptimizeMemoryTests.swift
//  SupaLookinTests
//
//  Created by Weirui Kong on 2026/12/25.
//

import Cocoa
import SceneKit
import Testing
import SPLKServer
@testable import SupaLookin

// 20261225-optimize-memory.md
@MainActor
struct SPLKOptimizeMemoryTests {

    private let userDefaults = UserDefaults(suiteName: "SPLKOptimizeMemoryTests.\(UUID().uuidString)")!
    private let manager: SPLKPreferenceManager
    private let dataSource: SPLKReadHierarchyDataSource
    private let root: SPLKDisplayItem
    private let child: SPLKDisplayItem
    private let stage = SCNNode()
    private let rootNode: SPLKDisplayItemNode
    private let childNode: SPLKDisplayItemNode

    init() {
        manager = SPLKPreferenceManager(userDefaults: userDefaults)
        child = Self.item(2)
        root = Self.item(1, subitems: [child])
        root.soloScreenshot = Self.image()
        let info = SPLKHierarchyInfo()
        info.displayItems = [root]
        let file = SPLKHierarchyFile()
        file.hierarchyInfo = info
        dataSource = SPLKReadHierarchyDataSource(file: file, preferenceManager: manager)
        root.isExpanded = true
        rootNode = SPLKDisplayItemNode(dataSource: dataSource)
        childNode = SPLKDisplayItemNode(dataSource: dataSource)
        for (node, item) in [(rootNode, root), (childNode, child)] {
            node.preferenceManager = manager
            stage.addChildNode(node)
            node.displayItem = item
        }
    }

    private static func image() -> NSImage {
        let context = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        return NSImage(cgImage: context.makeImage()!, size: NSSize(width: 4, height: 4))
    }

    private static func item(_ oid: UInt, subitems: [SPLKDisplayItem] = []) -> SPLKDisplayItem {
        let item = SPLKDisplayItem()
        let object = SPLKObject()
        object.oid = oid
        item.layerObject = object
        item.frame = CGRect(x: 0, y: 0, width: 4, height: 4)
        item.alpha = 1
        item.subitems = subitems
        item.groupScreenshot = image()
        return item
    }

    private func contents(_ node: SPLKDisplayItemNode) -> NSObject? {
        node.contentPlane.firstMaterial?.diffuse.contents as? NSObject
    }

    @Test func offKeepsEveryScreenshotOnItsNode() {
        #expect(contents(rootNode) === root.soloScreenshot)
        #expect(contents(childNode) === child.groupScreenshot)
        root.isExpanded = false
        #expect(contents(rootNode) === root.groupScreenshot)
        #expect(contents(childNode) === child.groupScreenshot)
    }

    @Test func onKeepsOnlyDrawnScreenshots() {
        manager.optimizeMemory.setBOOLValue(true, ignoreSubscriber: nil)
        #expect(contents(rootNode) === root.soloScreenshot)
        #expect(contents(childNode) === child.groupScreenshot)

        root.isExpanded = false
        #expect(contents(rootNode) === root.groupScreenshot)
        #expect(contents(childNode) == NSColor.clear)

        // A screenshot that arrives while its item is collapsed waits for it to be drawn.
        child.groupScreenshot = Self.image()
        #expect(contents(childNode) == NSColor.clear)
        root.isExpanded = true
        #expect(contents(childNode) === child.groupScreenshot)

        child.groupScreenshot = Self.image()
        #expect(contents(childNode) === child.groupScreenshot)
    }

    @Test func flippingTheSwitchTakesEffectAtOnce() {
        root.isExpanded = false
        #expect(contents(childNode) === child.groupScreenshot)
        manager.optimizeMemory.setBOOLValue(true, ignoreSubscriber: nil)
        #expect(contents(childNode) == NSColor.clear)
        manager.optimizeMemory.setBOOLValue(false, ignoreSubscriber: nil)
        #expect(contents(childNode) === child.groupScreenshot)
    }

    @Test func hiddenItemsHoldScreenshotsOnlyWhileShown() {
        manager.showHiddenItems.setBOOLValue(false, ignoreSubscriber: nil)
        manager.optimizeMemory.setBOOLValue(true, ignoreSubscriber: nil)
        child.isHidden = true
        #expect(contents(childNode) == NSColor.clear)
        manager.showHiddenItems.setBOOLValue(true, ignoreSubscriber: nil)
        #expect(contents(childNode) === child.groupScreenshot)
    }

    @Test func aNodeOutsideTheSceneHoldsNoScreenshot() {
        let previewView = SPLKPreviewView(dataSource: dataSource)
        previewView.preferenceManager = manager
        manager.optimizeMemory.setBOOLValue(true, ignoreSubscriber: nil)
        previewView.render(withDisplayItems: [root, child], discardCache: true)
        let nodes = previewView.scene!.rootNode.childNode(withName: "stage", recursively: false)!.childNodes.compactMap { $0 as? SPLKDisplayItemNode }
        #expect(nodes.count == 2)
        #expect(nodes.allSatisfy { contents($0) is NSImage })

        previewView.render(withDisplayItems: [root], discardCache: false)
        #expect(contents(nodes[1]) == NSColor.clear)
        previewView.render(withDisplayItems: [root, child], discardCache: false)
        #expect(contents(nodes[1]) === child.groupScreenshot)
    }
}
