pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components

Column {
    id: root

    required property color colour
    property real hue: 0
    property real saturation: 0
    property real level: 1
    readonly property bool dragging: plane.pressed || strip.pressed
    signal picked(color value, bool finalChoice)

    function sync(): void {
        if (dragging)
            return;
        if (colour.hsvHue >= 0)
            hue = colour.hsvHue;
        saturation = colour.hsvSaturation;
        level = colour.hsvValue;
    }

    onColourChanged: sync()
    Component.onCompleted: sync()
    spacing: Tokens.spacing.small

    component Marker: Rectangle {
        width: 15
        height: width
        radius: width / 2
        border.color: "white"
        border.width: 2
        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            color: "transparent"
            radius: width / 2
            border.color: "#66000000"
        }
        Behavior on x { enabled: !root.dragging; Anim { type: Anim.FastEffects } }
        Behavior on y { enabled: !root.dragging; Anim { type: Anim.FastEffects } }
    }

    component Track: MouseArea {
        required property bool hueOnly
        width: root.width
        preventStealing: true
        cursorShape: Qt.CrossCursor
        function pick(x: real, y: real, done: bool): void {
            const fraction = Math.max(0, Math.min(1, x / width));
            if (hueOnly)
                root.hue = fraction;
            else {
                root.saturation = fraction;
                root.level = Math.max(0, Math.min(1, 1 - y / height));
            }
            root.picked(Qt.hsva(root.hue, root.saturation, root.level, 1), done);
        }
        onPressed: e => pick(e.x, e.y, false)
        onPositionChanged: e => { if (pressed) pick(e.x, e.y, false); }
        onReleased: e => pick(e.x, e.y, true)
    }

    Track {
        id: plane
        hueOnly: false
        height: 96
        Rectangle {
            anchors.fill: parent
            radius: Tokens.rounding.small
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "white" }
                GradientStop { position: 1; color: Qt.hsva(root.hue, 1, 1, 1) }
            }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: "black" }
                }
            }
        }
        Marker {
            x: root.saturation * plane.width - width / 2
            y: (1 - root.level) * plane.height - height / 2
            color: root.colour
        }
    }

    Track {
        id: strip
        hueOnly: true
        height: 24
        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: 12
            radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ff0000" }
                GradientStop { position: 1/6; color: "#ffff00" }
                GradientStop { position: 2/6; color: "#00ff00" }
                GradientStop { position: 3/6; color: "#00ffff" }
                GradientStop { position: 4/6; color: "#0000ff" }
                GradientStop { position: 5/6; color: "#ff00ff" }
                GradientStop { position: 1; color: "#ff0000" }
            }
        }
        Marker {
            x: root.hue * strip.width - width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: Qt.hsva(root.hue, 1, 1, 1)
        }
    }
}
