import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * A page opened from the home page of the sidebar
 */
ColumnLayout {
    id: root
    property string title: ""
    property bool busy: false
    property string detailsCommand: "" // App with all the options
    property alias actions: actionRow.data
    default property alias content: contentColumn.data
    signal back()

    spacing: 14

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        SidebarIconButton {
            buttonIcon: "arrow_back"
            tooltip: Translation.tr("Back")
            onClicked: root.back()
        }
        StyledText {
            Layout.fillWidth: true
            text: root.title
            elide: Text.ElideRight
            color: Appearance.colors.colOnLayer0
            font {
                family: Appearance.font.family.title
                pixelSize: 30
                variableAxes: Appearance.font.variableAxes.title
            }
        }
        RowLayout {
            id: actionRow
            spacing: 4
        }
        SidebarIconButton {
            visible: root.detailsCommand.length > 0
            buttonIcon: "open_in_new"
            tooltip: Translation.tr("Details")
            onClicked: {
                Quickshell.execDetached(["bash", "-c", root.detailsCommand]);
                GlobalStates.sidebarRightOpen = false;
            }
        }
    }
    StyledIndeterminateProgressBar {
        Layout.fillWidth: true
        opacity: root.busy ? 1 : 0 // Keeps its place
    }
    StyledFlickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: contentColumn.implicitHeight

        ColumnLayout {
            id: contentColumn
            width: parent.width
            spacing: 18
        }
    }
}
