import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Bar behavior")

    readonly property var autoHide: Config.options.bar.autoHide
    readonly property var screenNames: Array.from(Config.options.bar.screenList) // Empty: all of them

    function toggleScreen(name) {
        const connected = Quickshell.screens.map(screen => screen.name);
        const current = screenNames.length > 0 ? screenNames : connected;
        const next = current.includes(name) ? current.filter(other => other !== name) : [...current, name];
        if (!connected.some(other => next.includes(other))) return; // One has to stay
        Config.options.bar.screenList = connected.every(other => next.includes(other)) ? [] : next;
    }

    SettingsCard {
        title: Translation.tr("Hiding")

        SettingsSwitch {
            key: "bar.autoHide.enable"
            icon: "visibility_off"
            title: Translation.tr("Hide automatically")
        }
        SettingsSwitch {
            visible: root.autoHide.enable
            key: "bar.autoHide.pushWindows"
            icon: "vertical_align_bottom"
            title: Translation.tr("Move windows aside when it appears")
        }
        SettingsSlider {
            visible: root.autoHide.enable
            key: "bar.autoHide.hoverRegionWidth"
            icon: "highlight_mouse_cursor"
            title: Translation.tr("Edge that reveals it")
            from: 1
            to: 30
            stepSize: 1
            percent: false
            suffix: " px"
        }
    }

    SettingsCard {
        visible: Quickshell.screens.length > 1 || root.screenNames.length > 0
        title: Translation.tr("Monitors")

        Repeater {
            model: Quickshell.screens
            SettingsRow {
                id: screenRow
                required property var modelData
                readonly property bool shown: root.screenNames.length === 0 || root.screenNames.includes(modelData.name)
                icon: "monitor"
                title: modelData.name
                description: modelData.model
                clickable: true
                onClicked: root.toggleScreen(modelData.name)

                StyledSwitch {
                    checked: screenRow.shown
                    onToggled: {
                        root.toggleScreen(screenRow.modelData.name);
                        checked = Qt.binding(() => screenRow.shown); // The last one stays on
                    }
                }
            }
        }
    }

    SettingsCard {
        title: Translation.tr("Pointer")

        SettingsSwitch {
            key: "bar.tooltips.clickToShow"
            icon: "ads_click"
            title: Translation.tr("Click for details")
            description: Translation.tr("Instead of only pointing at an item")
        }
        SettingsSwitch {
            key: "interactions.deadPixelWorkaround.enable"
            icon: "border_right"
            title: Translation.tr("Reach the last pixel")
            description: Translation.tr("Turn on if the bar does not react at the very edge of the screen")
        }
    }
}
