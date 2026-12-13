pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.services
import qs.modules.dashboard.performance

Item {
    id: root

    property string expanded: ""
    // Keep the last page in place while the lower row returns.
    property real page: 0
    property real reveal: expanded ? 1 : 0
    readonly property real departure: Math.min(1, reveal / 0.55)
    readonly property real arrival: Math.max(0, (reveal - 0.46) / 0.54)

    Behavior on reveal {
        Anim { type: Anim.Standard }
    }

    Behavior on page {
        enabled: root.reveal > 0
        Anim { type: Anim.SlowEffects }
    }

    readonly property bool hasCpu: visible && cpuCard.active && cpuCard.item !== null
    readonly property bool hasGpu: visible && gpuCard.active && gpuCard.item !== null && Gpu.type === GpuType.Nvidia
    readonly property string targetCard: hasCpu && cpuHover.hovered ? "cpu" : hasGpu && gpuHover.hovered ? "gpu" : ""

    onHasCpuChanged: if (!hasCpu && expanded === "cpu") expanded = ""
    onHasGpuChanged: if (!hasGpu && expanded === "gpu") expanded = ""
    onTargetCardChanged: {
        if (targetCard && targetCard !== expanded)
            openTimer.restart();
        else
            openTimer.stop();
    }

    implicitWidth: placeholder.active ? Tokens.sizes.dashboard.perfPlaceholderWidth : content.implicitWidth
    implicitHeight: placeholder.active ? placeholder.implicitHeight + Tokens.padding.extraLarge * 2 : content.implicitHeight

    Loader {
        id: placeholder

        anchors.centerIn: parent
        active: !Config.dashboard.performance.showCpu && !(Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None) && !Config.dashboard.performance.showMemory && !Config.dashboard.performance.showStorage && !Config.dashboard.performance.showNetwork && !(UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery)
        asynchronous: true

        sourceComponent: ColumnLayout {
            spacing: Tokens.spacing.medium

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "tune"
                fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.topMargin: -Tokens.spacing.small
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No widgets enabled")
                font: Tokens.font.title.large
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Enable widgets in the dashboard settings")
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.medium
        visible: !placeholder.active

        ColumnLayout {
            id: mainColumn

            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            RowLayout {
                spacing: Tokens.spacing.medium
                visible: cpuCard.active || gpuCard.active

                WrappedLoader {
                    id: cpuCard

                    HoverHandler { id: cpuHover }
                    active: Config.dashboard.performance.showCpu

                    sourceComponent: HeroCard {
                        icon: "memory"
                        label: Tr.tr("CPU")
                        subLabel: Cpu.name
                        usage: Cpu.percentage
                        temperature: Cpu.temperature
                        accent: Colours.palette.m3primary

                        ServiceRef {
                            service: Cpu
                        }
                    }
                }

                WrappedLoader {
                    id: gpuCard

                    HoverHandler { id: gpuHover }

                    active: Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None

                    sourceComponent: HeroCard {
                        icon: "desktop_windows"
                        label: Tr.tr("GPU")
                        subLabel: Gpu.name || (Gpu.detecting ? Tr.tr("Detecting GPU...") : Tr.trCtx("None", "GPU name"))
                        usage: Gpu.percentage
                        temperature: Gpu.temperature
                        accent: Colours.palette.m3secondary

                        ServiceRef {
                            service: Gpu
                        }
                    }
                }
            }

            RowLayout {
                id: lowerRow

                clip: true
                enabled: !root.expanded && root.reveal === 0
                opacity: 1 - root.departure * root.departure
                spacing: Tokens.spacing.medium
                visible: storageCard.active || networkCard.active || memoryCard.active

                WrappedLoader {
                    id: storageCard
                    transform: Translate { x: -(storageCard.x + storageCard.width) * root.departure }

                    active: Config.dashboard.performance.showStorage
                    sourceComponent: StorageCard { animateMeters: lowerRow.enabled }
                }

                WrappedLoader {
                    id: networkCard
                    transform: Translate { y: lowerRow.height * root.departure }

                    active: Config.dashboard.performance.showNetwork
                    sourceComponent: NetworkCard { animateMeters: lowerRow.enabled }
                }

                WrappedLoader {
                    id: memoryCard
                    transform: Translate { x: (lowerRow.width - memoryCard.x) * root.departure }

                    active: Config.dashboard.performance.showMemory
                    sourceComponent: MemoryCard { animateMeters: lowerRow.enabled }
                }
            }
        }

        WrappedLoader {
            Layout.fillWidth: false
            active: UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery
            sourceComponent: BatteryTank {}
        }
    }

    Timer {
        id: openTimer
        interval: root.expanded ? 160 : 350
        onTriggered: {
            root.page = root.targetCard === "gpu" ? 1 : 0;
            root.expanded = root.targetCard;
        }
    }

    Timer {
        interval: 300
        running: root.expanded !== "" && !root.targetCard && !rowHover.hovered
        onTriggered: root.expanded = ""
    }

    Item {
        id: stage

        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: mainColumn.width
        height: lowerRow.visible ? lowerRow.height : root.height
        clip: true
        visible: root.reveal > 0
        enabled: root.expanded !== ""

        // The hit area stays still as the two pages slide past the pointer.
        HoverHandler { id: rowHover }

        DetailsLoader {
            id: cpuDetails
            pageIndex: 0
            opened: root.expanded === "cpu"
            sourceComponent: CpuDetailsCard { opened: cpuDetails.opened }
        }

        DetailsLoader {
            id: gpuDetails
            pageIndex: 1
            opened: root.expanded === "gpu"
            sourceComponent: GpuDetailsCard { opened: gpuDetails.opened }
        }
    }

    component DetailsLoader: Loader {
        required property int pageIndex
        required property bool opened

        width: stage.width
        height: stage.height
        x: (pageIndex - root.page) * (width + Tokens.spacing.medium)
        active: opened || (root.reveal > 0 && Math.abs(pageIndex - root.page) < 1)
        enabled: opened
        opacity: root.arrival
        scale: 0.61 + 0.39 * root.arrival
        transformOrigin: Item.Center
        layer.enabled: root.arrival > 0 && root.arrival < 1
        layer.smooth: true
    }

    component WrappedLoader: Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: active
    }
}
