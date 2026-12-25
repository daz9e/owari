pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight
import qs.modules.owari.sidebarRight.notifications

ColumnLayout {
    id: root
    readonly property var brightnessMonitor: Brightness.getMonitorForScreen(root.QsWindow.window?.screen)
    readonly property string query: searchField.text.trim().toLowerCase()
    readonly property bool searching: query.length > 0
    property int selectedResult: 0
    property bool editingToggles: false
    readonly property var chosenToggles: Array.from(Config.options.sidebar.toggles)
    signal pageRequested(string page)

    spacing: 16 // Between sections, the blocks of a section are closer to each other
    onQueryChanged: selectedResult = 0

    component ToggleButton: SidebarIconButton {
        Layout.fillWidth: true
        implicitHeight: 48
        colBackground: Appearance.colors.colLayer2
        colBackgroundHover: Appearance.colors.colLayer2Hover
        colRipple: Appearance.colors.colLayer2Active
    }

    function focusSearch() {
        editingToggles = false; // The sidebar has just been opened
        searchField.clear();
        searchField.forceActiveFocus();
    }

    function openSettings() {
        GlobalStates.sidebarRightOpen = false;
        Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]);
    }

    function reload() {
        Compositor.reloadConfig();
        Quickshell.reload(true);
    }

    // Search

    // By the names used in the config
    readonly property var toggleModels: ({
        idleInhibitor: idleToggle,
        nightLight: nightLightToggle,
        darkMode: darkModeToggle,
        mic: micToggle,
        powerProfile: powerToggle,
        notifications: notificationToggle,
        easyEffects: easyEffectsToggle,
        onScreenKeyboard: keyboardToggle,
        screenSnip: snipToggle,
        colorPicker: colorToggle,
        musicRecognition: musicToggle
    })
    NightLightToggle { id: nightLightToggle }
    IdleInhibitorToggle { id: idleToggle }
    NotificationToggle { id: notificationToggle }
    DarkModeToggle { id: darkModeToggle }
    MicToggle { id: micToggle }
    PowerProfilesToggle { id: powerToggle }
    EasyEffectsToggle { id: easyEffectsToggle }
    OnScreenKeyboardToggle { id: keyboardToggle }
    ScreenSnipToggle { id: snipToggle }
    ColorPickerToggle { id: colorToggle }
    MusicRecognitionToggle { id: musicToggle }

    readonly property var results: {
        if (!searching) return [];
        const page = (id, icon, title) => ({ icon, title, subtitle: Translation.tr("Open page"), run: () => root.pageRequested(id) });
        const entries = [
            page("wifi", "wifi", Translation.tr("Wi-Fi")),
            page("bluetooth", "bluetooth", Translation.tr("Bluetooth")),
            page("sound", "volume_up", Translation.tr("Sound")),
            page("display", "light_mode", Translation.tr("Display")),
            page("today", "today", Translation.tr("Today")),
            ...Audio.outputDevices.map(node => ({
                icon: "speaker",
                title: Audio.friendlyDeviceName(node),
                subtitle: node === Audio.sink ? Translation.tr("Sound plays here") : Translation.tr("Play sound here"),
                run: () => Audio.setDefaultSink(node)
            })),
            ...Object.values(toggleModels).filter(model => model.available).map(model => ({
                icon: model.icon,
                title: model.name,
                subtitle: model.hasStatusText ? (model.statusText || (model.toggled ? Translation.tr("On") : Translation.tr("Off"))) : "",
                run: () => model.mainAction()
            })),
            { icon: "restart_alt", title: Translation.tr("Reload Niri & Quickshell"), subtitle: "", run: () => root.reload() },
            { icon: "settings", title: Translation.tr("Settings"), subtitle: "", run: () => root.openSettings() },
            ...Network.friendlyWifiNetworks.filter(network => network.ssid.length > 0).map(network => ({
                icon: "wifi",
                title: network.ssid,
                subtitle: network.active ? Translation.tr("Connected") : Translation.tr("Connect"),
                run: () => { // The page asks for the password when it is needed
                    if (!network.active) Network.connectToWifiNetwork(network);
                    root.pageRequested("wifi");
                }
            })),
            ...BluetoothStatus.friendlyDeviceList.map(device => ({
                icon: Icons.getBluetoothDeviceMaterialSymbol(device.icon || ""),
                title: device.name,
                subtitle: device.connected ? Translation.tr("Disconnect") : Translation.tr("Connect"),
                run: () => device.connected ? device.disconnect() : device.connect()
            })),
            ...Todo.list.map((task, index) => ({ task, index })).filter(entry => !entry.task.done).map(entry => ({
                icon: "radio_button_unchecked",
                title: entry.task.content,
                subtitle: Translation.tr("Mark as done"),
                run: () => Todo.markDone(entry.index)
            }))
        ];
        const simplify = text => text.toLowerCase().replace(/[\s-]/g, ""); // "wifi" finds "Wi-Fi"
        return entries.filter(entry => simplify(entry.title).includes(simplify(query))).slice(0, 10);
    }

    function runResult(result) {
        if (!result) return;
        searchField.clear();
        result.run();
    }

    ClippingRectangle { // Wallpaper with the clock, opens the calendar, tasks and timer
        id: hero
        readonly property var tasks: Todo.list.filter(task => !task.done)
        Layout.fillWidth: true
        implicitHeight: Math.max(120, Math.min(168, root.height * 0.15))
        radius: Appearance.rounding.large
        color: Appearance.colors.colPrimaryContainer

        StyledImage {
            anchors.fill: parent
            readonly property string path: Config.options.background.wallpaperPath
            source: /\.(mp4|webm|mkv|avi|mov)$/i.test(path) ? Config.options.background.thumbnailPath : path
            sourceSize.width: 900
            fillMode: Image.PreserveAspectCrop
        }
        Rectangle { // The text is white on any wallpaper
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#40000000" }
                GradientStop { position: 1; color: "#b3000000" }
            }
        }
        MouseArea {
            id: heroArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Today")
            Accessible.onPressAction: root.pageRequested("today")
            onClicked: root.pageRequested("today")

            Rectangle {
                anchors.fill: parent
                color: "white"
                opacity: heroArea.containsMouse ? 0.08 : 0
            }
            SidebarSymbol {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 16
                }
                color: "white"
            }
        }
        ColumnLayout {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: 16
                rightMargin: 48 // Leaves room for the arrow
                bottomMargin: 12
            }
            spacing: -4

            StyledText {
                text: DateTime.time
                color: "white"
                font {
                    family: Appearance.font.family.title
                    pixelSize: 52
                    variableAxes: Appearance.font.variableAxes.title
                }
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: DateTime.collapsedCalendarFormat + (Config.options.bar.weather.enable && Weather.data.temp ? `  ·  ${Weather.data.temp}` : "")
                color: "white"
            }
            StyledText { // Next task
                visible: hero.tasks.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 6
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: (hero.tasks[0]?.content ?? "") + (hero.tasks.length > 1 ? `  +${hero.tasks.length - 1}` : "")
                color: "white"
            }
        }
        RowLayout {
            anchors {
                top: parent.top
                right: parent.right
                margins: 10
            }
            spacing: 6

            SidebarIconButton {
                buttonIcon: "restart_alt"
                tooltip: Translation.tr("Reload Niri & Quickshell")
                onClicked: root.reload()
            }
            SidebarIconButton {
                buttonIcon: "settings"
                tooltip: Translation.tr("Settings")
                onClicked: root.openSettings()
            }
            SidebarIconButton {
                buttonIcon: "power_settings_new"
                tooltip: Translation.tr("Session") + "\n" + Translation.tr("Up %1").arg(DateTime.uptime)
                onClicked: GlobalStates.sessionOpen = true
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Rectangle { // Search
            Layout.fillWidth: true
            implicitHeight: 48
            radius: height / 2
            color: Appearance.colors.colLayer2

            MaterialSymbol {
                id: searchIcon
                x: 17
                anchors.verticalCenter: parent.verticalCenter
                text: "search"
                iconSize: Appearance.font.pixelSize.huge
                color: Appearance.colors.colOnLayer1
            }
            ToolbarTextField {
                id: searchField
                anchors {
                    left: searchIcon.right
                    right: parent.right
                    top: parent.top
                    bottom: parent.bottom
                    rightMargin: 12
                }
                focus: true
                colBackground: "transparent"
                placeholderText: Translation.tr("Networks, devices, tasks, actions")
                onAccepted: root.runResult(root.results[root.selectedResult])
                Keys.onDownPressed: root.selectedResult = Math.min(root.selectedResult + 1, root.results.length - 1)
                Keys.onUpPressed: root.selectedResult = Math.max(root.selectedResult - 1, 0)
                Keys.onEscapePressed: event => {
                    event.accepted = text.length > 0; // Otherwise the sidebar closes
                    clear();
                }
            }
        }
    }

    SidebarGroup {
        visible: root.searching

        Repeater {
            model: root.results
            SidebarRow {
                id: resultRow
                required property var modelData
                required property int index
                tone: 1
                selected: index === root.selectedResult
                icon: modelData.icon
                title: modelData.title
                subtitle: modelData.subtitle
                onClicked: root.runResult(modelData)
                SidebarSymbol {
                    visible: resultRow.selected
                    text: "keyboard_return"
                }
            }
        }
    }
    Item { // Fills the rest of the page
        visible: root.searching
        Layout.fillWidth: true
        Layout.fillHeight: true

        PagePlaceholder {
            shown: root.searching && root.results.length === 0
            icon: "search_off"
            description: Translation.tr("Nothing found")
        }
    }

    ColumnLayout { // Controls
        visible: !root.searching
        Layout.fillWidth: true
        Layout.fillHeight: false
        spacing: 6

        SidebarGroup {
            SidebarRow {
                icon: Network.materialSymbol
                iconClickable: true
                iconTooltip: Network.wifiEnabled ? Translation.tr("Turn off") : Translation.tr("Turn on")
                on: Network.wifiEnabled || Network.ethernet
                title: Network.networkName || Translation.tr("Wi-Fi")
                subtitle: Network.ethernet ? Translation.tr("Ethernet") : !Network.wifiEnabled ? Translation.tr("Off") : Network.active ? Translation.tr("Wi-Fi") : Translation.tr("Not connected")
                onIconClicked: Network.toggleWifi()
                onClicked: root.pageRequested("wifi")
                SidebarSymbol {}
            }
            SidebarRow {
                readonly property BluetoothDevice device: BluetoothStatus.firstActiveDevice
                visible: BluetoothStatus.available
                icon: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
                iconClickable: true
                iconTooltip: BluetoothStatus.enabled ? Translation.tr("Turn off") : Translation.tr("Turn on")
                on: BluetoothStatus.enabled
                title: device?.name ?? Translation.tr("Bluetooth")
                subtitle: {
                    if (!BluetoothStatus.enabled) return Translation.tr("Off");
                    if (!device) return Translation.tr("Not connected");
                    const others = BluetoothStatus.activeDeviceCount > 1 ? ` +${BluetoothStatus.activeDeviceCount - 1}` : "";
                    return Translation.tr("Connected") + (device.batteryAvailable ? ` · ${Math.round(device.battery * 100)}%` : "") + others;
                }
                onIconClicked: Bluetooth.defaultAdapter.enabled = !BluetoothStatus.enabled
                onClicked: root.pageRequested("bluetooth")
                SidebarSymbol {}
            }
        }
        SidebarGroup {
            readonly property var sliders: Config.options.sidebar.quickSliders
            visible: sliders.showVolume || sliders.showMic || sliders.showBrightness

            SidebarRow {
                visible: Config.options.sidebar.quickSliders.showVolume
                tone: 1
                icon: Audio.sink?.audio?.muted ? "volume_off" : "volume_up"
                iconClickable: true
                iconTooltip: Audio.sink?.audio?.muted ? Translation.tr("Click to unmute") : Translation.tr("Click to mute")
                onIconClicked: Audio.toggleMute()
                onClicked: root.pageRequested("sound")
                SidebarSlider {
                    value: Audio.sink?.audio?.volume ?? 0
                    onMoved: if (Audio.sink?.audio) Audio.sink.audio.volume = value
                }
                SidebarSymbol {}
            }
            SidebarRow {
                visible: Config.options.sidebar.quickSliders.showMic
                tone: 1
                icon: Audio.source?.audio?.muted ? "mic_off" : "mic"
                iconClickable: true
                iconTooltip: Audio.source?.audio?.muted ? Translation.tr("Click to unmute") : Translation.tr("Click to mute")
                onIconClicked: Audio.toggleMicMute()
                onClicked: root.pageRequested("sound")
                SidebarSlider {
                    value: Audio.source?.audio?.volume ?? 0
                    onMoved: if (Audio.source?.audio) Audio.source.audio.volume = value
                }
                SidebarSymbol {}
            }
            SidebarRow {
                visible: Config.options.sidebar.quickSliders.showBrightness
                tone: 1
                on: NightLight.temperatureActive
                icon: NightLight.temperatureActive ? "nightlight" : "light_mode"
                iconClickable: true
                iconTooltip: Translation.tr("Night Light")
                onIconClicked: NightLight.toggleTemperature()
                onClicked: root.pageRequested("display")
                SidebarSlider {
                    value: root.brightnessMonitor?.brightness ?? 0
                    onMoved: root.brightnessMonitor?.setBrightness(value)
                }
                SidebarSymbol {}
            }
        }

        GridLayout { // Quick toggles. While they are edited all of them are here, the chosen ones lit
            Layout.fillWidth: true
            columns: Math.min(6, toggleRepeater.count + 1)
            uniformCellWidths: true
            columnSpacing: 6
            rowSpacing: 6

            Repeater {
                id: toggleRepeater
                model: (root.editingToggles ? Object.keys(root.toggleModels) : root.chosenToggles).filter(type => root.toggleModels[type]?.available)
                ToggleButton {
                    required property string modelData
                    readonly property QuickToggleModel toggle: root.toggleModels[modelData]
                    toggled: root.editingToggles ? root.chosenToggles.includes(modelData) : toggle.toggled
                    buttonIcon: toggle.icon
                    tooltip: toggle.name + (!root.editingToggles && toggle.statusText ? `: ${toggle.statusText}` : "")
                    altAction: root.editingToggles ? null : toggle.altAction
                    onClicked: {
                        if (!root.editingToggles) toggle.mainAction();
                        else if (toggled) Config.options.sidebar.toggles = root.chosenToggles.filter(type => type !== modelData);
                        else Config.options.sidebar.toggles = [...root.chosenToggles, modelData];
                    }
                }
            }
            ToggleButton {
                buttonIcon: root.editingToggles ? "check" : "edit"
                tooltip: root.editingToggles ? Translation.tr("Done") : Translation.tr("Choose the buttons")
                onClicked: root.editingToggles = !root.editingToggles
            }
        }
    }

    ColumnLayout { // What is going on and what has happened
        visible: !root.searching
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 6

        SidebarGroup { // Only what is going on right now
            id: nowGroup
            // Streams without an app are internal, like the speaker protection of some laptops
            readonly property var recordingApps: Audio.inputAppNodes.filter(node => node.properties["application.name"])
            readonly property MprisPlayer player: MprisController.activePlayer
            visible: timerRow.shown || micRow.shown || batteryRow.shown || playerRow.shown

            PwObjectTracker { // The properties of a stream are only known while it is tracked
                objects: Audio.inputAppNodes
            }

            SidebarRow {
                id: timerRow
                readonly property bool shown: TimerService.pomodoroRunning
                visible: shown
                highlighted: true
                icon: "timer"
                title: `${Math.floor(TimerService.pomodoroSecondsLeft / 60)}:${String(Math.floor(TimerService.pomodoroSecondsLeft % 60)).padStart(2, "0")}`
                subtitle: TimerService.pomodoroLongBreak ? Translation.tr("Long break") : TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus")
                onClicked: root.pageRequested("today")
                SidebarIconButton {
                    buttonIcon: "pause"
                    tooltip: Translation.tr("Pause")
                    onClicked: TimerService.togglePomodoro()
                }
            }
            SidebarRow {
                id: micRow
                readonly property bool shown: nowGroup.recordingApps.length > 0
                readonly property bool muted: Audio.source?.audio?.muted ?? false
                visible: shown
                highlighted: true
                icon: muted ? "mic_off" : "mic"
                title: muted ? Translation.tr("Microphone is muted") : Translation.tr("Microphone is in use")
                subtitle: [...new Set(nowGroup.recordingApps.map(node => Audio.appNodeDisplayName(node)))].join(", ")
                onClicked: root.pageRequested("sound")
                SidebarIconButton {
                    toggled: micRow.muted
                    buttonIcon: micRow.muted ? "mic" : "mic_off"
                    tooltip: micRow.muted ? Translation.tr("Click to unmute") : Translation.tr("Click to mute")
                    onClicked: Audio.toggleMicMute()
                }
            }
            SidebarRow {
                id: batteryRow
                readonly property bool shown: Battery.isLowAndNotCharging
                visible: shown
                highlighted: true
                clickable: false
                icon: "battery_alert"
                title: Translation.tr("Low battery")
                subtitle: `${Math.round(Battery.percentage * 100)}%`
            }
            SidebarRow {
                id: playerRow
                readonly property bool shown: (nowGroup.player?.trackTitle ?? "").length > 0
                visible: shown
                tone: 2
                icon: "music_note"
                image: nowGroup.player?.trackArtUrl ?? ""
                title: StringUtils.cleanMusicTitle(nowGroup.player?.trackTitle) || ""
                subtitle: nowGroup.player?.trackArtist ?? ""
                onClicked: {
                    GlobalStates.sidebarRightOpen = false;
                    GlobalStates.mediaControlsOpen = true;
                }
                SidebarIconButton {
                    visible: MprisController.canGoPrevious
                    colBackground: "transparent"
                    buttonIcon: "skip_previous"
                    tooltip: Translation.tr("Previous")
                    onClicked: MprisController.previous()
                }
                SidebarIconButton {
                    toggled: MprisController.isPlaying
                    buttonIcon: MprisController.isPlaying ? "pause" : "play_arrow"
                    tooltip: MprisController.isPlaying ? Translation.tr("Pause") : Translation.tr("Play")
                    onClicked: MprisController.togglePlaying()
                }
                SidebarIconButton {
                    visible: MprisController.canGoNext
                    colBackground: "transparent"
                    buttonIcon: "skip_next"
                    tooltip: Translation.tr("Next")
                    onClicked: MprisController.next()
                }
            }
        }

        NotificationList {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
