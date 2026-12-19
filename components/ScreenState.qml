import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.services

PersistentProperties {
    id: root

    required property ShellScreen modelData

    // Drawer visibilities
    property bool bar
    property bool osd
    property bool session
    property bool launcher
    property bool dashboard
    property bool utilities
    property bool sidebar
    property string launcherPasteTarget: ""

    readonly property LauncherNavigation navigation: LauncherNavigation {
        opened: root.launcher
    }

    // Dashboard state
    property int dashboardTab
    property var lightbarEditor: null
    property date dashboardDate: new Date()

    property bool pomodoroOpen
    property bool calendarPinned
    readonly property bool pomodoroActive: Pomodoro.active

    onPomodoroActiveChanged: if (!pomodoroActive) calendarPinned = false
    onDashboardChanged: if (dashboard) pomodoroOpen = pomodoroActive && !calendarPinned

    function togglePomodoro(): void {
        pomodoroOpen = !pomodoroOpen;
        calendarPinned = !pomodoroOpen && pomodoroActive;
    }

    onLauncherChanged: {
        if (launcher)
            launcherPasteTarget = Hyprland.activeToplevel?.address ?? "";
    }
}
