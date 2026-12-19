pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components.controls
import qs.services

Row {
    id: root

    required property color accent
    required property color buttonForeground
    spacing: Tokens.spacing.medium

    component Action: IconButton {
        required property string description
        anchors.verticalCenter: parent.verticalCenter
        isRound: true
        type: IconButton.Text
        implicitWidth: 40
        implicitHeight: 40
        Accessible.name: description
        Accessible.role: Accessible.Button
        Accessible.onPressAction: clicked()
    }

    Action {
        id: reset

        property real progress: 0

        icon: "replay"
        radiusMorph: false
        description: "Reset timer · Hold to stop cycle"
        onClicked: Pomodoro.reset()
        stateLayer.pressAndHoldInterval: 700
        stateLayer.onPressAndHold: {
            if (!ring.visible)
                return;
            Pomodoro.stop();
            pulse.restart();
        }

        onPressedChanged: {
            if (pressed) {
                delay.restart();
            } else {
                cancelHold();
            }
        }
        onHoveredChanged: if (!hovered) cancelHold()

        function cancelHold(): void {
            delay.stop();
            fill.stop();
            ring.visible = false;
        }

        Timer {
            id: delay
            interval: 100
            onTriggered: {
                ring.visible = true;
                fill.restart();
            }
        }

        CircularProgress {
            id: ring

            anchors.fill: parent
            visible: false
            strokeWidth: 3
            value: reset.progress
            fgColour: root.accent
            bgColour: Qt.alpha(root.accent, 0.15)
            hasEndIndicator: false
        }

        NumberAnimation {
            id: fill
            target: reset
            property: "progress"
            from: 0
            to: 1
            duration: reset.stateLayer.pressAndHoldInterval - delay.interval
        }

        SequentialAnimation on scale {
            id: pulse
            running: false
            NumberAnimation { to: 0.88; duration: 85; easing.type: Easing.OutQuad }
            NumberAnimation { to: 1; duration: 220; easing.type: Easing.OutBack }
        }
    }

    Action {
        icon: Pomodoro.running ? "pause" : "play_arrow"
        description: Pomodoro.running ? "Pause" : "Start"
        implicitWidth: 72
        implicitHeight: 44
        type: IconButton.Filled
        inactiveColour: root.accent
        inactiveOnColour: root.buttonForeground
        onClicked: Pomodoro.running ? Pomodoro.pause() : Pomodoro.start()
    }

    Action {
        icon: "skip_next"
        description: "Skip phase"
        onClicked: Pomodoro.skip()
    }
}
