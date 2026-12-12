pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property ScreenState screenState
    property bool cardOpen: false
    readonly property bool available: visible && screenState.dashboard && screenState.dashboardTab === 0
        && DualSense.connected && !DualSense.poweringOff && !button.pressed
    onAvailableChanged: if (!available) cardOpen = false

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
        id: controller

        property real progress: 0

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.large
        transformOrigin: Item.Bottom
        scale: root.expansion
        opacity: root.expansion
        visible: root.expansion > 0
        icon: "sports_esports"
        iconScale: hold.running ? 0.85 : button.containsMouse ? 1.15 : 1
        animateValue: !hold.running
        value: DualSense.poweringOff ? 1 : hold.running ? progress : DualSense.percentage
        fgColour: DualSense.charging ? Colours.palette.m3success : DualSense.lowBattery ? Colours.palette.m3error : Colours.palette.m3primary

        StateLayer {
            id: button

            radius: width / 2
            containmentMask: QtObject {
                function contains(point: point): bool {
                    const r = button.width / 2;
                    return (point.x - r) ** 2 + (point.y - r) ** 2 <= r * r;
                }
            }
            color: controller.fgColour
            acceptedButtons: Qt.LeftButton
            disabled: !DualSense.connected || DualSense.poweringOff
            onPressed: hold.restart()
            onReleased: hold.stop()
            onCanceled: hold.stop()
            onExited: hold.stop()
            onVisibleChanged: if (!visible) hold.stop()
            onDisabledChanged: if (disabled) hold.stop()
        }

        NumberAnimation {
            id: hold

            target: controller
            property: "progress"
            from: 0
            to: 1
            duration: 700
            onFinished: {
                if (button.pressed && button.containsMouse && button.visible)
                    DualSense.powerOff();
            }
        }
    }

    Timer {
        interval: 350
        running: root.available && button.containsMouse && !root.cardOpen
        onTriggered: root.cardOpen = true
    }

    Timer {
        interval: 300
        running: root.cardOpen && !button.containsMouse && !bridge.hovered && !card.engaged
        onTriggered: root.cardOpen = false
    }

    Item {
        visible: root.cardOpen
        x: card.x + card.width
        width: controller.x + controller.width / 2 - x
        y: controller.y
        height: controller.height
        HoverHandler { id: bridge }
    }

    DualSenseCard {
        id: card

        anchors.right: parent.left
        anchors.rightMargin: Tokens.spacing.medium
        anchors.bottom: parent.bottom
        screenState: root.screenState
        opened: root.cardOpen
        chargeColour: controller.fgColour
        onDismiss: root.cardOpen = false
    }

    component Resource: CircularProgress {
        id: res

        required property string icon
        property real iconScale: 1
        property bool animateValue: true

        implicitSize: Math.max(0, root.step - Tokens.spacing.medium)
        strokeWidth: Tokens.sizes.dashboard.resourceProgressThickness

        Behavior on clampedVal {
            enabled: res.animateValue
            Anim {}
        }

        MaterialIcon {
            anchors.centerIn: parent
            scale: res.iconScale
            Behavior on scale {
                Anim { type: Anim.FastSpatial }
            }

            text: res.icon
            font: Tokens.font.icon.large
            color: res.fgColour
        }
    }
}
