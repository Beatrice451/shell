pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.utils

StyledRect {
    id: root

    required property bool opened
    readonly property int rowCount: Math.max(1, Math.ceil(stats.rows.length / 2))
    readonly property bool paired: stats.threads && stats.topology.length === rowCount && stats.topology.every(group => group.length === 2)
    readonly property real gap: Tokens.spacing.large

    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer

    CpuDetails {
        id: stats
        running: root.opened
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: e => e.accepted = true
    }

    Item {
        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large

        RowLayout {
            id: header
            anchors.left: parent.left
            anchors.right: divider.left
            anchors.rightMargin: root.gap
            spacing: Tokens.spacing.medium

            StyledText {
                Layout.fillWidth: true
                text: stats.modelName
                elide: Text.ElideRight
                font: Tokens.font.title.medium
            }
            StyledText {
                text: stats.topology.length + "C / " + stats.threadCount + "T"
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.large
            }

            StyledRect {
                id: switcher
                implicitWidth: 194
                implicitHeight: 34
                radius: height / 2
                color: Colours.palette.m3surfaceContainerLowest

                StyledRect {
                    x: stats.threads ? width + 3 : 3
                    y: 3
                    width: (parent.width - 6) / 2
                    height: parent.height - 6
                    radius: height / 2
                    color: Colours.palette.m3secondaryContainer
                    Behavior on x { Anim {} }
                }

                Repeater {
                    model: ["Cores", "Threads"]
                    delegate: Item {
                        id: option
                        required property int index
                        required property string modelData
                        x: width * index
                        width: switcher.width / 2
                        height: switcher.height
                        StyledText {
                            anchors.centerIn: parent
                            text: option.modelData
                            font: Tokens.font.label.large
                            color: option.index === Number(stats.threads) ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                        }
                        StateLayer {
                            radius: height / 2
                            onClicked: stats.setThreads(option.index === 1)
                        }
                    }
                }
            }
        }

        Flickable {
            id: list
            anchors.top: header.bottom
            anchors.topMargin: Tokens.spacing.extraSmall
            anchors.left: parent.left
            anchors.right: header.right
            anchors.bottom: parent.bottom
            clip: true
            contentHeight: Math.max(height, root.rowCount * 20)
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            Connections {
                target: stats
                function onThreadsChanged(): void {
                    list.contentY = 0;
                    fade.restart();
                }
            }

            Anim {
                id: fade
                target: list
                property: "opacity"
                from: 0.3
                to: 1
                type: Anim.DefaultEffects
            }

            readonly property real rowHeight: contentHeight / root.rowCount

            Repeater {
                model: stats.rows.length
                delegate: RowLayout {
                    id: entry
                    required property int index
                    readonly property var ids: stats.rows[index] ?? []
                    readonly property real load: stats.average(stats.usage, ids)
                    readonly property int col: root.paired ? index % 2 : Math.floor(index / root.rowCount)
                    readonly property int row: root.paired ? Math.floor(index / 2) : index % root.rowCount
                    width: (list.width - root.gap * 1.5) / 2
                    height: list.rowHeight
                    x: col * (width + root.gap * 1.5)
                    y: row * height
                    spacing: Tokens.spacing.small

                    StyledText {
                        Layout.preferredWidth: 54
                        text: stats.threads ? "CPU " + (entry.ids[0] ?? "") : "Core " + entry.index
                        font: Tokens.font.label.medium
                    }
                    UsageBar {
                        id: bar
                        Layout.fillWidth: true
                        value: entry.load
                    }
                    StyledText {
                        Layout.preferredWidth: 46
                        horizontalAlignment: Text.AlignRight
                        text: Number.isFinite(entry.load) ? Strings.percentOne(entry.load) : "—"
                        color: bar.accent
                        font: Tokens.font.label.large
                    }
                    StyledText {
                        Layout.preferredWidth: 77
                        horizontalAlignment: Text.AlignRight
                        text: stats.ghz(stats.average(stats.mhz, entry.ids))
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.medium
                    }
                }
            }
        }

        StyledRect {
            id: divider
            anchors.right: summary.left
            anchors.rightMargin: root.gap
            width: 1
            height: parent.height
            color: Colours.palette.m3outlineVariant
        }

        ColumnLayout {
            id: summary
            anchors.right: parent.right
            width: Math.min(280, parent.width * 0.30)
            height: parent.height
            spacing: Tokens.spacing.extraSmall

            RowLayout {
                MaterialIcon {
                    text: "monitor_heart"
                    fontStyle: Tokens.font.icon.small
                    color: Colours.palette.m3primary
                }
                StyledText {
                    Layout.fillWidth: true
                    text: "CPU history"
                    font: Tokens.font.title.small
                }
                MaterialIcon {
                    text: "thermometer"
                    color: Colours.palette.m3primary
                }
                StyledText {
                    text: Units.formatSensorTemp(Cpu.temperature)
                    color: Colours.palette.m3primary
                }
            }
            StyledRect {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Tokens.rounding.small
                color: Colours.palette.m3surfaceContainerHigh
                clip: true
                SparklineItem {
                    id: chart
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.small
                    anchors.topMargin: Tokens.padding.largeIncreased
                    line1: stats.history
                    line1Color: Colours.palette.m3primary
                    line1FillAlpha: 0.18
                    maxValue: Math.max(0.1, Math.ceil(stats.history.maximum * 10) / 10)
                    historyLength: Math.max(2, stats.history.count)
                    slideProgress: 1
                }
                StyledText {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: Tokens.padding.small
                    visible: stats.history.count >= 2
                    text: Strings.percentOne(chart.maxValue)
                    font: Tokens.font.label.small
                    color: Colours.palette.m3onSurfaceVariant
                }
                StyledText {
                    anchors.centerIn: parent
                    text: "Collecting data…"
                    visible: stats.history.count < 2
                    color: Colours.palette.m3onSurfaceVariant
                }
            }
            Metric { icon: "speed"; label: "Average"; reading: stats.ghz(stats.mean) }
            Metric { icon: "trending_up"; label: "Peak"; reading: stats.ghz(stats.peak) }
            Metric { icon: "monitoring"; label: "Load avg"; reading: stats.loadAverage }
        }
    }

    component Metric: RowLayout {
        required property string icon
        required property string label
        required property string reading
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: parent.icon
            fontStyle: Tokens.font.icon.small
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: parent.label
            font: Tokens.font.label.large
            color: Colours.palette.m3onSurfaceVariant
        }
        StyledText {
            text: parent.reading
            font: Tokens.font.label.large
        }
    }
}
