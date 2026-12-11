pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root


    // Notch
    property alias notchStyle: opts.notchStyle
    readonly property bool island: opts.notchStyle === "island"
    readonly property int islandGap: 4

    readonly property int bandH: 32
    readonly property int flare: 13
    readonly property int roundMax: 30
    readonly property int idleW: 140
    readonly property bool hoverPreview: true
    readonly property int hoverDelay: 240
    readonly property bool browserMedia: false
    readonly property bool showDate: false
    readonly property bool showBattery: false
    readonly property bool reserveSpace: true
    readonly property var wsRanges: ({ "DP-2": [1, 5], "DP-1": [6, 7], "HDMI-A-1": [8, 9] })

    // Bar
    readonly property real scrimAlpha: 0.0
    readonly property int sideMargin: 16
    readonly property bool showArch: true
    readonly property bool showWorkspaces: true
    readonly property bool stageEnabled: false
    readonly property bool showAppName: true
    readonly property bool showTray: true

    // Launcher
    property alias favApps: opts.favApps
    property alias launches: opts.launches
    readonly property bool learnLauncher: true
    readonly property bool batteryAllowIdle: true

    // Typography
    readonly property string fontUI: "Adwaita Sans"
    readonly property int clockSize: 20

    property bool loaded: false
    function save() { if (root.loaded) saver.restart(); }
    Timer { id: saver; interval: 0; onTriggered: file.writeAdapter() }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
              + "/quickshell/config.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: root.save()
        onLoaded: root.loaded = true
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) { root.loaded = true; root.save(); }
        }

        JsonAdapter {
            id: opts
            property string notchStyle: "notch"
            property list<string> favApps: []
            property var launches: ({})
        }
    }
}
