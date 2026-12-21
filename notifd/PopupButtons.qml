pragma ComponentBehavior: Bound
import QtQuick

// A popup's buttons: "View", then the app's own (Reply, Pause ...; see NotifButtons.qml). A tap here is the button's, not the card's: the card checks `hovered`
// before dismissing, so pressing a button of a resident notification (a running copy's Pause) leaves it on screen.
// As on macOS, the card keeps one row: with more than three buttons it shows the first two and "Options", which opens the rest
// as a list under the row.
Column {
    id: row
    required property var popup          // the Popup: acts, active, resident, colours, font; viewed(), actionRan(), dismissed()
    readonly property bool hovered: hover.hovered
    readonly property int direct: popup.acts.length > 3 ? 2 : popup.acts.length
    readonly property var more: popup.acts.slice(direct)
    property bool menuOpen: false
    readonly property real radius: Math.max(0, (popup.theme.radius ?? 12) - 2)
    spacing: 6
    HoverHandler { id: hover }

    function press(act) {
        menuOpen = false
        if (act.view) popup.viewed()
        else { act.invoke(); popup.actionRan() }
        if (!popup.resident) popup.dismissed()
    }

    component Btn: Rectangle {
        id: btnRect
        property string label: ""
        property bool on: false
        property bool fill: false        // a row of the Options list: as wide as the card, its words on the left
        signal pressed()
        radius: row.radius
        color: btn.hovered || on ? row.popup.cButtonHover : row.popup.cButton
        Behavior on color { ColorAnimation { duration: row.popup.hoverMs ?? 100 } }
        // a label too long for the row is cut short, and the button grows with the font: its words are never clipped
        implicitWidth: fill ? row.width : Math.min(btnLabel.implicitWidth + 20 + (glyph.visible ? glyph.width + 6 : 0), row.width)
        implicitHeight: Math.max(26, btnLabel.implicitHeight + 10)
        HoverHandler { id: btn }
        // uq-nav: popups never take the keyboard; the notification centre has every notification: 1-9 on its row press these buttons
        TapHandler { enabled: row.popup.active; onTapped: btnRect.pressed() }
        Accessible.role: Accessible.Button
        Accessible.name: btnRect.label
        Text {
            id: btnLabel
            x: btnRect.fill ? 12 : 10
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, btnRect.width - 20 - (glyph.visible ? glyph.width + 6 : 0))
            elide: Text.ElideRight
            text: btnRect.label
            textFormat: Text.PlainText
            color: row.popup.cText
            font.pixelSize: row.popup.fontSize
            font.family: row.popup.fontFamily
        }
        PillGlyph {
            id: glyph
            visible: btnRect.objectName === "options"
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            kind: row.menuOpen ? "up" : "down"
            color: row.popup.cSub
        }
    }

    Flow {
        width: row.width
        spacing: 6
        Repeater {
            model: row.popup.acts.slice(0, row.direct)
            delegate: Btn {
                required property var modelData
                label: modelData.text
                onPressed: row.press(modelData)
            }
        }
        Btn {
            objectName: "options"
            visible: row.more.length > 0
            label: "Options"
            on: row.menuOpen
            Accessible.name: "Options: " + row.more.length + " more"
            onPressed: row.menuOpen = !row.menuOpen
        }
    }
    Column {
        visible: row.menuOpen && row.more.length > 0
        width: row.width
        spacing: 2
        Repeater {
            model: row.menuOpen ? row.more : []
            delegate: Btn {
                required property var modelData
                fill: true
                label: modelData.text
                onPressed: row.press(modelData)
            }
        }
    }
}
