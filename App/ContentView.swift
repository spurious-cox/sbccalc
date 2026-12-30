import SwiftUI

/// Everything is laid out on a canvas the size of the design drawing, then scaled to the screen.
let canvas = CGSize(width: 1357, height: 1000)
private let gray = Color(white: 0.82)

private func label(_ size: CGFloat) -> Font { .custom("HelveticaNeue-Bold", fixedSize: size) }
private func mono(_ size: CGFloat) -> Font { .custom("PTMono-Regular", fixedSize: size) }

struct ContentView: View {
    #if os(macOS)
    var closeButton = true              // DISMISS is a Mac thing; iOS apps don't quit themselves
    #else
    var closeButton = false
    #endif
    @State var deal = Deal()
    @AppStorage("scoringMethod") private var method: ScoringMethod = .duplicate
    @State private var showSettings = false
    @State private var keyboardOffset = CGSize.zero
    @State private var dragStart: CGSize?
    @FocusState private var focused: Bool

    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0" }

    var body: some View {
        GeometryReader { screen in
            let scale = min(screen.size.width / canvas.width, screen.size.height / canvas.height)
            page
                .frame(width: canvas.width, height: canvas.height)
                .scaleEffect(scale)
                .frame(width: screen.size.width, height: screen.size.height)
        }
        .background(Color.white)
        .foregroundStyle(.black)
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onAppear { focused = true }
        .onKeyPress(phases: .down) { press in hardware(press) }
        .sheet(isPresented: $showSettings) { SettingsView(method: $method) }
    }

