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

    scale: active ? 1 : Appearance.mScaleFrom
    Behavior on scale {
        SequentialAnimation {
            PauseAnimation { duration: layer.active ? Appearance.mStagger : 0 }
            SpringAnimation {
                spring: Appearance.sprPanel
                damping: Appearance.dmpPanel
                epsilon: Appearance.eppScale
            }
        }
    }

    property real slide: active ? 0 : origin * Appearance.mTravel
    Behavior on slide {
        SequentialAnimation {
            PauseAnimation { duration: layer.active ? Appearance.mStagger : 0 }
            SpringAnimation {
                spring: Appearance.sprPanel
                damping: Appearance.dmpPanel
                epsilon: Appearance.eppPx
            }
        }
    }
    transform: Translate { x: layer.slide }
}
