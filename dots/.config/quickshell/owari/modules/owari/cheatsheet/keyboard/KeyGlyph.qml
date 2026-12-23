pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell

/**
 * What a keybind does, as a picture: an animated scene, an app icon or a symbol.
 * Only scenes move, icons stay still.
 */
Item {
    id: root
    required property var visual // from keyActions.resolve()
    property bool playing: false
    property bool destructive: false
    property real size: 40

    implicitWidth: loader.implicitWidth
    implicitHeight: size

    Loader {
        id: loader
        anchors.centerIn: parent
        sourceComponent: root.visual.kind === "scene" ? sceneComponent : root.visual.kind === "app" ? appComponent : symbolComponent
    }

    Component {
        id: sceneComponent
        KeyScene {
            scene: root.visual
            playing: root.playing
            implicitHeight: root.size
            accent: root.destructive ? Appearance.colors.colError : Appearance.colors.colPrimary
            onAccent: root.destructive ? Appearance.colors.colOnError : Appearance.colors.colOnPrimary
        }
    }
    Component {
        id: appComponent
        AppIcon {
            implicitSize: root.size
            source: Quickshell.iconPath(root.visual.icon, "application-x-executable")
        }
    }
    Component {
        id: symbolComponent
        MaterialSymbol {
            text: root.visual.symbol
            iconSize: root.size * 0.8
            color: root.destructive ? Appearance.colors.colError : Appearance.colors.colOnLayer2
        }
    }
}
