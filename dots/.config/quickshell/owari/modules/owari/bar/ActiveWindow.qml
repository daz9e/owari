import qs.services
import qs.modules.common
import qs.modules.common.models
import qs.modules.common.widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

Item {
    id: root
    readonly property var monitor: Compositor.monitorFor(root.QsWindow.window?.screen)
    readonly property var activeWindow: Compositor.activeWindow

    property string activeWindowAddress: activeWindow?.address ?? ""
    property bool focusingThisMonitor: Compositor.focusedMonitor?.name === monitor?.name
    property var biggestWindow: Compositor.biggestWindowForWorkspace(Compositor.activeWorkspaceForOutput(root.monitor?.name)?.id ?? Compositor.activeWorkspace?.id ?? 1)

    readonly property var shownWindow: root.focusingThisMonitor && root.activeWindow && root.biggestWindow ? root.activeWindow : root.biggestWindow
    readonly property bool showIcon: Config.options.bar.activeWindow.showIcon
    readonly property string windowClass: root.shownWindow?.class ?? ""
    readonly property string appName: terminalProgram.name || root.windowClass

    // The program in the terminal, then the window itself, then the logo of the distro. Plain logos look best at this size.
    readonly property string programLogo: AppIcons.find(root.appName)
    readonly property string programIcon: terminalProgram.name ? AppIcons.findDesktopIcon(terminalProgram.name) : ""
    readonly property string windowLogo: AppIcons.find(root.windowClass)
    readonly property string windowIcon: AppIcons.findWindowIcon(root.windowClass)
    readonly property string logo: root.programLogo || (root.programIcon ? "" : root.windowLogo)
    readonly property string desktopIcon: root.logo ? "" : (root.programIcon || root.windowIcon)

    implicitWidth: colLayout.implicitWidth + (root.showIcon ? appIcon.width + colLayout.anchors.leftMargin : 0)

    TerminalProgram {
        id: terminalProgram
        enabled: root.showIcon
        appId: root.shownWindow?.class ?? ""
        pid: root.shownWindow?.pid ?? 0
    }

    Item {
        id: appIcon
        visible: root.showIcon
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        width: 14
        height: 14

        CustomIcon {
            visible: root.desktopIcon === ""
            anchors.centerIn: parent
            width: AppIcons.opticalSize(root.logo, 12)
            height: width
            iconFolder: ""
            source: root.logo || `file://${AppIcons.bundledFolder}/${SystemInfo.distroIcon}.svg`
            colorize: true
            color: Appearance.colors.colSubtext
        }

        Loader {
            active: root.desktopIcon !== ""
            anchors.centerIn: parent
            width: 12
            height: 12
            sourceComponent: Item {
                IconImage {
                    id: desktopIconImage
                    anchors.fill: parent
                    visible: false // The effect draws it
                    source: Quickshell.iconPath(root.desktopIcon, true)
                }
                MultiEffect {
                    anchors.fill: parent
                    source: desktopIconImage
                    saturation: -1
                    colorization: 0.5
                    brightness: Appearance.m3colors.darkmode ? 0.25 : 0 // Dark icons are lost on a dark bar
                    colorizationColor: Appearance.colors.colSubtext
                }
            }
        }
    }

    ColumnLayout {
        id: colLayout

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: root.showIcon ? appIcon.right : parent.left
        anchors.leftMargin: root.showIcon ? 8 : 0
        anchors.right: parent.right
        spacing: -4

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            elide: Text.ElideRight
            text: root.shownWindow ? root.appName : Translation.tr("Desktop")

        }

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer0
            elide: Text.ElideRight
            text: root.shownWindow?.title ?? `${Translation.tr("Workspace")} ${monitor?.activeWorkspace?.id ?? 1}`
        }

    }

}
