#if DEBUG
    struct CurrentDependency {
        var name: StaticString?
        var fileID: StaticString?
        var filePath: StaticString?
        var line: UInt?
        var column: UInt?
    }
#endif
