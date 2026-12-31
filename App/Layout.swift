import CoreGraphics

/// Where everything sits on the drawing canvas, which is then scaled to the screen.
/// Landscape follows the design drawing; portrait stacks the same pieces in a narrower column.
struct Layout {
    var canvas: CGSize
    var title, gear, copyright: CGPoint
    var contractLabel, contractBox, contractHint: CGPoint
    var byLabel: CGPoint
    var bySpots: [CGFloat], byY: CGFloat
    var vulLabel: CGPoint
    var vulSpots: [CGFloat], vulY: CGFloat
    var resultLabel, resultBox, resultHint: CGPoint
    var scoresLabel: CGPoint
    var scoreX: (ns: CGFloat, ew: CGFloat), scoreY: CGFloat
    var message: CGPoint
    var keyboard: CGRect
    var keyboardTitle: CGPoint
    var deleteX: CGFloat
    var keysLeft, keysRight: CGFloat
    var rowOne, rowTwo: CGFloat          // key rows, level with the two delete keys
    var keyHeight: CGFloat = 75
    var deleteWidth: CGFloat = 76
    var dragX, dragY: ClosedRange<CGFloat>

    /// The Mac window: the design drawing with a one-row keypad.
    static let desktop = Layout(
        canvas: CGSize(width: 1357, height: 1000),
        title: CGPoint(x: 265, y: 75), gear: CGPoint(x: 628, y: 76), copyright: CGPoint(x: 961, y: 75),
        contractLabel: CGPoint(x: 246, y: 199), contractBox: CGPoint(x: 472, y: 199), contractHint: CGPoint(x: 447, y: 267),
        byLabel: CGPoint(x: 692, y: 199), bySpots: [788, 918, 1048, 1178], byY: 200,
        vulLabel: CGPoint(x: 399, y: 379), vulSpots: [669, 799, 929, 1059], vulY: 370,
        resultLabel: CGPoint(x: 259, y: 536), resultBox: CGPoint(x: 470, y: 539), resultHint: CGPoint(x: 464, y: 610),
        scoresLabel: CGPoint(x: 726, y: 536), scoreX: (919, 1080), scoreY: 539,
        message: CGPoint(x: 678, y: 668),
        keyboard: CGRect(x: 43, y: 718, width: 1229, height: 220),
        keyboardTitle: CGPoint(x: 657, y: 760), deleteX: 110,
        keysLeft: 163, keysRight: 1241,
        rowOne: 791, rowTwo: 861,
        dragX: -40...70, dragY: -630...30)

    /// The phone or tablet keypad: two rows of tall keys under a short title strip.
    private static let touchKeyboardHeight: CGFloat = 372
    private static let touchKey: CGFloat = 150

    private static func touchKeys(_ layout: inout Layout, top: CGFloat) {
        let width = layout.canvas.width - 20
        layout.keyboard = CGRect(x: 10, y: top, width: width, height: touchKeyboardHeight)
        layout.keyboardTitle = CGPoint(x: layout.canvas.width / 2, y: top + 34)
        layout.message = layout.keyboardTitle
        layout.keyHeight = touchKey
        layout.deleteWidth = 108
        layout.deleteX = 24 + layout.deleteWidth / 2
        layout.keysLeft = 24 + layout.deleteWidth + 10
        layout.keysRight = layout.canvas.width - 24
        layout.rowOne = top + 62 + touchKey / 2
        layout.rowTwo = layout.rowOne + touchKey - 5
        layout.dragX = -8...8
        layout.dragY = -top...max(0, layout.canvas.height - top - touchKeyboardHeight)
    }

    /// Sideways: as wide as the screen's shape allows, so the keys are too.
    static func landscape(for screen: CGSize) -> Layout {
        let height: CGFloat = 975
        let width = max(1357, height * screen.width / max(screen.height, 1))
        let dx = (width - 1357) / 2
        // Four rows and the keypad, each 30 apart.
        let titleY: CGFloat = 52, contractY: CGFloat = 158, vulY: CGFloat = 311, resultY: CGFloat = 464
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x + dx, y: y) }
        var layout = desktop
        layout.canvas = CGSize(width: width, height: height)
        layout.title = p(265, titleY); layout.gear = p(628, titleY); layout.copyright = p(961, titleY)
        layout.contractLabel = p(246, contractY); layout.contractBox = p(472, contractY); layout.contractHint = p(447, contractY + 68)
        layout.byLabel = p(692, contractY); layout.bySpots = [788, 918, 1048, 1178].map { $0 + dx }; layout.byY = contractY
        layout.vulLabel = p(399, vulY); layout.vulSpots = [669, 799, 929, 1059].map { $0 + dx }; layout.vulY = vulY
        layout.resultLabel = p(259, resultY); layout.resultBox = p(470, resultY); layout.resultHint = p(464, resultY + 71)
        layout.scoresLabel = p(726, resultY); layout.scoreX = (919 + dx, 1080 + dx); layout.scoreY = resultY
        touchKeys(&layout, top: 585)
        return layout
    }

    /// Upright: the pieces are stacked, with the spare height shared equally between them.
    static func portrait(for screen: CGSize) -> Layout {
        // height of each stacked piece: title, contract, BY, vulnerability, result, scores, keypad
        let pieces: [CGFloat] = [166, 131, 115, 215, 134, 134, touchKeyboardHeight]
        let used = pieces.reduce(0, +)
        let height = max(used + 8 * 14, 1000 * screen.height / max(screen.width, 1))
        let gap = (height - used) / CGFloat(pieces.count + 1)
        var tops: [CGFloat] = []
        var y = gap
        for piece in pieces { tops.append(y); y += piece + gap }

        var layout = desktop
        layout.canvas = CGSize(width: 1000, height: height)
        let titleY = tops[0] + 33
        layout.title = CGPoint(x: 500, y: titleY)
        layout.gear = CGPoint(x: 185, y: titleY + 100); layout.copyright = CGPoint(x: 545, y: titleY + 100)
        let contractY = tops[1] + 43
        layout.contractLabel = CGPoint(x: 340, y: contractY); layout.contractBox = CGPoint(x: 600, y: contractY)
        layout.contractHint = CGPoint(x: 500, y: contractY + 68)
        layout.byY = tops[2] + 35
        layout.byLabel = CGPoint(x: 105, y: layout.byY); layout.bySpots = [270, 450, 630, 810]
        layout.vulLabel = CGPoint(x: 500, y: tops[3] + 30)
        layout.vulSpots = [200, 400, 600, 800]; layout.vulY = tops[3] + 135
        let resultY = tops[4] + 43
        layout.resultLabel = CGPoint(x: 310, y: resultY); layout.resultBox = CGPoint(x: 540, y: resultY)
        layout.resultHint = CGPoint(x: 540, y: resultY + 71)
        layout.scoreY = tops[5] + 43
        layout.scoresLabel = CGPoint(x: 250, y: layout.scoreY); layout.scoreX = (510, 671)
        touchKeys(&layout, top: tops[6])
        return layout
    }
}
