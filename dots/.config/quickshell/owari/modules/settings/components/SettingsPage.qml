import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

StyledFlickable {
    id: root
    property string title: ""
    property bool canGoBack: false
    property real maximumWidth: 720
    default property alias cards: cardColumn.data

    signal backRequested()

    function reveal(row) {
        const y = row.mapToItem(root.contentItem, 0, 0).y;
        root.contentY = Math.max(0, Math.min(y - (root.height - row.height) / 2, root.contentHeight - root.height));
        row.flash();
    }

    clip: true
    contentWidth: width
    contentHeight: cardColumn.implicitHeight + 24 + 60

    ColumnLayout {
        id: cardColumn
        width: Math.min(root.width - 40, root.maximumWidth)
        anchors {
            top: parent.top
            topMargin: 24
            horizontalCenter: parent.horizontalCenter
        }
        spacing: 24

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: root.canGoBack ? 0 : 6
            spacing: 10

            RippleButton {
                visible: root.canGoBack
                implicitWidth: 40
                implicitHeight: 40
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colLayer2Base
                onClicked: root.backRequested()
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "arrow_back"
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnLayer2
                }
            }
            StyledText {
                Layout.fillWidth: true
                text: root.title
                color: Appearance.colors.colOnLayer0
                elide: Text.ElideRight
                font {
                    family: Appearance.font.family.title
                    pixelSize: 30
                    variableAxes: Appearance.font.variableAxes.title
                }
            }
        }
    }
}
