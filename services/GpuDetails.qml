pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import Caelestia
import Caelestia.Services
import qs.utils

Item {
    id: root

    required property bool running
    property int page: 0
    property bool failed: false
    property bool processError: false
    property bool processesLoaded: false
    readonly property bool watchProcesses: running && page === 2
    readonly property ListModel processes: ListModel {}
    readonly property list<CircularBuffer> history: [
        CircularBuffer { capacity: 30 }, CircularBuffer { capacity: 30 },
        CircularBuffer { capacity: 30 }, CircularBuffer { capacity: 30 }
    ]
    readonly property var fields: [
        "utilization.gpu", "utilization.memory", "utilization.encoder", "utilization.decoder",
        "memory.used", "memory.total", "power.draw", "power.limit", "fan.speed",
        "clocks.gr", "clocks.max.gr", "clocks.mem", "clocks.max.mem",
        "pcie.link.gen.current", "pcie.link.width.current", "pstate", "temperature.gpu", "driver_version"
    ]
    property var sample: ({})

    function setPage(index: int): void {
        page = index;
        preference.setText(String(index));
    }

    FileView {
        id: preference
        path: Paths.state + "/gpu-details-mode"
        printErrors: false
        onLoaded: if (/^[012]$/.test(text().trim())) root.page = Number(text().trim())
    }

    function ingest(line: string): void {
        const parts = line.trim().split(/,\s*/);
        if (parts.length !== fields.length)
            return;
        const next = {};
        for (let i = 0; i < fields.length; i++) {
            const field = fields[i];
            const raw = parts[i];
            if (field === "driver_version" || field === "pstate")
                next[field] = raw || "—";
            else
                next[field] = raw ? Number(raw) : NaN;
            if (i < history.length && Number.isFinite(next[field]))
                history[i].push(next[field]);
        }
        sample = next;
        failed = false;
    }

    // One streaming query for GPU 0, the same device as the stock NVIDIA card.
    Process {
        running: root.running
        command: ["nvidia-smi", "-i", "0", "--query-gpu=" + root.fields.join(","),
            "--format=csv,noheader,nounits", "-lms", String(Math.max(250, Gpu.updateInterval))]
        stdout: SplitParser { onRead: line => root.ingest(line) }
        onExited: if (root.running) root.failed = true
    }

    // The PIDS report includes graphics clients omitted by --query-compute-apps.
    function readProcesses(data: string): void {
        const items = [];
        for (const block of data.split(/^\s*Process ID\s*:\s*/m).slice(1)) {
            const pid = parseInt(block, 10);
            const name = /^[ \t]*Name[ \t]*:[ \t]*(.+)$/m.exec(block)?.[1]?.trim();
            const mem = /Used GPU Memory\s*:\s*(\d+) MiB/.exec(block);
            if (!Number.isFinite(pid) || !mem)
                continue;
            const path = name?.split(/\s+/)[0] || "";
            items.push({ pid, path, title: path.split("/").pop() || "PID " + pid, mib: Number(mem[1]) });
        }
        items.sort((a, b) => b.mib - a.mib || a.pid - b.pid);
        for (let i = 0; i < items.length; i++) {
            if (i >= processes.count)
                processes.append(items[i]);
            else
                processes.set(i, items[i]);
        }
        if (processes.count > items.length)
            processes.remove(items.length, processes.count - items.length);
        processesLoaded = true;
    }

    Timer {
        interval: Math.max(1000, Gpu.updateInterval)
        running: root.watchProcesses
        triggeredOnStart: true
        repeat: true
        onTriggered: if (!query.running) query.running = true
    }

    onWatchProcessesChanged: if (!watchProcesses && query.running) query.running = false

    Process {
        id: query
        command: ["nvidia-smi", "-i", "0", "-q", "-d", "PIDS"]
        stdout: StdioCollector {
            onStreamFinished: if (root.watchProcesses) root.readProcesses(text)
        }
        onExited: code => { if (root.watchProcesses) root.processError = code !== 0; }
    }
}
