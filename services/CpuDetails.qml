pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import Caelestia
import Caelestia.Services
import qs.utils

// Owned by the hover card. No polling or previous sample survives its loader.
Item {
    id: root

    required property bool running
    property bool threads: false
    property string modelName: Cpu.name
    property var topology: []
    property string cpuIds: ""
    property var previous: ({})
    property var usage: ({})
    property var mhz: ({})
    property string loadAverage: "—"
    readonly property CircularBuffer history: CircularBuffer { capacity: 30 }
    readonly property int threadCount: Object.keys(mhz).length
    readonly property var frequencies: Object.values(mhz).filter(f => f > 0)
    readonly property real mean: frequencies.length ? frequencies.reduce((a, b) => a + b, 0) / frequencies.length : 0
    readonly property real peak: frequencies.length ? Math.max(...frequencies) : 0
    readonly property var rows: threads ? [].concat(...topology).map(id => [id]) : topology

    function average(data: var, ids: var): real {
        let sum = 0;
        let count = 0;
        for (const id of ids) {
            if (Number.isFinite(data[id])) {
                sum += data[id];
                ++count;
            }
        }
        return count ? sum / count : NaN;
    }

    function ghz(value: real): string {
        return value > 0 ? (value / 1000).toFixed(2) + " GHz" : "—";
    }

    function setThreads(value: bool): void {
        threads = value;
        preference.setText(value ? "threads" : "cores");
    }

    function readInfo(data: string): void {
        const clocks = {};
        const blocks = data.trim().split(/\n\s*\n/);
        for (const block of blocks) {
            const id = /^processor\s*:\s*(\d+)/m.exec(block)?.[1];
            if (id === undefined)
                continue;
            const speed = /^cpu MHz\s*:\s*([\d.]+)/m.exec(block);
            clocks[id] = speed ? Number(speed[1]) : NaN;
        }

        // Rebuild sibling groups only when the online CPUs change.
        const ids = Object.keys(clocks).join(",");
        if (ids !== cpuIds) {
            const groups = new Map();
            for (const block of blocks) {
                const id = /^processor\s*:\s*(\d+)/m.exec(block)?.[1];
                if (id === undefined)
                    continue;
                const socket = /^physical id\s*:\s*(\d+)/m.exec(block)?.[1] ?? "0";
                const core = /^core id\s*:\s*(\d+)/m.exec(block)?.[1] ?? id;
                const key = socket + "/" + core;
                if (!groups.has(key))
                    groups.set(key, []);
                groups.get(key).push(Number(id));
            }
            topology = Array.from(groups.values());
            cpuIds = ids;
            const name = /^model name\s*:\s*(.+)/m.exec(data)?.[1];
            if (name)
                modelName = name.replace(/\s+\d+-Core Processor$/, "");
        }
        mhz = clocks;
    }

    function readStat(data: string): void {
        const next = {};
        const loads = {};
        for (const line of data.split("\n")) {
            if (!line.startsWith("cpu"))
                break;
            const fields = line.trim().split(/\s+/);
            const id = fields[0].slice(3);
            if (!id || fields.length < 8)
                continue;

            // Match Cpu::refreshPercentage: count idle and iowait as idle.
            let total = 0;
            for (let i = 1; i <= 7; ++i)
                total += Number(fields[i]);
            const idle = Number(fields[4]) + Number(fields[5]);
            const last = previous[id];
            if (last && total > last.total && idle >= last.idle)
                loads[id] = Math.max(0, 1 - (idle - last.idle) / (total - last.total));
            next[id] = { total, idle };
        }
        previous = next;
        usage = loads;
        history.push(Cpu.percentage);
    }

    FileView {
        id: preference
        path: Paths.state + "/cpu-details-mode"
        printErrors: false
        onLoaded: root.threads = text().trim() === "threads"
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: if (root.running) root.readStat(text())
    }

    FileView {
        id: info
        path: "/proc/cpuinfo"
        onLoaded: if (root.running) root.readInfo(text())
    }

    FileView {
        id: load
        path: "/proc/loadavg"
        onLoaded: root.loadAverage = text().split(/\s+/).slice(0, 3).join("   ")
    }

    Timer {
        running: root.running
        interval: Cpu.updateInterval
        repeat: true
        onTriggered: {
            stat.reload();
            info.reload();
            load.reload();
        }
    }
}
