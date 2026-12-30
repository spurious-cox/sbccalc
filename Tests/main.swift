var failures = 0, count = 0
func check(_ c: String, _ r: String, _ vul: Bool, _ expected: Int, _ method: ScoringMethod = .duplicate) {
    count += 1
    let contract = Contract(c)!
    let s = score(contract: contract, declarer: .n, vulnerability: vul ? .ns : .none,
                  outcome: Outcome.parse(r, for: contract)!, method: method)
    let signed = s.toNS ? s.total : -s.total
    if signed != expected { failures += 1; print("FAIL \(c) \(r) vul=\(vul): \(signed), expected \(expected)") }
}
check("1C", "1", false, 70);    check("2H", "2", false, 110);   check("2H", "3", true, 140)
check("3N", "3", false, 400);   check("3N", "3", true, 600);    check("3N", "4", false, 430)
check("4S", "4", false, 420);   check("4H", "5", true, 650);    check("5D", "5", false, 400)
check("1N", "1", false, 90);    check("6H", "6", false, 980);   check("6S", "6", true, 1430)
check("6N", "7", true, 1470);   check("7N", "7", false, 1520);  check("7N", "7", true, 2220)
check("7C", "7", false, 1440);  check("2SX", "2", false, 470);  check("1NX", "1", true, 180)
check("2HX", "3", false, 570);  check("1CXX", "1", false, 230); check("4SXX", "5", true, 1480)
check("7NXX", "7", true, 2980)
check("4S", "-1", false, -50);  check("4S", "-2", true, -200)
check("4SX", "-1", false, -100); check("4SX", "-2", false, -300); check("4SX", "-3", false, -500)
check("4SX", "-4", false, -800); check("4SX", "-5", false, -1100); check("4SX", "-1", true, -200)
check("4SX", "-3", true, -800);  check("4SXX", "-4", false, -1600); check("7NXX", "-13", true, -7600)
check("4S", "3", false, -50);   check("4S", "2", true, -200);   check("4SX", "1", false, -500)
check("7N", "1", false, -300);  check("2H", "1", true, -100)
check("3N", "3", false, 100, .rubber); check("4S", "5", true, 150, .rubber); check("6H", "6", false, 680, .rubber)
check("3N", "3", false, 400, .chicago)
count += 1
let d = score(contract: Contract("4S")!, declarer: .e, vulnerability: .ns, outcome: .made(over: 0), method: .duplicate)
if d != DealScore(toNS: false, total: 420, below: 120) { failures += 1; print("FAIL declarer side", d) }
for bad in ["8C", "0N", "3Z", "3NXXX", "", "3"] { count += 1; if Contract(bad) != nil { failures += 1; print("FAIL accepted", bad) } }
let four = Contract("4S")!
for bad in ["8", "0", "-11", "-", "x"] { count += 1; if Outcome.parse(bad, for: four) != nil { failures += 1; print("FAIL result accepted", bad) } }
print("\(count - failures) of \(count) passed")
