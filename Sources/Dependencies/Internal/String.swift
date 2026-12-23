extension String {
    func containsSymbol(_ symbol: String) -> Bool {
        utf8
            .reversed()
            .drop(while: { (48...57).contains($0) })
            .dropFirst(3)
            .starts(with: symbol.utf8.reversed())
    }
}
