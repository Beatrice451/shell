pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

CustomMouseArea {
    id: root

    required property list<string> labels
    required property int currentIndex
    property color accent: Colours.palette.m3primary
    readonly property real tabWidth: width / labels.length

    signal selected(int index)

    implicitHeight: 34
    acceptedButtons: Qt.NoButton

    function onWheel(event: WheelEvent): void {
        const next = currentIndex - Math.sign(event.angleDelta.y);
        if (next !== currentIndex && next >= 0 && next < labels.length)
            selected(next);
    }

    Repeater {
        model: root.labels

        delegate: Item {
            id: tab

            required property int index
            required property string modelData
            readonly property bool current: index === root.currentIndex

            x: width * index
            width: root.tabWidth
            height: root.height - indicator.height - separator.height

            StateLayer {
                radius: Tokens.rounding.medium
                color: tab.current ? root.accent : Colours.palette.m3onSurface
                onClicked: if (!tab.current) root.selected(tab.index)
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 5
                text: tab.modelData
                color: tab.current ? root.accent : Colours.palette.m3onSurfaceVariant
            }
        }
    }

    TextMetrics {
        id: activeLabel
        font: Tokens.font.body.small
        text: root.labels[root.currentIndex] ?? ""
    }

    Item {
        id: indicator
        anchors.bottom: separator.top
        implicitWidth: Math.ceil(activeLabel.advanceWidth)
        implicitHeight: 3
        x: root.tabWidth * root.currentIndex + (root.tabWidth - Math.ceil(activeLabel.advanceWidth)) / 2
        clip: true

        StyledRect {
            width: parent.width
            height: parent.height * 2
            color: root.accent
            radius: Tokens.rounding.full
        }

        Behavior on x { Anim {} }
        Behavior on implicitWidth { Anim {} }
    }

    StyledRect {
        id: separator
        anchors.bottom: parent.bottom
        width: parent.width
        implicitHeight: 1
        color: Colours.palette.m3outlineVariant
    }
}
