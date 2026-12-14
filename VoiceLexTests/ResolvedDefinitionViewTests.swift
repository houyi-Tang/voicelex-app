import SwiftUI
import UIKit
import XCTest
import VoiceLexCore
@testable import VoiceLex

@MainActor
final class ResolvedDefinitionViewTests: XCTestCase {
    func testVisibleSensesPreserveDictionaryOrderAndCapAtThree() {
        let entry = makeEntry(chineseGlosses: ["第一义", "第二义", "第三义", "第四义"])

        let view = ResolvedDefinitionView(entry: entry)

        XCTAssertEqual(view.visibleSenses.map(\.chineseGloss), ["第一义", "第二义", "第三义"])
    }

    func testVisibleSensesIncludeEverySenseWhenThereAreFewerThanTheLimit() {
        let entry = makeEntry(chineseGlosses: ["第一义", "第二义"])

        let view = ResolvedDefinitionView(entry: entry)

        XCTAssertEqual(view.visibleSenses.map(\.chineseGloss), ["第一义", "第二义"])
    }

    func testChineseOnlyDisplayShowsUpToFiveSenses() {
        let entry = makeEntry(
            chineseGlosses: ["第一义", "第二义", "第三义", "第四义", "第五义", "第六义"]
        )

        let view = ResolvedDefinitionView(entry: entry, showsEnglishGloss: false)

        XCTAssertEqual(
            view.visibleSenses.map(\.chineseGloss),
            ["第一义", "第二义", "第三义", "第四义", "第五义"]
        )
        XCTAssertEqual(view.additionalSenseCount, 1)
    }

    func testChineseOnlyDisplaySuppressesEnglishGloss() throws {
        let entry = makeEntry(chineseGlosses: ["第一义"])
        let sense = try XCTUnwrap(entry.senses.first)

        let bilingualView = ResolvedDefinitionView(entry: entry)
        let chineseOnlyView = ResolvedDefinitionView(entry: entry, showsEnglishGloss: false)

        XCTAssertEqual(bilingualView.visibleEnglishGloss(for: sense), "English sense 1")
        XCTAssertNil(chineseOnlyView.visibleEnglishGloss(for: sense))
    }

