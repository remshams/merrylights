import SwiftUI

/// The middle lines of the strokes of the digits, for everything that writes a year.
enum DigitLine {
    /// The box of a line. Its left upper corner is at zero.
    static let size = CGSize(width: 100, height: 170)

    /// The line of each digit from 0 to 9.
    static let all: [Path] = [
        .blob([(50, 0), (86, 30), (92, 85), (86, 140), (50, 170), (14, 140), (8, 85), (14, 30)]),
        .line([(22, 36), (54, 2), (54, 168)]),
        Path { path in
            path.addPath(.curve([(10, 44), (22, 10), (52, 0), (84, 14), (88, 50), (66, 90), (10, 168)]))
            path.addLine(to: CGPoint(x: 92, y: 168))
        },
        .curve([(12, 14), (50, 0), (86, 22), (76, 64), (48, 80), (80, 94), (90, 134), (56, 170), (10, 154)]),
        .line([(70, 168), (70, 2), (6, 116), (96, 116)]),
        .curve([(86, 2), (22, 2), (16, 74), (54, 66), (90, 96), (84, 146), (48, 170), (10, 154)]),
        .curve([(80, 6), (36, 30), (10, 100), (22, 154), (52, 170), (88, 148), (88, 104), (54, 84), (18, 106)]),
        .line([(8, 2), (92, 2), (44, 168)]),
        .blob([
            (50, 80), (18, 58), (20, 18), (50, 0), (80, 18), (82, 58), (50, 80), (12, 106), (14, 152), (50, 170),
            (86, 152), (88, 106),
        ]),
        .curve([(20, 164), (64, 140), (90, 70), (78, 16), (48, 0), (12, 22), (12, 66), (46, 86), (82, 64)]),
    ]

    /// The digits whose line ends where it starts.
    static let closed: Set = [0, 8]

    /// The digits of a year, from left to right.
    static func digits(of year: Int) -> [Int] { String(year).compactMap(\.wholeNumberValue) }
}
