import SwiftUI
#if os(macOS)
import AppKit
#endif

private let gray = Color(white: 0.82)

private func label(_ size: CGFloat) -> Font { .custom("HelveticaNeue-Bold", fixedSize: size) }
private func mono(_ size: CGFloat) -> Font { .custom("PTMono-Regular", fixedSize: size) }

struct ContentView: View {
    #if os(macOS)
    var twoRows = false                 // the Mac keypad is one row
    #else
    var twoRows = true
    #endif
    var forcePortrait = false           // for drawing the portrait layout off screen
    @State var deal = Deal()
    @AppStorage("scoringMethod") private var method: ScoringMethod = .duplicate
    @State private var showSettings = false
    @State private var keyboardOffset = CGSize.zero
    @State private var dragStart: CGSize?
    #if os(macOS)
    @State private var keyMonitor: Any?
    #else
    @FocusState private var focused: Bool
    #endif

    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.2" }

    var body: some View {
        GeometryReader { screen in
            let layout = chosen(screen.size)
            let scale = min(screen.size.width / layout.canvas.width, screen.size.height / layout.canvas.height)
            page(layout)
                .frame(width: layout.canvas.width, height: layout.canvas.height)
                .scaleEffect(scale)
                .frame(width: screen.size.width, height: screen.size.height)
                .onChange(of: screen.size.height > screen.size.width) { keyboardOffset = .zero }
        }
        .background(Color.white)
        .foregroundStyle(.black)
        #if os(macOS)
        .onAppear(perform: watchKeyboard)
        .onDisappear(perform: stopWatchingKeyboard)
        #else
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onAppear { focused = true }
        .onKeyPress(phases: .down) { press in hardware(press) }
        #endif
        .sheet(isPresented: $showSettings) { SettingsView(method: $method) }
    }

    private func chosen(_ screen: CGSize) -> Layout {
        #if os(macOS)
        let portrait = forcePortrait
        #else
        let portrait = forcePortrait || screen.height > screen.width
        #endif
        if !twoRows { return .desktop }
        return portrait ? .portrait(for: screen) : .landscape(for: screen)
    }

