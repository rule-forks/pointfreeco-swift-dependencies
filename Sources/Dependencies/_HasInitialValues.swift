#if canImport(SwiftUI)
    public import SwiftUI
#endif

protocol _HasInitialValues {
    var initialValues: DependencyValues { get }
}
