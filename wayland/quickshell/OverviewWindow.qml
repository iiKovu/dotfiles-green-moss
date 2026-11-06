import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

Item {
    id: tile

    // Data
    property var client: null
    property var toplevel: null
    property var mon: null
    property real sc: 0.14
    property real cellW: 0
    property real cellH: 0
    property real offX: 0
    property real offY: 0

    // Visual state
    property bool live: false
    property bool hovered: false
    property bool pressed: false
    property bool dragging: false

    readonly property bool focused: !!(client && client.focusHistoryID === 0)

    property real radOut: 18
    property real radIn: 10
    property real radMin: 7
    property bool atL: false; property bool atR: false
    property bool atT: false; property bool atB: false

    property var posHint: null
    Timer { id: hintGuard; interval: 700; onTriggered: tile.posHint = null }
    function setHint(hx, hy) { tile.posHint = { x: hx, y: hy }; hintGuard.restart(); }
    onClientChanged: {
        if (!posHint || !client || !client.at) return;
        if (Math.abs(client.at[0] - posHint.x) <= 2 && Math.abs(client.at[1] - posHint.y) <= 2) {
            posHint = null;
            hintGuard.stop();
        }
    }

    readonly property var res: (mon && mon.reserved) ? mon.reserved : [0, 0, 0, 0]
    readonly property real monX: mon ? mon.x : 0
    readonly property real monY: mon ? mon.y : 0
    readonly property var at: posHint ? [posHint.x, posHint.y]
        : (client && client.at ? client.at : [monX + res[0], monY + res[1]])

    readonly property real tw: Math.min(cellW, Math.max(34, (client && client.size ? client.size[0] : 240) * sc))
    readonly property real th: Math.min(cellH, Math.max(24, (client && client.size ? client.size[1] : 140) * sc))
    readonly property real initX: offX + Math.max(0, Math.min(cellW - tw, (at[0] - monX - res[0]) * sc))
    readonly property real initY: offY + Math.max(0, Math.min(cellH - th, (at[1] - monY - res[1]) * sc))

    readonly property real dL: Math.max(0, initX - offX)
    readonly property real dR: Math.max(0, cellW - (initX - offX) - tw)
    readonly property real dT: Math.max(0, initY - offY)
    readonly property real dB: Math.max(0, cellH - (initY - offY) - th)
    function corner(cA, cB, dA, dB_) {
        const base = (cA && cB) ? tile.radOut : tile.radIn;
        return Math.max(base - Math.max(dA, dB_), tile.radMin);
    }

    x: initX
    y: initY
    width: tw
    height: th

    function rebind() {
        tile.x = Qt.binding(() => tile.initX);
        tile.y = Qt.binding(() => tile.initY);
    }

    function unbind() {
        const px = tile.x;
        const py = tile.y;
        tile.x = px;
        tile.y = py;
    }

    Behavior on x { enabled: !tile.dragging; NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !tile.dragging; NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
    Behavior on width { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }

    property real lift: dragging ? 1.07 : (pressed ? 0.97 : 1)
    Behavior on lift { SpringAnimation { spring: Appearance.sprTight; damping: Appearance.dmpTight; epsilon: Appearance.eppScale } }
    scale: lift
    transformOrigin: Item.Center

    ClippingRectangle {
        anchors.fill: parent
        color: Colors.surface2
        antialiasing: true
        contentUnderBorder: true
        topLeftRadius: tile.corner(tile.atL, tile.atT, tile.dL, tile.dT)
        topRightRadius: tile.corner(tile.atR, tile.atT, tile.dR, tile.dT)
        bottomLeftRadius: tile.corner(tile.atL, tile.atB, tile.dL, tile.dB)
        bottomRightRadius: tile.corner(tile.atR, tile.atB, tile.dR, tile.dB)
        border.width: 1
        border.color: tile.dragging ? Colors.accent
            : tile.hovered ? Qt.rgba(1, 1, 1, 0.45)
            : tile.focused ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.7)
            : Colors.hairline
        Behavior on border.color { ColorAnimation { duration: Appearance.mQuick } }

        ScreencopyView {
            id: shot
            anchors.fill: parent
            captureSource: tile.live ? tile.toplevel : null
            constraintSize: Qt.size(Math.max(1, Math.round(tile.width)), Math.max(1, Math.round(tile.height)))
            live: tile.live
        }

        Image {
            id: fallback
            readonly property real s: Math.max(20, Math.min(tile.width, tile.height) * 0.42)
            anchors.centerIn: parent
            visible: !shot.hasContent && source !== ""
            source: tile.iconSource
            width: s; height: s
            sourceSize: Qt.size(s, s)
            mipmap: true
            opacity: 0.9
        }

        Rectangle {
            anchors.fill: parent
            color: tile.dragging ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.14)
                : tile.hovered ? Colors.fill2 : "transparent"
            Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
        }
    }

    readonly property string cls: client ? (client["class"] || client.initialClass || "") : ""
    readonly property string iconSource: {
        if (tile.cls.length === 0) return "";
        const entry = DesktopEntries.heuristicLookup(tile.cls);
        return Quickshell.iconPath(entry ? entry.icon : tile.cls.toLowerCase(), "application-x-executable");
    }
}
