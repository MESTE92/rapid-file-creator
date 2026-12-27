import Foundation

/// Collects whether decoding had to skip or replace something that was there but unreadable.
/// One instance belongs to one decoder and therefore to one thread.
final class DecodingDamage: @unchecked Sendable {
    static let key = CodingUserInfoKey(rawValue: "RapidFileCore.damage")!
    var found = false
}

extension KeyedDecodingContainer {
    /// The value of `key`, or `fallback`. A key that is simply missing is not damage.
    func decode<Value: Decodable>(
        _ key: Key, or fallback: Value, noting damage: DecodingDamage?
    ) -> Value {
        guard contains(key) else { return fallback }
        do {
            return try decode(Value.self, forKey: key)
        } catch {
            damage?.found = true
            return fallback
        }
    }
}
