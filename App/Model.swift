import SwiftUI

enum Field: CaseIterable { case contract, result }

/// What is on the screen: the two typed fields, the two radio groups and the cursor.
struct Deal {
    var contract = ""
    var result = ""
    var declarer: Seat?
    var vulnerability: Vulnerability?
    var field: Field = .contract
    var cursor = 0
    var selected = false       // the whole field is selected (after a tab)

    subscript(f: Field) -> String {
        get { f == .contract ? contract : result }
        set { if f == .contract { contract = newValue } else { result = newValue } }
    }

    /// Only keystrokes that can still lead to a valid entry are accepted.
    static func accepts(_ text: String, in field: Field) -> Bool {
        let pattern = field == .contract ? "^([1-7]([CDHSN]X{0,2})?)?$" : "^(-(1[0-3]?|[2-9])?|[1-7])?$"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    mutating func type(_ key: Character) {
        var text = selected ? "" : self[field]
        var at = selected ? 0 : min(cursor, text.count)
        text.insert(key, at: text.index(text.startIndex, offsetBy: at))
        at += 1
        guard Deal.accepts(text, in: field) else { return }
        self[field] = text
        cursor = at
        selected = false
    }

    mutating func delete(forward: Bool) {
        if selected { self[field] = ""; cursor = 0; selected = false; return }
        var text = self[field]
        let at = forward ? cursor : cursor - 1
        guard at >= 0, at < text.count else { return }
        text.remove(at: text.index(text.startIndex, offsetBy: at))
        self[field] = text
        cursor = at
    }

    mutating func move(by steps: Int) {
        cursor = max(0, min(self[field].count, (selected ? (steps < 0 ? 0 : self[field].count) : cursor) + (selected ? 0 : steps)))
        selected = false
    }

    mutating func selectAll() { selected = !self[field].isEmpty; cursor = self[field].count }

    mutating func paste(_ text: String) {
        for c in text.uppercased() where !c.isWhitespace { type(c) }
    }

    mutating func tab() {       // two fields, so back and forward both go to the other one
        field = field == .contract ? .result : .contract
        selected = !self[field].isEmpty
        cursor = self[field].count
    }

    var parsed: Contract? { Contract(contract) }

    func score(_ method: ScoringMethod) -> DealScore? {
        guard let c = parsed, let declarer, let vulnerability, let outcome = Outcome.parse(result, for: c)
        else { return nil }
        return sharedScore(c, declarer, vulnerability, outcome, method)
    }

    /// Why a finished-looking result cannot be scored.
    var problem: String? {
        guard let c = parsed, !result.isEmpty, result != "-", Outcome.parse(result, for: c) == nil else { return nil }
        return "For this contract the result is 1 to 7, or -1 to -\(c.level + 6)."
    }
}

private func sharedScore(_ c: Contract, _ d: Seat, _ v: Vulnerability, _ o: Outcome, _ m: ScoringMethod) -> DealScore {
    score(contract: c, declarer: d, vulnerability: v, outcome: o, method: m)
}
