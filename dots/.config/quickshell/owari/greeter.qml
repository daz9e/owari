//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Login screen for greetd. Preview it in a window, without logging in, with:
//   OWARI_GREETER_DEMO=1 qs -p greeter.qml
// The demo password is "demo".

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.greeter

ShellRoot {
    id: root
    readonly property bool demo: Quickshell.env("OWARI_GREETER_DEMO") === "1"

    Component.onCompleted: {
        Config.readWriteDelay = 0;
        Config.blockWrites = true;
        MaterialThemeLoader.reapplyTheme();
    }

    GreeterContext {
        id: greeterContext
        demo: root.demo
    }

    LazyLoader {
        active: root.demo
        FloatingWindow {
            title: "Owari greeter demo"
            implicitWidth: 1280
            implicitHeight: 800
            onVisibleChanged: if (!visible) Qt.quit()
            GreeterSurface {
                anchors.fill: parent
                context: greeterContext
            }
        }
    }

    Variants {
        model: root.demo ? [] : Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "quickshell:greeter"
            GreeterSurface {
                anchors.fill: parent
                context: greeterContext
            }
        }
    }
}
