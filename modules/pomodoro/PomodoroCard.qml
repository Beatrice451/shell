pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.dashboard.performance
import qs.services

StyledRect {
    id: root

    implicitWidth: 400
    implicitHeight: 300
    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer

    readonly property list<string> phases: ["focus", "shortBreak", "longBreak"]
    readonly property int phase: phases.indexOf(Pomodoro.mode)
    readonly property color accent: [Colours.palette.m3primary, Colours.palette.m3tertiary, Colours.palette.m3secondary][phase]
    readonly property color buttonForeground: [Colours.palette.m3onPrimary, Colours.palette.m3onTertiary, Colours.palette.m3onSecondary][phase]
    readonly property int gap: Math.min(Tokens.spacing.medium, Math.round(height * 0.035))

    property bool showSettings: false
    property real reveal: showSettings ? 1 : 0
    Behavior on reveal { Anim { type: Anim.DefaultEffects } }

    Item {
        anchors.fill: parent
        opacity: 1 - root.reveal
        visible: opacity > 0
        enabled: !root.showSettings
        scale: 1 - root.reveal * 0.04

        DetailTabs {
            id: tabs
            anchors.left: parent.left
            anchors.leftMargin: Tokens.padding.large
            anchors.right: settingsButton.left
            y: root.gap
            labels: ["Focus", "Short", "Long"]
            currentIndex: root.phase
            accent: root.accent
            onSelected: index => Pomodoro.select(root.phases[index])
        }

        IconButton {
            id: settingsButton
            anchors.right: parent.right
            anchors.rightMargin: Tokens.padding.medium
            anchors.verticalCenter: tabs.verticalCenter
            implicitWidth: 36
            implicitHeight: 36
            type: IconButton.Text
            isRound: true
            icon: "settings"
            Accessible.name: "Pomodoro settings"
            Accessible.role: Accessible.Button
            Accessible.onPressAction: clicked()
            onClicked: root.showSettings = true
        }

        Item {
            anchors.top: tabs.bottom
            anchors.bottom: controls.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width

            TimerRing {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height) - 2 * root.gap
                height: width
                accent: root.accent
            }
        }

        TimerControls {
            id: controls
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.gap
            accent: root.accent
            buttonForeground: root.buttonForeground
        }
    }

    PomodoroSettings {
        anchors.fill: parent
        opacity: root.reveal
        visible: opacity > 0
        enabled: root.showSettings
        scale: 0.96 + root.reveal * 0.04
        onBack: root.showSettings = false
    }
}
