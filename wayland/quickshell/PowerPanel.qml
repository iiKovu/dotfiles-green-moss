import Quickshell
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    readonly property bool active: ShellState.panel === "power"
    property int current: 0

    readonly property var items: [
        { icon: "󰤄", label: "Suspend", cmd: "systemctl suspend",     danger: false },
        { icon: "󰌾", label: "Lock",    cmd: "loginctl lock-session", danger: false },
        { icon: "󰗽", label: "Log out",     cmd: "hyprctl dispatch 'hl.dsp.exit()'", danger: false, confirm: true  },
        { icon: "󰜉", label: "Restart", cmd: "systemctl reboot",      danger: true,  confirm: true  },
        { icon: "󰐥", label: "Shut down",    cmd: "systemctl poweroff",    danger: true,  confirm: true  }
    ]

    property int armed: -1

    Timer { id: armTimer; interval: 4000; onTriggered: root.armed = -1 }

    function disarm() { root.armed = -1; armTimer.stop(); }

    function select(i) {
        if (i === root.current) return;
        root.current = i;
        root.disarm();
    }

    function run(i) {
        if (i < 0 || i >= root.items.length) return;
        if (root.items[i].confirm && root.armed !== i) {
            root.armed = i;
            armTimer.restart();
            return;
        }
        const cmd = root.items[i].cmd;
        root.disarm();
        ShellState.closePanel();
        Quickshell.execDetached(["bash", "-lc", cmd]);
    }
    function move(d) {
        let i = root.current + d;
        if (i < 0) i = root.items.length - 1;
        if (i >= root.items.length) i = 0;
        root.select(i);
    }

    onActiveChanged: if (root.active) { root.current = 0; root.disarm(); keys.forceActiveFocus(); }

    MouseArea { anchors.fill: parent }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: if (root.armed >= 0) root.disarm(); else ShellState.closePanel()
        Keys.onLeftPressed: root.move(-1)
        Keys.onRightPressed: root.move(1)
        Keys.onReturnPressed: root.run(root.current)
        Keys.onEnterPressed: root.run(root.current)
        Keys.onTabPressed: root.move(1)
        Keys.onBacktabPressed: root.move(-1)

        RowLayout {
            anchors { fill: parent; leftMargin: 22; rightMargin: 22; topMargin: 30; bottomMargin: 20 }
            spacing: 12

            Repeater {
                model: root.items

                Rectangle {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property bool sel: index === root.current
                    readonly property bool isArmed: index === root.armed

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 16
                    color: btn.isArmed
                        ? Qt.rgba(Colors.crit.r, Colors.crit.g, Colors.crit.b, 0.52)
                        : btn.sel
                        ? (modelData.danger ? Qt.rgba(Colors.crit.r, Colors.crit.g, Colors.crit.b, 0.26)
                                            : Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.26))
                        : bMa.containsMouse ? Colors.fill2 : Colors.fill3
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                    scale: bMa.pressed ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: btn.modelData.icon
                            color: btn.isArmed ? Colors.label
                                : btn.sel ? (btn.modelData.danger ? Colors.crit : Colors.accentInk) : Colors.label
                            font.family: Appearance.font; font.pixelSize: 26
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: btn.isArmed ? "Sure?" : btn.modelData.label
                            color: btn.sel ? Colors.label : Colors.label3
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                            font.weight: btn.sel ? Font.Medium : Font.Normal
                        }
                    }

                    MouseArea {
                        id: bMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.select(btn.index)
                        onClicked: root.run(btn.index)
                    }
                }
            }
        }
    }
}