    func testChineseOnlyFiveSenseDefinitionRendersAtPhoneWidth() throws {
        let image = render(
            ResolvedDefinitionView(
                entry: makeEntry(
                    chineseGlosses: ["第一义", "第二义", "第三义", "第四义", "第五义"]
                ),
                showsEnglishGloss: false
            )
            .frame(width: 390)
            .padding()
            .background(Color.white)
            .environment(\.colorScheme, .light),
            proposedSize: CGSize(width: 422, height: 460)
        )

        XCTAssertEqual(image.size, CGSize(width: 422, height: 460))
        assertContainsVisibleContent(image)
        let attachment = XCTAttachment(image: image)
        attachment.name = "Task22-chinese-only-five-sense-definition"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testExpandedSensesIncludeAllDictionarySenses() {
        let entry = makeEntry(chineseGlosses: ["第一义", "第二义", "第三义", "第四义", "第五义"])
        let view = ResolvedDefinitionView(entry: entry)

        XCTAssertEqual(view.additionalSenseCount, 2)
        XCTAssertEqual(
            view.senses(expanded: true).map(\.chineseGloss),
            ["第一义", "第二义", "第三义", "第四义", "第五义"]
        )
    }

    func testThreeSenseDefinitionRendersAtPhoneWidth() throws {
        let image = render(
            ResolvedDefinitionView(entry: makeDelicateEntry())
                .frame(width: 390)
                .padding()
                .background(Color.white)
                .environment(\.colorScheme, .light),
            proposedSize: CGSize(width: 422, height: 460)
        )

        XCTAssertEqual(image.size, CGSize(width: 422, height: 460))
        assertContainsVisibleContent(image)
        let attachment = XCTAttachment(image: image)
        attachment.name = "Task17-three-sense-definition"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testThreeSenseDefinitionCapsAccessibilityTextGrowth() throws {
        let renderer = ImageRenderer(
            content: ResolvedDefinitionView(entry: makeDelicateEntry())
                .frame(width: 390)
                .padding()
                .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
        )
        renderer.scale = 1

        let image = try XCTUnwrap(renderer.uiImage)

        XCTAssertLessThan(image.size.height, 500)
    }

    func testExpandedFiveSenseDefinitionRendersInBoundedScrollArea() throws {
        let image = render(
            ResolvedDefinitionView(
                entry: makeEntry(
                    chineseGlosses: ["第一义", "第二义", "第三义", "第四义", "第五义"]
                ),
                initiallyExpanded: true
            )
            .frame(width: 390)
            .padding()
            .background(Color.white)
            .environment(\.colorScheme, .light),
            proposedSize: CGSize(width: 422, height: 460)
        )

        XCTAssertEqual(image.size, CGSize(width: 422, height: 460))
        assertContainsVisibleContent(image)
        let attachment = XCTAttachment(image: image)
        attachment.name = "Task18-expanded-five-sense-definition"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func render<Content: View>(
        _ content: Content,
        proposedSize: CGSize
    ) -> UIImage {
        guard let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first else {
            XCTFail("No active window scene is available for rendering")
            return UIImage()
        }
        let controller = UIHostingController(rootView: content)
        let window = UIWindow(windowScene: windowScene)
        window.frame = CGRect(origin: .zero, size: proposedSize)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        controller.view.frame = window.bounds
        controller.view.backgroundColor = .white
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        let image = UIGraphicsImageRenderer(size: proposedSize).image { _ in
            controller.view.drawHierarchy(
                in: controller.view.bounds,
                afterScreenUpdates: true
            )
        }
        window.isHidden = true
        return image
    }

    private func assertContainsVisibleContent(
        _ image: UIImage,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let cgImage = image.cgImage,
              let data = cgImage.dataProvider?.data,
              let bytes = CFDataGetBytePtr(data) else {
            return XCTFail("Rendered image has no pixel data", file: file, line: line)
        }

        let bytesPerPixel = max(1, cgImage.bitsPerPixel / 8)
        var nonWhitePixelCount = 0
        for y in stride(from: 0, to: cgImage.height, by: 4) {
            for x in stride(from: 0, to: cgImage.width, by: 4) {
                let offset = y * cgImage.bytesPerRow + x * bytesPerPixel
                let pixel = bytes.advanced(by: offset)
                if pixel[0] < 240 || pixel[1] < 240 || pixel[2] < 240 {
                    nonWhitePixelCount += 1
                }
            }
        }

        XCTAssertGreaterThan(
            nonWhitePixelCount,
            100,
            "Rendered image is unexpectedly blank",
            file: file,
            line: line
        )
    }

    private func makeEntry(chineseGlosses: [String]) -> DictionaryEntry {
        DictionaryEntry(
            id: "test",
            headword: "test",
            senses: chineseGlosses.enumerated().map { index, chineseGloss in
                DictionarySense(
                    partOfSpeech: "noun",
                    englishGloss: "English sense \(index + 1)",
                    chineseGloss: chineseGloss
                )
            }
        )
    }

    private func makeDelicateEntry() -> DictionaryEntry {
        DictionaryEntry(
            id: "delicate",
            headword: "delicate",
            senses: [
                DictionarySense(
                    partOfSpeech: "adjective",
                    englishGloss: "easily broken or damaged",
                    chineseGloss: "易碎的；脆弱的"
                ),
                DictionarySense(
                    partOfSpeech: "adjective",
                    englishGloss: "fine, subtle, or carefully made",
                    chineseGloss: "精致的；细腻的"
                ),
                DictionarySense(
                    partOfSpeech: "adjective",
                    englishGloss: "requiring careful or tactful handling",
                    chineseGloss: "棘手的；需要谨慎处理的"
                )
            ]
        )
    }
}
