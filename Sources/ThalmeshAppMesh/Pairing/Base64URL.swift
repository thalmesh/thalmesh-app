import Foundation

/// Base64url without padding (RFC 4648 section 5), the text form of the pairing messages.
enum Base64URL {
    static func encode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Decodes pasted text: whitespace and line breaks anywhere are ignored, and so is padding. Nil when the
    /// rest is not base64url or is empty.
    static func decode(_ text: String) -> Data? {
        var body = String(text.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) })
        while body.hasSuffix("=") {
            body.removeLast()
        }
        guard !body.isEmpty, !body.contains("+"), !body.contains("/") else {
            return nil
        }
        body = body.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        body += String(repeating: "=", count: (4 - body.count % 4) % 4)
        return Data(base64Encoded: body)
    }
}
