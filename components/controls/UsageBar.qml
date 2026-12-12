import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    required property real value
    readonly property color accent: value >= 0.9 ? Colours.palette.m3error : value >= 0.7 ? Colours.palette.m3tertiary : Colours.palette.m3primary

    implicitHeight: Tokens.padding.small
    radius: height / 2
    color: Colours.palette.m3surfaceContainerHighest

    StyledRect {
        height: parent.height
        width: Number.isFinite(root.value) ? root.width * Math.min(1, Math.max(0, root.value)) : 0
        radius: height / 2
        color: root.accent

        Behavior on width {
            Anim { type: Anim.DefaultEffects }
        }
    }
}
