pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    signal back()

    readonly property int minutes: Math.floor(Pomodoro.focusSeconds / 60)
    readonly property string focusTime: Math.floor(minutes / 60) + "h " + minutes % 60 + "m"

    // Fit both switch columns to the longest label using the same font.
    TextMetrics {
        id: optionMetrics
        font: Tokens.font.body.small
        text: "Auto-start breaks"
        readonly property real available: Math.floor((options.width - options.columnSpacing) / 2)
            - focusOption.switchWidth - focusOption.spacing
        readonly property int pointSize: Math.max(9, Math.floor(font.pointSize * Math.min(1, available / advanceWidth)))
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        spacing: Tokens.spacing.small

        RowLayout {
            spacing: Tokens.spacing.small

            IconButton {
                icon: "arrow_back"
                type: IconButton.Text
                isRound: true
                implicitWidth: 34
                implicitHeight: 34
                Accessible.name: "Back to timer"
                Accessible.role: Accessible.Button
                Accessible.onPressAction: clicked()
                onClicked: root.back()
            }

            StyledText {
                text: "Settings"
                font: Tokens.font.body.medium
            }
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 42
            radius: Tokens.rounding.medium
            color: Qt.alpha(Colours.palette.m3primary, 0.1)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Tokens.padding.medium
                anchors.rightMargin: Tokens.padding.medium
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: "Today"
                    color: Colours.palette.m3primary
                }

                MaterialIcon {
                    text: "timer"
                    color: Colours.palette.m3primary
                }
                StyledText { text: root.focusTime }
                MaterialIcon {
                    Layout.leftMargin: Tokens.spacing.medium
                    text: "task_alt"
                    color: Colours.palette.m3primary
                }
                StyledText {
                    text: Pomodoro.sessionsToday + (Pomodoro.sessionsToday === 1 ? " session" : " sessions")
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: Tokens.spacing.large
            rowSpacing: 0

            Counter { label: "Focus"; key: "focus" }
            Counter { label: "Short"; key: "shortBreak" }
            Counter { label: "Long"; key: "longBreak" }
            Counter { label: "Sessions"; key: "sessions" }
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Colours.palette.m3outlineVariant
        }

        GridLayout {
            id: options

            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: Tokens.spacing.large
            rowSpacing: Tokens.spacing.extraSmall

            Option { id: focusOption; label: "Auto-start focus"; key: "autoFocus" }
            Option { label: "Auto-start breaks"; key: "autoBreak" }
            Option { label: "Auto DND"; key: "autoDnd" }
            Option { label: "Sound"; key: "sound" }
        }
    }

    component Counter: RowLayout {
        id: field

        required property string label
        required property string key
        readonly property int value: Pomodoro.settings[key]
        readonly property bool sessions: key === "sessions"

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            fontSizeMode: Text.HorizontalFit
            minimumPointSize: 9
            text: field.label
        }

        Step { counter: field; delta: -1 }
        StyledText {
            Layout.preferredWidth: 48
            horizontalAlignment: Text.AlignHCenter
            color: Colours.palette.m3primary
            text: field.value + (field.sessions ? "" : "m")
        }
        Step { counter: field; delta: 1 }
    }

    component Step: IconButton {
        required property Counter counter
        required property int delta
        implicitWidth: 30
        implicitHeight: 30
        icon: delta > 0 ? "add" : "remove"
        type: IconButton.Text
        isRound: true
        disabled: !Pomodoro.valid(counter.key, counter.value + delta)
        Accessible.name: (delta > 0 ? "Increase " : "Decrease ") + counter.label
        Accessible.role: Accessible.Button
        Accessible.onPressAction: clicked()
        onClicked: Pomodoro.configure(counter.key, counter.value + delta)
    }

    component Option: RowLayout {
        id: option

        readonly property real switchWidth: toggle.implicitWidth

        required property string label
        required property string key

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: Tokens.spacing.extraSmall

        StyledText {
            Layout.fillWidth: true
            font.pointSize: optionMetrics.pointSize
            text: option.label
        }

        StyledSwitch {
            id: toggle
            Accessible.name: option.label
            checked: Pomodoro.settings[option.key]
            onToggled: Pomodoro.configure(option.key, checked)
        }
    }
}
