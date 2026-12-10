import Foundation

/// What a merchant name means: its words, a key that is the same across SMS, and its concepts.
public struct MerchantAnalysis: Equatable, Sendable {
    /// The words of the name, merged words split and truncated words completed. Noise words removed.
    public var tokens: [String]
    /// The same for every SMS from one merchant: "ZOMATOCYBS" and "Zomato Ltd" both give "zomato".
    public var key: String?
    /// The meanings found in the name, e.g. "fuel" for "filling station" or "petrol pump".
    public var concepts: [String]
    /// The broader meanings of `concepts`, e.g. "vehicle" for "fuel".
    public var parentConcepts: [String]
}

/// Turns the merchant names banks send ("ADHOCKAITHFILLINGSTA", "PrabhuDevafastfood") into words and meanings.
/// Pure and deterministic: the same name always gives the same result.
public enum MerchantText {
    public static func analyze(_ merchant: String?) -> MerchantAnalysis {
        guard let merchant, !merchant.isEmpty else { return MerchantAnalysis(tokens: [], key: nil, concepts: [], parentConcepts: []) }
        if let cached = cache.value(for: merchant) { return cached }
        let result = compute(merchant)
        cache.store(result, for: merchant)
        return result
    }

    /// Sorting and grouping ask for the same few names many times.
    private static let cache = AnalysisCache()

    private static func compute(_ merchant: String) -> MerchantAnalysis {
        let name = String(merchant.split(separator: "@", maxSplits: 1, omittingEmptySubsequences: false).first ?? "")

        var words: [(text: String, merged: Bool)] = []
        var digits: [String] = []
        let chunks = rawWords(name)
        // Banks cut names at about 20 characters, so only the last word of a long name can be cut off.
        let maybeCut = chunks.joined().count >= cutOffLength
        for (index, chunk) in chunks.enumerated() {
            if chunk.allSatisfy({ $0.isNumber }) { digits.append(chunk); continue }
            let parts = split(chunk, mayBeCut: maybeCut && index == chunks.count - 1)
            for part in parts { words.append((part, parts.count > 1)) }
        }
        // A two-letter word counts when it stood alone ("HP Petrol Pump"), not when it was cut out of a merged one.
        let kept = words
            .filter { $0.text.count >= ($0.merged ? 3 : 2) && !MerchantLexicon.noise.contains($0.text) }
            .map(\.text)
        let tokens = kept.map { MerchantLexicon.aliases[$0] ?? $0 }.flatMap { $0.split(separator: " ").map(String.init) }

        var keyWords = tokens
        while keyWords.count > 1, let last = keyWords.last, MerchantLexicon.trailingGeneric.contains(last) {
            keyWords.removeLast()
        }
        keyWords += digits
        let key = keyWords.isEmpty ? legacyKey(merchant) : keyWords.joined(separator: " ")

        var concepts = findConcepts(tokens)
        if concepts.isEmpty {
            if RX.matches(#"^\s*a\s*/?\s*c\b"#, merchant) {
                concepts = ["account transfer"]
            } else if tokens.contains(where: { MerchantLexicon.names.contains($0) }) {
                concepts = ["person"]
            }
        }
        var parents: [String] = []
        for concept in concepts {
            var current = concept
            while let parent = MerchantLexicon.parents[current], !parents.contains(parent), !concepts.contains(parent) {
                parents.append(parent)
                current = parent
            }
        }
        return MerchantAnalysis(tokens: tokens, key: key, concepts: concepts, parentConcepts: parents)
    }

    /// The merchant key before word splitting. Kept so the old model can be compared with the new one.
    static func legacyKey(_ merchant: String?) -> String? {
        guard let merchant else { return nil }
        let name = merchant.lowercased().split(separator: "@").first.map(String.init) ?? ""
        let words = name.split { !($0.isLetter || $0.isNumber) }
        guard !words.isEmpty else { return nil }
        var key = words.joined(separator: " ")
        var shortened = true
        while shortened {
            shortened = false
            for suffix in ["limited", "ltd", "pvt", "private", " inc", " llp"] where key.hasSuffix(suffix) && key.count - suffix.count >= 3 {
                key = String(key.dropLast(suffix.count)).trimmingCharacters(in: .whitespaces)
                shortened = true
            }
        }
        return key
    }

    // MARK: Words

    /// Names at least this long (letters and digits) may have had their last word cut off.
    static let cutOffLength = 18

    /// Lowercase words. A change from lowercase to uppercase starts a new word ("KandalDailyNeedStore"),
    /// but only in mixed-case names: all-caps names have no such hints.
    static func rawWords(_ name: String) -> [String] {
        let mixedCase = name.contains(where: \.isLowercase) && name.contains(where: \.isUppercase)
        var words: [String] = []
        var current = ""
        var previous: Character?
        for character in name {
            if character.isLetter || character.isNumber {
                let boundary = mixedCase && character.isUppercase && (previous?.isLowercase ?? false)
                let kindChange = previous.map { $0.isNumber != character.isNumber } ?? false
                if (boundary || kindChange), !current.isEmpty {
                    words.append(current)
                    current = ""
                }
                current.append(character)
            } else if !current.isEmpty {
                words.append(current)
                current = ""
            }
            previous = character.isLetter || character.isNumber ? character : nil
        }
        if !current.isEmpty { words.append(current) }
        return words.map { $0.lowercased() }
    }

