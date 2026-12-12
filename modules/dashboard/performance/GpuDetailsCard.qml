pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Components
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    required property bool opened
    readonly property var sample: stats.sample
    readonly property color accent: Colours.palette.m3secondary
    readonly property var engineNames: ["GPU usage", "Memory activity", "Video encode", "Video decode"]

    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer

    function fmt(n: real, digits: int, unit: string): string {
        return Number.isFinite(n) ? n.toFixed(digits) + unit : "—";
    }

    GpuDetails {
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
            width: parent.width
            spacing: Tokens.spacing.medium
            MaterialIcon {
                text: "desktop_windows"
                color: root.accent
            }
            StyledText {
                Layout.fillWidth: true
                text: Gpu.name
                font: Tokens.font.title.medium
                elide: Text.ElideRight
            }
            StyledRect {
                id: tabs
                implicitWidth: 384
                implicitHeight: 34
                radius: height / 2
                color: Colours.palette.m3surfaceContainerLowest
                StyledRect {
                    x: 3 + stats.page * width
                    y: 3
                    width: (tabs.width - 6) / 3
                    height: tabs.height - 6
                    radius: height / 2
                    color: Colours.palette.m3secondaryContainer
                    Behavior on x { Anim {} }
                }
                Repeater {
                    model: ["Overview", "Engines", "Processes"]
                    delegate: Item {
                        id: option
                        required property int index
                        required property string modelData
                        x: width * index
                        width: tabs.width / 3
                        height: tabs.height
                        StyledText {
                            anchors.centerIn: parent
                            text: option.modelData
                            font: Tokens.font.label.large
                            color: option.index === stats.page ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                        }
                        StateLayer {
                            radius: height / 2
                            onClicked: stats.setPage(option.index)
                        }
                    }
                }
            }
        }

        Loader {
            id: body
            anchors.top: header.bottom
            anchors.topMargin: Tokens.spacing.small
            anchors.bottom: parent.bottom
            width: parent.width
            sourceComponent: stats.page === 2 ? processes : stats.failed ? errorPage : stats.page === 1 ? engines : overview
            onLoaded: fade.restart()
            Anim {
                id: fade
                target: body
                property: "opacity"
                from: 0.3
                to: 1
                type: Anim.DefaultEffects
            }
        }
    }

    Component {
        id: errorPage
        StyledText {
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "GPU data unavailable · Check nvidia-smi"
        }
    }

    component Meter: RowLayout {
        required property string icon
        required property string label
        required property real amount
        required property real limit
        required property string reading
        Layout.fillWidth: true
        spacing: Tokens.spacing.medium
        MaterialIcon {
            text: parent.icon
            fontStyle: Tokens.font.icon.small
            color: root.accent
        }
        StyledText {
            Layout.preferredWidth: 106
            text: parent.label
            font: Tokens.font.label.large
        }
        StyledRect {
            id: track
            readonly property real fraction: parent.limit > 0 && Number.isFinite(parent.amount) ? Math.min(1, parent.amount / parent.limit) : 0
            Layout.fillWidth: true
            implicitHeight: Tokens.padding.small
            radius: height / 2
            color: Colours.palette.m3surfaceContainerHighest
            StyledRect {
                width: track.width * track.fraction
                height: parent.height
                radius: height / 2
                color: root.accent
                Behavior on width { Anim { type: Anim.DefaultEffects } }
            }
        }
        StyledText {
            Layout.preferredWidth: 176
            horizontalAlignment: Text.AlignRight
            text: parent.reading
            font: Tokens.font.label.large
            color: root.accent
        }
    }

    Component {
        id: overview
        RowLayout {
            spacing: Tokens.spacing.large
            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall
                Meter {
                    icon: "memory"
                    label: "VRAM"
                    amount: root.sample["memory.used"] ?? NaN
                    limit: root.sample["memory.total"] ?? NaN
                    reading: root.fmt(amount / 1024, 2, "") + " / " + root.fmt(limit / 1024, 2, " GiB")
                }
                Meter {
                    icon: "bolt"
                    label: "Power"
                    amount: root.sample["power.draw"] ?? NaN
                    limit: root.sample["power.limit"] ?? NaN
                    reading: root.fmt(amount, 1, "") + " / " + root.fmt(limit, 0, " W")
                }
                Meter {
                    icon: "mode_fan"
                    label: "Fan"
                    amount: root.sample["fan.speed"] ?? NaN
                    limit: 100
                    reading: root.fmt(amount, 0, "%")
                }
                Meter {
                    icon: "speed"
                    label: "GPU clock"
                    amount: root.sample["clocks.gr"] ?? NaN
                    limit: root.sample["clocks.max.gr"] ?? NaN
                    reading: root.fmt(amount, 0, " MHz")
                }
                Meter {
                    icon: "timer"
                    label: "Mem clock"
                    amount: root.sample["clocks.mem"] ?? NaN
                    limit: root.sample["clocks.max.mem"] ?? NaN
                    reading: root.fmt(amount, 0, " MHz")
                }
            }
            StyledRect {
                implicitWidth: 1
                Layout.fillHeight: true
                color: Colours.palette.m3outlineVariant
            }
            ColumnLayout {
                Layout.minimumWidth: parent.width * 0.36
                Layout.maximumWidth: parent.width * 0.36
                Layout.fillHeight: true
                spacing: Tokens.spacing.small
                Chart { engine: 0 }
                RowLayout {
                    Layout.fillWidth: true
                    MaterialIcon { text: "swap_horiz"; color: root.accent }
                    StyledText {
                        Layout.fillWidth: true
                        text: "PCIe " + root.fmt(root.sample["pcie.link.gen.current"] ?? NaN, 0, "") + " ×" + root.fmt(root.sample["pcie.link.width.current"] ?? NaN, 0, "")
                    }
                    StyledText {
                        text: root.sample.pstate ?? "—"
                        color: root.accent
                    }
                    MaterialIcon { text: "thermometer"; color: root.accent }
                    StyledText { text: root.fmt(root.sample["temperature.gpu"] ?? NaN, 0, "°C") }
                }
                RowLayout {
                    MaterialIcon { text: "settings"; color: root.accent }
                    StyledText {
                        text: "Driver  " + (root.sample.driver_version ?? "—")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.medium
                    }
                }
            }
        }
    }

    component Chart: StyledRect {
        id: graph
        required property int engine
        readonly property real ceiling: Math.max(10, Math.ceil(stats.history[engine].maximum / 10) * 10)
        readonly property color ink: engine % 2 ? Colours.palette.m3tertiary : root.accent
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 1
        color: Colours.palette.m3surfaceContainerHigh
        radius: Tokens.rounding.medium

        RowLayout {
            id: caption
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Tokens.padding.small
            MaterialIcon {
                text: ["monitoring", "memory", "video_settings", "movie"][graph.engine]
                color: graph.ink
                fontStyle: Tokens.font.icon.small
            }
            StyledText {
                Layout.fillWidth: true
                text: root.engineNames[graph.engine]
                font: Tokens.font.label.large
            }
            StyledText {
                text: "0–" + graph.ceiling + "%"
                font: Tokens.font.label.small
                color: Colours.palette.m3onSurfaceVariant
            }
            StyledText {
                Layout.preferredWidth: 48
                horizontalAlignment: Text.AlignRight
                color: graph.ink
                text: root.fmt(root.sample[stats.fields[graph.engine]] ?? NaN, 0, "%")
                font: Tokens.font.label.large
            }
        }
        SparklineItem {
            anchors.top: caption.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Tokens.padding.small
            line1: stats.history[graph.engine]
            line1Color: graph.ink
            line1FillAlpha: 0.18
            historyLength: Math.max(2, line1.count)
            slideProgress: 1
            maxValue: graph.ceiling
        }
    }

    Component {
        id: engines
        GridLayout {
            columns: 2
            rowSpacing: Tokens.spacing.small
            columnSpacing: Tokens.spacing.medium
            Repeater {
                model: 4
                delegate: Chart {
                    required property int index
                    engine: index
                }
            }
        }
    }

    Component {
        id: processes
        ColumnLayout {
            spacing: Tokens.spacing.extraSmall
            RowLayout {
                Layout.fillWidth: true
                StyledText { Layout.fillWidth: true; text: "Process"; color: root.accent }
                StyledText { text: "VRAM"; color: root.accent; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 114; rightPadding: Tokens.padding.large }
                StyledText { text: "Share of total VRAM"; color: root.accent; Layout.minimumWidth: 390; Layout.maximumWidth: 390 }
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: stats.processError ? null : stats.processes
                ScrollBar.vertical: ScrollBar {}
                StyledText {
                    anchors.centerIn: parent
                    visible: stats.processError || !list.count
                    text: stats.processError ? "Process data unavailable" : stats.processesLoaded ? "No GPU processes" : "Collecting data…"
                }
                delegate: StyledRect {
                    id: proc
                    required property int pid
                    required property int mib
                    required property string title
                    required property string path
                    readonly property string icon: {
                        if (!DesktopEntries.applications.values.length)
                            return "";
                        const id = title === "qs" ? "org.quickshell" : title.toLowerCase();
                        return DesktopEntries.byId(id)?.icon || DesktopEntries.heuristicLookup(title)?.icon || "";
                    }
                    readonly property real fraction: mib / root.sample["memory.total"]
                    width: list.width
                    height: 33
                    radius: Tokens.rounding.small
                    color: over.hovered ? Colours.palette.m3surfaceContainerHighest : "transparent"
                    HoverHandler { id: over }
                    ToolTip.delay: 300
                    ToolTip.visible: over.hovered
                    ToolTip.text: "PID " + pid + (path.startsWith("/") ? " · " + path.replace(/</g, "‹") : "")
                    RowLayout {
                        anchors.fill: parent
                        Item {
                            implicitWidth: 30
                            implicitHeight: 24
                            IconImage {
                                anchors.centerIn: parent
                                visible: proc.icon !== ""
                                source: visible ? Quickshell.iconPath(proc.icon, "application-x-executable") : ""
                                implicitSize: 20
                                asynchronous: false
                            }
                            MaterialIcon {
                                anchors.centerIn: parent
                                visible: proc.icon === ""
                                text: "terminal"
                                color: root.accent
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: proc.title
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.preferredWidth: 114
                            rightPadding: Tokens.padding.large
                            horizontalAlignment: Text.AlignRight
                            text: proc.mib + " MiB"
                            font: Tokens.font.label.large
                        }
                        RowLayout {
                            Layout.minimumWidth: 390; Layout.maximumWidth: 390
                            UsageBar { Layout.fillWidth: true; value: proc.fraction }
                            StyledText {
                                Layout.preferredWidth: 76
                                horizontalAlignment: Text.AlignRight
                                rightPadding: Tokens.padding.medium
                                text: root.fmt(proc.fraction * 100, 1, "%")
                                color: root.accent
                            }
                        }
                    }
                }
            }
        }
    }
}
