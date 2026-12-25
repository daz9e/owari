import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight

SidebarPage {
    id: root
    title: Translation.tr("Display")
    readonly property var brightnessMonitor: Brightness.getMonitorForScreen(root.QsWindow.window?.screen)

    SidebarGroup {
        title: Translation.tr("Brightness")
        SidebarRow {
            icon: "light_mode"
            clickable: false
            SidebarSlider {
                value: root.brightnessMonitor?.brightness ?? 0
                onMoved: root.brightnessMonitor?.setBrightness(value)
            }
        }
        SidebarRow {
            icon: "contrast"
            title: Translation.tr("Gamma")
            subtitle: `${Math.round(NightLight.gamma)}%`
            clickable: false
            SidebarSlider {
                Layout.preferredWidth: 220
                from: NightLight.gammaLowerLimit
                to: 100
                value: NightLight.gamma
                tooltipContent: `${Math.round(value)}%`
                onMoved: NightLight.setGamma(value)
            }
        }
        SidebarRow {
            icon: "flash_off"
            title: Translation.tr("Anti-flashbang")
            subtitle: Translation.tr("Dims the screen for bright windows")
            onClicked: Config.options.light.antiFlashbang.enable = !Config.options.light.antiFlashbang.enable
            StyledSwitch {
                checked: Config.options.light.antiFlashbang.enable
                onToggled: Config.options.light.antiFlashbang.enable = checked
            }
        }
    }
    SidebarGroup {
        title: Translation.tr("Night Light")
        SidebarRow {
            tone: 1
            icon: "nightlight"
            on: NightLight.temperatureActive
            title: Translation.tr("Enable now")
            onClicked: NightLight.toggleTemperature()
            StyledSwitch {
                checked: NightLight.temperatureActive
                onToggled: NightLight.toggleTemperature(checked)
            }
        }
        SidebarRow {
            tone: 1
            icon: "night_sight_auto"
            title: Translation.tr("Automatic")
            subtitle: `${NightLight.from} – ${NightLight.to}`
            onClicked: Config.options.light.night.automatic = !Config.options.light.night.automatic
            StyledSwitch {
                checked: Config.options.light.night.automatic
                onToggled: Config.options.light.night.automatic = checked
            }
        }
        SidebarRow {
            tone: 1
            icon: "thermostat"
            title: Translation.tr("Intensity")
            subtitle: `${Config.options.light.night.colorTemperature}K`
            clickable: false
            SidebarSlider {
                Layout.preferredWidth: 220
                from: 6500
                to: 1200
                value: Config.options.light.night.colorTemperature
                tooltipContent: `${Math.round(value)}K`
                onMoved: Config.options.light.night.colorTemperature = Math.round(value)
            }
        }
    }
}
