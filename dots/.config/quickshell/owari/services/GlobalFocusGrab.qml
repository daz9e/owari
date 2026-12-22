pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services

/**
 * Manages a shared focus grab for dismissable/persistent shell windows.
 * On niri this is implemented via CompositorFocusGrab, which dismisses when
 * a regular window gains focus (i.e. the user clicked outside the shell).
 */
Singleton {
    id: root

    signal dismissed()

    property list<var> persistent: []
    property list<var> dismissable: []

    function dismiss() {
        root.dismissable = [];
        root.dismissed();
    }

    Component.onCompleted: {
        console.log("[GlobalFocusGrab] Initialized");
    }

    function addPersistent(window) {
        if (root.persistent.indexOf(window) === -1) {
            root.persistent.push(window);
        }
    }

    function removePersistent(window) {
        var index = root.persistent.indexOf(window);
        if (index !== -1) {
            root.persistent.splice(index, 1);
        }
    }

    function addDismissable(window) {
        if (root.dismissable.indexOf(window) === -1) {
            root.dismissable.push(window);
        }
    }

    function removeDismissable(window) {
        var index = root.dismissable.indexOf(window);
        if (index !== -1) {
            root.dismissable.splice(index, 1);
        }
    }

    function hasActive(element) {
        return element?.activeFocus || Array.from(
            element?.children
        ).some(
            (child) => hasActive(child)
        );
    }

    CompositorFocusGrab {
        id: grab
        windows: [...root.dismissable, ...root.persistent]
        active: root.dismissable.length > 0
        onCleared: () => {
            root.dismiss();
        }
    }
}
