import QtQuick
import QtQuick.Templates as T

// The notification center's scroll bar, like uQ's own (its uq-qml kit's UqScrollBar): a thin rounded handle that stays while
// there is more than fits. How thick it is and whether it hides while nothing scrolls come from uQ's Settings (Tokens.qml).
T.ScrollBar {
    id: bar
    required property var theme
    property int thick: 4
    property bool hides: false
    readonly property int room: visible ? Math.ceil(implicitWidth) : 0     // what the rows leave free for it

    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    readonly property color low: theme.card ?? "#1e1f26"
    readonly property color high: theme.text ?? "#f2f3f7"

    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding
    padding: 2
    hoverEnabled: true
    minimumSize: Math.min(1, 28 / Math.max(28, height))
    visible: size > 0 && size < 1
    onPositionChanged: if (hides) recent.restart()      // the keyboard scrolls without making the bar active
    Timer { id: recent; interval: 900 }

    contentItem: Rectangle {
        implicitWidth: bar.thick
        implicitHeight: bar.thick
        radius: width / 2
        color: bar.mix(bar.low, bar.high, bar.pressed ? 0.85 : bar.hovered ? 0.65 : 0.45)
        opacity: !bar.hides || bar.active || recent.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
}
