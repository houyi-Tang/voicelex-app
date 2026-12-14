public struct OCRBoundingBox: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x.clampedUnitInterval
        self.y = y.clampedUnitInterval
        self.width = width.clampedUnitInterval
        self.height = height.clampedUnitInterval
    }
}

private extension Double {
    var clampedUnitInterval: Double {
        min(max(self, 0), 1)
    }
}
