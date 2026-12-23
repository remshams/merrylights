import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

struct CharmArtTests {
    private nonisolated static let alwaysTheSame: Set<CharmKind> = [.candyCane, .stocking, .present]

    /// A charm that ignores its state would seem stuck while the others twinkle.
    @Test(arguments: CharmKind.allCases.filter { !alwaysTheSame.contains($0) })
    func aCharmHasAPictureForEachState(kind: CharmKind) throws {
        let sprites = CharmSprites { _ in nil }
        for isRetro in [false, true] {
            func pixels(isLit: Bool) throws -> CFData {
                let image = sprites.image(for: .builtIn(kind), variant: 0, isLit: isLit, size: 46, isRetro: isRetro)
                return try #require(image?.dataProvider?.data)
            }
            #expect(try pixels(isLit: false) != pixels(isLit: true))
        }
    }
}
