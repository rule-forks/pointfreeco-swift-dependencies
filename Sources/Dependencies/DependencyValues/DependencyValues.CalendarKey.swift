#if Foundation
    public import Foundation

    extension DependencyValues {
        public var calendar: Calendar {
            get { self[CalendarKey.self] }
            set { self[CalendarKey.self] = newValue }
        }

        fileprivate enum CalendarKey: DependencyKey {}
    }

    extension DependencyValues.CalendarKey {
        static var liveValue: Calendar { .autoupdatingCurrent }
    }
#endif
