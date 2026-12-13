pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.dashboard.performance as Performance
import qs.services
import qs.utils

StyledRect {
    id: root

    required property ScreenState screenState
    required property bool opened
    required property color chargeColour
    readonly property bool dragging: picker.dragging || brightness.dragging
    signal dismiss()

    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer
    enabled: opened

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
        id: controls

        anchors.left: parent.left
        anchors.leftMargin: Tokens.padding.large
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(200, parent.width * 0.39)
        spacing: Tokens.spacing.small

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
        }

        RowLayout {
            width: parent.width
            spacing: Tokens.spacing.small

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: 5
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

            StyledText {
                text: Strings.percentOne(DualSense.percentage)
                color: root.chargeColour
                font: Tokens.font.title.small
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

            Performance.DetailTabs {
                width: parent.width
                labels: ["Manual", "Theme"]
                currentIndex: Number(DualSenseLightbar.theme)
                onSelected: index => {
                    hex.focus = false;
                    DualSenseLightbar.theme = index === 1;
                    DualSenseLightbar.changed();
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
                    Layout.preferredWidth: 60
                    horizontalAlignment: Text.AlignRight
                    text: Strings.percentOne(DualSenseLightbar.brightness)
                    font: Tokens.font.label.large
                }
            }
        }
        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.small
            text: "Hold the controller icon to power off"
        }
    }

    Item {
        id: coloursPanel

        anchors.left: controls.right
        anchors.right: parent.right
        anchors.margins: Tokens.padding.large
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -(playerControls.height + Tokens.spacing.small) / 2
        height: Math.max(168, manual.implicitHeight)
        enabled: DualSenseLightbar.enabled
        opacity: enabled ? 1 : 0.38
        Behavior on opacity { Anim { type: Anim.FastEffects } }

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
                spacing: Tokens.spacing.extraSmall
                StyledRect {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: width / 2
                    color: DualSenseLightbar.manual
                    border.color: Colours.palette.m3outlineVariant
                }
                TextFieldBase {
                    id: hex
                    Layout.fillWidth: true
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
            }

            RowLayout {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Tokens.spacing.small
                Repeater {
                    model: DualSenseLightbar.history
                    delegate: StyledRect {
                        required property string modelData
                        implicitWidth: 24
                        implicitHeight: 24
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

        ColumnLayout {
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
                    Layout.fillHeight: true
                    Layout.preferredHeight: 1
                    radius: Tokens.rounding.medium
                    color: DualSenseLightbar.accents[index]
                    Row {
                        spacing: Tokens.spacing.small
                        anchors.centerIn: parent
                        MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter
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

    Column {
        id: playerControls

        anchors.left: coloursPanel.left
        anchors.right: coloursPanel.right
        anchors.top: coloursPanel.bottom
        anchors.topMargin: Tokens.spacing.small
        spacing: Tokens.spacing.extraSmall

        StyledText {
            text: "Player LEDs"
            font: Tokens.font.title.small
        }

        Performance.DetailTabs {
            width: parent.width
            labels: ["Off", "1", "2", "3", "4", "5", "6", "7"]
            currentIndex: DualSenseLightbar.playerLeds
            onSelected: index => {
                hex.focus = false;
                DualSenseLightbar.selectPlayer(index);
            }
        }
    }
}
