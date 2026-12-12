pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    anchors.top: parent.top
    anchors.bottom: parent.bottom

    // Keep the dashboard width independent of controller presence.
    readonly property real availableHeight: Math.max(0, height - 2 * Tokens.padding.large)
    readonly property real step: (availableHeight + Tokens.spacing.medium) / (3 + expansion)
    property real expansion: DualSense.connected ? 1 : 0

    implicitWidth: Math.round((availableHeight - 2 * Tokens.spacing.medium) / 3) + 2 * Tokens.padding.large

    Behavior on expansion {
        Anim { type: Anim.DefaultEffects }
    }

    ServiceRef {
        service: Cpu
    }

    ServiceRef {
        service: Memory
    }

    ServiceRef {
        service: Storage
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Tokens.padding.large
        spacing: Tokens.spacing.medium

        Resource {
            icon: "memory"
            value: Cpu.percentage
        }

        Resource {
            icon: "memory_alt"
            value: Memory.percentage
            fgColour: Colours.palette.m3tertiary
        }

        Resource {
            icon: "hard_disk"
            value: Storage.percentage
            fgColour: Colours.palette.m3secondary
        }
    }

    Resource {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.large
        transformOrigin: Item.Bottom
        scale: root.expansion
        opacity: root.expansion
        visible: root.expansion > 0
        icon: "sports_esports"
        value: DualSense.percentage
        fgColour: DualSense.charging ? Colours.palette.m3success : DualSense.lowBattery ? Colours.palette.m3error : Colours.palette.m3primary

        HoverHandler {
            id: hover
            enabled: DualSense.connected
        }

        ToolTip.visible: hover.hovered && DualSense.connected
        ToolTip.text: "DualSense · " + Strings.percentOne(DualSense.percentage)
    }

    component Resource: CircularProgress {
        id: res

        required property string icon

        implicitSize: Math.max(0, root.step - Tokens.spacing.medium)
        strokeWidth: Tokens.sizes.dashboard.resourceProgressThickness

        Behavior on clampedVal {
            Anim {}
        }

        MaterialIcon {
            anchors.centerIn: parent
            text: res.icon
            font: Tokens.font.icon.large
            color: res.fgColour
        }
    }
}
