# SBCCalc 1.0.2

Simple Bridge Contract Calc: a contract bridge score calculator for iPhone, iPad and Mac.

Enter the contract, pick the declarer and the vulnerability, and type the result. The score appears
under North-South or East-West.

- **Contract:** level 1-7, strain C D H S or N, then X or XX if doubled or redoubled.
- **Result:** the level made (`4` for four), or a minus number for tricks down. A number below the
  contract's level counts as down by the difference.
- **Scoring:** Duplicate, Chicago or Rubber, chosen with the gear.
- **Privacy:** nothing is collected. See [PRIVACY.md](PRIVACY.md).
- **Keypad:** drag it by its frame. On a Mac you can also use the keyboard.

Requires iOS 17 or macOS 14 or later.

## Building

    xcodegen generate
    open SBCCalc.xcodeproj

The scoring checks run with:

    swiftc App/Scoring.swift Tests/main.swift -o sbccalctest && ./sbccalctest

Problems and suggestions: please open an issue.