    /// Splits a merged word into known words: "jaijagdambaymilkprod" → jai, jagdambay, milk, product.
    /// Fewest letters left unexplained wins, then fewest words. A cut-off last word is completed when it starts
    /// a known word ("sta" → "station"). Unknown stretches stay whole, so names are not chopped up.
    static func split(_ word: String, mayBeCut: Bool = false) -> [String] {
        let dictionary = MerchantLexicon.dictionary
        if word.count <= 4 || dictionary.contains(word) { return [word] }
        let letters = Array(word)
        let n = letters.count
        let segmentCost = 0.6
        // Each unknown stretch costs extra, so a known word is not cut out of the middle of an unknown name.
        let unknownCost = 2.0
        // best[i]: cheapest split of letters[0..<i].
        var best: [(cost: Double, words: [String])?] = Array(repeating: nil, count: n + 1)
        best[0] = (0, [])
        for end in 1...n {
            for start in 0..<end {
                guard let before = best[start] else { continue }
                let piece = String(letters[start..<end])
                var options: [(Double, String)] = [(Double(piece.count) + segmentCost + unknownCost, piece)]
                // Three-letter surnames and suffixes are common at the end of a merged name ("…BEG", "…PVTLTD").
                let shortAtEnd = piece.count == 3 && (MerchantLexicon.names.contains(piece) || MerchantLexicon.noise.contains(piece))
                    && (end == n || endsInNoise(letters, from: end))
                if dictionary.contains(piece), piece.count >= 4 || MerchantLexicon.shortWords.contains(piece) || shortAtEnd {
                    options.append((segmentCost, piece))
                }
                if mayBeCut, end == n, piece.count >= 3, let full = completion(of: piece, after: before.words.last) {
                    options.append((segmentCost + 0.5, full))
                }
                // An unknown stretch costs a little more than its letters, so two unknown stretches side by side
                // always lose to one.
                for (cost, text) in options {
                    let total = before.cost + cost
                    if let current = best[end], current.cost <= total { continue }
                    best[end] = (total, before.words + [text])
                }
            }
        }
        return mergingShortNames(best[n]?.words ?? [word])
    }

    /// A short name between two unknown stretches is part of one unknown name: "zo · usha · qx" is "zoushaqx".
    static func mergingShortNames(_ words: [String]) -> [String] {
        let dictionary = MerchantLexicon.dictionary
        var result = words
        var index = 1
        while index + 1 < result.count {
            let word = result[index]
            if word.count <= 4, MerchantLexicon.names.contains(word),
               !dictionary.contains(result[index - 1]), !dictionary.contains(result[index + 1]) {
                result.replaceSubrange(index - 1...index + 1, with: [result[index - 1...index + 1].joined()])
            } else {
                index += 1
            }
        }
        return result
    }

    /// Whether the letters from `start` to the end are only company suffixes ("pvtltd").
    static func endsInNoise(_ letters: [Character], from start: Int) -> Bool {
        var rest = String(letters[start...])
        while !rest.isEmpty {
            guard let suffix = MerchantLexicon.noise.first(where: { $0.count >= 3 && rest.hasPrefix($0) }) else { return false }
            rest.removeFirst(suffix.count)
        }
        return true
    }

    /// The known word a cut-off last word stands for. One that forms a phrase with the word before wins
    /// ("filling" + "sta" → "station"), then the shortest.
    static func completion(of prefix: String, after previous: String?) -> String? {
        let candidates = MerchantLexicon.completions.filter { $0.count > prefix.count && $0.hasPrefix(prefix) }
        if let previous, let phrase = candidates.first(where: { MerchantLexicon.phraseConcept["\(previous) \($0)"] != nil }) {
            return phrase
        }
        return candidates.first
    }

    // MARK: Meanings

    /// Longest phrase first, left to right. A word belongs to at most one phrase.
    static func findConcepts(_ tokens: [String]) -> [String] {
        var concepts: [String] = []
        var index = 0
        while index < tokens.count {
            var matched = false
            for length in stride(from: min(MerchantLexicon.longestPhrase, tokens.count - index), through: 1, by: -1) {
                let phrase = tokens[index..<index + length].joined(separator: " ")
                if let concept = MerchantLexicon.phraseConcept[phrase] {
                    if !concepts.contains(concept) { concepts.append(concept) }
                    index += length
                    matched = true
                    break
                }
            }
            if !matched { index += 1 }
        }
        return concepts
    }
}

/// Thread-safe memo of analyses. Small: one entry per distinct merchant name.
private final class AnalysisCache: @unchecked Sendable {
    private var values: [String: MerchantAnalysis] = [:]
    private let lock = NSLock()

    func value(for name: String) -> MerchantAnalysis? {
        lock.lock()
        defer { lock.unlock() }
        return values[name]
    }

    func store(_ value: MerchantAnalysis, for name: String) {
        lock.lock()
        defer { lock.unlock() }
        if values.count > 5_000 { values.removeAll() }
        values[name] = value
    }
}
