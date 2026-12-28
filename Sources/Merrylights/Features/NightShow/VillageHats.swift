import SwiftUI

/// The hats of the village's figures at New Year. Each one fits the charm that wears it.
extension PartyHat {
    static let snowman = PartyHat(base: 18.5, width: 28, height: 40, paper: Paint.cranberry, dots: Paint.gold)
    static let penguin = PartyHat(base: 16, width: 29, height: 34, paper: Color(hex: 0x2D8CFF), dots: Paint.gold)
    static let smallPenguin = PartyHat(base: 16, width: 29, height: 34, paper: Paint.gold, dots: Paint.cranberry)
    static let luckyPig = PartyHat(base: 11, width: 18, height: 24, paper: Paint.cranberry, dots: Paint.gold)
}
