import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Items in the bar")

    readonly property var bar: Config.options.bar

    SettingsCard {
        visible: root.bar.vertical

        SettingsRow {
            icon: "info"
            title: Translation.tr("The bar is vertical")
            description: Translation.tr("It has no room for buttons and weather, and always shows the system load the same way")
        }
    }

    SettingsCard {
        title: Translation.tr("Buttons")

        SettingsChoice {
            key: "bar.topLeftIcon"
            icon: "star"
            title: Translation.tr("Sidebar button icon")
            options: [
                { value: "spark", displayName: Translation.tr("Spark") },
                { value: "distro", displayName: Translation.tr("Distro logo") }
            ]
        }
        SettingsSwitch {
            key: "bar.utilButtons.showScreenSnip"
            icon: "content_cut"
            title: Translation.tr("Screenshot")
        }
        SettingsSwitch {
            key: "bar.utilButtons.showScreenRecord"
            icon: "videocam"
            title: Translation.tr("Screen recording")
        }
        SettingsSwitch {
            key: "bar.utilButtons.showColorPicker"
            icon: "colorize"
            title: Translation.tr("Color picker")
        }
        SettingsSwitch {
            key: "bar.utilButtons.showKeyboardToggle"
            icon: "keyboard"
            title: Translation.tr("On-screen keyboard")
        }
        SettingsSwitch {
            key: "bar.utilButtons.showMicToggle"
            icon: "mic"
            title: Translation.tr("Microphone")
        }
        SettingsSwitch {
            key: "bar.utilButtons.showDarkModeToggle"
            icon: "dark_mode"
            title: Translation.tr("Dark mode")
        }
        SettingsSwitch {
            key: "bar.utilButtons.showPerformanceProfileToggle"
            icon: "speed"
            title: Translation.tr("Power profile")
        }
    }

    SettingsCard {
        title: Translation.tr("Information")

        SettingsSwitch {
            key: "bar.verbose"
            icon: "calendar_today"
            title: Translation.tr("Date and buttons")
            description: Translation.tr("Turn off for a shorter bar")
        }
        SettingsSwitch {
            key: "bar.activeWindow.showIcon"
            icon: "web_asset"
            title: Translation.tr("Icon of the active app")
            description: Translation.tr("In a terminal, shows the program running inside it")
        }
        SettingsSwitch {
            key: "bar.showMedia"
            icon: "music_note"
            title: Translation.tr("Playing media")
        }
        SettingsSwitch {
            key: "media.filterDuplicatePlayers"
            icon: "filter_list"
            title: Translation.tr("Hide duplicate players")
            description: Translation.tr("When a browser reports the same media twice")
        }
        SettingsSwitch {
            key: "bar.indicators.notifications.showUnreadCount"
            icon: "counter_2"
            title: Translation.tr("Number of unread notifications")
        }
    }

    SettingsCard {
        title: Translation.tr("System load")

        SettingsSwitch {
            key: "bar.resources.alwaysShowCpu"
            icon: "planner_review"
            title: Translation.tr("Always show the processor")
            description: Translation.tr("Otherwise only while no media plays")
        }
        SettingsSwitch {
            key: "bar.resources.alwaysShowSwap"
            icon: "swap_horiz"
            title: Translation.tr("Always show swap")
            description: Translation.tr("Otherwise only while no media plays")
        }
        SettingsSlider {
            key: "bar.resources.cpuWarningThreshold"
            icon: "warning"
            title: Translation.tr("Processor warning at")
            from: 10
            to: 100
            stepSize: 5
            percent: false
            suffix: "%"
        }
        SettingsSlider {
            key: "bar.resources.memoryWarningThreshold"
            icon: "memory"
            title: Translation.tr("Memory warning at")
            from: 10
            to: 100
            stepSize: 5
            percent: false
            suffix: "%"
        }
        SettingsSlider {
            key: "bar.resources.swapWarningThreshold"
            icon: "swap_horiz"
            title: Translation.tr("Swap warning at")
            from: 10
            to: 100
            stepSize: 5
            percent: false
            suffix: "%"
        }
        SettingsSlider {
            key: "resources.updateInterval"
            icon: "update"
            title: Translation.tr("Refresh every")
            from: 500
            to: 10000
            stepSize: 500
            valueText: Translation.tr("%1 s").arg(Number(((value ?? 0) / 1000).toFixed(2)))
        }
        SettingsSlider {
            key: "resources.historyLength"
            icon: "show_chart"
            title: Translation.tr("Points in graphs")
            from: 10
            to: 300
            stepSize: 10
            percent: false
        }
    }

    SettingsCard {
        title: Translation.tr("AI subscriptions")

        SettingsSwitch {
            key: "bar.aiUsage.enable"
            icon: "neurology"
            title: Translation.tr("Show used limits")
            description: Translation.tr("For Claude, Codex, OpenCode Go, GitHub Copilot, Z.AI and Kimi. Uses the logins of their tools, OpenCode and pi")
        }
        SettingsSlider {
            visible: root.bar.aiUsage.enable
            key: "bar.aiUsage.warningThreshold"
            icon: "warning"
            title: Translation.tr("Warn at")
            from: 10
            to: 100
            stepSize: 5
            percent: false
            suffix: "%"
        }
        SettingsSlider {
            visible: root.bar.aiUsage.enable
            key: "bar.aiUsage.fetchInterval"
            icon: "update"
            title: Translation.tr("Refresh every")
            from: 1
            to: 60
            stepSize: 1
            valueText: Translation.tr("%1 min").arg(value)
        }
    }
}
