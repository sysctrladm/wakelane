import Foundation
import Security
import CryptoKit

public let helperID = "ir.rootprompt.wakelane.helper"
public let appID = "ir.rootprompt.wakelane"
public let daemonPlist = helperID + ".plist"

@objc public protocol ClosedLidService {
    // No arbitrary arguments, executable paths, shell commands, or file paths.
    func renew(_ session: String, seconds: Double, minimumBattery: Int, acOnly: Bool, reply: @escaping (Bool, String) -> Void)
    func stop(_ session: String, reply: @escaping (Bool, String) -> Void)
}

// A real signing certificate is mandatory. Ad-hoc signatures have no leaf.
// This is an identity pin, NOT an assertion of Apple notarization or trust.
public func signingCertificateFingerprint() -> String? {
    var code: SecCode?
    guard SecCodeCopySelf(SecCSFlags(rawValue: 0), &code) == errSecSuccess, let code else { return nil }
    var staticCode: SecStaticCode?
    guard SecCodeCheckValidity(code, SecCSFlags(rawValue: 0), nil) == errSecSuccess,
          SecCodeCopyStaticCode(code, SecCSFlags(rawValue: 0), &staticCode) == errSecSuccess, let staticCode else { return nil }
    var info: CFDictionary?
    guard SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
          let dictionary = info as? [String: Any],
          let certificates = dictionary[kSecCodeInfoCertificates as String] as? [SecCertificate],
          let leaf = certificates.first else { return nil }
    // Apple's requirement language uses a SHA-1 certificate identifier. The
    // actual signature is still validated by macOS, with modern signing hashes.
    return Insecure.SHA1.hash(data: SecCertificateCopyData(leaf) as Data)
        .map { String(format: "%02x", $0) }.joined()
}

public func requirement(identifier: String, fingerprint: String) -> String {
    // Only constants and a digest calculated from our own validated code enter
    // this function. Do not accept client-supplied requirements or identities.
    precondition(identifier == appID || identifier == helperID)
    precondition(fingerprint.range(of: "^[a-f0-9]{40}$", options: .regularExpression) != nil)
    return "identifier \"\(identifier)\" and certificate leaf = H\"\(fingerprint)\""
}
