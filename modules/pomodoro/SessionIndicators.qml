pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services

Item {
    id: root

    required property color accent
    readonly property real dot: Math.min(8, width / (Pomodoro.settings.sessions * 1.8))
    implicitHeight: dot

    Row {
        anchors.centerIn: parent
        spacing: root.dot * 0.8

        Repeater {
            model: Pomodoro.settings.sessions

            delegate: StyledRect {
                required property int index
                width: root.dot
                height: width
                radius: width / 2
                readonly property bool complete: index < Pomodoro.completed
                color: complete ? root.accent : "transparent"
                border.color: root.accent
                border.width: 1
                scale: complete ? 1 : 0.85

                Behavior on scale { Anim { type: Anim.FastSpatial } }
                Behavior on border.color { CAnim {} }
            }
        }
    }
}
