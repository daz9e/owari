import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Bar and dock")

    readonly property var bar: Config.options.bar

    function move(vertical, atEnd) {
        bar.vertical = vertical;
        bar.bottom = atEnd;
    }

    SettingsCard {
        title: Translation.tr("Look")

        SettingsChoice {
            icon: "toast"
            title: Translation.tr("Position")
            currentValue: (root.bar.vertical ? 2 : 0) + (root.bar.bottom ? 1 : 0)
            onEdited: newValue => root.move(newValue >= 2, newValue % 2 === 1)
            options: [
                { value: 0, displayName: Translation.tr("Top") },
                { value: 1, displayName: Translation.tr("Bottom") },
                { value: 2, displayName: Translation.tr("Left") },
                { value: 3, displayName: Translation.tr("Right") }
            ]
        }
        SettingsChoice {
            key: "bar.cornerStyle"
            icon: "rounded_corner"
            title: Translation.tr("Shape")
            options: [
                { value: 0, displayName: Translation.tr("Hugs the screen") },
                { value: 1, displayName: Translation.tr("Floating") },
                { value: 2, displayName: Translation.tr("Plain") }
            ]
        }
        SettingsSwitch {
            key: "bar.showBackground"
            icon: "format_color_fill"
            title: Translation.tr("Background")
        }
        SettingsSwitch {
            visible: root.bar.showBackground && root.bar.cornerStyle === 1
            key: "bar.floatStyleShadow"
            icon: "ev_shadow"
            title: Translation.tr("Shadow")
        }
        SettingsChoice {
            key: "bar.borderless"
            icon: "split_scene"
            title: Translation.tr("Groups")
            options: [
                { value: false, displayName: Translation.tr("Pills") },
                { value: true, displayName: Translation.tr("Lines between") }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Content")

        SettingsLink {
            page: "workspaces"
            description: root.bar.workspaces.enable ? Translation.tr("Shown") : Translation.tr("Hidden")
        }
        SettingsLink {
            page: "barItems"
            description: Translation.tr("Buttons, media, system load and more")
        }
        SettingsLink {
            page: "tray"
            description: Translation.tr("Icons of running apps")
        }
    }

    SettingsCard {
        title: Translation.tr("Behavior")

        SettingsLink {
            page: "barBehavior"
            description: root.bar.autoHide.enable ? Translation.tr("Hides automatically") : Translation.tr("Always visible")
        }
        SettingsLink {
            page: "dock"
            description: Config.options.dock.enable ? Translation.tr("On") : Translation.tr("Off")
        }
    }
}
