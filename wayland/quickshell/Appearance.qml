pragma Singleton
import Quickshell
import QtQuick

Singleton {
    id: root
    readonly property string font: "JetBrainsMono Nerd Font"

    readonly property string fontUI: Config.fontUI

    readonly property string fontClock: Qt.fontFamilies().indexOf("pokemon-font") >= 0
                                      ? "pokemon-font" : Config.fontUI

    function clockPixelSize(base) {
        if (fontClock === fontUI)
            return base;
        return Math.max(8, Math.round(base / 8) * 8);
    }

    readonly property int clockQuantum: fontClock === fontUI ? 1 : 8

    FontMetrics {
        id: clockMetrics
        font.family: root.fontClock
        font.pixelSize: 100
    }

    readonly property real clockNudgeRatio: {
        var r = clockMetrics.tightBoundingRect("0123456789:");
        var centroDigitos = r.y + r.height / 2;
        var centroCaja = (clockMetrics.descent - clockMetrics.ascent) / 2;
        return (centroCaja - centroDigitos) / 100;
    }

    function clockNudge(base) {
        if (fontClock === fontUI)
            return 0;
        return Math.round(clockPixelSize(base) * clockNudgeRatio);
    }

    readonly property int fsXXS: 12
    readonly property int fsXS: 13
    readonly property int fsS:  14
    readonly property int fsM:  15
    readonly property int fsL:  18
    readonly property int fsXL: 24
    readonly property int fsXXL: 42

    // Line height
    readonly property var _leadTable: [[10,13],[11,14],[12,15],[13,16],[15,20],[17,22],[22,26],[26,32]]
    function leading(px) {
        const t = _leadTable;
        if (px <= t[0][0])
            return Math.round(px * t[0][1] / t[0][0]);
        for (let i = 1; i < t.length; i++) {
            if (px === t[i][0])
                return t[i][1];
            if (px < t[i][0]) {
                const a = t[i - 1], b = t[i];
                return Math.round(a[1] + (b[1] - a[1]) * (px - a[0]) / (b[0] - a[0]));
            }
        }
        const ult = t[t.length - 1];
        return Math.round(px * ult[1] / ult[0]);
    }

    // Weights
    readonly property int wRegular: Font.Normal
    readonly property int wMedium:  Font.Medium
    readonly property int wSemi:    Font.DemiBold
    readonly property int wBold:    Font.Bold

    // Corner radii
    readonly property int radS: 10
    readonly property int radM: 14
    readonly property int radL: 18
    readonly property int radPill: 999

    // Concentric radii
    function radInner(radOuter, margin) {
        return Math.max(2, radOuter - margin);
    }

    // Spacing
    readonly property int gapS: 6
    readonly property int gapM: 10
    readonly property int gapL: 14
    readonly property int pad:  16

    // Motion
    readonly property int mQuick: 130
    readonly property int mIn: 210
    readonly property int mOut: 110
    readonly property int mInScale: 320
    readonly property int mOutScale: 170
    readonly property int mShape: 440
    readonly property int mOutShape: 220

    readonly property int animFast: mQuick
    readonly property int animMed:  mIn
    readonly property int animSlow: mInScale

    // Curves
    readonly property real mOvershoot: 1.3
    readonly property real mInOvershoot: 1.05
    readonly property real mScaleFrom: 0.90

    readonly property int mTick: 500

    readonly property int mStagger: 110

    // Springs
    readonly property real sprTight: 5.2
    readonly property real dmpTight: 0.58

    readonly property real sprPanel: 4.0
    readonly property real dmpPanel: 0.42

    readonly property real sprLoose: 3.1
    readonly property real dmpLoose: 0.34

    readonly property real sprSquash: 6.5

    readonly property real eppPx: 0.25
    readonly property real eppScale: 0.001

    readonly property int mTravel: 34

    // Fill {0} {1} {2} placeholders
    function fmt(s, a0, a1, a2) {
        var out = s;
        if (a0 !== undefined) out = out.split("{0}").join(a0);
        if (a1 !== undefined) out = out.split("{1}").join(a1);
        if (a2 !== undefined) out = out.split("{2}").join(a2);
        return out;
    }
}
