import Foundation
import Security

public let helperID = "ir.rootprompt.wakelane.helper"
public let appID = "ir.rootprompt.wakelane"
public let daemonPlist = helperID + ".plist"

@objc public protocol ClosedLidService {
    // No arbitrary arguments, executable paths, shell commands, or file paths.
    func renew(_ session: String, seconds: Double, minimumBattery: Int, acOnly: Bool, reply: @escaping (Bool, String) -> Void)
    func stop(_ session: String, reply: @escaping (Bool, String) -> Void)
}

public func signedTeam() -> String? {
    var code: SecCode?
    guard SecCodeCopySelf(SecCSFlags(rawValue: 0), &code) == errSecSuccess, let code else { return nil }
    var staticCode: SecStaticCode?
    guard SecCodeCheckValidity(code, SecCSFlags(rawValue: 0), nil) == errSecSuccess,
          SecCodeCopyStaticCode(code, SecCSFlags(rawValue: 0), &staticCode) == errSecSuccess, let staticCode else { return nil }
    var info: CFDictionary?
    guard SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
          let dictionary = info as? [String: Any],
          let team = dictionary[kSecCodeInfoTeamIdentifier as String] as? String,
          team.range(of: "^[A-Z0-9]{10}$", options: .regularExpression) != nil else { return nil }
    return team
}

public func requirement(identifier: String, team: String) -> String {
    "anchor apple generic and identifier \"\(identifier)\" and certificate leaf[subject.OU] = \"\(team)\""
}
