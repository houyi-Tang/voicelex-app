public struct OCRReadingOrder: Sendable {
    private struct IndexedLine {
        let index: Int
        let line: OCRLine
    }

    private struct RowBand {
        let anchorMidY: Double
        let anchorHeight: Double
        var lines: [IndexedLine]
    }

    public init() {}

    public func ordered(_ lines: [OCRLine]) -> [OCRLine] {
        let verticallySorted = lines.enumerated()
            .map { IndexedLine(index: $0.offset, line: $0.element) }
            .sorted(by: verticalOrder)

        var bands: [RowBand] = []
        for indexedLine in verticallySorted {
            if let lastIndex = bands.indices.last,
               belongsToBand(indexedLine.line, bands[lastIndex]) {
                bands[lastIndex].lines.append(indexedLine)
            } else {
                bands.append(
                    RowBand(
                        anchorMidY: midY(of: indexedLine.line),
                        anchorHeight: indexedLine.line.boundingBox.height,
                        lines: [indexedLine]
                    )
                )
            }
        }

        return bands.flatMap { band in
            band.lines.sorted(by: horizontalOrder).map(\.line)
        }
    }

    private func belongsToBand(_ line: OCRLine, _ band: RowBand) -> Bool {
        let tolerance = max(line.boundingBox.height, band.anchorHeight) * 0.5
        return abs(midY(of: line) - band.anchorMidY) <= tolerance
    }

    private func verticalOrder(_ lhs: IndexedLine, _ rhs: IndexedLine) -> Bool {
        let lhsMidY = midY(of: lhs.line)
        let rhsMidY = midY(of: rhs.line)
        if lhsMidY != rhsMidY {
            return lhsMidY > rhsMidY
        }

        let lhsMinX = lhs.line.boundingBox.x
        let rhsMinX = rhs.line.boundingBox.x
        if lhsMinX != rhsMinX {
            return lhsMinX < rhsMinX
        }
        return lhs.index < rhs.index
    }

    private func horizontalOrder(_ lhs: IndexedLine, _ rhs: IndexedLine) -> Bool {
        let lhsMinX = lhs.line.boundingBox.x
        let rhsMinX = rhs.line.boundingBox.x
        if lhsMinX != rhsMinX {
            return lhsMinX < rhsMinX
        }

        let lhsMidY = midY(of: lhs.line)
        let rhsMidY = midY(of: rhs.line)
        if lhsMidY != rhsMidY {
            return lhsMidY > rhsMidY
        }
        return lhs.index < rhs.index
    }

    private func midY(of line: OCRLine) -> Double {
        line.boundingBox.y + line.boundingBox.height / 2
    }
}