    private func page(_ at: Layout) -> some View {
        ZStack(alignment: .topLeading) {
            Color.white
            Text("SBCCalc \(version)").font(mono(56)).fixedSize().position(at.title)
            Button { showSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 54)).frame(width: 90, height: 90)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
            .position(at.gear)
            Text("©2027 Tim McCoy").font(mono(56)).fixedSize().position(at.copyright)

            title("Contract", at.contractLabel)
            field(.contract, at: at.contractBox, width: 165)
            hint("{1-7}{CDHSN}{XX}", at.contractHint)

            title("BY", at.byLabel)
            ForEach(Array(Seat.allCases.enumerated()), id: \.element) { i, seat in
                radio(deal.declarer == seat, "Declarer \(seat.rawValue)", x: at.bySpots[i], y: at.byY) {
                    deal.declarer = seat
                }
                hint(seat.rawValue, CGPoint(x: at.bySpots[i], y: at.byY + 62))
            }

            title("Vulnerability", at.vulLabel)
            ForEach(Array(Vulnerability.allCases.enumerated()), id: \.element) { i, v in
                radio(deal.vulnerability == v, "Vulnerable: \(v.rawValue)", x: at.vulSpots[i], y: at.vulY) {
                    deal.vulnerability = v
                }
                hint(v.rawValue, CGPoint(x: at.vulSpots[i] + 6, y: at.vulY + 60))
            }

            title("Result", at.resultLabel)
            field(.result, at: at.resultBox, width: 165)
            hint("{-}N", at.resultHint)

            title("Scores", at.scoresLabel)
            let points = deal.score(method)
            scoreBox(points.flatMap { $0.toNS ? $0.total : nil }, "North-South score", CGPoint(x: at.scoreX.ns, y: at.scoreY))
            scoreBox(points.flatMap { $0.toNS ? nil : $0.total }, "East-West score", CGPoint(x: at.scoreX.ew, y: at.scoreY))
            hint("N-S", CGPoint(x: at.scoreX.ns, y: at.scoreY + 71))
            hint("E-W", CGPoint(x: at.scoreX.ew - 8, y: at.scoreY + 71))

            if twoRows {
                EmptyView()                     // the keypad's title strip carries the message
            } else if let problem = deal.problem {
                Text(problem).font(label(32)).foregroundStyle(.red).fixedSize().position(at.message)
            } else if method != .duplicate {
                Text(breakdown(points)).font(label(32)).foregroundStyle(.gray).fixedSize().position(at.message)
            }

            keyboard(at).offset(keyboardOffset)
        }
        .coordinateSpace(.named("canvas"))
    }

    private func breakdown(_ s: DealScore?) -> String {
        guard method == .rubber, let s else { return "\(method.rawValue) scoring" }
        return "Rubber scoring: \(s.below) below the line, \(s.above) above"
    }

    private func title(_ text: String, _ at: CGPoint) -> some View {
        Text(text).font(label(52)).foregroundStyle(.red).fixedSize().position(at)
    }

    private func hint(_ text: String, _ at: CGPoint) -> some View {
        Text(text).font(label(40)).foregroundStyle(gray).fixedSize().position(at)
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

    private func field(_ f: Field, at: CGPoint, width: CGFloat) -> some View {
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
        .position(at)
    }

    private func scoreBox(_ value: Int?, _ name: String, _ at: CGPoint) -> some View {
        ZStack {
            Rectangle().strokeBorder(.black, lineWidth: 3)
            Text(value.map(String.init) ?? "").font(mono(48)).minimumScaleFactor(0.5).lineLimit(1)
        }
        .frame(width: 162, height: 85)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value.map(String.init) ?? "")
        .position(at)
    }

    // MARK: floating keyboard

    private func keyboard(_ at: Layout) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 42).fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 42).strokeBorder(.black, lineWidth: 6))
                .frame(width: at.keyboard.width, height: at.keyboard.height)
                .position(x: at.keyboard.midX, y: at.keyboard.midY)
                .gesture(drag(at))
            Group {
                if twoRows, let problem = deal.problem {
                    Text(problem).font(label(36)).foregroundStyle(.red)
                } else if twoRows, method != .duplicate {
                    Text(breakdown(deal.score(method))).font(label(36)).foregroundStyle(.gray)
                } else {
                    Text("Floating KBD").font(mono(twoRows ? 44 : 56)).foregroundStyle(gray)
                }
            }
            .fixedSize().position(at.keyboardTitle).allowsHitTesting(false)

            key("delete.left", "Delete back", symbol: true, x: at.deleteX, y: at.rowOne, width: at.deleteWidth, height: at.keyHeight) { deal.delete(forward: false) }
            key("delete.right", "Delete forward", symbol: true, x: at.deleteX, y: at.rowTwo, width: at.deleteWidth, height: at.keyHeight) { deal.delete(forward: true) }
            if twoRows {
                row("01234567", at, y: at.rowOne)
                row("-CDHSNX\t", at, y: at.rowTwo)
            } else {
                row("-1234567CDHSNX\t", at, y: at.rowTwo - 29)
            }
        }
        .frame(width: at.canvas.width, height: at.canvas.height, alignment: .topLeading)
    }

    /// One row of keys, sharing the width between the delete keys and the right edge. A tab
    /// character stands for the next-field key.
    private func row(_ faces: String, _ at: Layout, y: CGFloat) -> some View {
        let count = CGFloat(faces.count)
        let step = (at.keysRight - at.keysLeft - 5) / count         // neighbors share a 5-point border
        return ForEach(Array(faces.enumerated()), id: \.offset) { i, c in
            let x = at.keysLeft + step * (CGFloat(i) + 0.5) + 2.5
            if c == "\t" {
                key("arrow.right.to.line", "Next field", symbol: true, x: x, y: y, width: step + 5, height: at.keyHeight) { deal.tab() }
            } else {
                key(c == "-" ? "–" : String(c), c == "-" ? "Minus" : String(c), x: x, y: y, width: step + 5, height: at.keyHeight) { deal.type(c) }
            }
        }
    }

    private func key(_ face: String, _ name: String, symbol: Bool = false, x: CGFloat, y: CGFloat,
                     width: CGFloat = 76, height: CGFloat = 75, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Rectangle().fill(.white)
                Rectangle().strokeBorder(.black, lineWidth: 5)
                if symbol { Image(systemName: face).font(.system(size: height > 100 ? 58 : 36, weight: .semibold)) }
                else { Text(face).font(.system(size: height > 100 ? 76 : 50, weight: .bold, design: .monospaced)) }
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyStyle())
        .accessibilityLabel(name)
        .position(x: x, y: y)
    }

    private func drag(_ at: Layout) -> some Gesture {
        DragGesture(coordinateSpace: .named("canvas"))   // canvas units, whatever the scale
            .onChanged { g in
                let from = dragStart ?? keyboardOffset
                dragStart = from
                keyboardOffset = CGSize(width: min(at.dragX.upperBound, max(at.dragX.lowerBound, from.width + g.translation.width)),
                                        height: min(at.dragY.upperBound, max(at.dragY.lowerBound, from.height + g.translation.height)))
            }
            .onEnded { _ in dragStart = nil }
    }

    // MARK: physical keyboard

    #if os(macOS)
    private func watchKeyboard() {
        stopWatchingKeyboard()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            !showSettings && handle(event) ? nil : event
        }
    }

    private func stopWatchingKeyboard() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// True when the key was used here; menu shortcuts such as ⌘Q and ⌘W pass through.
    private func handle(_ event: NSEvent) -> Bool {
        let typed = event.charactersIgnoringModifiers?.lowercased() ?? ""
        if event.modifierFlags.contains(.command) {
            let board = NSPasteboard.general
            switch typed {
            case "a": deal.selectAll()
            case "c", "x":
                board.clearContents()
                board.setString(deal[deal.field], forType: .string)
                if typed == "x" { deal.selectAll(); deal.delete(forward: false) }
            case "v": deal.paste(board.string(forType: .string) ?? "")
            default: return false
            }
            return true
        }
        if event.modifierFlags.contains(.control) || event.modifierFlags.contains(.option) { return false }
        switch event.keyCode {
        case 48, 36, 76, 125, 126: deal.tab()               // Tab, Return, Enter, down, up
        case 51: deal.delete(forward: false)
        case 117: deal.delete(forward: true)
        case 123: deal.move(by: -1)
        case 124: deal.move(by: 1)
        case 115: deal.move(by: -99)                        // Home
        case 119: deal.move(by: 99)                         // End
        default:
            guard let c = typed.uppercased().first, "-0123456789CDHSNX".contains(c) else { return false }
            deal.type(c)
        }
        return true
    }
    #else
    private func hardware(_ press: KeyPress) -> KeyPress.Result {
        switch press.key {
        case .tab, .return: deal.tab()
        case .delete: deal.delete(forward: false)
        case .deleteForward: deal.delete(forward: true)
        case .leftArrow: deal.move(by: -1)
        case .rightArrow: deal.move(by: 1)
        default:
            guard let c = press.characters.uppercased().first, "-0123456789CDHSNX".contains(c) else { return .ignored }
            deal.type(c)
        }
        return .handled
    }
    #endif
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
                Button("Done") { dismiss() }.font(.headline).keyboardShortcut(.cancelAction)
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
