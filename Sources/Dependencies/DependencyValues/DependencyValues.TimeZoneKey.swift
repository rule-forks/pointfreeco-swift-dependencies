#if Foundation
    public import Foundation
    import Time
    import Time_Dependency
    import Time_Foundation_Integration

    extension DependencyValues {
        public var timeZone: TimeZone {
            get { self[TimeZoneKey.self] }
            set {
                self[TimeZoneKey.self] = newValue
                storage.timeZone = Time.Zone.Rule(newValue)
            }
        }

        private enum TimeZoneKey: DependencyKey {
            static var liveValue: TimeZone { .autoupdatingCurrent }
        }
    }
#endif
