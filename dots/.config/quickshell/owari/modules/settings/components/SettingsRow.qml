import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * One setting: icon, title and description on the left, control on the right.
 * Without a title only the control is there, across the whole row.
 * With `key` set (a path in Config.options) the row knows its value and offers to reset it.
 */
Rectangle {
    id: root
    readonly property bool isSettingsRow: true // Search looks for this

    property string key: ""
    property string icon: ""
    property string title: ""
    property string description: ""
    property string keywords: "" // Extra words to find this row by
    property bool stacked: false // Put the control below the text
    property bool clickable: false
    default property alias control: controlSlot.data

    readonly property var value: key.length > 0 ? SettingsStore.get(key) : undefined
    readonly property bool modified: key.length > 0 && SettingsStore.isModified(key)

    signal clicked()
    signal edited(var newValue) // Changed from this window, including by a reset

    function edit(newValue) {
        if (SettingsStore.same(newValue, root.value)) return;
        if (root.key.length > 0) SettingsStore.set(root.key, newValue);
        root.edited(newValue);
    }

    function flash() {
        flashAnim.restart();
    }

    // Rows of a card are separate surfaces, only the corners of the card are fully round
    readonly property var visibleRows: Array.from(parent?.visibleChildren ?? []).filter(item => item.isSettingsRow)
    readonly property real topRadius: visibleRows[0] === root ? Appearance.rounding.large : Appearance.rounding.unsharpenmore
    readonly property real bottomRadius: visibleRows[visibleRows.length - 1] === root ? Appearance.rounding.large : Appearance.rounding.unsharpenmore

    Layout.fillWidth: true
    implicitHeight: Math.max(60, layout.implicitHeight + 24)
    topLeftRadius: topRadius
    topRightRadius: topRadius
    bottomLeftRadius: bottomRadius
    bottomRightRadius: bottomRadius
    color: !clickable ? Appearance.colors.colLayer2Base
        : mouseArea.pressed ? Appearance.colors.colLayer2Active
        : mouseArea.containsMouse ? Appearance.colors.colLayer2Hover
        : Appearance.colors.colLayer2Base

    Behavior on color {
        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
    }

    Rectangle {
        id: flashOverlay
        anchors.fill: parent
        topLeftRadius: root.topRadius
        topRightRadius: root.topRadius
        bottomLeftRadius: root.bottomRadius
        bottomRightRadius: root.bottomRadius
        color: Appearance.colors.colPrimary
        opacity: 0

        SequentialAnimation {
            id: flashAnim
            loops: 2
            NumberAnimation { target: flashOverlay; property: "opacity"; to: 0.25; duration: 250 }
            NumberAnimation { target: flashOverlay; property: "opacity"; to: 0; duration: 450 }
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }

    GridLayout {
        id: layout
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 18
            rightMargin: 18
        }
        columns: root.stacked ? 1 : 2
        columnSpacing: 16
        rowSpacing: 12
        opacity: root.enabled ? 1 : 0.4

        RowLayout {
            visible: root.title.length > 0
            Layout.fillWidth: true
            spacing: 16

            MaterialSymbol {
                visible: root.icon.length > 0
                text: root.icon
                iconSize: Appearance.font.pixelSize.huge
                color: Appearance.colors.colOnLayer1
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer2
                    wrapMode: Text.WordWrap
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: root.description.length > 0
                    text: root.description
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    color: Appearance.colors.colOnLayer1
                    opacity: 0.8
                    wrapMode: Text.WordWrap
                }
            }

            RippleButton {
                visible: root.modified
                // Keeps its place, so that nothing moves under the pointer
                opacity: hoverHandler.hovered || activeFocus ? 1 : 0
                implicitHeight: 32
                horizontalPadding: 12
                buttonRadius: Appearance.rounding.full
                onClicked: {
                    const wasVisible = opacity > 0;
                    // A text field in this row saves now, and not over the default later.
                    // On a touchscreen, without hovering, the first tap only shows the button.
                    forceActiveFocus();
                    if (wasVisible) root.edit(SettingsStore.getDefault(root.key));
                }
                contentItem: StyledText {
                    text: Translation.tr("Reset")
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    color: Appearance.colors.colPrimary
                }
            }
        }

        RowLayout {
            id: controlSlot
            visible: children.length > 0
            Layout.fillWidth: root.stacked || root.title.length === 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 8
        }
    }
}
