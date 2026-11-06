import QtQuick

Canvas {
    id: root

    property var values: []
    property real floor: 0
    property real ceiling: 100
    property color lineColor: Colors.accent
    property color fillTop: Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.10)
    property color fillBottom: Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.004)
    property color gridColor: Colors.hairline
    property bool showGrid: true
    property bool showBaseline: false
    property bool showPoint: true

    property real fadeIn: 0

    property int markIndex: -1

    antialiasing: true

    onValuesChanged: requestPaint()
    onMarkIndexChanged: requestPaint()
    onShowBaselineChanged: requestPaint()
    onShowGridChanged: requestPaint()
    onShowPointChanged: requestPaint()
    onFadeInChanged: requestPaint()
    onFloorChanged: requestPaint()
    onCeilingChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onFillTopChanged: requestPaint()
    onFillBottomChanged: requestPaint()
    onGridColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()

    function trace(ctx, pts) {
        if (pts.length === 0) return;
        ctx.moveTo(pts[0].x, pts[0].y);
        if (pts.length === 1) return;
        for (let i = 1; i < pts.length - 1; i++) {
            const mx = (pts[i].x + pts[i + 1].x) / 2;
            const my = (pts[i].y + pts[i + 1].y) / 2;
            ctx.quadraticCurveTo(pts[i].x, pts[i].y, mx, my);
        }
        const last = pts[pts.length - 1];
        ctx.quadraticCurveTo(last.x, last.y, last.x, last.y);
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        if (width < 2 || height < 2) return;

        const top = 7, bottom = height - 7;
        const graphH = Math.max(1, bottom - top);

        if (root.showGrid) {
            ctx.lineWidth = 1;
            ctx.strokeStyle = root.gridColor;
            for (let i = 1; i <= 3; i++) {
                const gy = top + graphH * i / 4;
                ctx.beginPath();
                ctx.moveTo(0, Math.round(gy) + 0.5);
                ctx.lineTo(width, Math.round(gy) + 0.5);
                ctx.stroke();
            }
        }

        if (root.showBaseline) {
            ctx.lineWidth = 1;
            ctx.strokeStyle = root.gridColor;
            ctx.beginPath();
            ctx.moveTo(0, Math.round(bottom) + 0.5);
            ctx.lineTo(width, Math.round(bottom) + 0.5);
            ctx.stroke();
        }

        let raw = root.values && root.values.length ? root.values : [0];
        const vals = raw.length === 1 ? [raw[0], raw[0]] : raw;
        const span = Math.max(0.001, root.ceiling - root.floor);
        const pts = [];
        for (let i = 0; i < vals.length; i++) {
            const v = Math.max(root.floor, Math.min(root.ceiling, Number(vals[i]) || 0));
            pts.push({
                x: vals.length === 1 ? 0 : i * width / (vals.length - 1),
                y: bottom - ((v - root.floor) / span) * graphH
            });
        }

        const gradient = ctx.createLinearGradient(0, top, 0, bottom);
        gradient.addColorStop(0, root.fillTop);
        gradient.addColorStop(1, root.fillBottom);
        ctx.beginPath();
        root.trace(ctx, pts);
        ctx.lineTo(pts[pts.length - 1].x, bottom);
        ctx.lineTo(pts[0].x, bottom);
        ctx.closePath();
        ctx.fillStyle = gradient;
        ctx.fill();

        ctx.beginPath();
        root.trace(ctx, pts);
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        ctx.lineWidth = 2;
        ctx.strokeStyle = root.lineColor;
        ctx.stroke();

        function dot(x, y) {
            ctx.globalCompositeOperation = "destination-out";
            ctx.beginPath();
            ctx.arc(x, y, 6, 0, Math.PI * 2);
            ctx.fillStyle = "rgba(0,0,0,1)";
            ctx.fill();
            ctx.globalCompositeOperation = "source-over";
            ctx.beginPath();
            ctx.arc(x, y, 4, 0, Math.PI * 2);
            ctx.fillStyle = root.lineColor;
            ctx.fill();
        }

        const mi = root.markIndex;
        if (mi >= 0 && mi < pts.length) {
            const m = pts[mi];
            ctx.lineWidth = 1;
            ctx.strokeStyle = root.gridColor;
            ctx.beginPath();
            ctx.moveTo(Math.round(m.x) + 0.5, 0);
            ctx.lineTo(Math.round(m.x) + 0.5, height);
            ctx.stroke();
            dot(m.x, m.y);
        }

        if (root.showPoint) {
            const p = pts[pts.length - 1];
            dot(p.x - 4, p.y);
        }

        if (root.fadeIn > 0) {
            const edge = Math.max(1, width * root.fadeIn);
            const mask = ctx.createLinearGradient(0, 0, edge, 0);
            mask.addColorStop(0, "rgba(0,0,0,1)");
            mask.addColorStop(1, "rgba(0,0,0,0)");
            ctx.globalCompositeOperation = "destination-out";
            ctx.fillStyle = mask;
            ctx.fillRect(0, 0, edge, height);
            ctx.globalCompositeOperation = "source-over";
        }
    }
}
