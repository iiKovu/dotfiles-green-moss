import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

Item {
    id: root

    readonly property bool active: ShellState.panel === "overview"

    // Geometry
    readonly property int cols: ShellState.ovCols
    readonly property int rows: ShellState.ovRows
    readonly property int cells: ShellState.ovCount
    readonly property int first: ShellState.ovFirst
    readonly property int last: first + cells - 1
    readonly property real cellW: ShellState.ovCellW
    readonly property real cellH: ShellState.ovCellH
    readonly property real gap: ShellState.ovGap
    readonly property real sc: ShellState.ovScale
    readonly property var mon: ShellState.ovMon
    readonly property real gridW: ShellState.ovGridW
    readonly property real gridH: ShellState.ovGridH

    readonly property real radOut: 18
    readonly property real radIn: 10

    // Interaction
    property string dragAddr: ""
    property int dropWs: -1
    property int hoverWs: -1
    property QtObject hoverTl: null
    property int selWs: 1

    readonly property int activeWs: ShellState.activeWs

    function winSelector(addr) { return '"address:' + addr + '"'; }

    readonly property var wins: [...Hyprland.toplevels.values].filter(t =>
        t.workspace && t.workspace.id >= root.first && t.workspace.id <= root.last && t.wayland)

    ScriptModel { id: winModel; values: root.wins }

    function wsX(ws) { return ((ws - root.first) % root.cols) * (root.cellW + root.gap); }
    function wsY(ws) { return Math.floor((ws - root.first) / root.cols) * (root.cellH + root.gap); }
    function wsAt(px, py) {
        const c = Math.floor(px / (root.cellW + root.gap));
        const r = Math.floor(py / (root.cellH + root.gap));
        if (c < 0 || c >= root.cols || r < 0 || r >= root.rows) return -1;
        if (px - c * (root.cellW + root.gap) > root.cellW) return -1;
        if (py - r * (root.cellH + root.gap) > root.cellH) return -1;
        const ws = root.first + r * root.cols + c;
        return ws <= root.last ? ws : -1;
    }

    property int pendingWs: -1
    property string pendingAddr: ""
    Timer {
        id: deferred
        interval: 60
        onTriggered: {
            if (root.pendingAddr !== "") {
                Hyprland.dispatch("hl.dsp.focus({ window = "
                    + root.winSelector(root.pendingAddr) + " })");
                root.pendingAddr = "";
            } else if (root.pendingWs >= 1) {
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + root.pendingWs + " })");
            }
            root.pendingWs = -1;
        }
    }

    function goTo(ws) {
        if (ws < 1) return;
        root.pendingWs = ws;
        root.pendingAddr = "";
        ShellState.closePanel();
        deferred.restart();
    }

    function focusWin(addr) {
        root.pendingAddr = addr;
        root.pendingWs = -1;
        ShellState.closePanel();
        deferred.restart();
    }

    function countIn(ws) {
        let n = 0;
        for (const t of root.wins) if (t.workspace.id === ws) n++;
        return n;
    }

    // Refresh
    Timer { id: poll; interval: 90; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: Hyprland
        enabled: root.active
        function onRawEvent(ev) {
            const n = String(ev.name);
            if (n.indexOf("window") >= 0 || n.indexOf("workspace") >= 0
                || n === "changefloatingmode" || n === "fullscreen" || n === "resizewindow")
                poll.restart();
        }
    }

    function clearHover() { root.dragAddr = ""; root.dropWs = -1; root.hoverWs = -1; root.hoverTl = null; }

    onActiveChanged: {
        clearHover();
        if (!root.active) return;
        Hyprland.refreshToplevels();
        ShellState.refreshWalls();
        root.selWs = root.activeWs;
        keys.forceActiveFocus();
        refocus.restart();
    }
    Timer {
        id: refocus
        interval: 120
        onTriggered: if (root.active) keys.forceActiveFocus()
    }

    MouseArea { anchors.fill: parent }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closePanel()
        Keys.onLeftPressed: if ((root.selWs - root.first) % root.cols !== 0) root.selWs--
        Keys.onRightPressed: if ((root.selWs - root.first) % root.cols !== root.cols - 1 && root.selWs < root.last) root.selWs++
        Keys.onUpPressed: if (root.selWs - root.cols >= root.first) root.selWs -= root.cols
        Keys.onDownPressed: if (root.selWs + root.cols <= root.last) root.selWs += root.cols
        Keys.onReturnPressed: root.goTo(root.selWs)
        Keys.onEnterPressed: root.goTo(root.selWs)
        Keys.onPressed: function (e) {
            if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { root.goTo(e.key - Qt.Key_0); e.accepted = true; }
            else if (e.key === Qt.Key_0) { root.goTo(root.last); e.accepted = true; }
        }
    }

    Item {
        id: stage
        x: (root.width - root.gridW) / 2
        y: ShellState.ovPadTop
        width: root.gridW
        height: root.gridH

        // Cells
        Repeater {
            model: root.cells

            ClippingRectangle {
                id: cell
                required property int index
                readonly property int ws: root.first + index
                readonly property int col: index % root.cols
                readonly property int row: Math.floor(index / root.cols)
                readonly property bool atL: col === 0
                readonly property bool atR: col === root.cols - 1
                readonly property bool atT: row === 0
                readonly property bool atB: row === root.rows - 1
                readonly property bool isDrop: root.dropWs === ws && root.dragAddr !== ""
                readonly property bool isHover: root.hoverWs === ws && root.dragAddr === ""
                readonly property bool empty: root.countIn(ws) === 0

                x: root.wsX(ws); y: root.wsY(ws)
                width: root.cellW; height: root.cellH
                color: Colors.surface1
                antialiasing: true
                contentUnderBorder: true
                topLeftRadius: (atL && atT) ? root.radOut : root.radIn
                topRightRadius: (atR && atT) ? root.radOut : root.radIn
                bottomLeftRadius: (atL && atB) ? root.radOut : root.radIn
                bottomRightRadius: (atR && atB) ? root.radOut : root.radIn
                border.width: 1
                border.color: cell.isDrop ? Colors.accent : Colors.hairline

                Image {
                    anchors.fill: parent
                    source: ShellState.ovWall
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: Math.round(root.cellW)
                    sourceSize.height: Math.round(root.cellH)
                    asynchronous: true
                    cache: true
                    visible: status === Image.Ready
                }

                Rectangle {
                    anchors.fill: parent
                    color: cell.isDrop ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.20)
                        : cell.isHover ? Qt.rgba(0, 0, 0, 0.28) : Qt.rgba(0, 0, 0, 0.44)
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                }

                Text {
                    anchors.centerIn: parent
                    visible: cell.empty
                    text: String(cell.ws)
                    color: Colors.label3
                    font.family: Appearance.fontUI
                    font.pixelSize: Math.round(root.cellH * 0.34)
                    font.weight: Font.DemiBold
                }
            }
        }

        // Click a cell
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: function (m) { root.hoverWs = root.wsAt(m.x, m.y); root.hoverTl = null; }
            onExited: root.hoverWs = -1
            onClicked: function (m) {
                const ws = root.wsAt(m.x, m.y);
                if (ws >= 1) root.goTo(ws);
            }
        }

        // Windows
        Repeater {
            model: winModel

            OverviewWindow {
                id: tile
                required property var modelData
                readonly property string addr: {
                    const a = String(modelData.address || "");
                    return a.startsWith("0x") ? a : "0x" + a;
                }
                readonly property int ws: modelData.workspace ? modelData.workspace.id : -1
                readonly property bool floating: !!(client && client.floating)

                client: modelData.lastIpcObject
                toplevel: modelData.wayland
                mon: root.mon
                sc: root.sc
                cellW: root.cellW; cellH: root.cellH
                offX: root.wsX(ws); offY: root.wsY(ws)
                radOut: root.radOut; radIn: root.radIn
                atL: (ws - root.first) % root.cols === 0
                atR: (ws - root.first) % root.cols === root.cols - 1
                atT: ws - root.first < root.cols
                atB: ws - root.first >= (root.rows - 1) * root.cols

                live: root.active
                dragging: root.dragAddr === addr
                hovered: pointer.containsMouse
                pressed: pointer.pressed
                z: dragging ? 300 : (client && client.fullscreen ? 30 : 20) + (client && client.floating ? 5 : 0)

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    property real grabX: 0
                    property real grabY: 0
                    property bool moved: false

                    onEntered: { root.hoverTl = tile.modelData; root.hoverWs = tile.ws; }
                    onExited: if (root.hoverTl === tile.modelData) root.hoverTl = null

                    onPressed: function (m) {
                        if (m.button !== Qt.LeftButton) return;
                        pointer.moved = false;
                        pointer.grabX = m.x;
                        pointer.grabY = m.y;
                    }

                    onPositionChanged: function (m) {
                        if (!(pointer.pressedButtons & Qt.LeftButton)) return;

                        if (!pointer.moved) {
                            if (Math.hypot(m.x - pointer.grabX, m.y - pointer.grabY) < 10)
                                return;
                            pointer.moved = true;
                            tile.unbind();
                            root.dragAddr = tile.addr;
                            root.dropWs = tile.ws;
                        }

                        const p = tile.mapToItem(stage, m.x, m.y);
                        tile.x += m.x - pointer.grabX;
                        tile.y += m.y - pointer.grabY;

                        root.dropWs = tile.floating
                            ? root.wsAt(tile.x + tile.width / 2, tile.y + tile.height / 2)
                            : root.wsAt(p.x, p.y);
                    }

                    onReleased: function (m) {
                        if (m.button === Qt.RightButton) {
                            if (pointer.containsMouse)
                                Hyprland.dispatch("hl.dsp.window.close({ window = "
                                    + root.winSelector(tile.addr) + " })");
                            return;
                        }
                        if (m.button === Qt.MiddleButton) {
                            if (pointer.containsMouse) {
                                Hyprland.dispatch("hl.dsp.window.float({ action = \"toggle\", window = "
                                    + root.winSelector(tile.addr) + " })");
                                poll.restart();
                            }
                            return;
                        }
                        if (m.button !== Qt.LeftButton) return;

                        const target = pointer.moved ? root.dropWs : -1;
                        root.dragAddr = "";
                        root.dropWs = -1;
                        root.applyDrop(tile, target, pointer.moved);
                    }

                    onCanceled: {
                        root.dragAddr = "";
                        root.dropWs = -1;
                        pointer.moved = false;
                        tile.rebind();
                    }
                }
            }
        }

        // Active workspace
        Rectangle {
            x: xS.value; y: yS.value
            Spring { id: xS; to: root.wsX(root.activeWs) }
            Spring { id: yS; to: root.wsY(root.activeWs) }
            width: root.cellW; height: root.cellH
            color: "transparent"
            radius: root.radIn
            border.width: 2
            border.color: Colors.accent
            z: 200
        }

        Rectangle {
            visible: root.selWs !== root.activeWs
            x: root.wsX(root.selWs); y: root.wsY(root.selWs)
            width: root.cellW; height: root.cellH
            color: "transparent"
            radius: root.radIn
            border.width: 2
            border.color: Qt.rgba(1, 1, 1, 0.55)
            z: 199
            Behavior on x { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }
        }
    }

    // Footer
    Text {
        visible: Config.overviewHint
        anchors {
            left: parent.left; right: parent.right
            bottom: parent.bottom; bottomMargin: 10
            leftMargin: 20; rightMargin: 20
        }
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: {
            const t = root.hoverTl;
            if (!t) return "Drag a window to another workspace · right-click closes it · middle-click makes it floating";
            if (t.title && t.title.length > 0) return t.title;
            const c = t.lastIpcObject;
            return c ? (c["class"] || "") : "";
        }
        color: root.hoverTl ? Colors.label : Colors.label3
        font.family: Appearance.fontUI
        font.pixelSize: Appearance.fsXS
        font.weight: root.hoverTl ? Font.Medium : Font.Normal
        Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
    }

    // Drop
    function applyDrop(tile, target, moved) {
        if (!moved) {
            root.focusWin(tile.addr);
            tile.rebind();
            return;
        }

        if (target >= 1 && target !== tile.ws) {
            if (tile.floating) {
                const p = root.desktopPos(tile, target);
                tile.setHint(p.x, p.y);
                Hyprland.dispatch("hl.dsp.window.move({ workspace = " + target
                    + ", follow = false, window = " + root.winSelector(tile.addr) + " })");
                Hyprland.dispatch("hl.dsp.window.move({ x = " + p.x + ", y = " + p.y
                    + ", relative = false, window = " + root.winSelector(tile.addr) + " })");
            } else {
                Hyprland.dispatch("hl.dsp.window.move({ workspace = " + target
                    + ", follow = false, window = " + root.winSelector(tile.addr) + " })");
            }
        } else if (target === tile.ws && tile.floating) {
            const p = root.desktopPos(tile, target);
            tile.setHint(p.x, p.y);
            Hyprland.dispatch("hl.dsp.window.move({ x = " + p.x + ", y = " + p.y
                + ", relative = false, window = " + root.winSelector(tile.addr) + " })");
        }

        tile.rebind();
        poll.restart();
    }

    function desktopPos(tile, ws) {
        const res = (root.mon && root.mon.reserved) ? root.mon.reserved : [0, 0, 0, 0];
        const mx = root.mon ? root.mon.x : 0;
        const my = root.mon ? root.mon.y : 0;
        const mw = root.mon ? root.mon.width : 1920;
        const mh = root.mon ? root.mon.height : 1080;
        const ux = mx + res[0], uy = my + res[1];
        const uw = Math.max(1, mw - res[0] - res[2]), uh = Math.max(1, mh - res[1] - res[3]);
        const ww = (tile.client && tile.client.size) ? tile.client.size[0] : 0;
        const wh = (tile.client && tile.client.size) ? tile.client.size[1] : 0;
        const lx = (tile.x - root.wsX(ws)) / root.sc;
        const ly = (tile.y - root.wsY(ws)) / root.sc;
        return {
            x: Math.round(Math.max(ux, Math.min(ux + Math.max(0, uw - ww), ux + lx))),
            y: Math.round(Math.max(uy, Math.min(uy + Math.max(0, uh - wh), uy + ly)))
        };
    }
}
