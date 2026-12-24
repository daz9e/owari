//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Adjust this to make the app smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settings.components

ApplicationWindow {
    id: root
    property real contentPadding: 8
    // Pages with a parent are opened from it and are not in the sidebar
    readonly property var pages: [
        { id: "appearance", name: Translation.tr("Appearance"), icon: "palette", file: "AppearanceConfig" },
        { id: "appColors", parent: "appearance", name: Translation.tr("App colors"), icon: "format_paint", file: "AppColorsConfig" },
        { id: "fonts", parent: "appearance", name: Translation.tr("Fonts"), icon: "text_format", file: "FontsConfig" },
        { id: "waffle", parent: "appearance", name: Translation.tr("Windows 11 style"), icon: "grid_view", file: "WaffleConfig" },
        { id: "desktop", name: Translation.tr("Desktop"), icon: "desktop_windows", file: "DesktopConfig" },
        { id: "clock", parent: "desktop", name: Translation.tr("Desktop clock"), icon: "schedule", file: "ClockConfig" },
        { id: "clockDigital", parent: "clock", name: Translation.tr("Digital clock"), icon: "timer_10", file: "ClockDigitalConfig" },
        { id: "clockAnalog", parent: "clock", name: Translation.tr("Analog clock"), icon: "nest_clock_farsight_analog", file: "ClockAnalogConfig" },
        { id: "weather", parent: "desktop", name: Translation.tr("Weather"), icon: "partly_cloudy_day", file: "WeatherConfig" },
        { id: "parallax", parent: "desktop", name: Translation.tr("Wallpaper motion"), icon: "animation", file: "ParallaxConfig" },
        { id: "bar", name: Translation.tr("Bar and dock"), icon: "toast", iconRotation: 180, file: "BarConfig" },
        { id: "workspaces", parent: "bar", name: Translation.tr("Workspaces"), icon: "workspaces", file: "WorkspacesConfig" },
        { id: "barItems", parent: "bar", name: Translation.tr("Items in the bar"), icon: "widgets", file: "BarItemsConfig" },
        { id: "tray", parent: "bar", name: Translation.tr("Tray"), icon: "shelf_auto_hide", file: "TrayConfig" },
        { id: "barBehavior", parent: "bar", name: Translation.tr("Bar behavior"), icon: "visibility", file: "BarBehaviorConfig" },
        { id: "dock", parent: "bar", name: Translation.tr("Dock"), icon: "dock_to_bottom", file: "DockConfig" },
        { id: "panels", name: Translation.tr("Panels"), icon: "side_navigation", file: "PanelsConfig" },
        { id: "sidebars", parent: "panels", name: Translation.tr("Sidebars"), icon: "side_navigation", file: "SidebarsConfig" },
        { id: "corners", parent: "panels", name: Translation.tr("Screen corners"), icon: "rounded_corner", file: "CornersConfig" },
        { id: "notifications", parent: "panels", name: Translation.tr("Notifications"), icon: "notifications", file: "NotificationsConfig" },
        { id: "overlay", parent: "panels", name: Translation.tr("Overlay"), icon: "select_window", file: "OverlayConfig" },
        { id: "cheatsheet", parent: "panels", name: Translation.tr("Shortcut list"), icon: "keyboard", file: "CheatsheetConfig" },
        { id: "display", name: Translation.tr("Display and lock"), icon: "brightness_6", file: "DisplayConfig" },
        { id: "lock", parent: "display", name: Translation.tr("Lock screen"), icon: "lock", file: "LockConfig" },
        { id: "input", name: Translation.tr("Input and screenshots"), icon: "touch_app", file: "InputConfig" },
        { id: "osk", parent: "input", name: Translation.tr("On-screen keyboard"), icon: "keyboard", file: "OskConfig" },
        { id: "screenshots", parent: "input", name: Translation.tr("Screenshots"), icon: "screenshot_region", file: "ScreenshotsConfig" },
        { id: "search", name: Translation.tr("Search and apps"), icon: "search", file: "SearchConfig" },
        { id: "prefixes", parent: "search", name: Translation.tr("Search prefixes"), icon: "tag", file: "PrefixesConfig" },
        { id: "apps", parent: "search", name: Translation.tr("Default apps"), icon: "apps", file: "AppsConfig" },
        { id: "services", name: Translation.tr("AI and services"), icon: "neurology", file: "ServicesConfig" },
        { id: "dictation", parent: "services", name: Translation.tr("Voice dictation"), icon: "mic", file: "DictationConfig" },
        { id: "assistant", parent: "services", name: Translation.tr("AI assistant"), icon: "robot_2", file: "AssistantConfig" },
        { id: "general", name: Translation.tr("General"), icon: "settings", file: "GeneralConfig" },
        { id: "language", parent: "general", name: Translation.tr("Language"), icon: "language", file: "LanguageConfig" },
        { id: "time", parent: "general", name: Translation.tr("Time and date"), icon: "schedule", file: "TimeConfig" },
        { id: "sound", parent: "general", name: Translation.tr("Sound"), icon: "volume_up", file: "SoundConfig" },
        { id: "battery", parent: "general", name: Translation.tr("Battery"), icon: "battery_android_full", file: "BatteryConfig" },
        { id: "content", parent: "general", name: Translation.tr("Content"), icon: "visibility", file: "ContentConfig" },
        { id: "about", name: Translation.tr("About"), icon: "info", file: "About" }
    ]
    readonly property var topPages: pages.filter(page => !page.parent)
    property string currentPageId: "appearance"
    readonly property var currentPage: pages.find(page => page.id === currentPageId)
    readonly property string currentTopPageId: {
        let page = currentPage;
        while (page.parent) page = pages.find(other => other.id === page.parent);
        return page.id;
    }

    // Text fields save when they lose focus. Neither hiding nor closing them takes it away.
    function commitEdits() {
        root.contentItem.forceActiveFocus();
    }

    function openPage(id) {
        commitEdits();
        currentPageId = id;
    }

    function stepPage(step) {
        const index = topPages.findIndex(page => page.id === currentTopPageId);
        openPage(topPages[(index + step + topPages.length) % topPages.length].id);
    }

    function goBack() {
        if (currentPage.parent) openPage(currentPage.parent);
    }

    // Search. Pages are loaded once it is used, and their rows are looked up in the item tree.
    property bool searchUsed: false
    property int loadedPages: 0
    readonly property string query: sidebar.query.trim().toLowerCase()
    readonly property var searchResults: {
        root.loadedPages; // Search again when more pages are there
        if (query.length === 0) return [];
        const words = query.split(/\s+/);
        const results = [];
        for (let i = 0; i < pages.length; i++) {
            const page = pages[i];
            const add = (row, title, icon, section, text) => {
                const lowerTitle = title.toLowerCase();
                const haystack = `${title} ${text} ${section} ${page.name}`.toLowerCase();
                if (!words.every(word => haystack.includes(word))) return;
                const score = lowerTitle.startsWith(query) ? 0 : lowerTitle.includes(query) ? 1 : 2;
                results.push({ page, row, title, icon, score, order: results.length, subtitle: !row ? "" : section.length > 0 && section !== title ? `${page.name} › ${section}` : page.name });
            };
            const walk = (item, section) => {
                if (item.isSettingsRow) {
                    // Rows that link to a page would only repeat it
                    if (item.page === undefined && item.title.length > 0) add(item, item.title, item.icon, section, `${item.description} ${item.keywords}`);
                    return;
                }
                for (const child of item.children) walk(child, item.isSettingsCard ? item.title : section);
            };
            add(null, page.name, page.icon, "", "");
            const pageItem = pageRepeater.itemAt(i)?.item;
            if (pageItem) walk(pageItem.contentItem, "");
        }
        return results.sort((a, b) => a.score - b.score || a.order - b.order);
    }

    function openResult(result) {
        openPage(result.page.id);
        sidebar.clearSearch();
        if (!result.row) return;
        const loader = pageRepeater.itemAt(pages.findIndex(page => page.id === result.page.id));
        // Hidden for now because of another option: the page is the closest we can get
        Qt.callLater(() => {
            if (result.row.visible) loader.item.reveal(result.row);
        });
    }

    visible: true
    onClosing: {
        root.commitEdits();
        Config.flush();
        Qt.quit();
    }
    title: "Owari Settings"

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Config.readWriteDelay = 0 // Settings app always only sets one var at a time so delay isn't needed
    }

    Shortcut {
        sequences: ["Ctrl+PgDown", "Ctrl+Tab"]
        onActivated: root.stepPage(1)
    }
    Shortcut {
        sequences: ["Ctrl+PgUp", "Ctrl+Shift+Tab"]
        onActivated: root.stepPage(-1)
    }
    Shortcut {
        sequences: [StandardKey.Find]
        onActivated: sidebar.focusSearch()
    }
    Shortcut {
        sequences: [StandardKey.Back] // Alt+Left and the back key
        onActivated: root.goBack()
    }

    minimumWidth: 700
    minimumHeight: 500
    width: 1100
    height: 750
    color: Appearance.m3colors.m3background

    ColumnLayout {
        anchors {
            fill: parent
            margins: contentPadding
        }

        Item { // Titlebar
            visible: Config.options?.windows.showTitlebar
            Layout.fillWidth: true
            Layout.fillHeight: false
            implicitHeight: Math.max(titleText.implicitHeight, windowControlsRow.implicitHeight)
            StyledText {
                id: titleText
                anchors {
                    left: Config.options.windows.centerTitle ? undefined : parent.left
                    horizontalCenter: Config.options.windows.centerTitle ? parent.horizontalCenter : undefined
                    verticalCenter: parent.verticalCenter
                    leftMargin: 12
                }
                color: Appearance.colors.colOnLayer0
                text: Translation.tr("Settings")
                font {
                    family: Appearance.font.family.title
                    pixelSize: Appearance.font.pixelSize.title
                    variableAxes: Appearance.font.variableAxes.title
                }
            }
            RowLayout { // Window controls row
                id: windowControlsRow
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                RippleButton {
                    buttonRadius: Appearance.rounding.full
                    implicitWidth: 35
                    implicitHeight: 35
                    onClicked: root.close()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "close"
                        iconSize: 20
                    }
                }
            }
        }

        RowLayout { // Sidebar and page
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.contentPadding

            SettingsSidebar {
                id: sidebar
                Layout.fillHeight: true
                pages: root.topPages
                currentPageId: root.currentTopPageId
                results: root.searchResults
                compact: root.width < 900
                onPageRequested: id => root.openPage(id)
                onResultRequested: result => root.openResult(result)
                onSearchStarted: root.searchUsed = true
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Repeater {
                    id: pageRepeater
                    model: root.pages

                    Loader {
                        id: pageLoader
                        required property var modelData
                        readonly property bool current: root.currentPageId === modelData.id
                        property bool wasOpened: false

                        width: parent.width
                        height: parent.height
                        active: Config.ready && (wasOpened || (root.searchUsed))
                        // Only what is loaded for search may take its time
                        asynchronous: !wasOpened
                        visible: current
                        source: `modules/settings/${modelData.file}.qml`
                        onLoaded: root.loadedPages++

                        Component.onCompleted: if (current) wasOpened = true
                        onCurrentChanged: {
                            if (!current) return;
                            wasOpened = true;
                            enterAnim.restart();
                        }

                        Binding {
                            target: pageLoader.item
                            property: "canGoBack"
                            value: true
                            when: pageLoader.item !== null && pageLoader.modelData.parent !== undefined
                        }
                        Connections {
                            target: pageLoader.item
                            ignoreUnknownSignals: true
                            function onBackRequested() {
                                root.goBack();
                            }
                        }

                        ParallelAnimation {
                            id: enterAnim
                            NumberAnimation {
                                target: pageLoader
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 200
                            }
                            NumberAnimation {
                                target: pageLoader
                                property: "y"
                                from: 20
                                to: 0
                                duration: Appearance.animation.elementMoveEnter.duration
                                easing.type: Appearance.animation.elementMoveEnter.type
                                easing.bezierCurve: Appearance.animation.elementMoveEnter.bezierCurve
                            }
                        }
                    }
                }
            }
        }
    }
}
