import XCTest
@testable import BudgetCore

final class MerchantTextTests: XCTestCase {
    private func tokens(_ name: String) -> [String] { MerchantText.analyze(name).tokens }
    private func key(_ name: String) -> String? { MerchantText.analyze(name).key }
    private func concepts(_ name: String) -> [String] { MerchantText.analyze(name).concepts }

    // MARK: Splitting

    func testMergedNamesAreSplitIntoWords() {
        XCTAssertEqual(tokens("RAMUFILLINGSTATION"), ["ramu", "filling", "station"])
        XCTAssertEqual(tokens("GOPIMEDICALHALL"), ["gopi", "medical", "hall"])
        XCTAssertEqual(tokens("DEMOVADAPAV"), ["demo", "vada", "pav"])
        XCTAssertEqual(tokens("ACMETRADINGCO"), ["acme", "trading"])
    }

    func testMixedCaseStartsNewWords() {
        XCTAssertEqual(tokens("DemoDailyNeedStore"), ["demo", "daily", "need", "store"])
        XCTAssertEqual(tokens("TestBhaifastfood"), ["test", "bhai", "fast", "food"])
    }

    func testACutOffLastWordIsCompleted() {
        XCTAssertEqual(tokens("RAMUKAITHFILLINGSTA"), ["ramukaith", "filling", "station"])
        XCTAssertEqual(tokens("DEMOSAMPLEMILKPROD"), ["demosample", "milk", "product"])
        // A short name was not cut off: its last word is left as it is.
        XCTAssertEqual(tokens("DEMOMILKPROD"), ["demo", "milk", "prod"])
    }

    func testSurnamesAndSuffixesAtTheEndAreSplitOff() {
        XCTAssertEqual(tokens("ZORBLAXBEG"), ["zorblax", "beg"])
        XCTAssertEqual(key("DEMOSHOPPVTLTD"), "demo shop")
        XCTAssertEqual(key("Netflix"), "netflix")
    }

    func testUnknownNamesAreNotChoppedUp() {
        // "usha" is a known name, but not in the middle of an unknown one.
        XCTAssertEqual(tokens("ZOUSHAQX"), ["zoushaqx"])
        XCTAssertEqual(tokens("ZORBLAX"), ["zorblax"])
        XCTAssertEqual(tokens("Qwertyuiop"), ["qwertyuiop"])
    }

    func testShortWordsAreNotFoundInsideOtherWords() {
        // "tea" and "gas" are known words, but not when cut out of a merged name.
        XCTAssertEqual(concepts("STEAMWORKS"), [])
        XCTAssertEqual(concepts("VEGASXYZ"), [])
        XCTAssertEqual(concepts("Tea Point"), ["eatery"])
    }

    // MARK: Key

    func testKeyIsTheSameAcrossSpellingsAndGateways() {
        XCTAssertEqual(key("ZOMATOLIMITED"), "zomato")
        XCTAssertEqual(key("Zomato Ltd"), "zomato")
        XCTAssertEqual(key("ZOMATOCYBS"), "zomato")
        XCTAssertEqual(key("zomato@ybl"), "zomato")
        XCTAssertEqual(key("Demo Railways Services"), key("Demo Railways"))
        XCTAssertEqual(key("BLINK"), key("BLINKIT"))
    }

    func testKeyKeepsAccountDigits() {
        XCTAssertEqual(key("A/c **1234"), "1234")
        XCTAssertNotEqual(key("A/c 1234"), key("A/c 5678"))
    }

    func testKeyFallsBackWhenEveryWordIsNoise() {
        XCTAssertEqual(key("Limited"), "limited")
        XCTAssertNil(key(""))
    }

    // MARK: Meanings

    func testSynonymsShareAConcept() {
        XCTAssertEqual(concepts("RAMUKAITHFILLINGSTA"), ["fuel"])
        XCTAssertEqual(concepts("HP PETROL PUMP"), ["fuel"])
        XCTAssertEqual(concepts("Demo Service Station"), ["fuel"])
        XCTAssertEqual(concepts("GOPIMEDICALHALL"), concepts("Demo Chemists"))
        XCTAssertEqual(concepts("DemoDailyNeedStore"), ["grocery"])
        XCTAssertEqual(concepts("ZOMATOCYBS"), ["food delivery"])
    }