    private var page: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            Text("SBCCalc \(version)").font(mono(56)).fixedSize().position(x: 265, y: 75)
            Button { showSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 54)).frame(width: 90, height: 90)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
            .position(x: 628, y: 76)
            Text("©2027 Tim McCoy").font(mono(56)).fixedSize().position(x: 961, y: 75)

            title("Contract", 246, 199)
            field(.contract, x: 472, y: 199, width: 165)
            hint("{1-7}{CDHSN}{XX}", 447, 267)

            title("BY", 692, 199)
            ForEach(Array(Seat.allCases.enumerated()), id: \.element) { i, seat in
                radio(deal.declarer == seat, "Declarer \(seat.rawValue)", x: 788 + CGFloat(i) * 130, y: 200) {
                    deal.declarer = seat
                }
                hint(seat.rawValue, 786 + CGFloat(i) * 128, 262)
            }

            title("Vulnerability", 399, 379)
            ForEach(Array(Vulnerability.allCases.enumerated()), id: \.element) { i, v in
                radio(deal.vulnerability == v, "Vulnerable: \(v.rawValue)", x: 669 + CGFloat(i) * 130, y: 370) {
                    deal.vulnerability = v
                }
                hint(v.rawValue, [676, 799, 936, 1058][i], 430)
            }

            title("Result", 259, 536)
            field(.result, x: 470, y: 539, width: 165)
            hint("{-}N", 464, 610)

            title("Scores", 726, 536)
            let points = deal.score(method)
            scoreBox(points.flatMap { $0.toNS ? $0.total : nil }, "North-South score", x: 919)
            scoreBox(points.flatMap { $0.toNS ? nil : $0.total }, "East-West score", x: 1080)
            hint("N-S", 918, 610)
            hint("E-W", 1071, 610)

            if let problem = deal.problem {
                Text(problem).font(label(32)).foregroundStyle(.red).fixedSize().position(x: 678, y: 972)
            } else if method != .duplicate {
                Text(breakdown(points)).font(label(32)).foregroundStyle(.gray).fixedSize().position(x: 678, y: 972)
            }

            keyboard.offset(keyboardOffset)
        }
        .coordinateSpace(.named("canvas"))
    }

    private func breakdown(_ s: DealScore?) -> String {
        guard method == .rubber, let s else { return "\(method.rawValue) scoring" }
        return "Rubber scoring: \(s.below) below the line, \(s.above) above"
    }

    private func title(_ text: String, _ x: CGFloat, _ y: CGFloat) -> some View {
        Text(text).font(label(52)).foregroundStyle(.red).fixedSize().position(x: x, y: y)
    }

    private func hint(_ text: String, _ x: CGFloat, _ y: CGFloat) -> some View {
        Text(text).font(label(40)).foregroundStyle(gray).fixedSize().position(x: x, y: y)
    }

    private func radio(_ on: Bool, _ name: String, x: CGFloat, y: CGFloat, pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            ZStack {
                Circle().strokeBorder(.black, lineWidth: 6).frame(width: 70, height: 70)
                if on { Circle().fill(.black).frame(width: 40, height: 40) }
            }
            .frame(width: 110, height: 100)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(on ? .isSelected : [])
        .position(x: x, y: y)
    }

    private func field(_ f: Field, x: CGFloat, y: CGFloat, width: CGFloat) -> some View {
        let text = deal[f], active = deal.field == f
        let charWidth: CGFloat = 29              // PT Mono at 48 pt
        let start = (width - CGFloat(text.count) * charWidth) / 2
        return ZStack(alignment: .leading) {
            Rectangle().fill(.white)
            Rectangle().strokeBorder(active ? Color.blue : .black, lineWidth: active ? 6 : 3)
            if active && deal.selected {
                Color.blue.opacity(0.25).frame(width: CGFloat(text.count) * charWidth, height: 60).offset(x: start)
            }
            Text(text).font(mono(48)).fixedSize().offset(x: start)
            if active && !deal.selected {
                Color.blue.frame(width: 4, height: 54).offset(x: start + CGFloat(deal.cursor) * charWidth - 2)
            }
        }
        .frame(width: width, height: 85)
        .contentShape(Rectangle())
        .gesture(SpatialTapGesture().onEnded { tap in
            deal.field = f
            deal.selected = false
            deal.cursor = max(0, min(deal[f].count, Int(((tap.location.x - start) / charWidth).rounded())))
        })
        .accessibilityElement()
        .accessibilityLabel(f == .contract ? "Contract" : "Result")
        .accessibilityValue(text)
        .position(x: x, y: y)
    }

    private func scoreBox(_ value: Int?, _ name: String, x: CGFloat) -> some View {
        ZStack {
            Rectangle().strokeBorder(.black, lineWidth: 3)
            Text(value.map(String.init) ?? "").font(mono(48)).minimumScaleFactor(0.5).lineLimit(1)
        }
        .frame(width: 162, height: 85)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value.map(String.init) ?? "")
        .position(x: x, y: 539)
    }

    // MARK: floating keyboard

    private var keyboard: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 42).fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 42).strokeBorder(.black, lineWidth: 6))
                .frame(width: 1229, height: 220)
                .position(x: 657, y: 828)
                .gesture(drag)
            Text("Floating KBD").font(mono(56)).foregroundStyle(gray).fixedSize()
                .position(x: 618, y: 760).allowsHitTesting(false)

            key("delete.left", "Delete back", symbol: true, x: 110, y: 791) { deal.delete(forward: false) }
            key("delete.right", "Delete forward", symbol: true, x: 110, y: 861) { deal.delete(forward: true) }
            ForEach(Array("-1234567CDHSNX".enumerated()), id: \.offset) { i, c in
                key(c == "-" ? "–" : String(c), c == "-" ? "Minus" : String(c),
                    x: 201 + CGFloat(i) * 71.6, y: 832, width: 76) { deal.type(c) }
            }
            key("arrow.right.to.line", "Next field", symbol: true, x: 201 + 14 * 71.6, y: 832) { deal.tab() }

            if closeButton {
            Button { exit(0) } label: {
                Text("DISMISS").font(label(38))
                    .frame(width: 250, height: 68)
                    .background(Color.white)
                    .overlay(Rectangle().strokeBorder(.black, lineWidth: 5))
                    .contentShape(Rectangle())
            }
            .buttonStyle(KeyStyle())
            .accessibilityLabel("Close SBCCalc")
            .position(x: 657, y: 674)
            }
        }
        .frame(width: canvas.width, height: canvas.height, alignment: .topLeading)
    }

    private func key(_ face: String, _ name: String, symbol: Bool = false, x: CGFloat, y: CGFloat,
                     width: CGFloat = 76, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Rectangle().fill(.white)
                Rectangle().strokeBorder(.black, lineWidth: 5)
                if symbol { Image(systemName: face).font(.system(size: 36, weight: .semibold)) }
                else { Text(face).font(.system(size: 50, weight: .bold, design: .monospaced)) }
            }
            .frame(width: width, height: 75)
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyStyle())
        .accessibilityLabel(name)
        .position(x: x, y: y)
    }

    private var drag: some Gesture {
        DragGesture(coordinateSpace: .named("canvas"))   // canvas units, whatever the scale
            .onChanged { g in
                let from = dragStart ?? keyboardOffset
                dragStart = from
                keyboardOffset = CGSize(width: max(-40, min(70, from.width + g.translation.width)),
                                        height: max(-630, min(60, from.height + g.translation.height)))
            }
            .onEnded { _ in dragStart = nil }
    }

    private func hardware(_ press: KeyPress) -> KeyPress.Result {
        switch press.key {
        case .tab: deal.tab()
        case .delete: deal.delete(forward: false)
        case .deleteForward: deal.delete(forward: true)
        default:
            guard let c = press.characters.uppercased().first, "-0123456789CDHSNX".contains(c) else { return .ignored }
            deal.type(c)
        }
        return .handled
    }
}

private struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.35 : 1)
    }
}

/// The point methods as three tappable rows; the one in use is marked.
struct SettingsView: View {
    @Binding var method: ScoringMethod
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Point method").font(.title2.bold())
                Spacer()
                Button("Done") { dismiss() }.font(.headline)
            }
            ForEach(ScoringMethod.allCases) { choice in
                Button { method = choice } label: {
                    HStack(spacing: 14) {
                        Image(systemName: method == choice ? "largecircle.fill.circle" : "circle")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text(choice.rawValue).font(.headline)
                            Text(choice.explanation).font(.footnote).foregroundStyle(.gray)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(method == choice ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        #if os(macOS)
        .frame(width: 560, height: 280)
        #endif
        .foregroundStyle(.black)
        .background(Color.white)
    }
}

extension ScoringMethod {
    var explanation: String {
        switch self {
        case .duplicate: return "Trick points, part-score or game bonus, slam and doubling bonuses."
        case .chicago: return "Each deal scores the same as duplicate."
        case .rubber: return "No part-score or game bonus. Rubber bonuses and honors are not added."
        }
    }
}
