import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool enPantalla: true
    readonly property bool active: enPantalla && ShellState.panel === "launcher"

    readonly property string mode: ShellState.launcherMode
    readonly property var modeInfo: ShellState.launcherModeInfo(root.mode)
    readonly property bool isApps: root.mode === "apps"

    property var results: []

    readonly property string listKind: root.results.length > 0
        ? (root.results[0].kind || "apps") : root.mode

    property var calc: null
    readonly property bool hasCalc: root.calc !== null

    property int timerSec: -1
    readonly property bool hasTimer: root.timerSec > 0

    readonly property bool hasSpecial: root.hasCalc || root.hasTimer
    property bool calcSelected: false

    // Favorites
    property var favShown: []
    property int favDrag: -1
    property bool favMoving: false
    property int favSlot: -1
    property real favGhostX: 0
    property real favGhostY: 0
    property string favHover: ""

    readonly property bool favVisible: root.isApps && field.text.length === 0
                                       && root.favShown.length > 0

    function syncFavs() { if (root.favDrag < 0) root.favShown = ShellState.favApps; }

    readonly property bool hintsVisible: root.isApps && field.text.length === 0
                                         && root.favHover.length === 0

    Connections {
        target: ShellState

        function onFavAppsChanged() {
            root.syncFavs();
            ShellState.launcherFavs = root.favVisible;
        }

        function onLauncherModeChanged() {
            root.results = [];
            if (!root.active) return;
            field.text = "";
            root.enterMode();
        }

        function onClipItemsChanged() { if (root.active && root.mode === "clip") root.refresh(); }
        function onWinItemsChanged() { if (root.active && root.mode === "win") root.refresh(); }
    }

    property bool mouseNav: false
    property point lastMouse: Qt.point(-1, -1)

    function pointerMoved(px, py) {
        if (root.lastMouse.x < 0) { root.lastMouse = Qt.point(px, py); return false; }
        if (px === root.lastMouse.x && py === root.lastMouse.y) return false;
        root.lastMouse = Qt.point(px, py);
        return true;
    }

    function enterMode() {
        if (root.mode === "clip") ShellState.clipRefresh();
        else if (root.mode === "win") ShellState.winRefresh();
        root.refresh();
    }

    function refresh() {
        root.mouseNav = false;
        root.calc = root.isApps ? ShellState.calcEval(field.text) : null;
        root.timerSec = root.isApps ? ShellState.parseDuration(field.text) : -1;

        switch (root.mode) {
        case "clip": root.results = ShellState.searchClip(field.text); break;
        case "cmd":  root.results = ShellState.searchActions(field.text); break;
        case "win":  root.results = ShellState.searchWins(field.text); break;
        default:     root.results = ShellState.searchApps(field.text); break;
        }

        root.calcSelected = root.hasSpecial;
        list.currentIndex = (!root.hasSpecial && root.results.length > 0) ? 0 : -1;
        list.positionViewAtBeginning();
        root.syncFavs();

        ShellState.launcherRows = root.waiting ? ShellState.launcherMaxRows : root.results.length;
        ShellState.launcherCalc = root.hasSpecial;
        ShellState.launcherFavs = root.favVisible;
    }

    readonly property bool waiting: root.mode === "clip" && ShellState.clipLoading
                                    && root.results.length === 0

    function jump(i) {
        if (root.results.length === 0) return;
        root.mouseNav = false;
        list.currentIndex = Math.max(0, Math.min(root.results.length - 1, i));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }

    function launchCurrent() {
        if (root.calcSelected && root.hasTimer) {
            ShellState.timerStart(root.timerSec);
            ShellState.closePanel();
            return;
        }
        if (root.calcSelected && root.hasCalc) {
            ShellState.copyText(ShellState.calcFormat(root.calc));
            ShellState.closePanel();
            return;
        }
        if (list.currentIndex < 0 || list.currentIndex >= root.results.length) return;
        const it = root.results[list.currentIndex];
        switch (root.mode) {
        case "clip": ShellState.clipCopy(it); break;
        case "cmd":  ShellState.runAction(it); break;
        case "win":  ShellState.focusWindow(it); break;
        default:     ShellState.launchApp(it); break;
        }
    }

    function deleteCurrent() {
        if (root.mode !== "clip") return;
        if (list.currentIndex < 0 || list.currentIndex >= root.results.length) return;
        const i = list.currentIndex;
        ShellState.clipDelete(root.results[i]);
        root.results = ShellState.searchClip(field.text);
        ShellState.launcherRows = root.results.length;
        list.currentIndex = root.results.length === 0 ? -1
            : Math.min(i, root.results.length - 1);
    }

    function cycleMode(step) {
        const keys = ["apps"].concat(ShellState.launcherModes.map(m => m.key));
        const i = keys.indexOf(ShellState.launcherMode);
        ShellState.launcherMode = keys[(i + step + keys.length) % keys.length];
    }

    function move(delta) {
        root.mouseNav = false;
        if (root.calcSelected && delta > 0) {
            if (root.results.length === 0) return;
            root.calcSelected = false;
            list.currentIndex = 0;
            return;
        }
        if (root.hasSpecial && !root.calcSelected && delta < 0 && list.currentIndex === 0) {
            root.calcSelected = true;
            list.currentIndex = -1;
            return;
        }
        if (root.results.length === 0) return;
        let i = list.currentIndex + delta;
        if (i < 0) i = root.results.length - 1;
        if (i >= root.results.length) i = 0;
        list.currentIndex = i;
        list.positionViewAtIndex(i, ListView.Contain);
    }

    onActiveChanged: {
        if (root.active) {
            field.text = "";
            root.favDrag = -1; root.favMoving = false; root.favSlot = -1; root.favHover = "";
            root.enterMode();
            field.forceActiveFocus();
            refocus.restart();
            root.lastMouse = Qt.point(-1, -1);
        }
    }
    Timer {
        id: refocus
        interval: 120
        onTriggered: if (root.active) field.forceActiveFocus()
    }

    MouseArea {
        anchors.fill: parent
        onWheel: function (w) { w.accepted = true; }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 4
        spacing: 0

        // Search box
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 22
            Layout.rightMargin: 22
            Layout.preferredHeight: 50
            spacing: 12

            Text {
                text: root.modeInfo.icon
                color: (field.text.length > 0 || !root.isApps) ? Colors.accentInk : Colors.label4
                font.family: Appearance.font
                font.pixelSize: 17
                Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
            }

            Rectangle {
                visible: !root.isApps
                Layout.preferredWidth: modeChip.implicitWidth + 20
                Layout.preferredHeight: 26
                radius: 9
                color: Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.16)

                RowLayout {
                    id: modeChip
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: root.modeInfo.prefix
                        color: Colors.accentInk
                        font.family: Appearance.font; font.pixelSize: Appearance.fsM; font.weight: Font.Bold
                    }
                    Text {
                        text: root.modeInfo.name
                        color: Colors.label
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsS; font.weight: Font.Medium
                    }
                }
            }

            TextField {
                id: field
                Layout.fillWidth: true
                placeholderText: root.modeInfo.hint
                color: Colors.label
                placeholderTextColor: Colors.label4
                selectionColor: Colors.accent
                selectedTextColor: "#000000"
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsL
                background: null
                padding: 0

                onTextChanged: {
                    if (root.isApps && field.text.length > 0) {
                        const m = ShellState.launcherModeOf(field.text.charAt(0));
                        if (m !== "") {
                            const rest = field.text.slice(1);
                            ShellState.launcherMode = m;
                            field.text = rest;
                            return;
                        }
                    }
                    root.refresh();
                }

                Keys.onEscapePressed: ShellState.closePanel()
                Keys.onDownPressed: root.move(1)
                Keys.onUpPressed: root.move(-1)
                Keys.onReturnPressed: root.launchCurrent()
                Keys.onEnterPressed: root.launchCurrent()
                Keys.onTabPressed: root.move(1)
                Keys.onBacktabPressed: root.move(-1)
                Keys.onPressed: function (e) {
                    if (e.key === Qt.Key_Backspace && !root.isApps && field.text.length === 0) {
                        ShellState.launcherMode = "apps";
                        e.accepted = true;
                        return;
                    }
                    if (e.key === Qt.Key_Delete && root.mode === "clip") {
                        root.deleteCurrent();
                        e.accepted = true;
                        return;
                    }
                    if (e.modifiers & Qt.MetaModifier) {
                        if (e.key === Qt.Key_J) root.move(1);
                        else if (e.key === Qt.Key_K) root.move(-1);
                        else if (e.key === Qt.Key_L) root.cycleMode(1);
                        else if (e.key === Qt.Key_H) root.cycleMode(-1);
                        else if (e.key === Qt.Key_R) ShellState.closePanel();
                        else return;
                        e.accepted = true;
                        return;
                    }
                    if (e.modifiers & Qt.ControlModifier) {
                        if (e.key === Qt.Key_J || e.key === Qt.Key_N) { root.move(1); e.accepted = true; }
                        else if (e.key === Qt.Key_K || e.key === Qt.Key_P) { root.move(-1); e.accepted = true; }
                        else if (e.key === Qt.Key_D && root.isApps) {
                            if (!root.calcSelected && list.currentIndex >= 0 && list.currentIndex < root.results.length)
                                ShellState.toggleFav(root.results[list.currentIndex]);
                            e.accepted = true;
                        }
                        else if (root.isApps && e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
                            const n = e.key - Qt.Key_1;
                            if (n < ShellState.favApps.length) ShellState.launchApp(ShellState.favApps[n]);
                            e.accepted = true;
                        }
                    } else if (e.key === Qt.Key_Home) { root.jump(0); e.accepted = true; }
                    else if (e.key === Qt.Key_End) { root.jump(root.results.length - 1); e.accepted = true; }
                    else if (e.key === Qt.Key_PageDown) { root.move(7); e.accepted = true; }
                    else if (e.key === Qt.Key_PageUp) { root.move(-7); e.accepted = true; }
                }
            }

            Text {
                visible: root.favHover.length > 0
                Layout.maximumWidth: 170
                text: root.favHover
                color: Colors.label2
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsS
            }

            RowLayout {
                visible: root.hintsVisible
                spacing: 12
                Repeater {
                    model: ShellState.launcherModes
                    RowLayout {
                        required property var modelData
                        spacing: 4
                        Text {
                            text: modelData.prefix
                            color: Colors.accentInk
                            font.family: Appearance.font; font.pixelSize: Appearance.fsS; font.weight: Font.Bold
                        }
                        Text {
                            text: modelData.name
                            color: Colors.label3
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                        }
                    }
                }
            }

            Text {
                visible: !root.hintsVisible && root.favHover.length === 0
                text: String(root.results.length)
                color: Colors.label3
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsS
                font.features: ({ "tnum": 1 })
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Layout.bottomMargin: 6
            height: 1
            color: Colors.hairline
        }

        // Pinned favorites
        Item {
            id: favRow
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: root.favVisible ? 12 : 0
            Layout.preferredHeight: root.favVisible ? 58 : 0
            visible: root.favVisible
            clip: true

            readonly property int cellW: 58

            ListView {
                id: favList
                anchors.fill: parent
                orientation: ListView.Horizontal
                model: ScriptModel {
                    values: root.favShown
                    comparisonMode: ObjectComparison.Identity
                }
                spacing: 0
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentWidth > width

                delegate: Item {
                    id: favCell
                    required property var modelData
                    required property int index

                    width: favRow.cellW
                    height: favRow.height

                    readonly property bool dragged: root.favDrag === favCell.index && root.favMoving

                    Rectangle {
                        anchors.centerIn: parent
                        width: 50; height: 50
                        radius: 15
                        color: favMa.containsMouse && !root.favMoving ? Colors.fill2 : "transparent"
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                    }

                    Image {
                        anchors.centerIn: parent
                        width: 34; height: 34
                        sourceSize.width: 34; sourceSize.height: 34
                        source: Quickshell.iconPath(favCell.modelData.icon, "application-x-executable")
                        fillMode: Image.PreserveAspectFit
                        opacity: favCell.dragged ? 0.18 : 1
                        Behavior on opacity { NumberAnimation { duration: Appearance.mQuick } }
                    }

                    MouseArea {
                        id: favMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        preventStealing: true

                        property real pressX: 0
                        property real pressY: 0

                        onEntered: root.favHover = favCell.modelData.name || ""
                        onExited: if (root.favHover === (favCell.modelData.name || "")) root.favHover = ""

                        onPressed: function (m) {
                            if (m.button !== Qt.LeftButton) return;
                            favMa.pressX = m.x; favMa.pressY = m.y;
                            root.favDrag = favCell.index;
                            root.favMoving = false;
                        }

                        onPositionChanged: function (m) {
                            if (root.favDrag < 0) return;
                            if (!root.favMoving) {
                                if (Math.abs(m.x - favMa.pressX) < 6 && Math.abs(m.y - favMa.pressY) < 6) return;
                                root.favMoving = true;
                            }
                            const p = favMa.mapToItem(favRow, m.x, m.y);
                            root.favGhostX = p.x;
                            root.favGhostY = p.y;
                            const cx = favList.contentX + p.x;
                            root.favSlot = Math.max(0, Math.min(root.favShown.length,
                                                                Math.round(cx / favRow.cellW)));
                        }

                        onReleased: function (m) {
                            if (m.button !== Qt.LeftButton) return;
                            const moved = root.favMoving;
                            const from = root.favDrag;
                            const to = root.favSlot;
                            root.favDrag = -1; root.favMoving = false; root.favSlot = -1;
                            if (moved) { if (to >= 0) ShellState.moveFav(from, to); }
                            else ShellState.launchApp(favCell.modelData);
                        }

                        onCanceled: { root.favDrag = -1; root.favMoving = false; root.favSlot = -1; }

                        onClicked: function (m) {
                            if (m.button === Qt.RightButton) ShellState.toggleFav(favCell.modelData);
                        }
                    }
                }
            }

            Rectangle {
                visible: root.favMoving && root.favSlot >= 0
                width: 2
                height: 52
                radius: 1
                color: Colors.accent
                y: (favRow.height - height) / 2
                x: root.favSlot * favRow.cellW - favList.contentX - 1
            }

            // Dragged icon
            Image {
                visible: root.favMoving && root.favDrag >= 0 && root.favDrag < root.favShown.length
                width: 40; height: 40
                sourceSize.width: 40; sourceSize.height: 40
                x: root.favGhostX - width / 2
                y: root.favGhostY - height / 2
                opacity: 0.92
                fillMode: Image.PreserveAspectFit
                source: (root.favDrag >= 0 && root.favDrag < root.favShown.length)
                        ? Quickshell.iconPath(root.favShown[root.favDrag].icon, "application-x-executable")
                        : ""
            }
        }

        // Calculator
        Rectangle {
            id: calcRow
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: 6
            Layout.preferredHeight: root.hasSpecial ? 56 : 0
            visible: root.hasSpecial
            radius: 12
            color: root.calcSelected ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.20)
                 : calcMa.containsMouse ? Colors.fill2 : "transparent"
            Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 13

                Text {
                    text: root.hasTimer ? Icons.timer : "󰪚"
                    color: Colors.accentInk
                    font.family: Appearance.font; font.pixelSize: Appearance.fsXL
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: root.hasTimer ? ShellState.timerClock(root.timerSec)
                                            : ShellState.calcFormat(root.calc)
                        color: Colors.label; elide: Text.ElideRight
                        font.family: Appearance.fontUI; font.pixelSize: 19; font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.hasTimer ? "Enter starts the timer"
                                            : "Enter copies to the clipboard"
                        color: Colors.label3; elide: Text.ElideRight
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                    }
                }
                Text {
                    visible: root.calcSelected
                    text: root.hasTimer ? Icons.play : "󰆏"
                    color: Colors.accentInk
                    font.family: Appearance.font; font.pixelSize: 14
                }
            }

            MouseArea {
                id: calcMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.hasTimer) ShellState.timerStart(root.timerSec);
                    else ShellState.copyText(ShellState.calcFormat(root.calc));
                    ShellState.closePanel();
                }
            }
        }

        // Results
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: 12
            clip: true
            model: ScriptModel {
                values: root.results
                comparisonMode: ObjectComparison.Identity
            }
            currentIndex: 0
            highlightMoveDuration: Appearance.mQuick
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 4 }

            delegate: root.listKind === "clip" ? clipDelegate
                    : root.listKind === "cmd" ? cmdDelegate
                    : root.listKind === "win" ? winDelegate
                    : appDelegate

            // No results
            Text {
                anchors.centerIn: parent
                visible: root.results.length === 0
                text: root.waiting ? "Reading the clipboard…"
                    : field.text.length > 0 ? "No results"
                    : root.mode === "clip" ? "The clipboard is empty"
                    : root.mode === "win" ? "No windows open"
                    : "No results"
                color: Colors.label3
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsM
            }
        }
    }

    // Delegates
    component RowBase: Rectangle {
        id: base
        required property int index

        readonly property bool sel: base.index === list.currentIndex
        readonly property bool hovered: baseMa.containsMouse
        signal activated(int button)

        width: list.width
        height: ShellState.launcherRowH
        radius: 12
        color: base.sel ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.20)
             : (baseMa.containsMouse && root.mouseNav) ? Colors.fill2
             : "transparent"
        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

        MouseArea {
            id: baseMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: function (m) {
                const p = baseMa.mapToItem(null, m.x, m.y);
                if (root.pointerMoved(p.x, p.y)) { root.mouseNav = true; root.calcSelected = false; list.currentIndex = base.index; }
            }
            onEntered: {
                const p = baseMa.mapToItem(null, baseMa.mouseX, baseMa.mouseY);
                if (root.pointerMoved(p.x, p.y)) { root.mouseNav = true; root.calcSelected = false; list.currentIndex = base.index; }
            }
            onClicked: function (m) { base.activated(m.button); }
        }
    }

    // Enter arrow
    component EnterMark: Text {
        text: "󰌑"
        color: Colors.accentInk
        font.family: Appearance.font
        font.pixelSize: Appearance.fsM
    }

    // Applications
    Component {
        id: appDelegate

        RowBase {
            id: appRow
            required property var modelData

            onActivated: function (button) {
                if (button === Qt.RightButton) ShellState.toggleFav(appRow.modelData);
                else ShellState.launchApp(appRow.modelData);
            }

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
                spacing: 13

                Image {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable")
                    sourceSize.width: 30
                    sourceSize.height: 30
                    fillMode: Image.PreserveAspectFit
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: appRow.modelData.name || ""
                        color: Colors.label
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsM
                        font.weight: Font.Medium
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: appRow.modelData.comment || appRow.modelData.genericName || ""
                        color: Colors.label2
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsXS
                    }
                }

                Text {
                    visible: ShellState.isFav(appRow.modelData) || starMa.containsMouse || appRow.hovered
                    text: ShellState.isFav(appRow.modelData) ? Icons.star : Icons.starOff
                    color: ShellState.isFav(appRow.modelData) ? Colors.accent2Ink
                         : starMa.containsMouse ? Colors.label : Colors.label4
                    font.family: Appearance.font
                    font.pixelSize: 14
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

                    MouseArea {
                        id: starMa
                        anchors.fill: parent
                        anchors.margins: -7
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleFav(appRow.modelData)
                    }
                }

                EnterMark { visible: appRow.sel }
            }
        }
    }

    // Clipboard
    Component {
        id: clipDelegate

        RowBase {
            id: clipRow
            required property var modelData

            onActivated: function (button) {
                if (button === Qt.RightButton) { list.currentIndex = clipRow.index; root.deleteCurrent(); }
                else ShellState.clipCopy(clipRow.modelData);
            }

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 14 }
                spacing: 13

                Rectangle {
                    Layout.preferredWidth: 46
                    Layout.preferredHeight: 40
                    radius: 8
                    color: clipRow.modelData.image ? "#111111" : "transparent"
                    clip: true

                    Image {
                        anchors.fill: parent
                        visible: clipRow.modelData.image && clipRow.modelData.thumb.length > 0
                        source: clipRow.modelData.thumb.length > 0 ? "file://" + clipRow.modelData.thumb : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 92
                        sourceSize.height: 80
                        asynchronous: true
                        cache: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !clipRow.modelData.image
                        text: Icons.textBox
                        color: Colors.label3
                        font.family: Appearance.font
                        font.pixelSize: 20
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: clipRow.modelData.label
                    color: clipRow.modelData.image ? Colors.label2 : Colors.label
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    font.family: Appearance.fontUI
                    font.pixelSize: Appearance.fsS
                    lineHeight: Appearance.leading(Appearance.fsS)
                    lineHeightMode: Text.FixedHeight
                    font.weight: clipRow.modelData.image ? Font.Normal : Font.Medium
                }

                Text {
                    visible: clipRow.sel
                    text: Icons.trash
                    color: trashMa.containsMouse ? "#ff6b6b" : Colors.label3
                    font.family: Appearance.font
                    font.pixelSize: 15
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

                    MouseArea {
                        id: trashMa
                        anchors.fill: parent
                        anchors.margins: -7
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { list.currentIndex = clipRow.index; root.deleteCurrent(); }
                    }
                }

                EnterMark { visible: clipRow.sel }
            }
        }
    }

    // Actions
    Component {
        id: cmdDelegate

        RowBase {
            id: cmdRow
            required property var modelData

            onActivated: ShellState.runAction(cmdRow.modelData)

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 14 }
                spacing: 15

                Text {
                    Layout.preferredWidth: 24
                    text: cmdRow.modelData.icon
                    color: cmdRow.sel ? Colors.accentInk : Colors.label2
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Appearance.font
                    font.pixelSize: 18
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: cmdRow.modelData.name
                        color: Colors.label
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsM
                        font.weight: Font.Medium
                    }
                    Text {
                        Layout.fillWidth: true
                        text: cmdRow.modelData.desc
                        color: Colors.label2
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsXS
                    }
                }

                EnterMark { visible: cmdRow.sel }
            }
        }
    }

    // Windows
    Component {
        id: winDelegate

        RowBase {
            id: winRow
            required property var modelData

            onActivated: ShellState.focusWindow(winRow.modelData)

            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
                spacing: 13

                Image {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    source: Quickshell.iconPath(winRow.modelData.icon, "application-x-executable")
                    sourceSize.width: 28
                    sourceSize.height: 28
                    fillMode: Image.PreserveAspectFit
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: (winRow.modelData.tl && winRow.modelData.tl.title)
                              ? winRow.modelData.tl.title : winRow.modelData.title
                        color: Colors.label
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsM
                        font.weight: Font.Medium
                    }
                    Text {
                        Layout.fillWidth: true
                        text: winRow.modelData.cls
                        color: Colors.label2
                        elide: Text.ElideRight
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsXS
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 20
                    radius: 7
                    color: winRow.modelData.ws === ShellState.activeWs
                           ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.22)
                           : Colors.fill3

                    Text {
                        anchors.centerIn: parent
                        text: String(winRow.modelData.ws)
                        color: winRow.modelData.ws === ShellState.activeWs ? Colors.accentInk : Colors.label3
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsXS
                        font.weight: Font.DemiBold
                    }
                }

                EnterMark { visible: winRow.sel }
            }
        }
    }
}
