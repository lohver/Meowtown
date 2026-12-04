// Outfit pixels from the design board. Coordinates are on the sitting cat's grid; negative y sits above the head.

public struct OutfitPixel: Hashable, Sendable {
    public let x: Int, y: Int
    public let rgb: UInt32
    public init(_ x: Int, _ y: Int, _ rgb: UInt32) { self.x = x; self.y = y; self.rgb = rgb }
}

public enum OutfitArt {
    public static let partyHat: [OutfitPixel] = [OutfitPixel(11, -3, 0xF2C14E), OutfitPixel(12, -3, 0xF2C14E), OutfitPixel(11, -2, 0x7F77DD), OutfitPixel(12, -2, 0x7F77DD), OutfitPixel(10, -1, 0x7F77DD), OutfitPixel(11, -1, 0xFFFFFF), OutfitPixel(12, -1, 0x7F77DD), OutfitPixel(13, -1, 0x7F77DD), OutfitPixel(10, 0, 0x7F77DD), OutfitPixel(11, 0, 0x7F77DD), OutfitPixel(12, 0, 0xFFFFFF), OutfitPixel(13, 0, 0x7F77DD), OutfitPixel(10, 1, 0xFFFFFF), OutfitPixel(11, 1, 0x7F77DD), OutfitPixel(12, 1, 0x7F77DD), OutfitPixel(13, 1, 0xFFFFFF)]
    public static let bellCollar: [OutfitPixel] = [OutfitPixel(9, 7, 0xE24B4A), OutfitPixel(10, 7, 0xE24B4A), OutfitPixel(11, 7, 0xE24B4A), OutfitPixel(12, 7, 0xE24B4A), OutfitPixel(13, 7, 0xE24B4A), OutfitPixel(11, 8, 0xF2C14E)]
    public static let beanie: [OutfitPixel] = [OutfitPixel(11, -1, 0xFFFFFF), OutfitPixel(12, -1, 0xFFFFFF), OutfitPixel(10, 0, 0xD85A30), OutfitPixel(11, 0, 0xD85A30), OutfitPixel(12, 0, 0xD85A30), OutfitPixel(13, 0, 0xD85A30), OutfitPixel(9, 1, 0xD85A30), OutfitPixel(10, 1, 0xD85A30), OutfitPixel(11, 1, 0xD85A30), OutfitPixel(12, 1, 0xD85A30), OutfitPixel(13, 1, 0xD85A30), OutfitPixel(14, 1, 0xD85A30), OutfitPixel(8, 2, 0x993C1D), OutfitPixel(9, 2, 0x993C1D), OutfitPixel(10, 2, 0x993C1D), OutfitPixel(11, 2, 0x993C1D), OutfitPixel(12, 2, 0x993C1D), OutfitPixel(13, 2, 0x993C1D), OutfitPixel(14, 2, 0x993C1D), OutfitPixel(15, 2, 0x993C1D)]
    public static let scarf: [OutfitPixel] = [OutfitPixel(8, 7, 0x378ADD), OutfitPixel(9, 7, 0xFFFFFF), OutfitPixel(10, 7, 0x378ADD), OutfitPixel(11, 7, 0xFFFFFF), OutfitPixel(12, 7, 0x378ADD), OutfitPixel(13, 7, 0xFFFFFF), OutfitPixel(14, 7, 0x378ADD), OutfitPixel(9, 8, 0x378ADD), OutfitPixel(9, 9, 0xFFFFFF)]
    public static let crown: [OutfitPixel] = [OutfitPixel(11, -2, 0xF2C14E), OutfitPixel(12, -2, 0xF2C14E), OutfitPixel(10, -1, 0xF2C14E), OutfitPixel(11, -1, 0xF2C14E), OutfitPixel(12, -1, 0xF2C14E), OutfitPixel(13, -1, 0xF2C14E), OutfitPixel(10, 0, 0xF2C14E), OutfitPixel(11, 0, 0xE24B4A), OutfitPixel(12, 0, 0xF2C14E), OutfitPixel(13, 0, 0xF2C14E), OutfitPixel(10, 1, 0xBA7517), OutfitPixel(11, 1, 0xBA7517), OutfitPixel(12, 1, 0xBA7517), OutfitPixel(13, 1, 0xBA7517)]
    public static let rainHat: [OutfitPixel] = [OutfitPixel(10, -1, 0xF2C14E), OutfitPixel(11, -1, 0xF2C14E), OutfitPixel(12, -1, 0xF2C14E), OutfitPixel(13, -1, 0xF2C14E), OutfitPixel(9, 0, 0xF2C14E), OutfitPixel(10, 0, 0xF2C14E), OutfitPixel(11, 0, 0xF2C14E), OutfitPixel(12, 0, 0xF2C14E), OutfitPixel(13, 0, 0xF2C14E), OutfitPixel(14, 0, 0xF2C14E), OutfitPixel(8, 1, 0xBA7517), OutfitPixel(9, 1, 0xBA7517), OutfitPixel(10, 1, 0xBA7517), OutfitPixel(11, 1, 0xBA7517), OutfitPixel(12, 1, 0xBA7517), OutfitPixel(13, 1, 0xBA7517), OutfitPixel(14, 1, 0xBA7517), OutfitPixel(15, 1, 0xBA7517)]
}
