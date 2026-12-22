import QtQuick
import Quickshell.Wayland
import qs.services
import qs.modules.common as C

NestableObject {
    id: root

    required property var monitor
    readonly property var liveMonitorData: Compositor.monitorFor({ name: root.monitor?.name }) ?? root.monitor
    readonly property var activeWindow: Compositor.activeWindow
    readonly property int activeWorkspace: monitor?.activeWorkspace?.id ?? 1
    readonly property bool currentWorkspaceNotFake: activeWindow !== null
    readonly property int fakeWorkspace: currentWorkspaceNotFake ? -9999 : activeWorkspace
    readonly property int shownCount: C.Config.options.bar.workspaces.shown
    readonly property int group: Math.floor((activeWorkspace - 1) / shownCount)
    readonly property string specialWorkspaceName: "special"
    readonly property bool specialWorkspaceActive: Compositor.specialWorkspaceActive
        && (!Compositor.specialWorkspace?.output || !root.monitor?.name || Compositor.specialWorkspace.output === root.monitor.name)

    property list<bool> occupied: []
    property list<var> biggestWindow: occupied.map((_, index) => {
        const wsId = getWorkspaceIdAt(index);
        return root.biggestWindowForWorkspace(wsId);
    })

    function getWorkspaceId(group, index) {
        return group * root.shownCount + index + 1;
    }
    function getWorkspaceIdAt(index) {
        return root.getWorkspaceId(root.group, index);
    }

    function biggestWindowForWorkspace(wsId) {
        const monitorName = root.monitor?.name;
        const windowsInWorkspace = Compositor.windows.filter(w =>
            w.workspace.id === wsId && (!monitorName || w.monitor === monitorName)
        );
        return windowsInWorkspace.reduce((maxWin, win) => {
            const maxArea = (maxWin?.size?.[0] ?? 0) * (maxWin?.size?.[1] ?? 0);
            const winArea = (win?.size?.[0] ?? 0) * (win?.size?.[1] ?? 0);
            return winArea > maxArea ? win : maxWin;
        }, null);
    }

    function updateWorkspaceOccupied() {
        const monitorName = root.monitor?.name;
        root.occupied = Array.from({
            length: root.shownCount
        }, (_, i) => {
            const thisWorkspaceId = getWorkspaceId(root.group, i);
            const ws = Compositor.workspaces.find(w => w.id === thisWorkspaceId && (!monitorName || w.output === monitorName));
            if (!ws)
                return false;
            // Regular niri workspaces are dynamic; named "1".."10" workspaces are always
            // present, so treat them as occupied only when active or containing windows.
            const hasWindow = Compositor.windows.some(w => w.monitor === monitorName && w.workspace.id === thisWorkspaceId);
            return ws.active || hasWindow;
        });
    }

    Component.onCompleted: updateWorkspaceOccupied()

    Connections {
        target: Compositor
        function onWorkspacesChanged() {
            root.updateWorkspaceOccupied();
        }
        function onWindowsChanged() {
            root.updateWorkspaceOccupied();
        }
        function onActiveWorkspaceChanged() {
            root.updateWorkspaceOccupied();
        }
    }

    onGroupChanged: {
        updateWorkspaceOccupied();
    }
}
