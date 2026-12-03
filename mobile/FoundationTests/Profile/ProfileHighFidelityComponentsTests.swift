import CoreGraphics
import CoreText
@testable import FamilyRoutine
import SwiftUI
import Testing
import UIKit

/// TEL-030 high fidelity (Figma 907:16264, standard variant) — profile-only typography and progress bar.
@MainActor
struct ProfileHighFidelityComponentsTests {
    @Test("participation count uses the bundled Sour Gummy at 34 pt, weight 500 (Alta · Número/34)")
    func participationCountTypography() throws {
        let role = ProfileTypography.participationCount
        #expect(role.fontName == "SourGummy-Black")
        #expect(role.weight == .medium)
        #expect(role.size == 34)

        let uiFont = try #require(role.uiFont, "SourGummy.ttf is not registered (UIAppFonts)")
        #expect(uiFont.familyName == "Sour Gummy")
        #expect(uiFont.pointSize == 34)

        let variation = CTFontCopyVariation(uiFont as CTFont) as? [NSNumber: NSNumber]
        #expect(variation?[NSNumber(value: AppTypography.weightAxisTag)]?.doubleValue == 500)
    }

    @Test("Kids roles follow the Figma scale (26/24 serif bold, 19 medium, 19 bold)")
    func kidsTypography() {
        #expect(ProfileTypography.kidsBody == AppTypography(size: 19, weight: .medium, design: .default, lineHeightMultiple: 1.3))
        #expect(ProfileTypography.kidsName == AppTypography(size: 26, weight: .bold, design: .serif, lineHeightMultiple: 1.15))
        #expect(ProfileTypography.kidsSectionTitle == AppTypography(size: 24, weight: .bold, design: .serif, lineHeightMultiple: 1.15))
        #expect(ProfileTypography.kidsBodyStrong == AppTypography(size: 19, weight: .bold, design: .default, lineHeightMultiple: 1.3))
    }

    @Test("profile roles stay outside the 16-role design system scale")
    func designSystemScaleUntouched() {
        #expect(AppTypography.allRoles.count == 16)
    }

    @Test(
        "progress bar fill is clamped and any progress shows at least a dot",
        arguments: [
            (fraction: 0.0, expected: 0.0),
            (fraction: -0.5, expected: 0.0),
            (fraction: Double.nan, expected: 0.0),
            (fraction: 0.01, expected: 8.0),
            (fraction: 0.5, expected: 100.0),
            (fraction: 1.0, expected: 200.0),
            (fraction: 1.7, expected: 200.0),
        ]
    )
    func progressFill(case value: (fraction: Double, expected: Double)) {
        let width = ProfileProgressBar.fillWidth(fraction: value.fraction, totalWidth: 200, height: 8)
        #expect(width == CGFloat(value.expected))
    }

    @Test("progress bar never draws wider than its track, even when narrower than the dot")
    func progressFillNarrowTrack() {
        #expect(ProfileProgressBar.fillWidth(fraction: 0.1, totalWidth: 6, height: 10) == 6)
        #expect(ProfileProgressBar.fillWidth(fraction: 0.5, totalWidth: 0, height: 10) == 0)
    }
}
