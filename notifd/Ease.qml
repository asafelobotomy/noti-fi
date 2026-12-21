import QtQuick

// One number that is either put somewhere at once (snap) or moves there (glide). Unlike a Behavior, the caller says which of the
// two it is at the moment of the change, so it can't depend on which of two bindings happens to be updated first.
QtObject {
    id: e
    property real value: 0
    property real target: 0
    readonly property alias running: anim.running
    signal done()

    function snap(v) { anim.stop(); target = v; value = v }
    function glide(v, ms, curve) {
        if (ms <= 0) { snap(v); done(); return }
        if (v === target && (anim.running || value === v)) return      // on its way there already
        anim.stop()
        target = v
        anim.from = value; anim.to = v; anim.duration = ms; anim.easing.type = curve ?? Easing.OutCubic
        anim.start()
    }
    property NumberAnimation anim: NumberAnimation { id: anim; target: e; property: "value"; onFinished: e.done() }
}
