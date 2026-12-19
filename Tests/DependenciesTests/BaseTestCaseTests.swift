import Dependencies
import XCTest

final class BaseTestCaseTests: DerivedBaseTestCase {
  #if compiler(>=6.2)
    @concurrent
  #endif
  override func setUp() async throws {
    try await super.setUp()
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
  }

  func testBasics() {
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
  }

  func testBasicsAsync() async {
    try? await Task.sleep(nanoseconds: 1)
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
  }

  func testBasicsThrows() throws {
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
  }

  func testBasicsAsyncThrows() async throws {
    try await Task.sleep(nanoseconds: 1)
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
  }
}

class DerivedBaseTestCase: BaseTestCase {
  #if compiler(>=6.2)
    @concurrent
  #endif
  override func setUp() async throws {
    try await super.setUp()
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
    XCTAssertEqual(DependencyValues._current.date.now, .mock)
  }

  override func invokeTest() {
    withDependencies {
      $0.date.now = .mock
    } operation: {
      super.invokeTest()
    }
  }
}

class BaseTestCase: XCTestCase {
  #if compiler(>=6.2)
    @concurrent
  #endif
  override func setUp() async throws {
    try await super.setUp()
    XCTAssertEqual(DependencyValues._current.context, .test)
    XCTAssertEqual(DependencyValues._current.uuid(), UUID.deadbeef.ietf)
  }

  override func invokeTest() {
    withDependencies {
      // NB: It doesn't seem possible to detect a test context from Wasm:
      //     https://github.com/swiftwasm/carton/issues/400
      #if os(WASI)
        $0.context = .test
      #endif
      $0.uuid = .constant(UUID.deadbeef.ietf)
    } operation: {
      super.invokeTest()
    }
  }
}

extension UUID {
  fileprivate static let deadbeef = Self(uuidString: "deadbeef-dead-beef-dead-beefdeadbeef")!
}
extension Date {
  fileprivate static let mock = Self(timeIntervalSince1970: 1_234_567_890)
}
