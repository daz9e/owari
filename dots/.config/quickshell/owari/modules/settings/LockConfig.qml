import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Lock screen")

    SettingsCard {
        title: Translation.tr("Look")

        SettingsSwitch {
            key: "lock.blur.enable"
            icon: "blur_on"
            title: Translation.tr("Blur the wallpaper")
        }
        SettingsSlider {
            visible: Config.options.lock.blur.enable
            key: "lock.blur.radius"
            icon: "blur_medium"
            title: Translation.tr("Blur strength")
            from: 1
            to: 100
            stepSize: 1
            percent: false
        }
        SettingsSlider {
            visible: Config.options.lock.blur.enable
            key: "lock.blur.extraZoom"
            icon: "loupe"
            title: Translation.tr("Wallpaper zoom")
            from: 1
            to: 1.5
        }
        SettingsSwitch {
            key: "lock.centerClock"
            icon: "center_focus_weak"
            title: Translation.tr("Clock in the middle")
        }
        SettingsSwitch {
            key: "lock.showLockedText"
            icon: "info"
            title: Translation.tr("Show \"Locked\"")
        }
        SettingsSwitch {
            key: "lock.materialShapeChars"
            icon: "shapes"
            title: Translation.tr("Shapes instead of dots for the password")
        }
    }

    SettingsCard {
        title: Translation.tr("Security")

        SettingsSwitch {
            key: "lock.launchOnStartup"
            icon: "login"
            title: Translation.tr("Lock right after login")
            description: Translation.tr("For logging in without a login screen")
        }
        SettingsSwitch {
            key: "lock.security.unlockKeyring"
            icon: "key_vertical"
            title: Translation.tr("Unlock the keyring too")
            description: Translation.tr("Browsers and the AI sidebar keep passwords in it")
        }
        SettingsSwitch {
            key: "lock.security.requirePasswordToPower"
            icon: "settings_power"
            title: Translation.tr("Ask for the password to power off or restart")
            description: Translation.tr("Holding the power button still works")
        }
    }
}
