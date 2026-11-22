import QtQuick

Item {
    id: layer
    property bool active: false

    property int origin: 0

    visible: opacity > 0.01
    transformOrigin: Item.Center

    opacity: active ? 1 : 0
    Behavior on opacity {
        SequentialAnimation {
            PauseAnimation { duration: layer.active ? Appearance.mStagger : 0 }
            NumberAnimation {
                duration: layer.active ? Appearance.mIn : Appearance.mOut
                easing.type: layer.active ? Easing.OutCubic : Easing.InQuad
            }
        }
    }

    scale: scaleS.value
    Spring {
        id: scaleS
        to: layer.active ? 1 : Appearance.mScaleFrom
        delay: layer.active ? Appearance.mStagger : 0
        spring: Appearance.sprPanel
        damping: Appearance.dmpPanel
        epsilon: Appearance.eppScale
    }

    property real slide: slideS.value
    Spring {
        id: slideS
        to: layer.active ? 0 : layer.origin * Appearance.mTravel
        delay: layer.active ? Appearance.mStagger : 0
        spring: Appearance.sprPanel
        damping: Appearance.dmpPanel
        epsilon: Appearance.eppPx
    }
    transform: Translate { x: layer.slide }
}
