import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.filedialog
import qs.services
import qs.modules.dashboard.dash
import qs.modules.pomodoro

GridLayout {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    rowSpacing: Tokens.spacing.medium
    columnSpacing: Tokens.spacing.medium

    Rect {
        Layout.column: 2
        Layout.columnSpan: 3
        Layout.preferredWidth: Tokens.sizes.dashboard.userWidth
        Layout.fillHeight: true

        radius: Tokens.rounding.extraLarge

        User {
            id: user

            screenState: root.screenState
            facePicker: root.facePicker
        }
    }

    Rect {
        Layout.row: 0
        Layout.columnSpan: 2
        Layout.preferredWidth: Tokens.sizes.dashboard.weatherWidth
        Layout.preferredHeight: weather.implicitHeight

        radius: Tokens.rounding.extraLarge * 1.5

        SmallWeather {
            id: weather
        }
    }

    Item {
        id: stage

        Layout.row: 1
        Layout.column: 0
        Layout.columnSpan: 4
        Layout.fillWidth: true
        Layout.preferredHeight: calendar.implicitHeight
        clip: true

        property real reveal: resources.cardOpen ? 1 : 0
        readonly property real departure: Math.min(1, reveal / 0.55)
        readonly property real arrival: Math.max(0, (reveal - 0.46) / 0.54)

        Behavior on reveal {
            Anim { type: Anim.Standard }
        }

        HoverHandler {
            id: stageHover
            enabled: resources.cardOpen
        }

        Rect {
            id: clockTile

            width: dateTime.implicitWidth
            height: parent.height
            radius: Tokens.rounding.large
            opacity: 1 - stage.departure * stage.departure
            transform: Translate { x: -clockTile.width * stage.departure }

            enabled: stage.reveal === 0 && !resources.cardOpen

            DateTime {
                id: dateTime
            }

            StateLayer {
                radius: clockTile.radius
                color: Colours.palette.m3primary
                acceptedButtons: Qt.LeftButton
                Accessible.role: Accessible.Button
                Accessible.name: root.screenState.pomodoroOpen ? "Show calendar" : "Show Pomodoro"
                Accessible.onPressAction: root.screenState.togglePomodoro()
                onClicked: root.screenState.togglePomodoro()
            }
        }

        Item {
            id: panel

            anchors.left: clockTile.right
            anchors.leftMargin: root.columnSpacing
            anchors.right: parent.right
            height: parent.height
            enabled: stage.reveal === 0 && !resources.cardOpen
            visible: opacity > 0
            opacity: clockTile.opacity
            transform: Translate { y: stage.height * stage.departure }

            property real progress: root.screenState.pomodoroOpen ? 1 : 0
            readonly property real departure: Math.min(1, progress / 0.55)
            readonly property real arrival: Math.max(0, (progress - 0.46) / 0.54)

            Behavior on progress {
                Anim { type: Anim.Standard }
            }

            Rect {
                width: parent.width
                height: parent.height
                radius: Tokens.rounding.extraLarge
                enabled: !root.screenState.pomodoroOpen
                visible: opacity > 0
                opacity: 1 - panel.departure * panel.departure
                y: height * panel.departure

                Calendar {
                    id: calendar
                    screenState: root.screenState
                }
            }

            Loader {
                anchors.fill: parent
                active: root.screenState.pomodoroOpen || panel.arrival > 0
                enabled: root.screenState.pomodoroOpen
                opacity: panel.arrival
                scale: 0.75 + 0.25 * panel.arrival
                layer.enabled: panel.arrival > 0 && panel.arrival < 1
                layer.smooth: true
                sourceComponent: PomodoroCard {}
            }
        }

        DualSenseCard {
            id: card

            anchors.fill: parent
            screenState: root.screenState
            opened: resources.cardOpen
            chargeColour: resources.chargeColour
            visible: stage.arrival > 0
            opacity: stage.arrival
            scale: 0.61 + 0.39 * stage.arrival
            layer.enabled: stage.arrival > 0 && stage.arrival < 1
            layer.smooth: true
            onDismiss: resources.cardOpen = false
        }
    }

    Rect {
        Layout.row: 1
        Layout.column: 4
        Layout.preferredWidth: resources.implicitWidth
        Layout.fillHeight: true

        radius: Tokens.rounding.large

        Resources {
            id: resources
            cardEngaged: stageHover.hovered || card.dragging
            screenState: root.screenState
        }
    }

    Rect {
        Layout.row: 0
        Layout.column: 5
        Layout.rowSpan: 2
        Layout.preferredWidth: media.implicitWidth
        Layout.fillHeight: true

        radius: Tokens.rounding.extraLarge * 2

        Media {
            id: media
        }
    }

    component Rect: StyledRect {
        color: Colours.tPalette.m3surfaceContainer
    }
}
