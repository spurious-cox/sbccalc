import Foundation

enum Seat: String, CaseIterable { case n = "N", s = "S", e = "E", w = "W"
    var isNS: Bool { self == .n || self == .s } }
enum Vulnerability: String, CaseIterable { case none = "None", ns = "NS", ew = "EW", both = "Both"
    func applies(toNS: Bool) -> Bool { self == .both || (toNS ? self == .ns : self == .ew) } }
enum ScoringMethod: String, CaseIterable, Identifiable {
    case duplicate = "Duplicate", chicago = "Chicago", rubber = "Rubber"
    var id: String { rawValue }
}

/// {1-7}{C D H S N}{X | XX}
struct Contract: Equatable {
    let level: Int
    let strain: Character
    let doubling: Int        // 1, 2 (doubled) or 4 (redoubled)

    init?(_ text: String) {
        var rest = Substring(text.uppercased())
        guard let first = rest.popFirst(), let level = Int(String(first)), (1...7).contains(level),
              let strain = rest.popFirst(), "CDHSN".contains(strain) else { return nil }
        switch rest {
        case "": doubling = 1
        case "X": doubling = 2
        case "XX": doubling = 4
        default: return nil
        }
        self.level = level
        self.strain = strain
    }
}

/// The result as typed: a positive number is the level made (tricks over six), and one below
/// the contract's level is down by the difference. A negative number is the tricks down.
enum Outcome: Equatable { case made(over: Int), down(Int)
    static func parse(_ text: String, for contract: Contract) -> Outcome? {
        guard let n = Int(text) else { return nil }
        if n > 0 {
            guard n <= 7 else { return nil }
            return n >= contract.level ? .made(over: n - contract.level) : .down(contract.level - n)
        }
        return n < 0 && -n <= contract.level + 6 ? .down(-n) : nil
    }
}

struct DealScore: Equatable {
    var toNS: Bool           // which side receives the points
    var total: Int
    var below: Int           // trick points that count toward game (rubber)
    var above: Int { total - below }
}

func score(contract c: Contract, declarer: Seat, vulnerability: Vulnerability,
           outcome: Outcome, method: ScoringMethod) -> DealScore {
    let vul = vulnerability.applies(toNS: declarer.isNS)
    switch outcome {
    case .down(let n):
        var points = 0
        if c.doubling == 1 {
            points = n * (vul ? 100 : 50)
        } else {
            for i in 1...n {
                if vul { points += i == 1 ? 200 : 300 }
                else { points += i == 1 ? 100 : (i <= 3 ? 200 : 300) }
            }
            points *= c.doubling / 2
        }
        return DealScore(toNS: !declarer.isNS, total: points, below: 0)

    case .made(let over):
        let perTrick = (c.strain == "C" || c.strain == "D") ? 20 : 30
        let tricks = (c.level * perTrick + (c.strain == "N" ? 10 : 0)) * c.doubling
        var total = tricks
        total += over * (c.doubling == 1 ? perTrick : (vul ? 100 : 50) * c.doubling)
        if c.level == 6 { total += vul ? 750 : 500 }
        if c.level == 7 { total += vul ? 1500 : 1000 }
        if c.doubling == 2 { total += 50 }
        if c.doubling == 4 { total += 100 }
        // Game and part-score bonuses belong to duplicate and Chicago, not rubber.
        if method != .rubber { total += tricks >= 100 ? (vul ? 500 : 300) : 50 }
        return DealScore(toNS: declarer.isNS, total: total, below: tricks)
    }
}
