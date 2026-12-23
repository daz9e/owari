pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

/**
 * Logo and fullest limit of each AI subscription
 */
MouseArea {
    id: root
    property bool vertical: false
    property int maxShown: 3 // The popup has the rest

    implicitWidth: vertical ? Appearance.sizes.baseVerticalBarWidth : layout.implicitWidth + 4 * 2
    implicitHeight: vertical ? layout.implicitHeight : Appearance.sizes.barHeight
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: !Config.options.bar.tooltips.clickToShow

    onPressed: event => {
        if (event.button === Qt.RightButton) AiUsage.refresh();
    }

    GridLayout {
        id: layout
        anchors.centerIn: parent
        columns: root.vertical ? 1 : -1
        columnSpacing: 6
        rowSpacing: 8

        Repeater {
            model: AiUsage.fullestProviders(root.maxShown)

            GridLayout {
                id: provider
                required property var modelData
                readonly property real percent: AiUsage.highestPercent(modelData)
                readonly property bool warning: percent >= Config.options.bar.aiUsage.warningThreshold
                Layout.alignment: Qt.AlignCenter
                columns: root.vertical ? 1 : 2
                columnSpacing: 2
                rowSpacing: 2
                opacity: modelData.error ? 0.6 : 1

                ClippedFilledCircularProgress {
                    id: progress
                    Layout.alignment: Qt.AlignCenter
                    lineWidth: Appearance.rounding.unsharpen
                    implicitSize: 20
                    value: Math.max(0, provider.percent) / 100
                    colPrimary: Appearance.colors.colOnSecondaryContainer
                    enableAnimation: false

                    Item {
                        anchors.centerIn: parent
                        width: progress.implicitSize
                        height: progress.implicitSize

                        CustomIcon {
                            anchors.centerIn: parent
                            width: 12
                            height: 12
                            source: AiUsage.iconName(provider.modelData)
                            colorize: true
                            color: Appearance.m3colors.m3onSecondaryContainer
                        }
                    }
                }

                Item { // Fixed width, so that the bar doesn't move with the numbers
                    Layout.alignment: Qt.AlignCenter
                    implicitWidth: fullPercentageTextMetrics.width
                    implicitHeight: percentageText.implicitHeight

                    TextMetrics {
                        id: fullPercentageTextMetrics
                        text: "100"
                        font.pixelSize: Appearance.font.pixelSize.small
                    }

                    StyledText {
                        id: percentageText
                        anchors.centerIn: parent
                        color: provider.warning ? Appearance.colors.colError : Appearance.colors.colOnLayer1
                        font.pixelSize: Appearance.font.pixelSize.small
                        text: provider.percent >= 0 ? `${Math.round(provider.percent)}` : "–"
                    }
                }
            }
        }
    }

    AiUsagePopup {
        hoverTarget: root
    }
}
