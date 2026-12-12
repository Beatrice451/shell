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
                spacing: Tokens.spacing.medium
                visible: storageCard.active || networkCard.active || memoryCard.active

                WrappedLoader {
                    id: storageCard

                    active: Config.dashboard.performance.showStorage
                    sourceComponent: StorageCard {}
                }

                WrappedLoader {
                    id: networkCard

                    active: Config.dashboard.performance.showNetwork
                    sourceComponent: NetworkCard {}
                }

                WrappedLoader {
                    id: memoryCard

                    active: Config.dashboard.performance.showMemory
                    sourceComponent: MemoryCard {}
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
        interval: 350
        onTriggered: root.expanded = root.targetCard
    }

    Timer {
        interval: 300
        running: root.expanded !== "" && !root.targetCard && !cpuDetails.hovered && !gpuDetails.hovered
        onTriggered: root.expanded = ""
    }

    DetailsLoader {
        id: cpuDetails
        opened: root.expanded === "cpu"
        transformOrigin: Item.TopLeft
        sourceComponent: CpuDetailsCard { opened: cpuDetails.opened }
    }

    DetailsLoader {
        id: gpuDetails
        opened: root.expanded === "gpu"
        transformOrigin: Item.TopRight
        sourceComponent: GpuDetailsCard { opened: gpuDetails.opened }
    }

    component DetailsLoader: Loader {
        id: details
        required property bool opened
        readonly property bool hovered: opened && (item?.hovered ?? false)
        property real reveal: opened ? 1 : 0

        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: mainColumn.width
        height: Math.min(root.height, Math.max(232, root.height - Math.max(cpuCard.height, gpuCard.height) - Tokens.spacing.medium))
        active: opened || reveal > 0
        enabled: opened
        opacity: reveal
        scale: 0.93 + 0.07 * reveal
        z: opened ? 2 : 1

        Behavior on reveal {
            Anim { type: details.opened ? Anim.DefaultEffects : Anim.FastEffects }
        }
    }

    component WrappedLoader: Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: active
    }
}
