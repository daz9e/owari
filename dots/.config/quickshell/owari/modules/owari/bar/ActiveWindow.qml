import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Item {
    id: root
    readonly property var monitor: Compositor.monitorFor(root.QsWindow.window?.screen)
    readonly property var activeWindow: Compositor.activeWindow

    property string activeWindowAddress: activeWindow?.address ?? ""
    property bool focusingThisMonitor: Compositor.focusedMonitor?.name === monitor?.name
    property var biggestWindow: Compositor.biggestWindowForWorkspace(Compositor.activeWorkspaceForOutput(root.monitor?.name)?.id ?? Compositor.activeWorkspace?.id ?? 1)

    implicitWidth: colLayout.implicitWidth

    ColumnLayout {
        id: colLayout

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: -4

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            elide: Text.ElideRight
            text: root.focusingThisMonitor && root.activeWindow && root.biggestWindow ?
                root.activeWindow.appId :
                (root.biggestWindow?.class) ?? Translation.tr("Desktop")

        }

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer0
            elide: Text.ElideRight
            text: root.focusingThisMonitor && root.activeWindow && root.biggestWindow ?
                root.activeWindow.title :
                (root.biggestWindow?.title) ?? `${Translation.tr("Workspace")} ${monitor?.activeWorkspace?.id ?? 1}`
        }

    }

}
