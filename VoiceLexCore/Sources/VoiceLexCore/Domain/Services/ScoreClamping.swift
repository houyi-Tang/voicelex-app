extension Double {
    var clampedScore: Double {
        min(max(self, 0), 1)
    }
}
