import Quickshell
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property bool active: ShellState.panel === "calendar"
    property int pad: 20
    readonly property real cellW: (root.width - 2 * (root.pad > 0 ? root.pad + 1 : 0)) / 7

    readonly property string todayKey: Qt.formatDate(ShellState.now, "yyyy-MM-dd")

    property int viewYear: parseInt(root.todayKey.slice(0, 4))
    property int viewMonth: parseInt(root.todayKey.slice(5, 7)) - 1

    readonly property bool isCurrentMonth: root.viewYear === parseInt(root.todayKey.slice(0, 4))
        && root.viewMonth === parseInt(root.todayKey.slice(5, 7)) - 1

    function goToToday() {
        root.viewYear = parseInt(root.todayKey.slice(0, 4));
        root.viewMonth = parseInt(root.todayKey.slice(5, 7)) - 1;
    }

    function prevMonth() {
        if (root.viewMonth === 0) {
            root.viewMonth = 11;
            root.viewYear--;
        } else {
            root.viewMonth--;
        }
    }

    function nextMonth() {
        if (root.viewMonth === 11) {
            root.viewMonth = 0;
            root.viewYear++;
        } else {
            root.viewMonth++;
        }
    }

    onActiveChanged: {
        if (root.active) {
            root.goToToday();
            keys.forceActiveFocus();
        }
    }

    MouseArea {
        anchors.fill: parent
        onWheel: function (w) {
            if (w.angleDelta.y > 0) root.prevMonth();
            else if (w.angleDelta.y < 0) root.nextMonth();
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closePanel()
        Keys.onLeftPressed: root.prevMonth()
        Keys.onRightPressed: root.nextMonth()
        Keys.onReturnPressed: if (!root.isCurrentMonth) root.goToToday()
        Keys.onEnterPressed: if (!root.isCurrentMonth) root.goToToday()
    }

    readonly property var gridCells: {
        const y = root.viewYear;
        const m = root.viewMonth;
        const firstDow = ShellState.loc.firstDayOfWeek;
        const todayY = parseInt(root.todayKey.slice(0, 4));
        const todayM = parseInt(root.todayKey.slice(5, 7)) - 1;
        const todayD = parseInt(root.todayKey.slice(8, 10));

        const firstOfMonth = new Date(y, m, 1, 12).getDay();
        const leadDays = (firstOfMonth - firstDow + 7) % 7;

        const cells = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(y, m, 1 - leadDays + i, 12);
            const cellY = d.getFullYear();
            const cellM = d.getMonth();
            const cellD = d.getDate();
            cells.push({
                day: cellD,
                isCurrentMonth: cellM === m,
                isToday: cellY === todayY && cellM === todayM && cellD === todayD
            });
        }
        return cells;
    }

    ColumnLayout {
        anchors {
            fill: parent
            leftMargin: root.pad > 0 ? root.pad + 1 : 0
            rightMargin: root.pad > 0 ? root.pad + 1 : 0
            topMargin: root.pad
            bottomMargin: root.pad > 0 ? root.pad - 4 : 0
        }
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            spacing: 8

            Text {
                text: ShellState.capitalize(new Date(root.viewYear, root.viewMonth, 1, 12).toLocaleDateString(ShellState.loc, "MMMM yyyy"))
                color: Colors.label
                font.family: Appearance.fontUI
                font.pixelSize: 15
                font.weight: Font.DemiBold

                MouseArea {
                    anchors.fill: parent
                    cursorShape: !root.isCurrentMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: !root.isCurrentMonth
                    onClicked: root.goToToday()
                }
            }

            Item { Layout.fillWidth: true }

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                Rectangle {
                    id: todayBtn
                    visible: !root.isCurrentMonth
                    height: 26
                    width: todayLbl.implicitWidth + 16
                    radius: Appearance.radS
                    color: todayMa.pressed
                        ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.35)
                        : todayMa.containsMouse
                        ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.20)
                        : Colors.fill3
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                    scale: todayMa.pressed ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }

                    Text {
                        id: todayLbl
                        anchors.centerIn: parent
                        text: "Today"
                        color: Colors.accentInk
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsXS
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: todayMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToToday()
                    }
                }

                // Previous month
                Rectangle {
                    id: prevBtn
                    width: 26
                    height: 26
                    radius: Appearance.radS
                    color: prevMa.pressed
                        ? Colors.fill1
                        : prevMa.containsMouse
                        ? Colors.fill2
                        : Colors.fill3
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                    scale: prevMa.pressed ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: prevMa.containsMouse ? Colors.label : Colors.label2
                        font.family: Appearance.fontUI
                        font.pixelSize: 18
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                    }

                    MouseArea {
                        id: prevMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.prevMonth()
                    }
                }

                // Next month
                Rectangle {
                    id: nextBtn
                    width: 26
                    height: 26
                    radius: Appearance.radS
                    color: nextMa.pressed
                        ? Colors.fill1
                        : nextMa.containsMouse
                        ? Colors.fill2
                        : Colors.fill3
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                    scale: nextMa.pressed ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: "›"
                        color: nextMa.containsMouse ? Colors.label : Colors.label2
                        font.family: Appearance.fontUI
                        font.pixelSize: 18
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick } }
                    }

                    MouseArea {
                        id: nextMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.nextMonth()
                    }
                }
            }
        }

        Item { Layout.preferredHeight: 14 }

        // Weekdays
        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 18

            Repeater {
                model: 7
                Item {
                    width: root.cellW
                    height: 18
                    Text {
                        anchors.centerIn: parent
                        text: ShellState.loc.dayName((ShellState.loc.firstDayOfWeek + index) % 7, Locale.NarrowFormat).toUpperCase()
                        color: Colors.label3
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsXS
                        font.weight: Font.Medium
                    }
                }
            }
        }

        Item { Layout.preferredHeight: 8 }

        // Days
        Grid {
            Layout.fillWidth: true
            columns: 7
            rows: 6
            rowSpacing: 4
            columnSpacing: 0

            Repeater {
                model: root.gridCells

                Item {
                    id: cell
                    required property var modelData
                    width: root.cellW
                    height: 32

                    // Today
                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 14
                        color: Colors.accent
                        visible: cell.modelData.isToday
                    }

                    Text {
                        anchors.centerIn: parent
                        text: String(cell.modelData.day)
                        font.family: Appearance.fontUI
                        font.pixelSize: Appearance.fsM
                        font.weight: cell.modelData.isToday ? Font.Bold : Font.Normal
                        font.features: ({ "tnum": 1 })
                        color: cell.modelData.isToday
                            ? Colors.bg
                            : cell.modelData.isCurrentMonth
                            ? Colors.label
                            : Colors.label4
                    }
                }
            }
        }
    }
}
