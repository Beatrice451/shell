pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

StyledRect {
    id: root

    required property ScreenState screenState
    required property bool opened
    required property color chargeColour
    readonly property bool engaged: hover.hovered || picker.dragging || brightness.dragging
    property real reveal: opened ? 1 : 0
    signal dismiss()

    width: 332
    height: body.implicitHeight + 2 * Tokens.padding.large
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainerHigh
    border.color: Colours.palette.m3outlineVariant
    visible: reveal > 0
    enabled: opened
    opacity: reveal
    scale: 0.85 + 0.15 * reveal
    transformOrigin: Item.BottomRight
    readonly property real slideOffset: Tokens.spacing.medium
    transform: Translate { x: (1 - root.reveal) * root.slideOffset }
    Behavior on reveal { Anim { type: root.opened ? Anim.DefaultEffects : Anim.FastEffects } }

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: event => event.accepted = true
        onPressed: hex.focus = false
    }

    Binding {
        target: root.screenState
        property: "lightbarEditor"
        value: hex
        when: root.opened && (hex.hovered || hex.focus) && hex.enabled && hex.visible
    }

    onOpenedChanged: if (!opened) hex.focus = false

    Column {
        id: body

        anchors.centerIn: parent
        width: parent.width - 2 * Tokens.padding.large
        spacing: Tokens.spacing.small
        opacity: Math.max(0, 2 * root.reveal - 1)

        RowLayout {
            width: parent.width
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: "sports_esports"
                fontStyle: Tokens.font.icon.large
                color: root.chargeColour
            }

            Column {
                Layout.fillWidth: true
                StyledText { text: "DualSense"; font: Tokens.font.title.medium }
                StyledText {
                    text: {
                        switch (DualSense.battery?.state) {
                        case UPowerDeviceState.Charging: return "Charging";
                        case UPowerDeviceState.FullyCharged: return "Fully charged";
                        case UPowerDeviceState.Discharging: return "Discharging";
                        default: return "Bluetooth";
                        }
                    }
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.medium
                }
            }

            StyledText {
                text: Strings.percentOne(DualSense.percentage)
                color: root.chargeColour
                font: Tokens.font.title.large
            }
        }

        StyledRect {
            width: parent.width
            height: 5
            radius: height / 2
            color: Colours.palette.m3surfaceContainerHighest
            StyledRect {
                height: parent.height
                width: parent.width * DualSense.percentage
                radius: parent.radius
                color: root.chargeColour
                Behavior on width { Anim {} }
            }
        }

        RowLayout {
            width: parent.width
            StyledText {
                text: "Lightbar"
                font: Tokens.font.title.small
                Layout.fillWidth: true
            }
            IconButton {
                icon: "power_settings_new"
                isToggle: true
                checked: DualSenseLightbar.enabled
                onClicked: {
                    hex.focus = false;
                    DualSenseLightbar.enabled = !DualSenseLightbar.enabled;
                    DualSenseLightbar.changed();
                }
            }
        }

        Column {
            width: parent.width
            spacing: Tokens.spacing.small
            enabled: DualSenseLightbar.enabled
            opacity: enabled ? 1 : 0.38
            Behavior on opacity { Anim { type: Anim.FastEffects } }

            StyledRect {
                id: modes
                width: parent.width
                height: 34
                radius: height / 2
                color: Colours.palette.m3surfaceContainerLowest
                StyledRect {
                    x: DualSenseLightbar.theme ? width + 3 : 3
                    y: 3
                    width: (parent.width - 6) / 2
                    height: parent.height - 6
                    radius: height / 2
                    color: Colours.palette.m3secondaryContainer
                    Behavior on x { Anim {} }
                }
                Repeater {
                    model: ["Manual", "Theme"]
                    delegate: Item {
                        required property int index
                        required property string modelData
                        x: index * width
                        width: modes.width / 2
                        height: modes.height
                        StyledText {
                            anchors.centerIn: parent
                            text: parent.modelData
                            font: Tokens.font.label.large
                            color: parent.index === Number(DualSenseLightbar.theme) ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                        }
                        StateLayer {
                            radius: height / 2
                            onClicked: {
                                hex.focus = false;
                                DualSenseLightbar.theme = parent.index === 1;
                                DualSenseLightbar.changed();
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: DualSenseLightbar.theme ? 80 : manual.implicitHeight
                clip: resizing.running
                Behavior on height { Anim { id: resizing; type: Anim.DefaultEffects } }

                Column {
                    id: manual
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: Tokens.spacing.small
                    enabled: !DualSenseLightbar.theme
                    opacity: enabled ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { Anim { type: Anim.FastEffects } }

                    ColourPicker {
                        id: picker
                        width: parent.width - 16
                        anchors.horizontalCenter: parent.horizontalCenter
                        colour: DualSenseLightbar.manual
                        onPicked: (value, finalChoice) => {
                            hex.focus = false;
                            DualSenseLightbar.choose(value, finalChoice);
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: Tokens.spacing.small
                        StyledRect {
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: width / 2
                            color: DualSenseLightbar.manual
                            border.color: Colours.palette.m3outlineVariant
                        }
                        TextFieldBase {
                            id: hex
                            Layout.preferredWidth: 90
                            Layout.preferredHeight: 32
                            horizontalAlignment: TextInput.AlignHCenter
                            hoverEnabled: true
                            selectByMouse: true
                            maximumLength: 7
                            background: StyledRect {
                                radius: Tokens.rounding.small
                                color: Colours.palette.m3surfaceContainerLowest
                                border.color: hex.focus ? Colours.palette.m3primary : "transparent"
                            }
                            Binding {
                                target: hex
                                property: "text"
                                value: DualSenseLightbar.manual.toString().toUpperCase()
                                when: !hex.focus
                                restoreMode: Binding.RestoreNone
                            }
                            onTextEdited: {
                                if (/^#?[0-9a-f]{6}$/i.test(text))
                                    DualSenseLightbar.choose("#" + text.replace("#", ""), true);
                            }
                            onAccepted: focus = false
                            Keys.onEscapePressed: { focus = false; root.dismiss(); }
                        }
                        Item { Layout.fillWidth: true }
                        Repeater {
                            model: DualSenseLightbar.history
                            delegate: StyledRect {
                                required property string modelData
                                implicitWidth: 18
                                implicitHeight: 18
                                radius: width / 2
                                color: modelData
                                border.color: DualSenseLightbar.manual.toString() === modelData ? Colours.palette.m3onSurface : Colours.palette.m3outlineVariant
                                scale: swatch.containsMouse ? 1.15 : 1
                                Behavior on scale { Anim { type: Anim.FastSpatial } }
                                StateLayer {
                                    id: swatch
                                    radius: width / 2
                                    onClicked: {
                                        hex.focus = false;
                                        DualSenseLightbar.choose(parent.modelData, true);
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    enabled: DualSenseLightbar.theme
                    opacity: enabled ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { Anim { type: Anim.FastEffects } }
                    Repeater {
                        model: ["Primary", "Secondary", "Tertiary"]
                        delegate: StyledRect {
                            required property int index
                            required property string modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 72
                            radius: Tokens.rounding.medium
                            color: DualSenseLightbar.accents[index]
                            Column {
                                anchors.centerIn: parent
                                MaterialIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: DualSenseLightbar.accent === parent.parent.index ? "check_circle" : "circle"
                                    color: Colours.on(parent.parent.color)
                                }
                                StyledText {
                                    text: parent.parent.modelData
                                    font: Tokens.font.label.medium
                                    color: Colours.on(parent.parent.color)
                                }
                            }
                            StateLayer {
                                radius: parent.radius
                                onClicked: {
                                    DualSenseLightbar.accent = parent.index;
                                    DualSenseLightbar.changed();
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: Tokens.spacing.medium
                MaterialIcon { text: "light_mode" }
                StyledSlider {
                    id: brightness
                    Layout.fillWidth: true
                    value: DualSenseLightbar.brightness
                    onInteraction: v => {
                        hex.focus = false;
                        DualSenseLightbar.brightness = v;
                        DualSenseLightbar.changed();
                    }
                }
                StyledText {
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    text: Strings.percentOne(DualSenseLightbar.brightness)
                    font: Tokens.font.label.large
                }
            }
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.small
            text: "Hold the controller icon to power off"
        }
    }
}
