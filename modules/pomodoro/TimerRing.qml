pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property color accent

    CircularProgress {
        anchors.fill: parent
        value: Pomodoro.fraction
        strokeWidth: Math.max(4, Math.round(width * 0.042))
        fgColour: root.accent
        bgColour: Qt.alpha(root.accent, 0.16)
        hasEndIndicator: false
        wavy: true
        waveFrequency: 12
        waveAmplitude: 0.48
        waveDuration: Pomodoro.mode === "focus" ? 2000 : 3600
        wavePaused: !Pomodoro.running || !root.visible

        Behavior on value {
            NumberAnimation { duration: 250 }
        }
    }

    StyledText {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.width * 0.04
        width: parent.width * 0.73
        horizontalAlignment: Text.AlignHCenter
        font: Tokens.font.clock.size(Math.round(root.width * 0.19)).weight(Font.DemiBold).build()
        fontSizeMode: Text.HorizontalFit
        minimumPointSize: 8
        color: root.accent
        text: Pomodoro.timeText
    }

    SessionIndicators {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.width * 0.16
        accent: root.accent
        width: root.width * 0.62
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
        NumberAnimation { to: 1.04; duration: 160; easing.type: Easing.OutQuad }
        NumberAnimation { to: 1; duration: 260; easing.type: Easing.InOutQuad }
    }
}
