pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property var loc: Qt.locale("en_GB")

    // Notch
    property string panel: ""     // "" | "control" | "system" | "launcher" | "power" | "overview" | "calendar" | "lights"
    readonly property bool open: panel !== ""

    function togglePanel(name) {
        if (name === "launcher") { root.openLauncher("apps"); return; }
        root.panel = (root.panel === name) ? "" : name;
    }
    function closePanel() { root.panel = ""; }

    onPanelChanged: {
        if (root.panel !== "") {
            if (root.activity === "toast") {
                activityTimer.stop();
            } else if (root.activity !== "") {
                root.activity = "";
                activityTimer.stop();
            }
        } else {
            if (root.activity !== "")
                activityTimer.restart();
        }
    }
    property bool hovered: false
    property string activity: ""             // "" | "volume" | "brightness" | "track"
    property bool armed: false

    Timer { interval: 1500; running: true; onTriggered: root.armed = true }
    Timer { id: activityTimer; onTriggered: root.activity = "" }

    function flash(kind, ms) {
        if (root.panel !== "" && kind !== "toast")
            return;
        root.activity = kind;
        activityTimer.interval = (ms !== undefined && ms > 0) ? ms
            : (kind === "track" || kind === "notif") ? 4200
            : kind === "toast" ? 1600
            : kind === "ws" ? 1100
            : 1800;
        if (root.panel === "")
            activityTimer.restart();
    }

    readonly property bool mediaLive: player !== null && player.isPlaying && root.mediaDrives

    readonly property string mode: panel !== "" ? panel
        : activity === "notif" ? "notif"
        : activity === "toast" ? "toast"
        : activity === "track" ? "track"
        : activity === "ws" ? "ws"
        : activity !== "" ? "activity"
        : hovered ? "peek"
        : mediaLive ? "media" : "idle"

    readonly property int bandH: Config.bandH

    readonly property int notchTopGap: Config.island ? Config.islandGap : 0

    readonly property int notchW: Math.min(root.notchWWanted, root.maxNotchW)
    readonly property int maxNotchW: {
        const s = root.focusedScreen;
        return (s && s.width > 0) ? Math.max(220, s.width - 96) : 100000;
    }
    readonly property int notchWWanted: mode === "launcher" ? 660
        : mode === "overview" ? ovW
        : mode === "control" ? (root.notifCount > 0 ? 1080 : 760)
        : mode === "system" ? 920
        : mode === "power" ? 430
        : mode === "calendar" ? 350
        : mode === "lights" ? 330
        : mode === "settings" ? 720
        : mode === "notif" ? 430
        : mode === "toast" ? 330
        : mode === "ws" ? 220
        : mode === "track" ? 400
        : mode === "peek" ? 380
        : mode === "activity" ? 330
        : mode === "media" ? root.mediaW : root.idleW

    readonly property int mediaW: 268

    readonly property int restW: root.mediaLive ? root.mediaW : root.idleW

    property int launcherRows: 0
    property bool launcherCalc: false
    property bool launcherFavs: false

    readonly property int launcherChrome: 73
    readonly property int launcherRowH: root.launcherMode === "clip" ? 60 : 48
    readonly property int launcherCalcH: 62
    readonly property int launcherFavH: 70
    readonly property int launcherMaxRows: 7

    readonly property int launcherH: {
        const calc = root.launcherCalc ? root.launcherCalcH : 0;
        const favs = root.launcherFavs ? root.launcherFavH : 0;
        const rows = Math.min(root.launcherRows, root.launcherMaxRows) * root.launcherRowH;
        const vacio = (root.launcherRows === 0 && !root.launcherCalc) ? 46 : 0;
        return root.launcherChrome + calc + favs + rows + vacio;
    }

    readonly property int idleW: Config.idleW
        + (Config.showDate ? 92 : 0)
    readonly property var carasDePanel: ["launcher", "overview", "control", "system",
                                         "power", "calendar"]
    readonly property int notchGapDeCara: root.carasDePanel.indexOf(root.mode) >= 0 ? root.notchTopGap : 0

    readonly property int notchH: root.notchBaseH + root.notchGapDeCara

    readonly property int notchBaseH: mode === "launcher" ? launcherH
        : mode === "overview" ? ovH
        : mode === "control" ? 526
        : mode === "system" ? 420
        : mode === "power" ? 158
        : mode === "calendar" ? 320
        : mode === "lights" ? 158
        : mode === "settings" ? 360
        : mode === "notif" ? 66
        : mode === "toast" ? 44
        : mode === "ws" ? 44
        : mode === "track" ? 52
        : mode === "peek" ? 44
        : mode === "activity" ? 42
        : bandH

    // Overview
    readonly property var ovRange: wsRanges[focusedMon] || [1, 10]

    property var wsRanges: ({})
    Process {
        id: wsRulesProc
        command: ["hyprctl", "workspacerules", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const r = {};
                try {
                    for (const w of JSON.parse(text)) {
                        const id = parseInt(w.workspaceString);
                        if (!w.monitor || isNaN(id)) continue;
                        const cur = r[w.monitor];
                        r[w.monitor] = cur ? [Math.min(cur[0], id), Math.max(cur[1], id)] : [id, id];
                    }
                } catch (e) { return; }
                root.wsRanges = r;
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(ev) { if (ev.name === "configreloaded") wsRulesProc.running = true; }
    }
    readonly property int ovFirst: ovRange[0]
    readonly property int ovCount: ovRange[1] - ovRange[0] + 1
    readonly property int ovCols: Math.min(ovCount, 5)
    readonly property int ovRows: Math.ceil(ovCount / ovCols)

    readonly property real ovScale: 0.14
    readonly property real ovGap: 6
    readonly property real ovPad: 14
    readonly property real ovPadTop: 16
    readonly property real ovFooterH: Config.overviewHint ? 24 : 0

    readonly property var ovMon: {
        const ms = Hyprland.monitors ? Hyprland.monitors.values : [];
        for (let i = 0; i < ms.length; i++)
            if (ms[i] && ms[i].name === root.focusedMon) return ms[i].lastIpcObject;
        return Hyprland.focusedMonitor ? Hyprland.focusedMonitor.lastIpcObject : null;
    }
    readonly property bool ovRot: !!(ovMon && ovMon.transform % 2 === 1)
    readonly property real ovMonW: (ovMon && ovMon.width) ? (ovRot ? ovMon.height : ovMon.width) / (ovMon.scale || 1)
        : (root.focusedScreen ? root.focusedScreen.width : 1920)
    readonly property real ovMonH: (ovMon && ovMon.height) ? (ovRot ? ovMon.width : ovMon.height) / (ovMon.scale || 1)
        : (root.focusedScreen ? root.focusedScreen.height : 1080)
    readonly property var ovRes: (ovMon && ovMon.reserved) ? ovMon.reserved : [0, bandH, 0, 0]
    readonly property real ovCellW: (ovMonW - ovRes[0] - ovRes[2]) * ovScale
    readonly property real ovCellH: (ovMonH - ovRes[1] - ovRes[3]) * ovScale
    readonly property real ovGridW: ovCols * ovCellW + (ovCols - 1) * ovGap
    readonly property real ovGridH: ovRows * ovCellH + (ovRows - 1) * ovGap
    readonly property int ovW: Math.round(ovGridW + 2 * ovPad)
    readonly property int ovH: Math.round(ovPadTop + ovGridH + ovFooterH + ovPad)

    // Clock
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // Active window
    readonly property var activeToplevel: ToplevelManager.activeToplevel
    readonly property bool fullscreen: activeToplevel ? activeToplevel.fullscreen : false
    readonly property string appName: {
        if (!activeToplevel || !activeToplevel.appId) return "";
        const a = String(activeToplevel.appId).split(".").pop();
        return a.charAt(0).toUpperCase() + a.slice(1);
    }
    readonly property string winTitle: activeToplevel ? (activeToplevel.title || "") : ""

    // Media
    readonly property var player: {
        const ps = Mpris.players.values;
        if (!ps || ps.length === 0) return null;
        for (let i = 0; i < ps.length; i++) if (ps[i].isPlaying) return ps[i];
        for (let i = 0; i < ps.length; i++) if (ps[i].trackTitle) return ps[i];
        return ps[0];
    }

    // Players
    readonly property var browserHints: ["chrome", "chromium", "brave", "edge",
                                         "opera", "vivaldi", "firefox"]
    function isBrowser(p) {
        if (!p) return false;
        const campos = [p.dbusName, p.desktopEntry, p.identity];
        for (let i = 0; i < campos.length; i++) {
            const v = String(campos[i] || "").toLowerCase();
            if (v.length === 0) continue;
            for (let j = 0; j < root.browserHints.length; j++)
                if (v.indexOf(root.browserHints[j]) >= 0) return true;
        }
        return false;
    }

    readonly property bool mediaDrives: root.player !== null
        && (Config.browserMedia || !root.isBrowser(root.player))

    readonly property string mediaArtUrl: (player && player.trackArtUrl)
        ? String(player.trackArtUrl) : ""
    ColorQuantizer {
        id: mediaQuantizer
        source: root.mediaArtUrl
        depth: 3
        rescaleSize: 48
    }
    function mediaHsl(c) {
        const r = Number(c.r), g = Number(c.g), b = Number(c.b);
        const hi = Math.max(r, g, b), lo = Math.min(r, g, b);
        const d = hi - lo, l = (hi + lo) / 2;
        let h = 0, s = 0;
        if (d > 0.0001) {
            s = d / (1 - Math.abs(2 * l - 1));
            if (hi === r) h = ((g - b) / d) % 6;
            else if (hi === g) h = (b - r) / d + 2;
            else h = (r - g) / d + 4;
            h /= 6;
            if (h < 0) h += 1;
        }
        return { h: h, s: isFinite(s) ? s : 0, l: l };
    }
    readonly property color mediaAccent: {
        if (root.mediaArtUrl.length === 0) return Colors.accent;
        const cs = mediaQuantizer.colors;
        if (!cs || cs.length === 0) return Colors.accent;

        let best = null, bestScore = -100;
        for (let i = 0; i < cs.length; i++) {
            const hsl = root.mediaHsl(cs[i]);
            const score = hsl.s * 1.75 - Math.abs(hsl.l - 0.56) * 1.35
                - (hsl.l < 0.12 || hsl.l > 0.90 ? 1.5 : 0) + (i === 0 ? 0.04 : 0);
            if (score > bestScore) { bestScore = score; best = hsl; }
        }
        if (!best || best.s < 0.15) return Colors.accent;
        const saturation = Math.max(0.45, Math.min(0.90, best.s * 1.12));
        const lightness = Math.max(0.48, Math.min(0.67, best.l));
        return Qt.hsla(best.h, saturation, lightness, 1);
    }
    property real pos: 0
    readonly property real len: (player && player.lengthSupported) ? player.length : 0
    Timer {
        interval: 500; repeat: true; running: root.player !== null && (root.open || root.mediaLive)
        onTriggered: root.pos = (root.player && root.player.positionSupported) ? root.player.position : 0
    }
    function capitalize(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : ""; }

    function fmt(sec) {
        if (!sec || sec < 0) return "0:00";
        const m = Math.floor(sec / 60), s = Math.floor(sec % 60);
        return m + ":" + (s < 10 ? "0" + s : s);
    }
    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onTrackTitleChanged() {
            if (root.armed && root.mediaDrives && root.player && root.player.trackTitle) root.flash("track");
            root.recordarTema();
        }
        function onIsPlayingChanged() { if (root.armed && root.mediaDrives && root.player && root.player.isPlaying) root.flash("track"); }
    }

    // Last played
    property string ultimoTitulo: ""
    property string ultimoArtista: ""
    property string ultimoArte: ""
    property string ultimoAppId: ""
    readonly property bool hayUltimo: root.player === null && root.ultimoTitulo.length > 0

    FileView {
        id: ultimoFile
        path: (Quickshell.env("XDG_CACHE_HOME") || root.home + "/.local/cache") + "/quickshell/ultimo-tema.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(ultimoFile.text());
                root.ultimoTitulo = d.titulo || "";
                root.ultimoArtista = d.artista || "";
                root.ultimoArte = d.arte || "";
                root.ultimoAppId = d.app || "";
            } catch (e) {
            }
        }
    }

    function recordarTema(): void {
        const p = root.player;
        if (!p || !p.trackTitle)
            return;
        root.ultimoTitulo = p.trackTitle;
        root.ultimoArtista = p.trackArtist || "";
        root.ultimoArte = p.trackArtUrl ? String(p.trackArtUrl) : "";
        root.ultimoAppId = p.desktopEntry || "";
        ultimoFile.setText(JSON.stringify({
            titulo: root.ultimoTitulo,
            artista: root.ultimoArtista,
            arte: root.ultimoArte,
            app: root.ultimoAppId
        }));
    }

    onPlayerChanged: if (root.player) root.recordarTema()

    readonly property var ultimaApp: {
        if (!root.ultimoAppId.length)
            return null;
        const pela = s => String(s || "").toLowerCase().replace(/\.desktop$/, "");
        const id = pela(root.ultimoAppId);
        const vs = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        for (let i = 0; i < vs.length; i++)
            if (pela(vs[i].id) === id)
                return vs[i];
        return null;
    }

    // Audio
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property int vol: (sink && sink.audio) ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

    property var _sinkVisto: null
    Timer { id: sinkGracia; interval: 500 }

    onSinkChanged: {
        root._sinkVisto = root.sink;
        sinkGracia.restart();
    }

    function _audioEsTuyo() {
        if (root.sink !== root._sinkVisto) {
            root._sinkVisto = root.sink;
            sinkGracia.restart();
            return false;
        }
        return !sinkGracia.running;
    }

    onVolChanged: if (armed && _audioEsTuyo()) flash("volume")
    onMutedChanged: if (armed && _audioEsTuyo()) flash("volume")

    function setVolume(pct) {
        if (!sink || !sink.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1.4, pct / 100));
    }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }

    readonly property int activeWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    // Focused monitor
    property string focusedMon: ""

    readonly property var focusedScreen: {
        const ss = Quickshell.screens;
        for (let i = 0; i < ss.length; i++)
            if (ss[i].name === root.focusedMon) return ss[i];
        return ss.length > 0 ? ss[0] : null;
    }

    // Wallpapers
    property var monWalls: ({})
    property var _walls: ({})
    readonly property string ovWall: monWalls[focusedMon] || Colors.wallpaper
    function refreshWalls() { wallProc.running = true; }
    Process {
        id: wallProc
        command: ["hyprctl", "hyprpaper", "listactive"]
        running: true
        onStarted: root._walls = ({})
        stdout: SplitParser {
            onRead: function (line) {
                const i = line.indexOf(": ");
                if (i > 0) root._walls[line.slice(0, i).trim()] = "file://" + line.slice(i + 2).trim();
            }
        }
        onExited: root.monWalls = root._walls
    }

    Process {
        id: monSeed
        command: ["sh", "-c", "hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'"]
        stdout: SplitParser {
            onRead: function (line) {
                const n = String(line).trim();
                if (n !== "") root.focusedMon = n;
            }
        }
    }
    function reseedMonitor(): void { monSeed.running = false; monSeed.running = true; }
    Component.onCompleted: root.reseedMonitor()

    Timer {
        id: wallHotplug
        interval: 700
        onTriggered: Quickshell.execDetached([root.home + "/Documents/scripts/wayland/wallpaper.sh"])
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            const n = String(ev.name);
            if (n === "focusedmon" || n === "focusedmonv2") {
                const m = String(ev.data).split(",")[0].trim();
                if (m !== "") root.focusedMon = m;
            } else if (n.indexOf("monitor") === 0) {
                root.reseedMonitor();
                wallHotplug.restart();
            }
        }
    }

    // Cava
    readonly property int bands: 8

    readonly property int cavaSube: 32
    readonly property int cavaBaja: 110

    property var cavaTarget: new Array(bands).fill(0)

    readonly property int cavaRango: 2500
    readonly property real cavaRangoMin: 0.25
    property var cavaHi: new Array(bands).fill(0.5)
    property var cavaLo: new Array(bands).fill(0.3)
    property real cavaUltima: 0
    property var levels: new Array(bands).fill(0)
    property bool cavaQuieto: true

    FrameAnimation {
        running: cavaProc.running || !root.cavaQuieto
        onTriggered: {
            const dt = smoothFrameTime * 1000;
            const aSube = 1 - Math.exp(-dt / root.cavaSube);
            const aBaja = 1 - Math.exp(-dt / root.cavaBaja);
            const out = new Array(root.bands);
            let quieto = true;
            for (let i = 0; i < root.bands; i++) {
                const falta = root.cavaTarget[i] - root.levels[i];
                if (Math.abs(falta) > 0.001) {
                    out[i] = root.levels[i] + falta * (falta > 0 ? aSube : aBaja);
                    quieto = false;
                } else {
                    out[i] = root.cavaTarget[i];
                }
            }
            root.levels = out;
            root.cavaQuieto = quieto;
        }
    }

    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.mediaLive
        onTriggered: cavaProc.running = true
    }
    onMediaLiveChanged: if (!root.mediaLive) cavaProc.running = false

    Process {
        id: cavaProc
        command: ["cava", "-p", root.home + "/.config/quickshell/scripts/cava.conf"]
        stdout: SplitParser {
            onRead: function (line) {
                const parts = line.split(";");
                const now = Date.now();
                const dt = root.cavaUltima ? Math.min(100, now - root.cavaUltima) : 16.7;
                root.cavaUltima = now;
                const olvido = 1 - Math.exp(-dt / root.cavaRango);
                const hi = root.cavaHi.slice();
                const lo = root.cavaLo.slice();
                const out = new Array(root.bands);
                for (let i = 0; i < root.bands; i++) {
                    const v = Math.max(0, Math.min(1, (+parts[i] || 0) / 1000));
                    hi[i] = v > hi[i] ? v : hi[i] + (v - hi[i]) * olvido;
                    lo[i] = v < lo[i] ? v : lo[i] + (v - lo[i]) * olvido;
                    const span = Math.max(hi[i] - lo[i], root.cavaRangoMin);
                    const base = Math.min(lo[i], Math.max(0, hi[i] - span));
                    out[i] = Math.max(0, Math.min(1, (v - base) / span));
                }
                root.cavaHi = hi;
                root.cavaLo = lo;
                root.cavaTarget = out;
                root.cavaQuieto = false;
            }
        }
        onRunningChanged: if (!running) {
            root.cavaTarget = new Array(root.bands).fill(0);
            root.cavaUltima = 0;
        }
    }

    // Brightness
    property int bright: -1
    Process {
        id: brightProc
        stdout: SplitParser {
            onRead: function (line) {
                const v = parseInt(line.trim());
                if (!isNaN(v)) { root.bright = v; root.flash("brightness"); }
            }
        }
    }
    function stepBrightness(dir) {
        brightProc.command = ["bash", "-c",
            "brightnessctl -c backlight -m set 5%" + (dir === "down" ? "-" : "+") +
            " >/dev/null 2>&1; brightnessctl -c backlight -m 2>/dev/null | awk -F, '{gsub(\"%\",\"\",$4); print $4}'"];
        brightProc.running = false;
        brightProc.running = true;
    }
    function setBrightness(pct) {
        if (root.bright < 0) return;
        const v = Math.max(0, Math.min(100, Math.round(pct)));
        Quickshell.execDetached(["brightnessctl", "-c", "backlight", "-q", "set", v + "%"]);
        root.bright = v;
    }

    // System
    property int cpu: 0
    property int mem: 0
    property int batt: -1
    property int disk: 0
    property bool ac: false
    property real memUsedKib: 0
    property real memTotalKib: 0
    property real diskUsedBytes: 0
    property real diskTotalBytes: 0
    property real cpuTemp: -1
    property real cpuLoad: 0
    property int uptimeSeconds: 0
    property int cpuThreads: 1

    property var cpuHistory: []
    property var memHistory: []
    property var tempHistory: []
    function appendMetric(history, value) {
        const next = history.slice(Math.max(0, history.length - 59));
        next.push(isFinite(value) ? value : 0);
        return next;
    }
    Process {
        id: sysstatsProc
        command: [root.home + "/.config/quickshell/scripts/sysstats.sh"]
        running: true
        onExited: function (exitCode, exitStatus) {
            console.warn(Appearance.fmt("sysstats.sh exited (code={0}, status={1}); restarting in 2 s", exitCode, exitStatus));
            sysstatsRestart.restart();
        }
        stdout: SplitParser {
            onRead: function (line) {
                const p = line.trim().split(/\s+/);
                if (p.length < 8) return;
                root.cpu = parseInt(p[0]); root.mem = parseInt(p[1]);
                root.batt = parseInt(p[2]); root.ac = p[3] === "1";
                if (p.length >= 9) root.disk = parseInt(p[8]);
                if (p.length >= 17) {
                    root.memUsedKib = parseFloat(p[9]);
                    root.memTotalKib = parseFloat(p[10]);
                    root.diskUsedBytes = parseFloat(p[11]);
                    root.diskTotalBytes = parseFloat(p[12]);
                    const milliC = parseFloat(p[13]);
                    root.cpuTemp = milliC >= 0 ? milliC / 1000 : -1;
                    root.cpuLoad = parseFloat(p[14]);
                    root.uptimeSeconds = parseInt(p[15]);
                    root.cpuThreads = Math.max(1, parseInt(p[16]));
                }
                root.cpuHistory = root.appendMetric(root.cpuHistory, root.cpu);
                root.memHistory = root.appendMetric(root.memHistory, root.mem);
                if (root.cpuTemp >= 0)
                    root.tempHistory = root.appendMetric(root.tempHistory, root.cpuTemp);
                if (root.bright < 0) root.bright = parseInt(p[4]);
            }
        }
    }

    Timer {
        id: sysstatsRestart
        interval: 2000
        repeat: false
        onTriggered: if (!sysstatsProc.running) sysstatsProc.running = true;
    }
    onAcChanged: if (root.armed) root.flash("charge")

    readonly property string battIcon: ac ? "󰂄"
        : batt < 0 ? "󰂑"
        : batt >= 90 ? "󰁹" : batt >= 70 ? "󰂂" : batt >= 50 ? "󰁿"
        : batt >= 30 ? "󰁼" : batt >= 15 ? "󰁻" : "󰁺"

    readonly property var batteryDevice: {
        const ds = UPower.devices ? UPower.devices.values : [];
        for (let i = 0; i < ds.length; i++)
            if (ds[i] && ds[i].isLaptopBattery && ds[i].isPresent) return ds[i];
        const display = UPower.displayDevice;
        return (display && display.isPresent) ? display : null;
    }
    readonly property var headsetDevice: {
        const ds = UPower.devices ? UPower.devices.values : [];
        for (let i = 0; i < ds.length; i++)
            if (ds[i] && String(ds[i].nativePath).indexOf("blackctl") >= 0) return ds[i];
        return null;
    }
    readonly property int headsetPercent: headsetDevice ? Math.round(headsetDevice.percentage * 100) : -1
    readonly property bool headsetCharging: headsetDevice !== null
        && headsetDevice.state === UPowerDeviceState.Charging
    readonly property real battHealth: batteryDevice && batteryDevice.ready
        && batteryDevice.healthSupported ? batteryDevice.healthPercentage : -1
    readonly property real battFullWh: batteryDevice && batteryDevice.ready
        ? batteryDevice.energyCapacity : -1
    readonly property real battDesignWh: battHealth > 0 && battFullWh > 0
        ? battFullWh / (battHealth / 100) : -1
    readonly property real battRateW: batteryDevice && batteryDevice.ready
        ? Math.abs(batteryDevice.changeRate) : -1
    readonly property real battEstimateSeconds: {
        if (!batteryDevice || !batteryDevice.ready) return -1;
        const seconds = root.ac ? batteryDevice.timeToFull : batteryDevice.timeToEmpty;
        return seconds > 0 ? seconds : -1;
    }
    property int battCycles: -1

    function fmtBatteryTime(seconds) {
        if (!isFinite(seconds) || seconds <= 0) return "";
        const mins = Math.max(1, Math.round(seconds / 60));
        const h = Math.floor(mins / 60), m = mins % 60;
        if (h <= 0) return Appearance.fmt("{0} min", m);
        return m > 0 ? Appearance.fmt("{0} h {1} min", h, m) : Appearance.fmt("{0} h", h);
    }
    function fmtWh(value) { return value > 0 ? Appearance.fmt("{0} Wh", value.toFixed(1)) : ""; }
    readonly property string battEstimateText: {
        if (root.batt < 0) return "no battery";
        if (root.ac && root.batt >= 99 && root.battEstimateSeconds < 0) return "full";
        const time = root.fmtBatteryTime(root.battEstimateSeconds);
        if (time.length === 0) return "calculating…";
        return root.ac ? Appearance.fmt("{0} to full", time) : Appearance.fmt("{0} left", time);
    }

    Process {
        id: battCyclesProc
        stdout: SplitParser {
            onRead: function (line) {
                const cycles = parseInt(line.trim());
                if (!isNaN(cycles) && cycles >= 0) root.battCycles = cycles;
            }
        }
    }
    function refreshBatteryCycles() {
        if (!root.batteryDevice || battCyclesProc.running) return;
        const nativeName = String(root.batteryDevice.nativePath || "");
        if (!/^[A-Za-z0-9._-]+$/.test(nativeName)) return;
        battCyclesProc.command = ["cat", "/sys/class/power_supply/" + nativeName + "/cycle_count"];
        battCyclesProc.running = true;
    }
    onBatteryDeviceChanged: root.refreshBatteryCycles()
    Timer {
        interval: 3600000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refreshBatteryCycles()
    }

    // Screen capture
    property int castCount: 0
    property bool casting: false
    Timer { id: castArm; interval: 1500; onTriggered: root.casting = root.castCount > 0 }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (String(ev.name) !== "screencast") return;
            const p = String(ev.data).split(",");
            if (p.length < 2) return;
            if (p[1] !== "monitor" && p[1] !== "region") return;
            root.castCount = Math.max(0, root.castCount + (p[0] === "1" ? 1 : -1));
            if (root.castCount > 0) {
                castArm.restart();
            } else {
                castArm.stop();
                root.casting = false;
            }
        }
    }

    // Bubble
    readonly property string bubbleKind: timerTotal > 0 ? "timer" : (busy ? "busy" : "")
    readonly property bool bubbleOn: bubbleKind !== ""
    readonly property real bubbleProgress: (bubbleKind === "timer" && timerTotal > 0)
        ? Math.max(0, Math.min(1, timerLeft / timerTotal)) : -1
    readonly property string bubbleIcon: bubbleKind === "timer"
        ? (timerDone ? Icons.alarm : (timerRunning ? Icons.timer : Icons.pause))
        : Icons.sync
    readonly property string bubbleLabel: bubbleKind === "timer"
        ? (timerDone ? "Time's up" : timerClock(timerLeft))
        : "Syncing"
    readonly property bool bubbleAlert: timerDone

    readonly property bool busy: false

    // Timer
    property int timerTotal: 0
    property int timerLeft: 0
    property bool timerRunning: false
    property bool timerDone: false

    Timer {
        interval: 1000
        repeat: true
        running: root.timerRunning
        onTriggered: {
            root.timerLeft = Math.max(0, root.timerLeft - 1);
            if (root.timerLeft > 0) return;
            root.timerRunning = false;
            root.timerDone = true;
            Quickshell.execDetached(["notify-send", "-u", "critical",
                                     "-a", "Timer",
                                     "Timer",
                                     Appearance.fmt("{0} elapsed", root.timerSpoken(root.timerTotal))]);
        }
    }

    function timerStart(seconds) {
        if (seconds <= 0) return;
        root.timerTotal = seconds;
        root.timerLeft = seconds;
        root.timerDone = false;
        root.timerRunning = true;
    }
    function timerToggle() {
        if (root.timerDone) { root.timerClear(); return; }
        if (root.timerTotal <= 0) return;
        root.timerRunning = !root.timerRunning;
    }
    function timerClear() {
        root.timerRunning = false;
        root.timerTotal = 0;
        root.timerLeft = 0;
        root.timerDone = false;
    }

    function timerClock(sec) {
        const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), x = sec % 60;
        const two = n => (n < 10 ? "0" + n : String(n));
        return h > 0 ? (h + ":" + two(m) + ":" + two(x)) : (m + ":" + two(x));
    }
    function timerSpoken(sec) {
        const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), x = sec % 60;
        const parts = [];
        if (h > 0) parts.push(Appearance.fmt("{0} h", h));
        if (m > 0) parts.push(Appearance.fmt("{0} min", m));
        if (x > 0 && h === 0) parts.push(Appearance.fmt("{0} s", x));
        return parts.join(" ");
    }

    function parseDuration(text) {
        const t = String(text || "").trim().toLowerCase().replace(/\s+/g, "");
        if (t.length === 0) return -1;
        const hm = t.match(/^(\d+)h(\d{1,2})$/);
        if (hm) return parseInt(hm[1]) * 3600 + parseInt(hm[2]) * 60;
        const m = t.match(/^(?:(\d+)(?:horas?|hours?|hrs?|h))?(?:(\d+)(?:minutos?|minutes?|mins?|m))?(?:(\d+)(?:segundos?|seconds?|segs?|secs?|s))?$/);
        if (!m || (!m[1] && !m[2] && !m[3])) return -1;
        const sec = parseInt(m[1] || 0) * 3600 + parseInt(m[2] || 0) * 60 + parseInt(m[3] || 0);
        return (sec > 0 && sec <= 86400) ? sec : -1;
    }

    // Notifications
    property bool dnd: false
    property var lastNotif: null
    property int notifBurst: 0

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true

        onNotification: function (n) {
            n.tracked = true;
            root.notifBurst = root.activity === "notif" ? root.notifBurst + 1 : 1;
            root.lastNotif = n;
            Qt.callLater(root.trimNotifs);
            if (!root.dnd) root.flash("notif", root.notifFlashMs(n));
        }
    }

    Connections {
        target: root.lastNotif
        ignoreUnknownSignals: true
        function onClosed(reason) {
            root.lastNotif = null;
            if (root.activity === "notif") {
                root.activity = "";
                activityTimer.stop();
            }
        }
    }

    readonly property var notifications: {
        const vs = notifServer.trackedNotifications ? notifServer.trackedNotifications.values : [];
        return vs.slice().reverse();
    }
    readonly property int notifCount: notifications.length

    readonly property int notifMax: 50

    function trimNotifs() {
        if (!notifServer.trackedNotifications) return;
        const vs = notifServer.trackedNotifications.values;
        const sobran = vs.length - root.notifMax;
        if (sobran <= 0) return;
        const viejas = vs.slice(0, sobran);
        for (let i = 0; i < viejas.length; i++)
            if (viejas[i] !== root.lastNotif) viejas[i].expire();
    }

    function notifFlashMs(n) {
        const crit = !!n && n.urgency === NotificationUrgency.Critical;
        const suelo = crit ? 10000 : 1500;
        const techo = crit ? 12000 : 15000;
        const porDefecto = crit ? 11000 : 4200;
        if (!n) return porDefecto;
        const t = Number(n.expireTimeout);
        if (!isFinite(t) || t < 0) return porDefecto;
        if (t === 0) return techo;
        return Math.max(suelo, Math.min(techo, Math.round(t)));
    }

    function dismissNotif(n) { if (n) n.dismiss(); }
    function clearNotifs() {
        const vs = notifServer.trackedNotifications ? notifServer.trackedNotifications.values.slice() : [];
        for (let i = 0; i < vs.length; i++) vs[i].dismiss();
    }

    readonly property string notifIcon: dnd ? (notifCount > 0 ? "󰂠" : "󰪓")
        : (notifCount > 0 ? "󱅫" : "󰂜")

    // Keyboard layout
    property string kbLayout: ""
    Process {
        id: kbProc
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const ks = JSON.parse(this.text).keyboards;
                    const k = ks.find(k => k.main) || ks[0];
                    const codes = String(k.layout).split(",");
                    root.kbLayout = (codes[k.active_layout_index] || codes[0]).toUpperCase();
                } catch (e) {}
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (String(ev.name) === "activelayout") kbProc.running = true;
        }
    }

    // Applications
    readonly property var allApps: {
        const out = [];
        const vs = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        for (let i = 0; i < vs.length; i++) if (!vs[i].noDisplay) out.push(vs[i]);
        out.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
        return out;
    }

    function scoreApp(app, q) {
        const name = (app.name || "").toLowerCase();
        if (name === q) return 1000;
        if (name.startsWith(q)) return 900 - name.length * 0.1;
        const words = name.split(/[\s\-_.]+/);
        for (let i = 0; i < words.length; i++)
            if (words[i].startsWith(q)) return 800 - name.length * 0.1;
        const idx = name.indexOf(q);
        if (idx >= 0) return 700 - idx - name.length * 0.1;
        if ((app.genericName || "").toLowerCase().indexOf(q) >= 0) return 500;
        if ((app.comment || "").toLowerCase().indexOf(q) >= 0) return 400;
        let kw = "";
        try { kw = (app.keywords || []).join(" ").toLowerCase(); } catch (e) {}
        if (kw.indexOf(q) >= 0) return 300;
        let ti = 0;
        for (let i = 0; i < q.length; i++) {
            ti = name.indexOf(q[i], ti);
            if (ti < 0) return -1;
            ti++;
        }
        return 200 - name.length * 0.1;
    }

    function searchApps(query) {
        const q = (query || "").trim().toLowerCase();
        if (q.length === 0) {
            const apps = root.allApps.slice();
            if (Config.learnLauncher) apps.sort((a, b) => root.launchScore(b.id)
                - root.launchScore(a.id) || (a.name || "").localeCompare(b.name || ""));
            return apps;
        }
        const hits = [];
        for (let i = 0; i < root.allApps.length; i++) {
            const s = root.scoreApp(root.allApps[i], q);
            if (s > 0) hits.push({ app: root.allApps[i], score: s });
        }
        hits.sort((a, b) => Math.floor(b.score / 100) - Math.floor(a.score / 100)
            || (Config.learnLauncher ? root.launchScore(b.app.id) - root.launchScore(a.app.id) : 0)
            || b.score - a.score || (a.app.name || "").localeCompare(b.app.name || ""));
        return hits.map(h => h.app);
    }

    // Launcher modes
    property string launcherMode: "apps"     // "apps" | "clip" | "cmd" | "win"

    readonly property var launcherModes: [
        { key: "clip", prefix: "#", icon: Icons.clipboard, name: "Clipboard",
          hint: "Search the clipboard…" },
        { key: "cmd",  prefix: ">", icon: Icons.bolt,      name: "Actions",
          hint: "Search system actions…" },
        { key: "win",  prefix: "@", icon: Icons.windows,   name: "Windows",
          hint: "Search open windows…" }
    ]

    readonly property var launcherAppsMode: ({ key: "apps", prefix: "", icon: "󰍉",
        name: "Apps", hint: "Search applications…" })

    function launcherModeOf(ch) {
        for (let i = 0; i < root.launcherModes.length; i++)
            if (root.launcherModes[i].prefix === ch) return root.launcherModes[i].key;
        return "";
    }

    function launcherModeInfo(key) {
        for (let i = 0; i < root.launcherModes.length; i++)
            if (root.launcherModes[i].key === key) return root.launcherModes[i];
        return root.launcherAppsMode;
    }

    function openLauncher(m) {
        const mode = m || "apps";
        if (root.panel === "launcher" && root.launcherMode === mode) { root.closePanel(); return; }
        root.launcherMode = mode;
        root.launcherPreload(mode);
        if (mode === "clip") root.clipRefresh();
        if (mode === "win") root.winRefresh();
        root.panel = "launcher";
    }

    function launcherPreload(mode) {
        root.launcherCalc = false;
        root.launcherFavs = mode === "apps" && root.favApps.length > 0;
        root.launcherRows = mode === "apps" ? root.allApps.length
            : mode === "cmd" ? root.sysActions.length
            : mode === "win" ? root.winItems.length
            : root.clipItems.length > 0 ? root.clipItems.length : root.launcherMaxRows;
    }

    // Clipboard
    readonly property string clipTool: root.home + "/.config/quickshell/scripts/cliphist-tool.sh"

    property var clipItems: []
    property bool clipLoading: false

    Process {
        id: clipListProc
        command: [root.clipTool, "list"]
        stdout: StdioCollector {
            id: clipOut
            onStreamFinished: {
                const out = [];
                const lines = String(clipOut.text).split("\n");
                for (let i = 0; i < lines.length; i++) {
                    if (lines[i].length === 0) continue;
                    const p = lines[i].split("\t");
                    if (p.length < 4) continue;
                    out.push({
                        kind: "clip",
                        id: p[0],
                        image: p[1] === "image",
                        thumb: p[2] === "-" ? "" : p[2],
                        label: p.slice(3).join("\t")
                    });
                }
                root.clipItems = out;
                root.clipLoading = false;
            }
        }
        onExited: root.clipLoading = false
    }

    function clipRefresh() {
        if (clipListProc.running) return;
        root.clipLoading = true;
        clipListProc.running = true;
    }

    function searchClip(query) {
        const q = (query || "").trim().toLowerCase();
        if (q.length === 0) return root.clipItems;
        const out = [];
        for (let i = 0; i < root.clipItems.length; i++)
            if (root.clipItems[i].label.toLowerCase().indexOf(q) >= 0) out.push(root.clipItems[i]);
        return out;
    }

    function clipShort(t) {
        const s = String(t).replace(/\s+/g, " ").trim();
        return s.length > 32 ? s.slice(0, 32) + "…" : s;
    }

    function clipCopy(item) {
        if (!item) return;
        Quickshell.execDetached([root.clipTool, "copy", String(item.id)]);
        root.closePanel();
        root.toast(item.image ? Icons.image : "󰆏",
                   item.image ? "Image copied"
                              : Appearance.fmt("Copied: {0}", root.clipShort(item.label)));
    }

    function clipDelete(item) {
        if (!item) return;
        Quickshell.execDetached([root.clipTool, "delete", String(item.id)]);
        const out = [];
        for (let i = 0; i < root.clipItems.length; i++)
            if (root.clipItems[i].id !== item.id) out.push(root.clipItems[i]);
        root.clipItems = out;
    }

    // System actions
    readonly property var sysActions: [
        { kind: "cmd", id: "clip", icon: Icons.clipboard, name: "Clipboard",
          desc: "Copy history",
          keys: "clipboard cliphist copiar pegar historial copy paste history" },
        { kind: "cmd", id: "overview", icon: Icons.grid, name: "Workspace map",
          desc: "View and move windows",
          keys: "overview escritorios workspaces mapa workspace map windows grid" },
        { kind: "cmd", id: "system", icon: Icons.cpu, name: "Your computer",
          desc: "Activity, temperature and disk",
          keys: "sistema monitor cpu ram memoria disco temperatura bateria rendimiento equipo system memory disk temperature battery performance machine" },
        { kind: "cmd", id: "dnd", icon: Icons.bellOff, name: "Do not disturb",
          desc: "Silence notifications",
          keys: "dnd molestar silencio notificaciones do not disturb silence notifications mute" },
        { kind: "cmd", id: "power", icon: Icons.power, name: "Shut down / log out",
          desc: "Shut down, restart, log out",
          keys: "power apagar reiniciar salir logout suspender shutdown shut down restart reboot log out sign out suspend hibernate" }
    ]

    function searchActions(query) {
        const q = (query || "").trim().toLowerCase();
        if (q.length === 0) return root.sysActions;
        const out = [];
        for (let i = 0; i < root.sysActions.length; i++) {
            const a = root.sysActions[i];
            const hay = (a.name + " " + a.desc + " " + a.keys).toLowerCase();
            if (hay.indexOf(q) >= 0) out.push(a);
        }
        return out;
    }

    function runAction(a) {
        if (!a) return;
        switch (a.id) {
        case "clip":     root.openLauncher("clip"); return;
        case "power":    root.panel = "power"; return;
        case "overview": Hyprland.refreshToplevels(); root.panel = "overview"; return;
        case "system":   root.panel = "system"; return;
        case "dnd":
            root.dnd = !root.dnd; root.closePanel();
            root.toast(Icons.bell, root.dnd ? "Do not disturb on"
                                            : "Do not disturb off");
            return;
        }
    }

    // Open windows
    property int winTick: 0
    Timer {
        id: winPoll
        interval: 90
        onTriggered: { Hyprland.refreshToplevels(); root.winTick++; }
    }
    function winRefresh() { Hyprland.refreshToplevels(); root.winTick++; }
    Connections {
        target: Hyprland
        enabled: root.panel === "launcher" && root.launcherMode === "win"
        function onRawEvent(ev) {
            const n = String(ev.name);
            if (n.indexOf("window") >= 0 || n.indexOf("title") >= 0 || n.indexOf("workspace") >= 0)
                winPoll.restart();
        }
    }

    readonly property var winItems: {
        root.winTick;
        const out = [];
        const ts = Hyprland.toplevels ? [...Hyprland.toplevels.values] : [];
        for (let i = 0; i < ts.length; i++) {
            const t = ts[i];
            if (!t || !t.workspace || t.workspace.id < 1) continue;
            const c = t.lastIpcObject;
            const cls = c ? String(c["class"] || "") : "";
            out.push({
                kind: "win",
                addr: (function () {
                    const s = String(t.address || "");
                    return s.startsWith("0x") ? s : "0x" + s;
                })(),
                ws: t.workspace.id,
                cls: cls,
                title: (t.title && t.title.length > 0) ? String(t.title) : cls,
                icon: root.iconForClass(cls),
                tl: t
            });
        }
        out.sort((a, b) => a.ws - b.ws || a.title.localeCompare(b.title));
        return out;
    }

    function iconForClass(cls) {
        if (!cls) return "";
        try {
            const e = DesktopEntries.heuristicLookup(cls);
            if (e && e.icon) return e.icon;
        } catch (err) {}
        return cls.toLowerCase();
    }

    function searchWins(query) {
        const q = (query || "").trim().toLowerCase();
        if (q.length === 0) return root.winItems;
        const out = [];
        for (let i = 0; i < root.winItems.length; i++) {
            const w = root.winItems[i];
            if ((w.title + " " + w.cls + " " + w.ws).toLowerCase().indexOf(q) >= 0) out.push(w);
        }
        return out;
    }

    property string winPending: ""
    Timer {
        id: winFocusDefer
        interval: 60
        onTriggered: {
            if (root.winPending === "") return;
            Hyprland.dispatch('hl.dsp.focus({ window = "address:' + root.winPending + '" })');
            root.winPending = "";
        }
    }
    function focusWindow(w) {
        if (!w) return;
        root.winPending = w.addr;
        root.closePanel();
        winFocusDefer.restart();
    }

    // Calculator
    readonly property var calcWords: ["sqrt", "abs", "sin", "cos", "tan", "asin", "acos", "atan",
        "log", "log2", "log10", "exp", "round", "floor", "ceil", "min", "max", "pow", "pi", "e"]

    function calcEval(q) {
        let e = (q || "").trim();
        if (e.startsWith("=")) e = e.slice(1);
        if (e.length === 0) return null;
        if (!/\d/.test(e)) return null;
        if (!/[+\-*\/^%()]/.test(e)) return null;

        if (!/^[0-9\s+\-*\/^%().,×÷a-zA-Z]+$/.test(e)) return null;
        const words = e.match(/[a-zA-Z]+/g) || [];
        for (let i = 0; i < words.length; i++)
            if (root.calcWords.indexOf(words[i].toLowerCase()) < 0) return null;

        let x = e.replace(/×/g, "*").replace(/÷/g, "/").replace(/\^/g, "**");
        x = x.replace(/(\d),(\d)/g, "$1.$2");
        x = x.replace(/\bpi\b/gi, "Math.PI").replace(/\be\b/gi, "Math.E");
        x = x.replace(/\b(sqrt|abs|sin|cos|tan|asin|acos|atan|log2|log10|log|exp|round|floor|ceil|min|max|pow)\b/gi,
                      function (m) { return "Math." + m.toLowerCase(); });
        try {
            const v = Function('"use strict"; return (' + x + ')')();
            if (typeof v !== "number" || !isFinite(v)) return null;
            return v;
        } catch (err) {
            return null;
        }
    }

    function calcFormat(v) {
        if (v === null || v === undefined) return "";
        const r = Math.round(v * 1e10) / 1e10;
        if (Number.isInteger(r) && Math.abs(r) < 1e15) return String(r);
        return String(parseFloat(r.toPrecision(12)));
    }

    function copyText(t) {
        Quickshell.clipboardText = String(t);
        root.toast("󰆏", Appearance.fmt("Copied: {0}", t));
    }

    property string toastIcon: ""
    property string toastText: ""
    function toast(icon, text) {
        root.toastIcon = icon;
        root.toastText = text;
        root.flash("toast");
    }

    function launchScore(id) {
        const r = Config.launches[id];
        return r ? r.n * Math.pow(0.5, (Date.now() - r.t) / 2592000000) : 0;
    }
    function recordLaunch(id) {
        if (!id) return;
        const next = Object.assign({}, Config.launches);
        next[id] = { n: root.launchScore(id) + 1, t: Date.now() };
        Config.launches = next;
        Config.save();
    }

    function launchApp(app) {
        if (!app) return;
        root.closePanel();
        app.execute();
        if (Config.learnLauncher) root.recordLaunch(app.id);
    }

    // Favorites
    readonly property var favApps: {
        const out = [];
        const ids = Config.favApps;
        for (let i = 0; i < ids.length; i++) {
            const a = root.appById(ids[i]);
            if (a) out.push(a);
        }
        return out;
    }

    function appById(id) {
        const vs = root.allApps;
        for (let i = 0; i < vs.length; i++) if (vs[i].id === id) return vs[i];
        return null;
    }

    function isFav(app) { return !!app && Config.favApps.indexOf(app.id) >= 0; }

    function toggleFav(app) {
        if (!app) return;
        const ids = Config.favApps.slice();
        const i = ids.indexOf(app.id);
        if (i >= 0) ids.splice(i, 1); else ids.push(app.id);
        Config.favApps = ids;
        Config.save();
    }
    function moveFav(from, to) {
        const ids = Config.favApps.slice();
        if (from < 0 || from >= ids.length) return;
        let t = Math.max(0, Math.min(ids.length, to));
        if (t > from) t -= 1;
        if (t === from) return;
        ids.splice(t, 0, ids.splice(from, 1)[0]);
        Config.favApps = ids;
        Config.save();
    }

    // Lights
    readonly property string lightsBin: root.home + "/Documents/scripts/common/lights.py"
    property var lights: ({ high: false, low: false })
    property bool lightsOk: false
    property var lightsPending: null
    readonly property bool lightsBusy: lightsProc.running

    function lightsRun(args): void {
        if (lightsProc.running) { root.lightsPending = args; return; }
        lightsProc.command = [root.lightsBin].concat(args);
        lightsProc.running = true;
    }
    function setLight(name, on): void {
        const l = Object.assign({}, root.lights); l[name] = on; root.lights = l;
        root.lightsRun([on ? "on" : "off", name]);
    }

    Process {
        id: lightsProc
        stdout: SplitParser {
            onRead: function (line) {
                try { root.lights = JSON.parse(String(line)); root.lightsOk = true; }
                catch (e) { root.lightsOk = false; }
            }
        }
        onExited: function (code) {
            if (code !== 0) root.lightsOk = false;
            if (root.lightsPending) { const a = root.lightsPending; root.lightsPending = null; root.lightsRun(a); }
        }
    }
    Connections {
        target: root
        function onPanelChanged() {
            if (root.panel === "control" || root.panel === "lights") root.lightsRun(["status"]);
        }
    }

    // Radios
    property bool wifiOn: true
    readonly property bool btOn: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false

    function setWifi(on): void {
        root.wifiOn = on;
        radioProc.command = ["rfkill", on ? "unblock" : "block", "wifi"];
        radioProc.running = true;
    }
    function setBt(on): void {
        radioProc.command = ["sh", "-c", on
            ? "rfkill unblock bluetooth && sleep 0.5 && bluetoothctl power on"
            : "bluetoothctl power off; rfkill block bluetooth"];
        radioProc.running = true;
    }
    Process {
        id: radioProc
        onExited: if (root.panel === "settings") root.btScan(true)
    }

    // Wi-Fi details
    readonly property string wifiBin: root.home + "/.config/quickshell/scripts/wifi.sh"
    property var wifiInfo: ({ state: "", ssid: "", ip: "", scanning: false, networks: [] })
    property string wifiError: ""
    readonly property bool wifiBusy: wifiAct.running

    function wifiDo(args): void {
        if (wifiAct.running) return;
        root.wifiError = "";
        wifiAct.command = [root.wifiBin].concat(args);
        wifiAct.running = true;
    }
    function wifiPoll(): void { if (!wifiStat.running) wifiStat.running = true; }

    Process {
        id: wifiStat
        command: [root.wifiBin, "status"]
        stdout: SplitParser {
            onRead: function (line) {
                try { root.wifiInfo = JSON.parse(String(line)); } catch (e) {}
            }
        }
    }
    Process {
        id: wifiAct
        property string verb: ""
        onCommandChanged: verb = command.length > 1 ? String(command[1]) : ""
        onExited: function (code) {
            if (code !== 0 && verb === "connect") root.wifiError = "Could not connect";
            root.wifiPoll();
        }
    }
    Timer {
        interval: 3000; repeat: true; triggeredOnStart: true
        running: root.panel === "settings" && root.wifiOn
        onTriggered: root.wifiPoll()
    }

    // Captive portal
    property string portalUrl: ""
    property int portalTries: 0
    function portalCheck(): void { if (!portalProc.running) portalProc.running = true; }
    function portalOpen(): void { if (root.portalUrl !== "") Quickshell.execDetached(["xdg-open", root.portalUrl]); }

    Process {
        running: Config.settings
        command: [root.wifiBin, "watch"]
        stdout: SplitParser {
            onRead: function (line) {
                const l = String(line);
                if (l.indexOf(" inet ") < 0) return;
                if (l.indexOf("Deleted") === 0) { root.portalUrl = ""; portalRecheck.stop(); return; }
                root.portalTries = 0;
                portalDelay.restart();
            }
        }
    }
    Timer { id: portalDelay; interval: 2000; onTriggered: root.portalCheck() }
    Timer { interval: 5000; running: Config.settings; onTriggered: root.portalCheck() }
    Timer { id: portalRecheck; interval: 5000; repeat: true; onTriggered: root.portalCheck() }
    Process {
        id: portalProc
        command: [root.wifiBin, "portal"]
        stdout: SplitParser {
            onRead: function (line) {
                const l = String(line);
                if (l.indexOf("portal ") === 0) {
                    const first = root.portalUrl === "";
                    root.portalUrl = l.slice(7);
                    if (first) {
                        root.portalOpen();
                        Quickshell.execDetached(["notify-send", "Wi-Fi", "This network needs you to sign in. The page is open in your browser."]);
                    }
                    portalRecheck.start();
                } else if (l === "online") {
                    root.portalUrl = "";
                    portalRecheck.stop();
                } else if (root.portalTries++ < 4) {
                    portalDelay.restart();
                }
            }
        }
    }

    // Bluetooth discovery
    function btScan(on): void {
        const a = Bluetooth.defaultAdapter;
        if (a && a.enabled && a.discovering !== on) a.discovering = on;
    }
    onBtOnChanged: root.btScan(root.panel === "settings")
    Connections {
        target: root
        function onPanelChanged() {
            const open = root.panel === "settings";
            root.btScan(open);
            if (open && root.wifiOn) root.wifiDo(["scan"]);
            if (!open) root.wifiError = "";
        }
    }

    // Wi-Fi radio state
    Process {
        running: Config.settings
        command: ["rfkill", "event"]
        stdout: SplitParser {
            onRead: function (line) {
                const m = String(line).match(/type (\d+) op (\d+) soft (\d+) hard (\d+)/);
                if (m && m[1] === "1" && m[2] !== "1") root.wifiOn = m[3] === "0" && m[4] === "0";
            }
        }
    }
}
