import QtQml

// The buttons a notification shows, the same in its popup and in the notification list.
//  - "View" comes first and goes to where the notification came from: the app's "default" action when it sent one (a browser
//    opens the page's tab, a chat app the conversation; Chromium calls it "Activate"), otherwise the app itself (`canOpenApp`:
//    the daemon found an app to bring forward or start). A click on the notification itself only closes it, so this is the
//    way to its source. A notification from a script with no app behind it has nothing to view and gets no such button.
//  - Then the app's own buttons in its order. "default" is never a button of its own (it is View), a button without a label is
//    left out, a label is shown once, and an app's own "View" stands in for ours.
QtObject {
    // how long ago `t` was, in the words the popups and the list use: "now", "4 min", "2 h", "3 d"
    function ago(t, now) {
        const s = Math.max(0, Math.round((now - t) / 1000))
        if (s < 90) return "now"
        if (s < 5400) return Math.round(s / 60) + " min"
        if (s < 129600) return Math.round(s / 3600) + " h"
        return Math.round(s / 86400) + " d"
    }
    function list(notif, canOpenApp) {
        const all = notif && notif.actions ? notif.actions : []
        const seen = {}, own = []
        for (const a of all) {
            const label = String(a.text ?? "").trim().toLowerCase()
            if (a.identifier === "default" || label === "" || seen[label]) continue
            seen[label] = true
            own.push(a)
        }
        const source = canOpenApp || all.some(a => a.identifier === "default")
        return (source && !seen["view"] ? [{ view: true, text: "View" }] : []).concat(own)
    }
}
