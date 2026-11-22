import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: root
    readonly property color accent: ShellState.mediaAccent

    MouseArea { anchors.fill: parent }

    ColumnLayout {
        anchors {
            fill: parent
            leftMargin: 22
            rightMargin: 22
            topMargin: 22
            bottomMargin: 18
        }
        spacing: 10

        // Cover art
        Item {
            id: artStage
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 166
            Layout.preferredHeight: 166

            Rectangle {
                anchors.centerIn: parent
                width: 166; height: 166; radius: 83
                color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.10)
                scale: haloS.value
                opacity: ShellState.player && ShellState.player.isPlaying ? 1 : 0.45
                Spring {
                    id: haloS
                    to: ShellState.player && ShellState.player.isPlaying ? 1 : 0.94
                    spring: Appearance.sprPanel
                    damping: Appearance.dmpPanel
                    epsilon: Appearance.eppScale
                }
                Behavior on opacity { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 154; height: 154; radius: 77
                color: Colors.surface1
                border.width: 2
                border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.72)
                Behavior on border.color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            }

            Image {
                id: coverImage
                anchors.centerIn: parent
                width: 146; height: 146
                source: (ShellState.player && ShellState.player.trackArtUrl)
                    ? ShellState.player.trackArtUrl
                    : ShellState.hayUltimo ? ShellState.ultimoArte : ""
                sourceSize.width: 292
                sourceSize.height: 292
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
                asynchronous: true
                visible: false
            }

            Item {
                id: coverMask
                width: coverImage.width
                height: coverImage.height
                layer.enabled: true
                layer.smooth: true
                visible: false
                Rectangle { anchors.fill: parent; radius: width / 2 }
            }
            MultiEffect {
                anchors.fill: coverImage
                source: coverImage
                visible: coverImage.status === Image.Ready
                opacity: ShellState.hayUltimo ? 0.45 : 1
                Behavior on opacity { NumberAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
                antialiasing: true
                maskEnabled: true
                maskSource: coverMask
                maskSpreadAtMin: 1.0
                maskThresholdMin: 0.5
                maskThresholdMax: 1.0
            }

            Text {
                anchors.centerIn: parent
                visible: coverImage.status !== Image.Ready
                text: "󰎈"
                color: root.accent
                font.family: Appearance.font
                font.pixelSize: 48
                Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
            }
        }

        // Track and artist
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                visible: ShellState.hayUltimo
                text: "Last played"
                color: Colors.label3
                horizontalAlignment: Text.AlignHCenter
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXXS
            }

            Text {
                Layout.fillWidth: true
                text: ShellState.player
                    ? (ShellState.player.trackTitle || "Nothing playing")
                    : ShellState.hayUltimo ? ShellState.ultimoTitulo
                    : "Nothing playing"
                color: Colors.label
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                lineHeight: Appearance.leading(Appearance.fsL)
                lineHeightMode: Text.FixedHeight
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsL
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                text: ShellState.player ? (ShellState.player.trackArtist || "")
                    : ShellState.hayUltimo ? ShellState.ultimoArtista : ""
                color: Colors.label2
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsS
            }
        }

        // Progress
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 25
            Layout.topMargin: 2

            Rectangle {
                id: seek
                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 1 }
                height: 4; radius: 2
                color: Colors.fill1

                Rectangle {
                    property real p: ShellState.len > 0
                        ? Math.max(0, Math.min(1, ShellState.pos / ShellState.len)) : 0
                    Behavior on p { NumberAnimation { duration: Appearance.mTick } }

                    height: parent.height
                    radius: parent.radius
                    width: seek.width * p
                    color: root.accent
                    Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    readonly property int agarre: 7

                    anchors.fill: parent
                    anchors.margins: -agarre
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (m) {
                        if (!ShellState.player || ShellState.len <= 0)
                            return;
                        const f = Math.max(0, Math.min(1, (m.x - agarre) / seek.width));
                        ShellState.player.position = f * ShellState.len;
                    }
                }
            }

            Text {
                anchors { left: parent.left; bottom: parent.bottom }
                text: ShellState.fmt(ShellState.pos)
                color: Colors.label3
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXXS
                font.features: ({ "tnum": 1 })
            }
            Text {
                anchors { right: parent.right; bottom: parent.bottom }
                text: ShellState.fmt(ShellState.len)
                color: Colors.label3
                font.family: Appearance.fontUI
                font.pixelSize: Appearance.fsXXS
                font.features: ({ "tnum": 1 })
            }
        }

        // Player buttons
        Row {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: 52
            spacing: 22

            Repeater {
                model: 3
                Item {
                    id: transport
                    required property int index
                    width: index === 1 ? 52 : 38
                    height: 52

                    readonly property bool util: ShellState.player !== null
                        || (transport.index === 1 && ShellState.ultimaApp !== null)
                    opacity: transport.util ? 1 : 0.3
                    Behavior on opacity { NumberAnimation { duration: Appearance.mIn } }

                    Rectangle {
                        anchors.centerIn: parent
                        visible: transport.index === 1
                        width: 48; height: 48; radius: 24
                        color: transportMa.containsMouse
                            ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.34)
                            : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.20)
                        scale: pressS.value
                        Spring { id: pressS; to: transportMa.pressed ? 0.90 : 1; epsilon: Appearance.eppScale }
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: transport.index === 0 ? Icons.prev
                            : transport.index === 1
                                ? (ShellState.player && ShellState.player.isPlaying ? Icons.pause : Icons.play)
                                : Icons.next
                        color: transportMa.containsMouse ? root.accent : Colors.label
                        font.family: Appearance.font
                        font.pixelSize: transport.index === 1 ? 24 : 19
                        Behavior on color { ColorAnimation { duration: Appearance.mQuick; easing.type: Easing.OutQuad } }
                    }

                    MouseArea {
                        id: transportMa
                        anchors.fill: parent
                        hoverEnabled: transport.util
                        cursorShape: transport.util ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (!ShellState.player) {
                                if (transport.index === 1 && ShellState.ultimaApp)
                                    ShellState.launchApp(ShellState.ultimaApp);
                                return;
                            }
                            if (transport.index === 0) ShellState.player.previous();
                            else if (transport.index === 1)
                                ShellState.player.isPlaying ? ShellState.player.pause() : ShellState.player.play();
                            else ShellState.player.next();
                        }
                    }
                }
            }
        }

        // Spectrum
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 58

            Item {
                anchors.centerIn: parent
                width: ShellState.bands * 13 - 7
                height: 58

                Repeater {
                    model: ShellState.bands
                    Rectangle {
                        required property int index
                        x: index * 13
                        width: 6
                        radius: 3
                        antialiasing: true
                        color: root.accent
                        Behavior on color { ColorAnimation { duration: Appearance.mIn; easing.type: Easing.OutCubic } }
                        height: Math.max(6, 58 * (ShellState.levels[index] || 0))
                        y: (58 - height) / 2
                    }
                }
            }
        }
    }
}
