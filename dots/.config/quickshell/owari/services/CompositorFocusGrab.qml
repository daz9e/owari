import QtQuick
import Quickshell

/**
 * Focus-grab replacement for niri (which has no hyprland_focus_grab_v1).
 *
 * Niri gives layer-shell surfaces keyboard focus on demand. When the user
 * clicks a regular window while a popup is open, niri reports the new focused
 * window; we treat that as dismissing the popup, matching CompositorFocusGrab's
 * previous "clear on outside click" behaviour.
 */
Item {
    id: root

    property bool active: false
    property list<var> windows: []
    property bool armed: false
    property int lastWorkspaceId: -1

    signal cleared()

    onActiveChanged: {
        root.armed = root.active;
        if (root.active)
            root.lastWorkspaceId = Compositor.activeWorkspace?.id ?? -1;
    }

    Connections {
        target: Compositor
        function onWindowFocusChanged(win) {
            if (!root.active || !root.armed || !win)
                return;
            root.armed = false;
            root.active = false;
            root.cleared();
        }
        function onActiveWorkspaceChanged() {
            if (!root.active || !root.armed)
                return;
            const id = Compositor.activeWorkspace?.id ?? -1;
            if (id === root.lastWorkspaceId)
                return;
            // An actual workspace switch dismisses transient popups.
            root.lastWorkspaceId = id;
            root.armed = false;
            root.active = false;
            root.cleared();
        }
    }
}
