pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Item { // Window
    id: root
    property var toplevel
    property var windowData
    property var monitorData
    property var scale: 0.18
    property var widgetMonitor
    property var widgetMonitorId: widgetMonitor?.name ?? ""
    property real xOffset: 0
    property real yOffset: 0
    property bool restrictToWorkspace: true

    property real initX: Math.max((windowData?.localAt?.[0] ?? 0) * root.scale, 0) + xOffset
    property real initY: Math.max((windowData?.localAt?.[1] ?? 0) * root.scale, 0) + yOffset

    property var targetWindowWidth: Math.max(24, (windowData?.size?.[0] ?? 200) * scale)
    property var targetWindowHeight: Math.max(24, (windowData?.size?.[1] ?? 120) * scale)
    property bool hovered: false
    property bool pressed: false

    property bool centerIcons: Config.options.overview.centerIcons
    property real iconGapRatio: 0.06
    property real iconToWindowRatio: centerIcons ? 0.35 : 0.15
    property real xwaylandIndicatorToIconRatio: 0.35
    property real iconToWindowRatioCompact: 0.6
    property string iconPath: Quickshell.iconPath(AppSearch.guessIcon(windowData?.class), "image-missing")
    property bool compactMode: Appearance.font.pixelSize.smaller * 4 > targetWindowHeight || Appearance.font.pixelSize.smaller * 4 > targetWindowWidth

    property bool indicateXWayland: windowData?.xwayland ?? false

    x: initX
    y: initY
    width: targetWindowWidth
    height: targetWindowHeight
    opacity: (!widgetMonitorId || (windowData?.monitor ?? "") == widgetMonitorId) ? 1 : 0.4
    z: windowData?.floating ? 2 : 1

    property real topLeftRadius: Appearance.rounding.small
    property real topRightRadius: Appearance.rounding.small
    property real bottomLeftRadius: Appearance.rounding.small
    property real bottomRightRadius: Appearance.rounding.small

    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: root.width
            height: root.height
            topLeftRadius: root.topLeftRadius
            topRightRadius: root.topRightRadius
            bottomRightRadius: root.bottomRightRadius
            bottomLeftRadius: root.bottomLeftRadius
        }
    }

    Behavior on x {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }
    Behavior on y {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }
    Behavior on width {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }
    Behavior on height {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }

    // Window card background (niri does not expose per-window screencopy to
    // third-party shells, so we render a clean app-icon card instead of a
    // live preview).
    Rectangle {
        id: windowBackground
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomRightRadius: root.bottomRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        color: pressed ? ColorUtils.transparentize(Appearance.colors.colLayer2Active, 0.5) :
            hovered ? ColorUtils.transparentize(Appearance.colors.colLayer2Hover, 0.7) :
            ColorUtils.transparentize(Appearance.colors.colLayer2, 0.15)
        border.color: ColorUtils.transparentize(Appearance.m3colors.m3outline, 0.88)
        border.width: 1
    }

    StyledImage {
        id: windowIcon
        property real baseSize: Math.min(root.targetWindowWidth, root.targetWindowHeight)
        anchors {
            top: root.centerIcons ? undefined : parent.top
            left: root.centerIcons ? undefined : parent.left
            centerIn: root.centerIcons ? parent : undefined
            margins: baseSize * root.iconGapRatio
        }
        property var iconSize: baseSize * (root.compactMode ? root.iconToWindowRatioCompact : root.iconToWindowRatio)
        mipmap: true
        Layout.alignment: Qt.AlignHCenter
        source: root.iconPath
        width: iconSize
        height: iconSize

        Behavior on width {
            animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
        }
        Behavior on height {
            animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
        }
    }
}
