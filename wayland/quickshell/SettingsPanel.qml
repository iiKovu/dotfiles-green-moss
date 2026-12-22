import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string pwFor: ""

    // Radio header
    component RadioHeader: Rectangle {
        id: hd
        property bool on: false
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property string detail: ""
        signal toggled()

        Layout.fillWidth: true
        Layout.preferredHeight: 58
        radius: Appearance.radM
        color: hd.on ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.42)
             : hMa.containsMouse ? Colors.fill2 : Colors.fill3
        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
        scale: hMa.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: Appearance.mQuick; easing.type: Easing.OutCubic } }

        MouseArea {
            id: hMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hd.toggled()
        }

        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            spacing: 12
            Text {
                text: hd.icon
                color: Colors.label
                font.family: Appearance.font; font.pixelSize: Appearance.fsL
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: hd.title
                    color: Colors.label
                    font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                    font.weight: Appearance.wMedium
                }
                Text {
                    Layout.fillWidth: true
                    text: hd.subtitle
                    elide: Text.ElideRight
                    color: hd.on ? Colors.label2 : Colors.label3
                    font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                }
            }
            Text {
                visible: hd.detail !== ""
                text: hd.detail
                color: Colors.label3
                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
            }
        }
    }


    readonly property var btDevices: {
        const a = Bluetooth.defaultAdapter;
        if (!a || !ShellState.btOn) return [];
        const out = [];
        const ds = a.devices.values;
        for (let i = 0; i < ds.length; i++) {
            const d = ds[i];
            // Named devices only
            if (d.paired || (d.deviceName && d.deviceName !== d.address.replace(/:/g, "-"))) out.push(d);
        }
        out.sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired) || x.name.localeCompare(y.name));
        return out;
    }
    readonly property var btConnected: btDevices.filter(d => d.connected)

    function wifiGlyph(bars, locked): string {
        const open = ["󰤟", "󰤢", "󰤥", "󰤨"], lock = ["󰤡", "󰤤", "󰤧", "󰤪"];
        return (locked ? lock : open)[Math.max(1, Math.min(4, bars)) - 1];
    }
    function btGlyph(icon): string {
        const i = String(icon || "");
        if (i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0 || i.indexOf("audio") >= 0) return "󰋋";
        if (i.indexOf("mouse") >= 0) return "󰍽";
        if (i.indexOf("keyboard") >= 0) return "󰌌";
        if (i.indexOf("phone") >= 0) return "󰏲";
        if (i.indexOf("gaming") >= 0 || i.indexOf("joystick") >= 0) return "󰊴";
        return "󰂯";
    }

    MouseArea { anchors.fill: parent }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.pwFor !== "" ? root.pwFor = "" : ShellState.closePanel()

        RowLayout {
            anchors { fill: parent; leftMargin: 22; rightMargin: 22; topMargin: 30; bottomMargin: 18 }
            spacing: 16

            // Wi-Fi
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                RadioHeader {
                    on: ShellState.wifiOn
                    icon: ShellState.wifiOn ? "󰖩" : "󰖪"
                    title: "Wi-Fi"
                    subtitle: !ShellState.wifiOn ? "Off"
                        : ShellState.wifiInfo.ssid !== "" ? ShellState.wifiInfo.ssid
                            + (ShellState.portalUrl !== "" ? " · sign-in required" : "")
                        : ShellState.wifiInfo.state === "connecting" ? "Connecting…" : "Not connected"
                    detail: ShellState.wifiOn && ShellState.wifiInfo.ssid !== "" ? ShellState.wifiInfo.ip : ""
                    onToggled: ShellState.setWifi(!ShellState.wifiOn)
                }

                // Sign-in page
                Rectangle {
                    visible: ShellState.portalUrl !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: Appearance.radS
                    color: pMa.containsMouse ? Qt.rgba(Colors.warn.r, Colors.warn.g, Colors.warn.b, 0.42)
                         : Qt.rgba(Colors.warn.r, Colors.warn.g, Colors.warn.b, 0.28)
                    Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10
                        Text {
                            text: "󰖟"
                            color: Colors.label
                            font.family: Appearance.font; font.pixelSize: Appearance.fsM
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Open sign-in page"
                            color: Colors.label
                            font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                            font.weight: Appearance.wMedium
                        }
                    }
                    MouseArea {
                        id: pMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.portalOpen()
                    }
                }

                ListView {
                    id: netList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: ShellState.wifiOn ? ShellState.wifiInfo.networks : []

                    delegate: Rectangle {
                        id: net
                        required property var modelData
                        readonly property bool asking: root.pwFor === modelData.name
                        width: netList.width
                        height: asking ? 72 : 36
                        radius: Appearance.radS
                        color: modelData.connected ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.42)
                             : nMa.containsMouse ? Colors.fill2 : Colors.fill3
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

                        MouseArea {
                            id: nMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: function (ev) {
                                const n = net.modelData;
                                if (ev.button === Qt.RightButton) {
                                    if (n.known) ShellState.wifiDo(["forget", n.name]);
                                } else if (n.connected) ShellState.wifiDo(["disconnect"]);
                                else if (n.known || n.type === "open") ShellState.wifiDo(["connect", n.name]);
                                else if (n.type === "8021x") ShellState.wifiError = "\"" + n.name + "\" is an enterprise network (work login), not supported";
                                else { root.pwFor = n.name; pw.text = ""; pw.forceActiveFocus(); }
                            }
                        }

                        RowLayout {
                            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 12; rightMargin: 12 }
                            height: 36
                            spacing: 10
                            Text {
                                text: root.wifiGlyph(net.modelData.bars, net.modelData.type !== "open")
                                color: Colors.label
                                font.family: Appearance.font; font.pixelSize: Appearance.fsM
                            }
                            Text {
                                Layout.fillWidth: true
                                text: net.modelData.name
                                elide: Text.ElideRight
                                color: Colors.label
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                                font.weight: net.modelData.connected ? Appearance.wMedium : Appearance.wRegular
                            }
                            Text {
                                text: net.modelData.connected ? "Connected" : net.modelData.known ? "Saved"
                                    : net.modelData.type === "8021x" ? "Enterprise" : ""
                                color: Colors.label3
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                            }
                        }

                        Rectangle {
                            visible: net.asking
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                            height: 28
                            radius: Appearance.radS - 2
                            color: Colors.fill2
                            TextInput {
                                id: pw
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: Colors.label
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                                clip: true
                                onAccepted: {
                                    ShellState.wifiDo(["connect", net.modelData.name, text]);
                                    text = "";
                                    root.pwFor = "";
                                    keys.forceActiveFocus();
                                }
                                Keys.onEscapePressed: { text = ""; root.pwFor = ""; keys.forceActiveFocus(); }
                            }
                            Text {
                                visible: pw.text.length === 0
                                anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 10 }
                                text: "Password, Enter to connect"
                                color: Colors.label3
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: netList.count === 0
                        text: ShellState.wifiOn ? "Scanning…" : "Wi-Fi is off"
                        color: Colors.label3
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                    }
                }

                Text {
                    visible: ShellState.wifiError !== ""
                    text: ShellState.wifiError
                    color: Colors.crit
                    font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: Colors.hairline }

            // Bluetooth
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                RadioHeader {
                    on: ShellState.btOn
                    icon: ShellState.btOn ? "󰂯" : "󰂲"
                    title: "Bluetooth"
                    subtitle: !ShellState.btOn ? "Off"
                        : root.btConnected.length > 0 ? root.btConnected.map(d => d.name).join(", ")
                        : "No device connected"
                    detail: ""
                    onToggled: ShellState.setBt(!ShellState.btOn)
                }

                ListView {
                    id: btList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.btDevices

                    delegate: Rectangle {
                        id: dev
                        required property var modelData
                        width: btList.width
                        height: 36
                        radius: Appearance.radS
                        color: modelData.connected ? Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, 0.42)
                             : dMa.containsMouse ? Colors.fill2 : Colors.fill3
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }

                        // Connect after pairing
                        Connections {
                            target: dev.modelData
                            function onPairedChanged() { if (dev.modelData.paired && !dev.modelData.connected) dev.modelData.connect(); }
                        }

                        MouseArea {
                            id: dMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: function (ev) {
                                const d = dev.modelData;
                                if (ev.button === Qt.RightButton) { if (d.paired) d.forget(); }
                                else if (d.connected) d.disconnect();
                                else if (d.paired) d.connect();
                                else if (!d.pairing) { d.trusted = true; d.pair(); }
                            }
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10
                            Text {
                                text: root.btGlyph(dev.modelData.icon)
                                color: Colors.label
                                font.family: Appearance.font; font.pixelSize: Appearance.fsM
                            }
                            Text {
                                Layout.fillWidth: true
                                text: dev.modelData.name
                                elide: Text.ElideRight
                                color: Colors.label
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXS
                                font.weight: dev.modelData.connected ? Appearance.wMedium : Appearance.wRegular
                            }
                            Text {
                                visible: dev.modelData.connected && dev.modelData.batteryAvailable
                                text: Math.round(dev.modelData.battery * 100) + "%"
                                color: Colors.label2
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                            }
                            Text {
                                text: dev.modelData.pairing ? "Pairing…"
                                    : dev.modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
                                    : dev.modelData.connected ? "Connected"
                                    : dev.modelData.paired ? "Paired" : ""
                                color: Colors.label3
                                font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: btList.count === 0
                        text: ShellState.btOn ? "Searching…" : "Bluetooth is off"
                        color: Colors.label3
                        font.family: Appearance.fontUI; font.pixelSize: Appearance.fsXXS
                    }
                }
            }
        }
    }
}
