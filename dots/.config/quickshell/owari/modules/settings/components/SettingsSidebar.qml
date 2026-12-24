pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Search field and page list of the settings window. While searching, results replace the pages.
 */
Item {
    id: root
    required property var pages
    required property string currentPageId
    required property var results
    property bool compact: false // Icons only, until search is used
    property alias query: searchField.text
    readonly property bool searching: query.trim().length > 0
    readonly property bool expanded: !compact || searchField.activeFocus || searching

    signal pageRequested(string id)
    signal resultRequested(var result)
    signal searchStarted()

    function focusSearch() {
        searchField.forceActiveFocus();
        searchField.selectAll();
    }

    function clearSearch() {
        searchField.clear();
        searchField.focus = false;
    }

    implicitWidth: expanded ? 250 : 56
    clip: true

    Behavior on implicitWidth {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    // What an entry looks like, for pages and search results alike
    component Entry: RippleButton {
        id: entry
        property string entryIcon: ""
        property real iconRotation: 0
        property string title: ""
        property string subtitle: ""
        property color iconBackground: Appearance.colors.colSecondaryContainer
        property color iconColor: Appearance.colors.colOnSecondaryContainer

        implicitHeight: 56
        padding: 0
        buttonRadius: height / 2
        colBackgroundToggled: Appearance.colors.colSecondaryContainer
        colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
        colRippleToggled: Appearance.colors.colSecondaryContainerActive

        contentItem: RowLayout {
            spacing: 12

            Rectangle {
                Layout.leftMargin: 8
                implicitWidth: 40
                implicitHeight: 40
                radius: Appearance.rounding.full
                color: entry.toggled ? Appearance.colors.colPrimary : entry.iconBackground

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: entry.entryIcon
                    rotation: entry.iconRotation
                    iconSize: Appearance.font.pixelSize.huge
                    fill: entry.toggled ? 1 : 0
                    color: entry.toggled ? Appearance.colors.colOnPrimary : entry.iconColor
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.rightMargin: 16
                visible: root.expanded
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: entry.title
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: entry.toggled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer0
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: entry.subtitle
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colOnLayer1
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Rectangle { // Search
            Layout.fillWidth: true
            Layout.topMargin: 8
            implicitHeight: 48
            radius: Appearance.rounding.full
            color: Appearance.colors.colLayer2Base
            border.width: searchField.activeFocus ? 2 : 0
            border.color: Appearance.colors.colPrimary

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onClicked: root.focusSearch()
            }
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
                    right: clearButton.visible ? clearButton.left : parent.right
                    top: parent.top
                    bottom: parent.bottom
                    rightMargin: 6
                }
                opacity: root.expanded ? 1 : 0
                colBackground: "transparent"
                placeholderText: Translation.tr("Search settings")
                onActiveFocusChanged: if (activeFocus) root.searchStarted()
                onAccepted: if (root.results.length > 0) root.resultRequested(root.results[0])
                Keys.onEscapePressed: root.clearSearch()
            }
            RippleButton {
                id: clearButton
                visible: root.searching
                anchors {
                    right: parent.right
                    rightMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                implicitWidth: 32
                implicitHeight: 32
                buttonRadius: Appearance.rounding.full
                onClicked: root.clearSearch()
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "close"
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colOnLayer1
                }
            }
        }

        StyledFlickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: entries.implicitHeight

            ColumnLayout {
                id: entries
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.searching ? [] : root.pages
                    Entry {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        toggled: root.currentPageId === modelData.id
                        entryIcon: modelData.icon
                        iconRotation: modelData.iconRotation ?? 0
                        title: modelData.name
                        iconBackground: [Appearance.colors.colPrimaryContainer, Appearance.colors.colSecondaryContainer, Appearance.colors.colTertiaryContainer][index % 3]
                        iconColor: [Appearance.colors.colOnPrimaryContainer, Appearance.colors.colOnSecondaryContainer, Appearance.colors.colOnTertiaryContainer][index % 3]
                        onClicked: root.pageRequested(modelData.id)
                    }
                }
                Repeater {
                    model: root.results
                    Entry {
                        required property var modelData
                        Layout.fillWidth: true
                        entryIcon: modelData.icon
                        title: modelData.title
                        subtitle: modelData.subtitle
                        onClicked: root.resultRequested(modelData)
                    }
                }
                StyledText {
                    visible: root.searching && root.results.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: Translation.tr("Nothing found")
                    color: Appearance.colors.colOnLayer1
                }
            }
        }

        Entry { // Config file
            id: configFileButton
            property bool justCopied: false
            Layout.fillWidth: true
            entryIcon: justCopied ? "check" : "edit_document"
            title: justCopied ? Translation.tr("Path copied") : Translation.tr("Config file")
            iconBackground: Appearance.colors.colLayer2Base
            iconColor: Appearance.colors.colOnLayer1
            // Open in a terminal editor directly: there is often no default app for application/json
            onClicked: Quickshell.execDetached(["bash", "-c", `${Config.options.apps.terminal} -e \${EDITOR:-nano} "$1"`, "bash", Directories.shellConfigPath])
            altAction: () => {
                Quickshell.clipboardText = Directories.shellConfigPath;
                justCopied = true;
                revertTextTimer.restart();
            }

            Timer {
                id: revertTextTimer
                interval: 1500
                onTriggered: configFileButton.justCopied = false
            }
            StyledToolTip {
                text: Translation.tr("Open the shell config file\nAlternatively right-click to copy path")
            }
        }
    }
}
