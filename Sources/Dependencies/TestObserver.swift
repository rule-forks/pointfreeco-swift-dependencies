import Foundation
import IssueReporting

#if os(Windows)
    import WinSDK
#elseif canImport(Android)
    import Android
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#endif
#if os(WASI)
    // swift-linter:disable:next xctest import
    // REASON: Point-Free's code detects an XCTest run on WASI through XCTest itself; the fork keeps that behaviour.
    import XCTest
#endif

#if _runtime(_ObjC)
    extension DispatchQueue {
        fileprivate static func mainASAP(execute block: @escaping @Sendable () -> Void) {
            guard pthread_main_np() != 0 else {
                return Self.main.async(execute: block)
            }
            return block()
        }
    }

    final class TestObserver: NSObject {}
#elseif os(WASI)
    final class TestObserver: NSObject, XCTestObservation {
        private let resetCache: @convention(c) () -> Void
        internal init(_ resetCache: @convention(c) () -> Void) {
            self.resetCache = resetCache
        }
    }

    extension TestObserver {
        public func testCaseWillStart(_ testCase: XCTestCase) {
            self.resetCache()
        }
    }
#endif

let testObserver: Void = {
    #if _runtime(_ObjC)
        DispatchQueue.mainASAP {
            guard
                let XCTestObservation = unsafe objc_getProtocol("XCTestObservation"),
                let XCTestObservationCenter = NSClassFromString("XCTestObservationCenter"),
                let XCTestObservationCenter = XCTestObservationCenter as Any as? any NSObjectProtocol,
                let XCTestObservationCenterShared =
                    unsafe XCTestObservationCenter
                    .perform(Selector(("sharedTestObservationCenter")))?
                    .takeUnretainedValue()
            else { return }
            let testCaseWillStartBlock: @convention(block) (AnyObject) -> Void = { _ in
                DependencyValues._current.cachedValues.resetCache()
            }
            let testCaseWillStartImp = unsafe imp_implementationWithBlock(testCaseWillStartBlock)
            unsafe class_addMethod(
                TestObserver.self,
                Selector(("testCaseWillStart:")),
                testCaseWillStartImp,
                nil
            )
            class_addProtocol(TestObserver.self, XCTestObservation)
            _ =
                unsafe XCTestObservationCenterShared
                .perform(Selector(("addTestObserver:")), with: TestObserver())
        }
    #elseif os(WASI)
        if isTesting {
            XCTestObservationCenter.shared.addTestObserver(
                TestObserver {
                    DependencyValues._current.cachedValues.resetCache()
                }
            )
        }
    #else
        typealias RegisterTestObserver = @convention(thin) (@convention(c) () -> Void) -> Void
        var pRegisterTestObserver: RegisterTestObserver? = nil

        #if os(Windows)
            let hModule = unsafe LoadLibraryA("DependenciesTestObserver.dll")
            if let hModule = unsafe hModule,
                let pAddress = unsafe GetProcAddress(hModule, "$s24DependenciesTestObserver08registerbC0yyyyXCF")
            {
                pRegisterTestObserver = unsafe unsafeBitCast(
                    unsafeBitCast(pAddress, to: OpaquePointer.self),
                    to: RegisterTestObserver.self
                )
            }
        #else
            let hModule: UnsafeMutableRawPointer? = unsafe dlopen("libDependenciesTestObserver.so", RTLD_NOW)
            if let hModule = unsafe hModule,
                let pAddress = unsafe dlsym(hModule, "$s24DependenciesTestObserver08registerbC0yyyyXCF")
            {
                pRegisterTestObserver = unsafe unsafeBitCast(pAddress, to: RegisterTestObserver.self)
            }
        #endif
        pRegisterTestObserver?({
            DependencyValues._current.cachedValues.resetCache()
        })
    #endif
}()
