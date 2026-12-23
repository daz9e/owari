pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import "keyActions.js" as KeyActions
import "keyLayout.js" as KeyLayout

/**
 * Keyboard that shows on every key what it does together with the held modifiers.
 */
ColumnLayout {
    id: root
    property real unit: 80
    property int latchedMods: KeyLayout.SUPER // Clicked on the board
    property int pressedMods: 0 // Held on the real keyboard
    readonly property int modmask: latchedMods | pressedMods
    property var hoveredKey: null // { bind, sym, label }

    readonly property var bindMap: {
        const map = {};
        for (const bind of Keybinds.keybinds)
            map[`${bind.modmask}:${bind.key.toLowerCase()}`] = bind;
        return map;
    }
    readonly property var extraBinds: Keybinds.keybinds.filter(b =>
        b.modmask === root.modmask && !KeyLayout.known.includes(b.key.toLowerCase()))
    readonly property var otherBinds: !hoveredKey ? [] : Keybinds.keybinds.filter(b =>
        b.modmask !== root.modmask && b.key.toLowerCase() === hoveredKey.sym)

    function hoverChanged(hovered, key) {
        if (hovered) root.hoveredKey = key;
        else if (root.hoveredKey?.id === key.id) root.hoveredKey = null;
    }

    function modLabel(bit) {
        const symbols = Config.options.cheatsheet.useMacSymbol
            ? { [KeyLayout.CTRL]: "󰘴", [KeyLayout.ALT]: "󰘵", [KeyLayout.SHIFT]: "󰘶" } : {};
        if (bit === KeyLayout.SUPER && Config.options.cheatsheet.superKey) return Config.options.cheatsheet.superKey;
        return symbols[bit] ?? KeyLayout.modName(bit);
    }

    function comboLabels(mask) {
        return KeyLayout.modBits(mask).map(modLabel);
    }

    function handleKey(event, pressed) {
        const symbols = { [Qt.Key_Shift]: KeyLayout.SHIFT, [Qt.Key_Control]: KeyLayout.CTRL, [Qt.Key_Alt]: KeyLayout.ALT };
        const bit = symbols[event.key] ?? KeyLayout.SCAN_CODES[event.nativeScanCode] ?? 0;
        if (!bit || event.isAutoRepeat) return;
        root.pressedMods = pressed ? root.pressedMods | bit : root.pressedMods & ~bit;
    }

    // The release never arrives if the focus is lost while a key is down
    readonly property bool windowActive: Window.active
    onWindowActiveChanged: if (!windowActive) pressedMods = 0

    spacing: 14

    Column {
        Layout.alignment: Qt.AlignHCenter
        Repeater {
            model: KeyLayout.rows
            delegate: Row {
                id: keyRow
                required property var modelData
                required property int index
                Repeater {
                    model: keyRow.modelData
                    delegate: KeyCap {
                        required property var modelData
                        required property int index
                        keyData: modelData
                        label: isMod ? root.modLabel(modelData.mod) : modelData.label
                        unit: root.unit
                        heightFactor: keyRow.index === 0 ? KeyLayout.FN_HEIGHT : 1
                        bind: root.bindMap[`${root.modmask}:${modelData.sym}`] ?? null
                        held: (root.modmask & modelData.mod) !== 0
                        // Ripples outwards from the bottom left, where the modifiers are
                        entryDelay: (index + (5 - keyRow.index)) * 14
                        onModToggled: root.latchedMods ^= modelData.mod
                        onHoveredChanged: root.hoverChanged(hovered && !isMod, {
                            id: `${keyRow.index}:${index}`, sym: modelData.sym, label: modelData.label
                        })
                    }
                }
            }
        }
    }

    // Keys that are not on the board: wheel, mouse, media keys
    Row {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredHeight: 40
        spacing: 8
        Repeater {
            model: root.extraBinds
            delegate: Rectangle {
                id: chip
                required property var modelData
                implicitWidth: chipRow.implicitWidth + 22
                implicitHeight: 40
                radius: Appearance.rounding.small
                color: chipHover.hovered ? Appearance.colors.colLayer3Hover : Appearance.colors.colLayer3
                HoverHandler {
                    id: chipHover
                    onHoveredChanged: root.hoverChanged(hovered, {
                        id: chip.modelData.key, sym: chip.modelData.key.toLowerCase(), label: KeyLayout.extraName(chip.modelData.key)
                    })
                }
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 8
                    KeyGlyph {
                        anchors.verticalCenter: parent?.verticalCenter
                        visual: KeyActions.resolve(chip.modelData, AppSearch.iconForCommand(chip.modelData.app))
                        playing: chipHover.hovered
                        size: 26
                    }
                    StyledText {
                        anchors.verticalCenter: parent?.verticalCenter
                        visible: root.extraBinds.length <= 6
                        text: KeyLayout.extraName(chip.modelData.key)
                        color: Appearance.colors.colOnLayer3
                    }
                }
            }
        }
    }

    // What the hovered key does
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        readonly property var bind: root.hoveredKey ? (root.bindMap[`${root.modmask}:${root.hoveredKey.sym}`] ?? null) : null
        Row {
            id: details
            readonly property var bind: parent.bind
            anchors.centerIn: parent
            visible: root.hoveredKey !== null && (bind !== null || root.otherBinds.length > 0)
            spacing: 10
            KeyboardKey {
                anchors.verticalCenter: parent?.verticalCenter
                key: [...root.comboLabels(root.modmask), root.hoveredKey?.label ?? ""].join(" + ")
            }
            StyledText {
                anchors.verticalCenter: parent?.verticalCenter
                text: details.bind ? KeyActions.describe(details.bind) : Translation.tr("Nothing here")
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                width: Math.min(implicitWidth, root.unit * 7)
                elide: Text.ElideRight
            }
            Repeater {
                model: root.otherBinds.slice(0, 3)
                delegate: StyledText {
                    required property var modelData
                    anchors.verticalCenter: parent?.verticalCenter
                    text: `·  ${root.comboLabels(modelData.modmask).join("+") || Translation.tr("No modifiers")}: ${KeyActions.describe(modelData)}`
                    color: Appearance.colors.colSubtext
                    width: Math.min(implicitWidth, root.unit * 3.2)
                    elide: Text.ElideRight
                }
            }
        }
        StyledText {
            anchors.centerIn: parent
            visible: !details.visible
            text: Translation.tr("Hover a key to see what it does. Hold or click Ctrl, Shift, Alt or Super to change the combination.")
            color: Appearance.colors.colSubtext
        }
    }
}
