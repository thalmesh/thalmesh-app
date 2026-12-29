import Foundation

/// One element of a decoded array that does not stop the others from decoding: `value` is nil when this one
/// does not decode.
struct Lossy<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        value = try? Value(from: decoder)
    }
}
