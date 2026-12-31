import Foundation
import NaturalLanguage

enum SensitiveKind: String, CaseIterable {
    case name, birthDate, phone, email, address, idNumber, link

    var label: String {
        switch self {
        case .name: return "Name"
        case .birthDate: return "Date"
        case .phone: return "Phone number"
        case .email: return "Email"
        case .address: return "Address"
        case .idNumber: return "ID number"
        case .link: return "Link"
        }
    }

    /// Stands in for the detail when the text is copied.
    var token: String { "[\(label.lowercased())]" }
}

/// Finds personal details in text, entirely on the phone. Several detectors
/// overlap on purpose: hiding too much can be undone with a tap, but a missed
/// name can't be unshared.
enum SensitiveFinder {
    struct Match: Equatable {
        var kind: SensitiveKind
        var range: Range<String.Index>
    }

    static func find(in text: String) -> [Match] {
        merge(patterns(in: text) + readBothWays(text, with: dataDetectors) + readBothWays(text, with: people))
    }

    /// Runs a detector on the text as laid out and again as one long line, so
    /// a detail that wraps is still seen whole.
    private static func readBothWays(_ text: String, with detect: (String) -> [Match]) -> [Match] {
        let oneLine = String(text.map { $0.isNewline ? " " : $0 })
        let unwrapped = detect(oneLine).map { match in
            let start = text.index(text.startIndex, offsetBy: oneLine.distance(from: oneLine.startIndex, to: match.range.lowerBound))
            let length = oneLine.distance(from: match.range.lowerBound, to: match.range.upperBound)
            return Match(kind: match.kind, range: start..<text.index(start, offsetBy: length))
        }
        return detect(text) + unwrapped
    }

    // MARK: - Detectors

    private static let streets = "St|Street|Rd|Road|Ave|Avenue|Dr|Drive|Cres|Crescent|Ct|Court|Pl|Place|Ln|Lane|Tce|Terrace|Way|Pde|Parade|Hwy|Highway|Blvd|Boulevard|Cl|Close|Cct|Circuit|Gr|Grove|Loop|Mews|Rise"
    private static let states = "WA|NSW|VIC|QLD|SA|TAS|ACT|NT"
    private static let person = "[A-Z][A-Za-z'\u{2019}-]+(?: [A-Z][A-Za-z'\u{2019}-]+){0,2}"

    /// Most specific first: when two overlap, the first keeps its label.
    private static let rules: [(kind: SensitiveKind, pattern: String)] = [
        (.email, #"[\w.+-]+@[\w-]+(?:\.[\w-]+)+"#),
        // Medicare: 4 digits, 5 digits, a check digit and an optional reference.
        (.idNumber, #"\b\d{4}[\s-]?\d{5}[\s-]?\d(?:[ /-]?\d)?\b(?![ -]?\d)"#),
        (.phone, #"(?:\+61[\s-]?|\b0)[2-478](?:[\s-]?\d){8}\b"#),
        (.phone, #"\b1[38]00(?:[\s-]?\d){6}\b"#),
        (.birthDate, #"\b\d{1,2}[/.-]\d{1,2}[/.-](?:\d{4}|\d{2})\b"#),
        (.birthDate, #"\b\d{1,2}(?:st|nd|rd|th)? (?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*,? \d{4}\b"#),
        // A street address, with the suburb, state and postcode when they follow.
        (.address, #"\b(?:(?:Unit|Apt|Flat) ?)?\d+[A-Za-z]?(?:/\d+)?\s+(?:[A-Z][\w'-]+\s+){1,3}(?:\#(streets))\b\.?(?:,?\s+(?:[A-Z][\w'-]+\s+){1,3}(?:\#(states))(?:\s+\d{4})?\b)?"#),
        (.address, #"\b(?:[A-Z][\w'-]+ ){1,3}(?:\#(states)) \d{4}\b"#),
        (.idNumber, #"\b\d{6,}\b"#),
        (.name, #"\b(?:Mr|Mrs|Ms|Miss|Mx|Dr|Prof|Master)\.? \#(person)"#),
        (.name, #"(?<=\b(?i:name|patient|contact|carer|mother|father|daughter|son|wife|husband|partner)(?:: | is |, | ))\#(person)"#),
    ]

    private static let expressions = rules.map { (kind: $0.kind, regex: try! NSRegularExpression(pattern: $0.pattern)) }

    private static func patterns(in text: String) -> [Match] {
        expressions.flatMap { kind, regex in
            regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { result in
                Range(result.range, in: text).map { Match(kind: kind, range: $0) }
            }
        }
    }

    private static func dataDetectors(in text: String) -> [Match] {
        let types: NSTextCheckingResult.CheckingType = [.phoneNumber, .address, .link]
        guard let detector = try? NSDataDetector(types: types.rawValue) else { return [] }
        return detector.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { result in
            guard let range = Range(result.range, in: text) else { return nil }
            switch result.resultType {
            case .phoneNumber: return Match(kind: .phone, range: range)
            case .address: return Match(kind: .address, range: range)
            default: return Match(kind: result.url?.scheme == "mailto" ? .email : .link, range: range)
            }
        }
    }

    private static func people(in text: String) -> [Match] {
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text
        var matches: [Match] = []
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType,
                             options: [.omitWhitespace, .omitPunctuation, .joinNames]) { tag, range in
            if tag == .personalName {
                matches.append(Match(kind: .name, range: withoutHeading(range, in: text)))
            }
            return true
        }
        return matches
    }

    /// Drops a heading the tagger ran into the name, as in "Jane Citizen DOB".
    private static func withoutHeading(_ range: Range<String.Index>, in text: String) -> Range<String.Index> {
        let words = text[range].split(whereSeparator: \.isWhitespace)
        guard let last = words.last, words.count > 1, last.count > 1,
              last.allSatisfy(\.isUppercase), !words[0].allSatisfy(\.isUppercase) else { return range }
        return range.lowerBound..<words[words.count - 2].endIndex
    }

    /// Joins overlapping matches so together they still cover everything found.
    private static func merge(_ matches: [Match]) -> [Match] {
        var merged: [Match] = []
        for match in matches {
            var match = match
            while let index = merged.firstIndex(where: { $0.range.overlaps(match.range) }) {
                let other = merged.remove(at: index)
                match.kind = other.kind
                match.range = min(match.range.lowerBound, other.range.lowerBound)
                    ..< max(match.range.upperBound, other.range.upperBound)
            }
            merged.append(match)
        }
        return merged.sorted { $0.range.lowerBound < $1.range.lowerBound }
    }
}
