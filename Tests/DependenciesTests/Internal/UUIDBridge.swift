import Foundation
import IETF_RFC_4122_Dependency

extension Foundation.UUID {
  // The fork's `uuid` gives rule.codes' UUID; Point-Free's tests compare with a Foundation UUID.
  var ietf: IETF.RFC.`4122`.UUID {
    try! IETF.RFC.`4122`.UUID(uuidString)
  }
}
