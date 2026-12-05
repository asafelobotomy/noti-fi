import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// "Copy to clipboard" beside an error line: an icon button that copies `copyText` (hidden while
// it is empty), the same action as an error banner's (UqCopyAction, uQ's uq-copy kit).
QQC2.ToolButton {
    property alias copyText: copy.copyText

    visible: copy.copyText !== ""
    display: QQC2.AbstractButton.IconOnly
    action: UqCopyAction { id: copy }
    QQC2.ToolTip.text: copy.text
    QQC2.ToolTip.visible: hovered
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
}
