import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Appearance")

    readonly property string accentColor: Config.options.appearance.palette.accentColor
    readonly property bool customAccent: accentColor.length > 0
    readonly property var presets: ["#E5484D", "#F76B15", "#FFC53D", "#46A758", "#12A594", "#0090FF", "#6E56CF", "#D6409F"]

    property bool allPalettes: false
    property var paletteColors: ({}) // Scheme to list of colors, for the previews
    readonly property var palettes: [
        { value: "auto", name: Translation.tr("Auto"), common: true },
        { value: "scheme-tonal-spot", name: Translation.tr("Tonal Spot"), common: true },
        { value: "scheme-content", name: Translation.tr("Content"), common: true },
        { value: "scheme-expressive", name: Translation.tr("Expressive"), common: true },
        { value: "scheme-fidelity", name: Translation.tr("Fidelity") },
        { value: "scheme-fruit-salad", name: Translation.tr("Fruit Salad") },
        { value: "scheme-monochrome", name: Translation.tr("Monochrome") },
        { value: "scheme-neutral", name: Translation.tr("Neutral") },
        { value: "scheme-rainbow", name: Translation.tr("Rainbow") }
    ]

    // The colors are generated in the background: update the previews when they arrive
    readonly property string paletteSource: customAccent ? accentColor : wallpaperColor.text().trim()
    readonly property string paletteMode: Appearance.m3colors.darkmode ? "dark" : "light"
    onPaletteSourceChanged: palettePreviewTimer.restart()
    onPaletteModeChanged: palettePreviewTimer.restart()

    FileView {
        id: wallpaperColor
        path: FileUtils.trimFileProtocol(`${Directories.state}/user/generated/color.txt`)
        watchChanges: true
        onFileChanged: reload()
    }
    Timer {
        id: palettePreviewTimer
        interval: 100
        running: true
        onTriggered: {
            if (!/^#?[0-9A-Fa-f]{6}$/.test(root.paletteSource)) return;
            palettePreviewProc.running = false;
            palettePreviewProc.running = true;
        }
    }
    Process {
        id: palettePreviewProc
        command: ["bash", "-c", 'source "$(eval echo "${OWARI_VIRTUAL_ENV:-${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/.venv}")/bin/activate" && python3 "$@"', "bash",
            FileUtils.trimFileProtocol(`${Directories.scriptPath}/colors/scheme_previews.py`), root.paletteMode, root.paletteSource]
        stdout: StdioCollector {
            onStreamFinished: if (text.length > 0) root.paletteColors = JSON.parse(text)
        }
    }

    function regenerateColors(args) {
        Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--noswitch", ...args]);
    }

    Process {
        id: randomWallProc
        function fetch(script) {
            command = ["bash", FileUtils.trimFileProtocol(`${Directories.scriptPath}/colors/random/${script}`)];
            running = true;
        }
    }

    component ThemeTile: SettingsTile {
        id: themeTile
        required property bool dark
        readonly property color ink: dark ? "#E6E1E5" : "#1C1B1F"
        label: dark ? Translation.tr("Dark") : Translation.tr("Light")
        selected: Appearance.m3colors.darkmode === dark
        onClicked: root.regenerateColors(["--mode", dark ? "dark" : "light"])

        Rectangle { // A little window
            anchors.fill: parent
            radius: Appearance.rounding.verysmall
            color: themeTile.dark ? "#1C1B1F" : "#FFFBFE"

            Column {
                x: 10
                y: 10
                spacing: 6
                Rectangle { width: 30; height: 6; radius: 3; color: Appearance.colors.colPrimary }
                Rectangle { width: 64; height: 5; radius: 3; color: themeTile.ink; opacity: 0.6 }
                Rectangle { width: 48; height: 5; radius: 3; color: themeTile.ink; opacity: 0.3 }
            }
        }
    }

    component ColorDot: Rectangle {
        id: colorDot
        property bool selected: false
        property string symbol: ""
        property color symbolColor: "white"
        signal clicked()
        implicitWidth: 36
        implicitHeight: 36
        radius: selected ? Appearance.rounding.small : width / 2
        border.width: selected ? 3 : 0
        border.color: Appearance.colors.colOnLayer2

        Behavior on radius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        MaterialSymbol {
            anchors.centerIn: parent
            text: colorDot.symbol
            iconSize: Appearance.font.pixelSize.larger
            color: colorDot.symbolColor
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: colorDot.clicked()
        }
    }

    SettingsCard {
        title: Translation.tr("Wallpaper")

        Item {
            Layout.fillWidth: true
            Layout.bottomMargin: 5
            implicitHeight: 260

            StyledImage {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                readonly property string path: Config.options.background.wallpaperPath
                source: /\.(mp4|webm|mkv|avi|mov)$/i.test(path) ? Config.options.background.thumbnailPath : path
                cache: false
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: 720
                        height: 260
                        radius: Appearance.rounding.verylarge
                    }
                }
            }
            SettingsButton {
                anchors {
                    right: parent.right
                    bottom: parent.bottom
                    margins: 16
                }
                materialIcon: "wallpaper"
                mainText: Translation.tr("Change wallpaper")
                onClicked: Quickshell.execDetached([Directories.wallpaperSwitchScriptPath])
            }
        }

        SettingsRow {
            visible: Config.options.policies.weeb === 1
            icon: "ifl"
            title: Translation.tr("Random wallpaper")
            description: randomWallProc.running ? Translation.tr("Be patient...") : Translation.tr("Saved to ~/Pictures/Wallpapers")

            SettingsButton {
                enabled: !randomWallProc.running
                materialIcon: "image"
                mainText: "Konachan"
                onClicked: randomWallProc.fetch("random_konachan_wall.sh")
            }
            SettingsButton {
                enabled: !randomWallProc.running
                materialIcon: "music_note"
                mainText: "osu!"
                onClicked: randomWallProc.fetch("random_osu_wall.sh")
            }
        }
        SettingsSwitch {
            key: "wallpaperSelector.useSystemFileDialog"
            icon: "folder_open"
            title: Translation.tr("Use system file picker")
            description: Translation.tr("Instead of the wallpaper selector of the shell")
        }
    }

    SettingsCard {
        title: Translation.tr("Colors")

        SettingsRow {
            icon: "contrast"
            title: Translation.tr("Theme")
            keywords: "dark light mode"
            stacked: true

            Flow {
                Layout.fillWidth: true
                spacing: 10

                ThemeTile { dark: false }
                ThemeTile { dark: true }
            }
        }
        SettingsRow {
            icon: "wallpaper"
            title: Translation.tr("Colors from the wallpaper")
            description: Translation.tr("Turn off to pick a color yourself")
            keywords: "accent"
            clickable: true
            onClicked: root.regenerateColors(["--color", root.customAccent ? "clear" : root.presets[5]])

            StyledSwitch {
                checked: !root.customAccent
                onToggled: root.regenerateColors(["--color", checked ? "clear" : root.presets[5]])
            }
        }
        SettingsRow {
            visible: root.customAccent
            icon: "colorize"
            title: Translation.tr("Accent color")
            stacked: true

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.presets
                    ColorDot {
                        required property string modelData
                        color: modelData
                        selected: root.accentColor.toUpperCase() === modelData
                        onClicked: root.regenerateColors(["--color", modelData])
                    }
                }
                ToolbarTextField {
                    implicitWidth: 110
                    implicitHeight: 36
                    leftPadding: 14
                    colBackground: Appearance.colors.colLayer3Base
                    placeholderText: root.accentColor
                    validator: RegularExpressionValidator {
                        regularExpression: /#?[0-9A-Fa-f]{6}/
                    }
                    onAccepted: {
                        root.regenerateColors(["--color", text.startsWith("#") ? text : `#${text}`]);
                        clear();
                    }
                }
            }
        }
        SettingsRow {
            id: paletteRow
            key: "appearance.palette.type"
            icon: "palette"
            title: Translation.tr("Palette")
            description: Translation.tr("Different moods of the same color")
            keywords: root.palettes.map(palette => palette.name).join(" ")
            stacked: true
            onEdited: newValue => root.regenerateColors(["--type", newValue])

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                Flow {
                    Layout.fillWidth: true
                    spacing: 10

                    Repeater {
                        model: root.palettes.filter(palette => root.allPalettes || palette.common || palette.value === paletteRow.value)
                        SettingsTile {
                            id: paletteTile
                            required property var modelData
                            readonly property var colors: root.paletteColors[modelData.value] ?? []
                            label: modelData.name
                            selected: paletteRow.value === modelData.value
                            pictureHeight: 60
                            onClicked: paletteRow.edit(modelData.value)

                            MaterialSymbol {
                                visible: paletteTile.modelData.value === "auto"
                                anchors.centerIn: parent
                                text: "auto_awesome"
                                iconSize: 28
                                color: Appearance.colors.colPrimary
                            }
                            Row {
                                anchors.centerIn: parent
                                spacing: -6
                                Repeater {
                                    model: paletteTile.colors
                                    Rectangle {
                                        required property string modelData
                                        width: 34
                                        height: 34
                                        radius: width / 2
                                        color: modelData
                                    }
                                }
                            }
                        }
                    }
                }
                SettingsButton {
                    materialIcon: root.allPalettes ? "keyboard_arrow_up" : "keyboard_arrow_down"
                    mainText: root.allPalettes ? Translation.tr("Show fewer") : Translation.tr("Show more")
                    onClicked: root.allPalettes = !root.allPalettes
                }
            }
        }
        SettingsSwitch {
            key: "appearance.extraBackgroundTint"
            icon: "format_color_fill"
            title: Translation.tr("Tint backgrounds")
            description: Translation.tr("Mix a little of the accent color into backgrounds")
        }
        SettingsLink {
            page: "appColors"
            description: Translation.tr("Apply the palette to apps and the terminal")
        }
    }

    SettingsCard {
        title: Translation.tr("Transparency")

        SettingsSwitch {
            key: "appearance.transparency.enable"
            icon: "ev_shadow"
            title: Translation.tr("Transparency")
            description: Translation.tr("Let the wallpaper show through panels")
        }
        SettingsSwitch {
            visible: Config.options.appearance.transparency.enable
            key: "appearance.transparency.automatic"
            icon: "auto_awesome"
            title: Translation.tr("Automatic")
            description: Translation.tr("Choose the amount to suit the wallpaper")
        }
        SettingsSlider {
            visible: Config.options.appearance.transparency.enable && !Config.options.appearance.transparency.automatic
            key: "appearance.transparency.backgroundTransparency"
            icon: "opacity"
            title: Translation.tr("Panels")
        }
        SettingsSlider {
            visible: Config.options.appearance.transparency.enable && !Config.options.appearance.transparency.automatic
            key: "appearance.transparency.contentTransparency"
            icon: "layers"
            title: Translation.tr("Content on panels")
        }
    }

    SettingsCard {
        title: Translation.tr("Shell")

        SettingsChoice {
            key: "panelFamily"
            icon: "dashboard_customize"
            title: Translation.tr("Style")
            description: Translation.tr("Replaces the bar and all panels")
            options: [
                { value: "owari", displayName: "Owari" },
                { value: "waffle", displayName: "Windows 11" }
            ]
        }
        SettingsLink {
            visible: Config.options.panelFamily === "waffle"
            page: "waffle"
            description: Translation.tr("Taskbar and panels")
        }
        SettingsLink {
            page: "fonts"
            description: Config.options.appearance.fonts.main
        }
        SettingsDropdown {
            key: "appearance.fakeScreenRounding"
            icon: "rounded_corner"
            title: Translation.tr("Round screen corners")
            options: [
                { value: 0, displayName: Translation.tr("Never") },
                { value: 1, displayName: Translation.tr("Always") },
                { value: 2, displayName: Translation.tr("When not fullscreen") }
            ]
        }
        SettingsSwitch {
            key: "windows.showTitlebar"
            icon: "toolbar"
            title: Translation.tr("Title bar")
            description: Translation.tr("In windows of the shell, like this one")
        }
        SettingsSwitch {
            visible: Config.options.windows.showTitlebar
            key: "windows.centerTitle"
            icon: "format_align_center"
            title: Translation.tr("Center the title")
        }
    }
}
