import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Workspaces")

    readonly property var workspaces: Config.options.bar.workspaces

    SettingsCard {
        SettingsSwitch {
            key: "bar.workspaces.enable"
            icon: "check_circle"
            title: Translation.tr("Show workspaces in the bar")
        }
        SettingsSlider {
            visible: !root.workspaces.enable
            key: "bar.notchWidth"
            icon: "width"
            title: Translation.tr("Gap in the middle instead")
            description: Translation.tr("Leaves room for a camera notch")
            from: 0
            to: 500
            stepSize: 10
            percent: false
            suffix: " px"
        }
    }

    SettingsCard {
        visible: root.workspaces.enable
        title: Translation.tr("Look")

        SettingsSlider {
            key: "bar.workspaces.shown"
            icon: "view_column"
            title: Translation.tr("Shown at once")
            from: 1
            to: 30
            stepSize: 1
            percent: false
        }
        SettingsSwitch {
            key: "bar.workspaces.showAppIcons"
            icon: "apps"
            title: Translation.tr("App icons")
        }
        SettingsSwitch {
            visible: root.workspaces.showAppIcons
            key: "bar.workspaces.monochromeIcons"
            icon: "colors"
            title: Translation.tr("Tint app icons")
        }
    }

    SettingsCard {
        visible: root.workspaces.enable
        title: Translation.tr("Numbers")

        SettingsSwitch {
            key: "bar.workspaces.alwaysShowNumbers"
            icon: "counter_1"
            title: Translation.tr("Always show numbers")
            description: Translation.tr("For workspaces without an app icon")
        }
        SettingsDropdown {
            key: "bar.workspaces.numberMap"
            icon: "123"
            title: Translation.tr("Number style")
            currentValue: (value?.length ?? 0) > 0 ? value : SettingsStore.getDefault(key)
            options: [
                { value: SettingsStore.getDefault("bar.workspaces.numberMap"), displayName: "1, 2, 3" },
                { value: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX"], displayName: "I, II, III" },
                { value: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十"], displayName: "一, 二, 三" }
            ]
        }
        SettingsSwitch {
            key: "bar.workspaces.useNerdFont"
            icon: "emoji_symbols"
            title: Translation.tr("Use the Nerd Font")
            description: Translation.tr("For number styles with icons, set in the config file")
        }
    }
}