    func testParentsLinkRelatedConcepts() {
        let fuel = MerchantText.analyze("Demo Petrol Pump")
        let tyres = MerchantText.analyze("Demo Tyre House")
        XCTAssertEqual(fuel.parentConcepts, ["vehicle"])
        XCTAssertEqual(tyres.parentConcepts, ["vehicle"])
        XCTAssertEqual(MerchantText.analyze("Demo Fast Food").parentConcepts, ["food"])
        XCTAssertEqual(MerchantText.analyze("SWIGGY").parentConcepts, ["food"])
    }

    func testPeopleAndAccounts() {
        XCTAssertEqual(concepts("TESTKUMAR"), ["person"])
        XCTAssertEqual(concepts("Demo Singh"), ["person"])
        // A business word wins over a name in the shop's name.
        XCTAssertEqual(concepts("Sharma General Store"), ["grocery"])
        XCTAssertEqual(concepts("A/c **1234"), ["account transfer"])
    }

    func testLexiconHasNoPhraseInTwoConcepts() {
        var seen: [String: String] = [:]
        for (concept, phrases) in MerchantLexicon.concepts {
            for phrase in phrases {
                XCTAssertNil(seen[phrase], "\(phrase) is in \(concept) and \(seen[phrase] ?? "")")
                seen[phrase] = concept
            }
        }
        // A parent is a broader meaning, never another concept, so there are no loops.
        for (concept, parent) in MerchantLexicon.parents {
            XCTAssertNil(MerchantLexicon.concepts[parent], "\(concept) → \(parent) is itself a concept")
        }
    }

    // MARK: Learning

    func testCardBillIsOnlySuggestedForBankOrCardPayments() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        func date(_ day: Int) -> Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12))! }

        var ledger = Ledger()
        let travel = try XCTUnwrap(ledger.addCategory(named: "Travel"))
        let labels: [(String, Decimal, UUID)] = [
            ("Demo Card Services", 4000, SpendCategory.creditCardBillID), ("Demo Card Services", 5000, SpendCategory.creditCardBillID),
            ("DEMO RAILWAYS", 1500, travel.id),
        ]
        for (day, (merchant, amount, category)) in labels.enumerated() {
            let entry = Spend(amount: amount, date: date(day + 1), merchant: merchant)
            ledger.add(entry, calendar: calendar)
            ledger.setCategory(category, for: [entry.id])
        }
        let predictor = CategoryPredictor(ledger: ledger, calendar: calendar)
        let ticket = try XCTUnwrap(predictor.predict(Spend(amount: 4500, date: date(10), merchant: "Demo Travels")))
        XCTAssertFalse(ticket.candidates.contains { $0.categoryID == SpendCategory.creditCardBillID })
        XCTAssertEqual(ticket.candidates.reduce(0) { $0 + $1.confidence }, 1, accuracy: 0.0001)

        let bill = try XCTUnwrap(predictor.predict(Spend(amount: 4500, date: date(10), merchant: "Demo Bank")))
        XCTAssertEqual(bill.candidates.first?.categoryID, SpendCategory.creditCardBillID)
        let byText = Spend(amount: 4500, date: date(10), merchant: "Demo Pay", rawText: "Payment of Rs 4500 towards your credit card")
        XCTAssertTrue(CategoryPredictor.mayBeCardBill(byText))
    }

    func testALabelOnOneSynonymTeachesTheOther() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        func date(_ day: Int) -> Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12))! }

        var ledger = Ledger()
        let fuel = try XCTUnwrap(ledger.addCategory(named: "Car"))
        let food = try XCTUnwrap(ledger.addCategory(named: "Food"))
        let pairs: [(String, Decimal, SpendCategory)] = [
            ("RAMUKAITHFILLINGSTA", 500, fuel), ("DEMO SNACKS", 480, food),
            ("Demo Service Station", 520, fuel), ("TESTBHAIFASTFOOD", 510, food),
        ]
        for (day, (merchant, amount, category)) in pairs.enumerated() {
            let entry = Spend(amount: amount, date: date(day + 1), merchant: merchant)
            ledger.add(entry, calendar: calendar)
            ledger.setCategory(category.id, for: [entry.id])
        }
        let new = Spend(amount: 495, date: date(10), merchant: "HP PETROL PUMP")
        let semantic = try XCTUnwrap(CategoryPredictor(ledger: ledger, calendar: calendar, model: .current).predict(new))
        XCTAssertEqual(semantic.candidates.first?.categoryID, fuel.id)
        XCTAssertGreaterThan(semantic.candidates.first?.confidence ?? 0, 0.6)
    }
}
