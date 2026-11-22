import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts

Scope {
    id: root

    // Look
    readonly property int barH: ShellState.bandH
    readonly property color notchColor: Colors.notch
    readonly property int sideMargin: Config.sideMargin
    readonly property int flare: Config.flare
    readonly property int roundMax: Config.roundMax
    readonly property bool island: Config.island
    readonly property real topGap: ShellState.notchTopGap
    readonly property real kArc: 0.5523

    readonly property real scrimAlpha: Config.scrimAlpha

    readonly property int maxH: 546

    property bool shown: true

    readonly property int barNudge: 1
    readonly property var panelesConTeclado: ["launcher", "power", "overview", "system", "calendar"]
    readonly property bool pideTeclado: root.panelesConTeclado.indexOf(ShellState.panel) >= 0

    property bool grabArmed: false
    property int _tecladoPrevio: -1
    Timer { id: grabArm; interval: 400; onTriggered: root.grabArmed = true }
    Connections {
        target: ShellState
        function onPanelChanged() {
            if (ShellState.panel === "") {
                root.grabArmed = false;
                grabArm.stop();
                root._tecladoPrevio = -1;
                return;
            }
            const teclado = root.pideTeclado ? 1 : 0;
            if (teclado !== root._tecladoPrevio) {
                root.grabArmed = false;
                grabArm.restart();
            }
            root._tecladoPrevio = teclado;
        }
    }

    // IPC
    IpcHandler {
        target: "notch"
        function toggle(): void { ShellState.togglePanel("control"); }
        function control(): void { ShellState.togglePanel("control"); }
        function power(): void { ShellState.togglePanel("power"); }
        function system(): void { ShellState.togglePanel("system"); }
        function style(): void { Config.notchStyle = Config.island ? "notch" : "island"; }
        function launcher(): void { ShellState.togglePanel("launcher"); }
        function open(mode: string): void {
            const ok = ["apps", "clip", "cmd", "win"];
            ShellState.openLauncher(ok.indexOf(mode) >= 0 ? mode : "apps");
        }
        function clipboard(): void { ShellState.openLauncher("clip"); }
        function overview(): void { ShellState.togglePanel("overview"); }
        function calendar(): void { ShellState.togglePanel("calendar"); }
        function colors(): void { Colors.reloadPreset(); }
        function close(): void { ShellState.closePanel(); }

        function current(): string { return ShellState.panel; }
        function bright(dir: string): void { ShellState.stepBrightness(dir); }
        function osd(kind: string): void {
            const ok = ["volume", "track", "ws", "toast", "notif"];
            ShellState.flash(ok.indexOf(kind) >= 0 ? kind : "volume");
        }
        function timer(spec: string): void {
            if (spec === "stop" || spec === "off" || spec === "") { ShellState.timerClear(); return; }
            const secs = ShellState.parseDuration(spec);
            if (secs > 0) ShellState.timerStart(secs);
        }
    }

    // Window
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            screen: modelData

            readonly property bool primary: modelData.name === ShellState.focusedMon

            readonly property var hlMon: {
                const ms = Hyprland.monitors ? Hyprland.monitors.values : [];
                for (let i = 0; i < ms.length; i++)
                    if (ms[i] && ms[i].name === modelData.name) return ms[i];
                return null;
            }

            readonly property string faceMode: win.primary ? ShellState.mode
                : (ShellState.mediaLive ? "media" : "idle")
            readonly property int faceW: win.primary ? ShellState.notchW : ShellState.restW
            readonly property int faceH: win.primary ? ShellState.notchH : ShellState.bandH

            property real fsProg: (ShellState.fullscreen && win.primary) ? 1 : 0
            Behavior on fsProg { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            readonly property bool fsHidden: ShellState.fullscreen && win.primary
            visible: root.shown
            anchors { top: true; left: true; right: true }
            implicitHeight: win.primary ? root.maxH + 40 : root.barH + 40
            exclusiveZone: Config.reserveSpace ? root.barH : 0
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell:bar"
            ShortcutInhibitor { window: win; enabled: win.primary && ShellState.panel === "launcher" }

            WlrLayershell.keyboardFocus: (win.primary && root.pideTeclado)
                ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            mask: win.fsHidden ? nothing : shellRegion

            Region { id: nothing; width: 0; height: 0 }
            Region {
                id: shellRegion
                item: notch
                Region { item: leftGroup; intersection: Intersection.Combine }
                Region { item: rightGroup; intersection: Intersection.Combine }
                Region {
                    intersection: Intersection.Combine
                    x: Math.floor(bubble.x); y: Math.floor(bubble.y)
                    width: ShellState.bubbleOn ? Math.ceil(bubble.width) : 0
                    height: ShellState.bubbleOn ? Math.ceil(bubble.height) : 0
                }
            }

            HyprlandFocusGrab {
                windows: [win]
                active: ShellState.open && root.grabArmed && win.primary
                onCleared: ShellState.closePanel()
            }


            Item {
                id: surface
                width: parent.width
                height: root.maxH
                y: -(root.maxH) * win.fsProg
                opacity: 1 - win.fsProg

                // Veil
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: root.barH + 12
                    visible: root.scrimAlpha > 0
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, root.scrimAlpha) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // Left side
                RowLayout {
                    id: leftGroup
                    anchors { left: parent.left; leftMargin: root.sideMargin; top: parent.top; topMargin: root.barNudge }
                    height: root.barH
                    spacing: 2

                    BarItem {
                        visible: Config.showArch
                        icon: Icons.arch
                        iconSize: Appearance.fsL
                        iconColor: Colors.accent
                        hpad: 7
                        onClicked: ShellState.togglePanel("launcher")
                    }

                    Item {
                        id: wsGroup
                        visible: Config.showWorkspaces
                        Layout.alignment: Qt.AlignVCenter
                        Layout.topMargin: 2
                        transform: Translate { y: 1 }
                        Layout.leftMargin: 0
                        property int hovered: -1
                        readonly property int pill: 18
                        readonly property int pad: (pill - 8) / 2
                        implicitWidth: wsRow.implicitWidth + pill - 8
                        implicitHeight: 8

                        Row {
                            id: wsRow
                            x: wsGroup.pad
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Repeater {
                                id: wsRepeater
                                model: ScriptModel {
                                    values: {
                                        const all = [...Hyprland.workspaces.values].filter(ws => ws.id > 0);
                                        const mine = all.filter(ws => ws.monitor && ws.monitor.name === win.modelData.name);
                                        return mine.length > 0 ? mine : all;
                                    }
                                }
                                Item {
                                    id: dot
                                    required property var modelData
                                    required property int index
                                    readonly property bool isActive: win.hlMon
                                        ? (win.hlMon.activeWorkspace && win.hlMon.activeWorkspace.id === modelData.id)
                                        : (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id)
                                    width: 8
                                    height: 8
                                    anchors.verticalCenter: parent.verticalCenter

                                    function aim() { if (isActive) worm.target = x + width / 2; }
                                    onIsActiveChanged: aim()
                                    onXChanged: aim()
                                    Component.onCompleted: aim()

                                    MouseArea {
                                        id: wsMa
                                        anchors.fill: parent
                                        anchors.margins: -5
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (mouse) => {
                                            Hyprland.dispatch("hl.dsp.focus({ workspace = " + dot.modelData.id + " })");
                                        }
                                        onContainsMouseChanged: wsGroup.hovered = containsMouse ? dot.index : -1
                                    }
                                }
                            }
                        }

                        Item {
                            id: worm
                            visible: false
                            property real target: 0
                            property real lead: leadS.value
                            property real trail: trailS.value
                            Spring {
                                id: leadS
                                to: worm.target
                                spring: Appearance.sprTight
                                damping: Appearance.dmpTight
                                epsilon: Appearance.eppPx
                            }

                            Spring {
                                id: trailS
                                to: worm.target
                                delay: Appearance.mStagger
                                spring: Appearance.sprSquash
                                damping: Appearance.dmpPanel
                                epsilon: Appearance.eppPx
                            }

                            readonly property real stretch: Math.abs(lead - trail)

                            readonly property real fly: Math.min(1, stretch / (8 + wsRow.spacing))

                            readonly property real thick: 8 - 3.4 * fly

                            readonly property bool live: target > 0
                            x: wsGroup.pad + Math.min(lead, trail) - wsGroup.pill / 2
                            width: stretch + wsGroup.pill
                            height: thick
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        // Fluid
                        ShaderEffect {
                            id: liquid
                            readonly property real m: 10
                            anchors.centerIn: parent
                            width: wsGroup.implicitWidth + 2 * m
                            height: 24
                            fragmentShader: Qt.resolvedUrl("shaders/liquid.v5.frag.qsb")

                            property real count: wsRepeater.count
                            property real stepX: 8 + wsRow.spacing
                            property real first: m + wsGroup.pad + 4
                            property real dotR: 4
                            property real pillR: Math.max(0.5, worm.height / 2)
                            property real pillA: m + worm.x + pillR
                            property real pillB: m + worm.x + worm.width - pillR
                            property real hasPill: worm.live ? 1 : 0
                            property real hoverIdx: wsGroup.hovered
                            property real k: 4.5
                            property real w: width
                            property real h: height
                            property color dotColor: Colors.onWallDim
                            property color pillColor: Colors.onWallAccent
                        }
                    }

                    BarItem {
                        Layout.leftMargin: 6
                        visible: Config.showAppName && ShellState.appName.length > 0
                        label: ShellState.appName
                        labelBold: true
                        labelFamily: "Iosevka"
                        labelSize: 16
                        labelOffset: 1
                        interactive: false
                        hpad: 4
                    }
                }

                // Right side
                RowLayout {
                    id: rightGroup
                    anchors { right: parent.right; rightMargin: root.sideMargin; top: parent.top; topMargin: root.barNudge + 1 }
                    height: root.barH
                    spacing: 1

                    BarItem {
                        id: castItem
                        visible: ShellState.casting
                        icon: Icons.rec
                        iconColor: Colors.crit
                        interactive: false
                        SequentialAnimation {
                            id: castBlink
                            NumberAnimation { target: castItem; property: "opacity"; to: 0.35; duration: Appearance.mQuick; easing.type: Easing.OutQuad }
                            NumberAnimation { target: castItem; property: "opacity"; to: 1.0; duration: Appearance.mQuick; easing.type: Easing.OutQuad }
                        }
                        Timer {
                            interval: 2000; repeat: true
                            running: ShellState.casting
                            onTriggered: castBlink.restart()
                        }
                    }

                    BarItem {
                        visible: ShellState.dnd
                        icon: ShellState.notifIcon
                        label: ShellState.notifCount > 0 ? String(ShellState.notifCount) : ""
                        iconColor: ShellState.dnd ? Colors.dim : Colors.accent
                        labelColor: iconColor
                        onClicked: ShellState.togglePanel("control")
                        onRightClicked: ShellState.dnd = !ShellState.dnd
                    }

                    // Keyboard layout
                    BarItem {
                        visible: ShellState.kbLayout.length > 0
                        labelOffset: 1
                        label: ShellState.kbLayout
                        labelBold: true
                        interactive: false
                    }

                    // Battery
                    BarItem {
                        visible: Config.showBattery && ShellState.batt >= 0
                        icon: ShellState.battIcon
                        label: ShellState.batt + "%"
                        iconColor: ShellState.ac ? Colors.ok
                            : ShellState.batt < 15 ? Colors.crit
                            : ShellState.batt < 30 ? Colors.warn : Colors.label
                        interactive: false
                    }

                    BarItem {
                        visible: ShellState.headsetDevice !== null
                        icon: Icons.headset
                        label: ShellState.headsetPercent + "%"
                        iconColor: ShellState.headsetCharging ? Colors.accent : Colors.label
                        onClicked: {
                            const e = DesktopEntries.byId("blackctl");
                            if (e) e.execute();
                        }
                    }

                    BarItem {
                        id: trayToggle
                        property bool open: false
                        visible: Config.showTray && SystemTray.items.values.length > 0
                        icon: "󰀻"
                        iconColor: open ? Colors.accent : Colors.label
                        onClicked: open = !open
                    }

                    Item {
                        visible: trayToggle.visible
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredHeight: root.barH
                        Layout.preferredWidth: trayToggle.open ? trayRow.implicitWidth + 8 : 0
                        Behavior on Layout.preferredWidth {
                            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
                        }
                        clip: true

                        Row {
                            id: trayRow
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9
                            Repeater {
                                model: SystemTray.items
                                Item {
                                    id: trayItem
                                    required property var modelData
                                    width: 18; height: 18
                                    anchors.verticalCenter: parent.verticalCenter
    
                                    Image {
                                        anchors.fill: parent
                                        source: trayItem.modelData.icon
                                        sourceSize.width: 18; sourceSize.height: 18
                                        opacity: trayMa.containsMouse ? 1 : 0.85
                                        Behavior on opacity { NumberAnimation { duration: Appearance.mQuick } }
                                    }
                                    QsMenuAnchor {
                                        id: trayMenu
                                        menu: trayItem.modelData.menu
                                        anchor.item: trayItem
                                        anchor.edges: Edges.Bottom
                                        anchor.gravity: Edges.Bottom
                                    }
                                    MouseArea {
                                        id: trayMa
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                        onClicked: function (m) {
                                            const it = trayItem.modelData;
                                            if (m.button === Qt.LeftButton) {
                                                const app = String(it.id).split(/[-_]/)[0].toLowerCase();
                                                const w = ToplevelManager.toplevels.values.find(t => t.appId.toLowerCase() === app);
                                                if (w) { w.activate(); return; }
                                                const e = DesktopEntries.byId(app);
                                                if (e) { e.execute(); return; }
                                            }
                                            if (m.button !== Qt.MiddleButton && it.hasMenu) trayMenu.open();
                                            else it.activate();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    BarItem {
                        visible: ShellState.muted
                        icon: Icons.volMute
                        iconColor: Colors.warn
                        onClicked: ShellState.toggleMute()
                    }
                }

                // Bubble
                Item {
                    id: bubble

                    readonly property bool on: ShellState.bubbleOn
                    readonly property real h: 28
                    readonly property real restRight: (surface.width
                        + (root.island ? ShellState.restW : ShellState.restW + 2 * root.flare)) / 2
                    readonly property real hiddenX: restRight - h * 0.62
                    readonly property real shownX: restRight + 8

                    property real reveal: revealS.value
                    Spring {
                        id: revealS
                        to: bubble.on ? 1 : 0
                        spring: Appearance.sprPanel
                        damping: Appearance.dmpPanel
                        epsilon: Appearance.eppScale
                    }

                    readonly property bool wide: bubbleMa.containsMouse || ShellState.bubbleAlert

                    x: hiddenX + (shownX - hiddenX) * reveal
                    y: notch.gap + (root.barH - notch.gap - h) / 2
                    height: h
                    width: widthS.value
                    Spring { id: widthS; to: bubble.h + (bubble.wide ? label.implicitWidth + 16 : 0) }

                    opacity: reveal
                    scale: 0.55 + 0.45 * reveal
                    transformOrigin: Item.Left
                    visible: reveal > 0.01

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: root.notchColor
                    }

                    // Ring
                    Shape {
                        id: ring
                        width: bubble.h; height: bubble.h
                        preferredRendererType: Shape.CurveRenderer
                        antialiasing: true
                        readonly property real det: ShellState.bubbleProgress
                        readonly property real r: bubble.h / 2 - 2.5

                        ShapePath {
                            strokeColor: Colors.fill1
                            strokeWidth: 2
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: bubble.h / 2; centerY: bubble.h / 2
                                radiusX: ring.r; radiusY: ring.r
                                startAngle: 0; sweepAngle: 360
                            }
                        }
                        ShapePath {
                            strokeColor: ShellState.bubbleAlert ? Colors.crit : Colors.accent
                            strokeWidth: 2.5
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: bubble.h / 2; centerY: bubble.h / 2
                                radiusX: ring.r; radiusY: ring.r
                                startAngle: -90
                                sweepAngle: ring.det >= 0 ? 360 * ring.det : 300
                            }
                        }
                        RotationAnimation on rotation {
                            running: ring.det < 0 && bubble.on
                            from: 0; to: 360
                            duration: 1100
                            loops: Animation.Infinite
                        }
                        onDetChanged: if (det >= 0) rotation = 0
                    }

                    Text {
                        x: (bubble.h - implicitWidth) / 2
                        anchors.verticalCenter: parent.verticalCenter
                        text: ShellState.bubbleIcon
                        color: ShellState.bubbleAlert ? Colors.crit : Colors.label
                        font.family: Appearance.font
                        font.pixelSize: Appearance.fsS
                    }

                    Text {
                        id: label
                        x: bubble.h + 2
                        anchors.verticalCenter: parent.verticalCenter
                        text: ShellState.bubbleLabel
                        color: Colors.label
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsS
                        font.weight: Font.DemiBold
                        font.features: ({ "tnum": 1 })
                        opacity: bubble.wide ? 1 : 0
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: Appearance.mQuick } }
                    }

                    MouseArea {
                        id: bubbleMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function (m) {
                            if (ShellState.bubbleKind !== "timer") return;
                            if (m.button === Qt.RightButton) ShellState.timerClear();
                            else ShellState.timerToggle();
                        }
                    }
                }

                // Notch
                Item {
                    id: notch
                    readonly property real gap: root.topGap
                    focus: true
                    Keys.onEscapePressed: function (e) { ShellState.closePanel(); e.accepted = true; }

                    width: root.island ? nw : nw + 2 * root.flare
                    height: nh - notch.gap
                    x: (surface.width - width) / 2
                    y: notch.gap

                    property real nw: nwS.value
                    property real nh: nhS.value
                    Spring { id: nwS; to: win.faceW }
                    Spring { id: nhS; to: win.faceH; spring: Appearance.sprLoose; damping: Appearance.dmpLoose }

                    readonly property real fl: root.flare
                    readonly property real rb: Math.max(6, Math.min(root.roundMax, height - fl - 1))

                    // Island
                    Rectangle {
                        anchors.fill: parent
                        visible: root.island
                        radius: Math.min(root.roundMax, height / 2)
                        color: root.notchColor
                    }

                    // Notch mode
                    Shape {
                        anchors.fill: parent
                        visible: !root.island
                        preferredRendererType: Shape.CurveRenderer
                        antialiasing: true

                        ShapePath {
                            id: sp
                            fillColor: root.notchColor
                            strokeWidth: 0
                            strokeColor: "transparent"

                            readonly property real fl: notch.fl
                            readonly property real rb: notch.rb
                            readonly property real w: notch.nw
                            readonly property real h: notch.height
                            readonly property real k: root.kArc
                            readonly property real ik: 1 - k

                            startX: 0; startY: 0
                            // Top left corner
                            PathCubic {
                                control1X: sp.fl * sp.k; control1Y: 0
                                control2X: sp.fl;        control2Y: sp.fl * sp.ik
                                x: sp.fl;                y: sp.fl
                            }
                            PathLine { x: sp.fl; y: sp.h - sp.rb }
                            PathCubic {
                                control1X: sp.fl;                 control1Y: sp.h - sp.rb * sp.ik
                                control2X: sp.fl + sp.rb * sp.ik; control2Y: sp.h
                                x: sp.fl + sp.rb;                 y: sp.h
                            }
                            PathLine { x: sp.fl + sp.w - sp.rb; y: sp.h }
                            PathCubic {
                                control1X: sp.fl + sp.w - sp.rb * sp.ik; control1Y: sp.h
                                control2X: sp.fl + sp.w;                 control2Y: sp.h - sp.rb * sp.ik
                                x: sp.fl + sp.w;                         y: sp.h - sp.rb
                            }
                            PathLine { x: sp.fl + sp.w; y: sp.fl }
                            // Top right corner
                            PathCubic {
                                control1X: sp.fl + sp.w;                control1Y: sp.fl * sp.ik
                                control2X: sp.fl + sp.w + sp.fl * sp.k; control2Y: 0
                                x: sp.fl + sp.w + sp.fl;                y: 0
                            }
                            PathLine { x: 0; y: 0 }
                        }
                    }

                    Connections {
                        target: Config
                        function onHoverPreviewChanged() {
                            if (!Config.hoverPreview) { dwell.stop(); ShellState.hovered = false; }
                        }
                    }
                    Timer { id: dwell; interval: Config.hoverDelay; onTriggered: if (Config.hoverPreview) ShellState.hovered = true }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (Config.hoverPreview) dwell.restart()
                        onExited: { dwell.stop(); ShellState.hovered = false; }
                        onClicked: function (m) {
                            if (m.button === Qt.RightButton && ShellState.player)
                                ShellState.player.isPlaying ? ShellState.player.pause() : ShellState.player.play();
                            else ShellState.togglePanel("control");
                        }
                    }

                    NotchContent {
                        mode: win.faceMode
                        x: root.island ? 0 : notch.fl
                        y: 0
                        width: notch.nw
                        height: notch.height
                        clip: true
                    }
                }
            }
        }
    }
}
