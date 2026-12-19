pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property ScreenState screenState
    readonly property bool hovered: visible && button.containsMouse
    readonly property int seconds: Pomodoro.secondsLeft
    readonly property color accent: Pomodoro.mode === "focus" ? Colours.palette.m3primary
        : Pomodoro.mode === "shortBreak" ? Colours.palette.m3tertiary : Colours.palette.m3secondary

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: implicitWidth

    function togglePause(): void {
        if (Pomodoro.running)
            Pomodoro.pause();
        else
            Pomodoro.start();
    }

    CircularProgress {
        anchors.fill: parent
        padding: 4
        strokeWidth: 3
        spacing: 1
        value: Pomodoro.fraction
        fgColour: root.accent
        bgColour: Qt.alpha(root.accent, 0.18)
        hasEndIndicator: false

        Behavior on value { NumberAnimation { duration: 250 } }
    }

    StyledText {
        anchors.centerIn: parent
        width: parent.width - 14
        visible: Pomodoro.running
        color: root.accent
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit
        minimumPointSize: 7
        text: root.seconds < 60 ? root.seconds + "s" : String(Math.ceil(root.seconds / 60))
    }

    MaterialIcon {
        anchors.centerIn: parent
        visible: Pomodoro.active && !Pomodoro.running
        color: root.accent
        text: Pomodoro.waiting ? "play_arrow" : "pause"
        fill: 1
    }

    StateLayer {
        id: button

        color: root.accent
        radius: Tokens.rounding.full
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        Accessible.role: Accessible.Button
        Accessible.name: Pomodoro.running ? "Pause Pomodoro" : "Start Pomodoro"
        Accessible.onPressAction: root.togglePause()
        onClicked: event => {
            if (event.button === Qt.LeftButton) {
                root.togglePause();
            } else if (Config.dashboard.enabled && Config.dashboard.showDashboard) {
                root.screenState.calendarPinned = false;
                root.screenState.dashboardTab = 0;
                root.screenState.dashboard = true;
                root.screenState.pomodoroOpen = true;
            }
        }
    }

    Connections {
        target: Pomodoro
        function onFinished(phase: string): void {
            pulse.restart();
        }
    }

    SequentialAnimation on scale {
        id: pulse
        running: false
        NumberAnimation { to: 0.82; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { to: 1; duration: 320; easing.type: Easing.OutBack }
    }
}
