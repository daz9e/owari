import QtQuick
import Quickshell

import qs.modules.common
import qs.modules.owari.background
import qs.modules.owari.bar
import qs.modules.owari.cheatsheet
import qs.modules.owari.dock
import qs.modules.owari.lock
import qs.modules.owari.mediaControls
import qs.modules.owari.notificationPopup
import qs.modules.owari.onScreenDisplay
import qs.modules.owari.onScreenKeyboard
import qs.modules.owari.overview
import qs.modules.owari.polkit
import qs.modules.owari.regionSelector
import qs.modules.owari.screenCorners
import qs.modules.owari.screenTranslator
import qs.modules.owari.sessionScreen
import qs.modules.owari.sidebarLeft
import qs.modules.owari.sidebarRight
import qs.modules.owari.overlay
import qs.modules.owari.verticalBar
import qs.modules.owari.wallpaperSelector

Scope {
    PanelLoader { extraCondition: !Config.options.bar.vertical; component: Bar {} }
    PanelLoader { component: Background {} }
    PanelLoader { component: Cheatsheet {} }
    PanelLoader { extraCondition: Config.options.dock.enable; component: Dock {} }
    PanelLoader { component: Lock {} }
    PanelLoader { component: MediaControls {} }
    PanelLoader { component: NotificationPopup {} }
    PanelLoader { component: OnScreenDisplay {} }
    PanelLoader { component: OnScreenKeyboard {} }
    PanelLoader { component: Overlay {} }
    PanelLoader { component: Overview {} }
    PanelLoader { component: Polkit {} }
    PanelLoader { component: RegionSelector {} }
    PanelLoader { component: ScreenCorners {} }
    PanelLoader { component: ScreenTranslator {} }
    PanelLoader { component: SessionScreen {} }
    PanelLoader { component: SidebarLeft {} }
    PanelLoader { component: SidebarRight {} }
    PanelLoader { extraCondition: Config.options.bar.vertical; component: VerticalBar {} }
    PanelLoader { component: WallpaperSelector {} }
}
