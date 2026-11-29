import CryptoKit
import Foundation

/// An opaque Open Food Facts front-photo key such as `000/000/000/0000/front_en.4`, issued by the Worker.
/// Keys come from the network and from backup files, so a key is validated before it names a file or a request.
nonisolated struct FoodImageKey: Hashable, Sendable {
    private static let pattern = #"^[0-9]{3}/[0-9]{3}/[0-9]{3}/[0-9]{1,14}/front(_[a-z]{2,3})?\.[0-9]{1,10}\z"#

    let rawValue: String

    init?(_ value: String?) {
        guard let value, value.range(of: Self.pattern, options: .regularExpression) != nil else { return nil }
        rawValue = value
    }

    static func sanitized(_ value: String?) -> String? {
        FoodImageKey(value)?.rawValue
    }

    /// Hashed so a key can never address a path outside the image directories.
    var fileStem: String {
        SHA256.hash(data: Data(rawValue.utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
    }
}
