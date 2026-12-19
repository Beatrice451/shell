pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    required property real maxWidth
    required property bool showing
    property bool counted: false

    function syncViewer(open: bool): void {
        if (counted === open)
            return;
        counted = open;
        AvatarThoughts.viewers += open ? 1 : -1;
    }

    onShowingChanged: syncViewer(showing)
    Component.onDestruction: syncViewer(false)
    property var displayed: null
    readonly property var thought: AvatarThoughts.thought

    radius: Tokens.rounding.largeIncreased
    color: Colours.palette.m3secondaryContainer
    implicitWidth: label.implicitWidth + Tokens.padding.medium * 2
    implicitHeight: label.implicitHeight + Tokens.padding.small * 2
    clip: true

    Component.onCompleted: {
        syncViewer(showing);
        displayed = thought;
    }
    onThoughtChanged: {
        if (!displayed || !showing)
            displayed = thought;
        else
            transition.restart();
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    Row {
        id: label
        property real shift: 0
        anchors.verticalCenterOffset: shift

        anchors.centerIn: parent
        spacing: Tokens.spacing.extraSmall

        MaterialIcon {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            text: root.displayed?.icon ?? ""
            color: Colours.palette.m3onSecondaryContainer
            fontStyle: phrase.font
        }

        StyledText {
            id: phrase

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Math.round(fontInfo.pointSize * 0.1)
            text: root.displayed?.text ?? ""
            color: Colours.palette.m3onSecondaryContainer
            font: Tokens.font.body.builders.small.vaxis("slnt", -4).build()
            width: Math.max(0, Math.min(implicitWidth, root.maxWidth - Tokens.padding.medium * 2 - icon.implicitWidth - label.spacing))
            elide: Text.ElideRight
        }
    }

    SequentialAnimation {
        id: transition

        ParallelAnimation {
            NumberAnimation { target: label; property: "opacity"; to: 0; duration: 100 }
            NumberAnimation { target: label; property: "shift"; to: -4; duration: 100 }
        }
        ScriptAction {
            script: {
                root.displayed = root.thought;
                label.shift = 4;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: label; property: "opacity"; to: 1; duration: 150 }
            NumberAnimation { target: label; property: "shift"; to: 0; duration: 150 }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: AvatarThoughts.click()
    }
}
