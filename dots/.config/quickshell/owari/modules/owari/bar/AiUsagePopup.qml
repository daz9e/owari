pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

StyledPopup {
    id: root

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 14

        Repeater {
            model: AiUsage.providers

            ColumnLayout {
                id: provider
                required property var modelData
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    spacing: 6

                    CustomIcon {
                        implicitWidth: 16
                        implicitHeight: 16
                        width: 16
                        height: 16
                        source: AiUsage.iconName(provider.modelData)
                        colorize: true
                        color: Appearance.colors.colSubtext
                    }
                    StyledText {
                        text: provider.modelData.name
                        font {
                            weight: Font.DemiBold
                            pixelSize: Appearance.font.pixelSize.normal
                        }
                        color: Appearance.colors.colOnSurfaceVariant
                    }
                }

                Repeater {
                    model: provider.modelData.windows

                    ColumnLayout {
                        id: usageWindow
                        required property var modelData
                        readonly property string timeUntilReset: AiUsage.timeUntilReset(modelData)
                        Layout.fillWidth: true
                        spacing: 4
                        opacity: provider.modelData.error ? 0.6 : 1

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16

                            StyledText {
                                text: AiUsage.windowName(usageWindow.modelData)
                                color: Appearance.colors.colOnSurfaceVariant
                            }
                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignRight
                                visible: usageWindow.timeUntilReset.length > 0
                                text: Translation.tr("resets in %1").arg(usageWindow.timeUntilReset)
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignRight
                                text: `${Math.round(usageWindow.modelData.percent)}%`
                                color: Appearance.colors.colOnSurfaceVariant
                            }
                        }

                        StyledProgressBar {
                            Layout.fillWidth: true
                            valueBarWidth: 240
                            value: usageWindow.modelData.percent / 100
                            highlightColor: usageWindow.modelData.percent >= Config.options.bar.aiUsage.warningThreshold ? Appearance.colors.colError : Appearance.colors.colPrimary
                        }
                    }
                }

                StyledText {
                    visible: text.length > 0
                    text: AiUsage.errorText(provider.modelData.error)
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }
}
