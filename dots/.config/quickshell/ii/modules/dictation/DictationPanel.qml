import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.modules.common

/**
 * Voice dictation capsule. Panel-family independent, loaded from shell.qml.
 * IPC: qs -c ii ipc call dictation toggle|start|stop|cancel
 */
Scope {
    id: root

    property bool shown: false
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Compositor.focusedMonitor?.name) ?? Quickshell.screens[0]

    Connections {
        target: Dictation
        function onActiveChanged() {
            if (Dictation.active) {
                capsuleWindow.screen = root.focusedScreen;
                root.shown = true;
            }
        }
    }

    PanelWindow {
        id: capsuleWindow
        visible: root.shown
        color: "transparent"

        WlrLayershell.namespace: "quickshell:dictation"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusiveZone: 0

        anchors.top: true
        implicitWidth: capsule.implicitWidth + Appearance.sizes.elevationMargin * 2
        implicitHeight: capsule.implicitHeight + Appearance.sizes.elevationMargin * 2

        // Explicit geometry: the capsule background resizes around its center
        readonly property rect capsuleRect: {
            const bg = capsule.background;
            bg.x; bg.y; bg.width; bg.height; bg.scale;
            const p = bg.mapToItem(null, 0, 0);
            const s = bg.scale;
            return Qt.rect(p.x, p.y, bg.width * s, bg.height * s);
        }
        mask: Region {
            x: capsuleWindow.capsuleRect.x
            y: capsuleWindow.capsuleRect.y
            width: capsuleWindow.capsuleRect.width
            height: capsuleWindow.capsuleRect.height
        }
        BackgroundEffect.blurRegion: Region {
            x: capsuleWindow.capsuleRect.x
            y: capsuleWindow.capsuleRect.y
            width: Appearance.backgroundBlur ? capsuleWindow.capsuleRect.width : 0
            height: capsuleWindow.capsuleRect.height
            radius: capsuleWindow.capsuleRect.height / 2
        }

        DictationCapsule {
            id: capsule
            anchors.centerIn: parent
            onClosed: root.shown = false
            onClicked: Dictation.toggle()
        }
    }

    IpcHandler {
        target: "dictation"

        function toggle(): void {
            Dictation.toggle();
        }
        function start(): void {
            Dictation.start();
        }
        function stop(): void {
            Dictation.stop();
        }
        function cancel(): void {
            Dictation.cancel();
        }
        function status(): string {
            return JSON.stringify({
                phase: Dictation.phase,
                level: Number(Dictation.level.toFixed(3)),
                elapsed: Dictation.elapsedSeconds,
                lastRecording: Dictation.lastRecording,
                lastDuration: Dictation.lastDuration,
                lastText: Dictation.lastText
            });
        }
        function cycleAnimation(): string {
            Dictation.cycleAnimation();
            return Dictation.animation;
        }
        function setAnimation(name: string): void {
            Dictation.animationOverride = name;
        }
    }
}
