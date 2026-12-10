import XCTest
@testable import BudgetCore

/// Compares the category models on a real export. Runs only when HISAAB_EXPORT names a local export file,
/// so it never runs in CI and no personal data is committed. Prints a report; asserts nothing about accuracy.
///
///     HISAAB_EXPORT=/path/to/Hisaab-export.json swift test --filter LocalExportEvaluationTests
final class LocalExportEvaluationTests: XCTestCase {
    func testCompareModelsOnExport() throws {
        guard let path = ProcessInfo.processInfo.environment["HISAAB_EXPORT"] else {
            throw XCTSkip("Set HISAAB_EXPORT to an export file to run this")
        }
        let ledger = try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata")!

        var variants: [(String, LearningModel)] = [("legacy (shipped)", .legacy)]
        var keyOnly = LearningModel.legacy
        keyOnly.semantic = true
        keyOnly.weights[.merchantWord] = 0
        variants.append(("legacy features + new merchant key", keyOnly))
        var semanticOldWeights = LearningModel.current
        semanticOldWeights.weights[.merchantAmount] = 2.5
        semanticOldWeights.weights[.smsWord] = 0.15
        variants.append(("words+meanings, old weights, SMS words", semanticOldWeights))
        var withSMS = LearningModel.current
        withSMS.weights[.smsWord] = 0.15
        variants.append(("current + SMS words", withSMS))
        var noParents = LearningModel.current
        noParents.weights[.parentConcept] = 0
        variants.append(("current without parent concepts", noParents))
        var noConcepts = LearningModel.current
        noConcepts.weights[.concept] = 0
        noConcepts.weights[.parentConcept] = 0
        variants.append(("current without concepts (words only)", noConcepts))
        variants.append(("current", .current))

        let names = Dictionary(uniqueKeysWithValues: ledger.categories.map { ($0.id, $0.name) })
        let byID = Dictionary(uniqueKeysWithValues: ledger.transactions.map { ($0.id, $0) })
        var output = "\n=== Model comparison: \(ledger.transactions.count) entries ===\n"
        output += "model | tested | top1 | top3 | known top1 (n) | new top1 (n) | new top3 | auto (right) | auto precision\n"
        var recordsByModel: [String: [CategoryPredictor.ReplayRecord]] = [:]
        for (name, model) in variants {
            let records = CategoryPredictor(ledger: ledger, calendar: calendar, model: model).replayRecords()
            recordsByModel[name] = records
            output += "\(name) | " + summary(records) + "\n"
        }

        let current = recordsByModel["current"] ?? []
        for name in ["legacy (shipped)", "current"] {
        output += "\n--- calibration, \(name) (top-1 confidence → how often right) ---\n"
        for (low, high) in [(0.0, 0.3), (0.3, 0.45), (0.45, 0.6), (0.6, 0.75), (0.75, 1.01)] {
            let bucket = (recordsByModel[name] ?? []).filter { (low..<high).contains($0.prediction.candidates.first?.confidence ?? 0) }
            guard !bucket.isEmpty else { continue }
            let right = bucket.filter { $0.prediction.candidates.first?.categoryID == $0.label }.count
            let mean = bucket.compactMap { $0.prediction.candidates.first?.confidence }.reduce(0, +) / Double(bucket.count)
            output += String(format: "%.2f–%.2f: n=%d mean %.2f right %.0f%%\n", low, high, bucket.count, mean,
                             100 * Double(right) / Double(bucket.count))
        }
        }

        output += "\n--- top-3 changes (legacy → current) ---\n"
        let legacyTop3 = Dictionary(uniqueKeysWithValues: (recordsByModel["legacy (shipped)"] ?? []).map { record in
            (record.id, record.prediction.candidates.contains { $0.categoryID == record.label })
        })
        for record in current {
            let now = record.prediction.candidates.contains { $0.categoryID == record.label }
            guard let before = legacyTop3[record.id], before != now else { continue }
            let entry = byID[record.id]
            output += "\(now ? "gained" : "LOST  ") \(entry?.merchant ?? "-") \(entry?.amount ?? 0) label \(names[record.label] ?? "?") "
                + "top3 now: \(record.prediction.candidates.map { names[$0.categoryID] ?? "?" }.joined(separator: ", "))\n"
        }

        // Entry by entry: where the current model differs from the shipped one.
        output += "\n--- changed guesses (legacy → current) ---\n"
        let legacy = Dictionary(uniqueKeysWithValues: (recordsByModel["legacy (shipped)"] ?? []).map { ($0.id, $0) })
        for record in current {
            guard let old = legacy[record.id] else { continue }
            let oldTop = old.prediction.candidates.first?.categoryID
            let newTop = record.prediction.candidates.first?.categoryID
            guard oldTop != newTop || old.prediction.autoAssign != record.prediction.autoAssign else { continue }
            let verdict: String
            switch (oldTop == record.label, newTop == record.label) {
            case (false, true): verdict = "FIXED "
            case (true, false): verdict = "BROKE "
            case (true, true): verdict = "same  "
            case (false, false): verdict = "still wrong"
            }
            let entry = byID[record.id]
            let analysis = MerchantText.analyze(entry?.merchant)
            let label = names[record.label] ?? "?"
            func describe(_ p: CategoryPrediction) -> String {
                let top = p.candidates.first
                return "\(names[top?.categoryID ?? UUID()] ?? "-") \(String(format: "%.2f", top?.confidence ?? 0))\(p.autoAssign ? " auto" : "")"
            }
            output += "\(verdict) \(entry?.merchant ?? "-") \(entry?.amount ?? 0) [\(analysis.concepts.joined(separator: ","))] "
                + "label \(label): \(describe(old.prediction)) → \(describe(record.prediction))\n"
        }

        output += "\n--- confident mistakes, current (≥ 0.6) ---\n"
        for record in current {
            guard let top = record.prediction.candidates.first, top.confidence >= 0.6, top.categoryID != record.label else { continue }
            let entry = byID[record.id]
            output += "\(entry?.merchant ?? "-") \(entry?.amount ?? 0) label \(names[record.label] ?? "?") guessed "
                + "\(names[top.categoryID] ?? "?") \(String(format: "%.2f", top.confidence)) "
                + "(\(record.sameMerchantLabels) earlier labels for this merchant)\n"
        }

        output += "\n--- how merchant names were read ---\n"
        var seen = Set<String>()
        for entry in ledger.transactions {
            guard let merchant = entry.merchant, seen.insert(merchant).inserted else { continue }
            let analysis = MerchantText.analyze(merchant)
            output += "\(merchant) → \(analysis.tokens.joined(separator: " · ")) | key \(analysis.key ?? "-") | "
                + "\(analysis.concepts.joined(separator: ",")) \(analysis.parentConcepts.isEmpty ? "" : "⊂ " + analysis.parentConcepts.joined(separator: ","))\n"
        }
        print(output)
    }

    private func summary(_ records: [CategoryPredictor.ReplayRecord]) -> String {
        func top1(_ r: [CategoryPredictor.ReplayRecord]) -> Int { r.filter { $0.prediction.candidates.first?.categoryID == $0.label }.count }
        func top3(_ r: [CategoryPredictor.ReplayRecord]) -> Int { r.filter { record in record.prediction.candidates.contains { $0.categoryID == record.label } }.count }
        func pct(_ a: Int, _ b: Int) -> String { b == 0 ? "-" : String(format: "%.0f%%", 100 * Double(a) / Double(b)) }
        let known = records.filter { $0.sameMerchantLabels > 0 }
        let new = records.filter { $0.sameMerchantLabels == 0 }
        let auto = records.filter { $0.prediction.autoAssign }
        let autoRight = top1(auto)
        return "\(records.count) | \(pct(top1(records), records.count)) | \(pct(top3(records), records.count)) | "
            + "\(pct(top1(known), known.count)) (\(known.count)) | \(pct(top1(new), new.count)) (\(new.count)) | "
            + "\(pct(top3(new), new.count)) | \(auto.count) (\(autoRight)) | \(pct(autoRight, auto.count))"
    }
}
