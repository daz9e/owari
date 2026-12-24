import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("About")

    component Project: SettingsRow {
        id: project
        property string logo
        property string name
        property string details
        default property alias buttons: buttonFlow.data

        control: RowLayout {
            spacing: 20

            IconImage {
                implicitSize: 72
                source: Quickshell.iconPath(project.logo)
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                StyledText {
                    text: project.name
                    font.pixelSize: Appearance.font.pixelSize.title
                    color: Appearance.colors.colOnLayer2
                }
                StyledText {
                    Layout.fillWidth: true
                    text: project.details
                    color: Appearance.colors.colOnLayer1
                    elide: Text.ElideRight
                }
                Flow {
                    id: buttonFlow
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 8
                }
            }
        }
    }

    SettingsCard {
        title: Translation.tr("Shell")

        Project {
            logo: "owari"
            name: "Owari"
            details: "github.com/daz9e/owari"

            SettingsButton {
                materialIcon: "auto_stories"
                mainText: Translation.tr("Documentation")
                onClicked: Qt.openUrlExternally("https://github.com/daz9e/owari#readme")
            }
            SettingsButton {
                materialIcon: "bug_report"
                mainText: Translation.tr("Report a Bug")
                onClicked: Qt.openUrlExternally("https://github.com/daz9e/owari/issues")
            }
        }
    }

    SettingsCard {
        title: Translation.tr("System")

        Project {
            logo: SystemInfo.logo
            name: SystemInfo.distroName
            details: SystemInfo.homeUrl

            SettingsButton {
                materialIcon: "auto_stories"
                mainText: Translation.tr("Documentation")
                onClicked: Qt.openUrlExternally(SystemInfo.documentationUrl)
            }
            SettingsButton {
                materialIcon: "support"
                mainText: Translation.tr("Help & Support")
                onClicked: Qt.openUrlExternally(SystemInfo.supportUrl)
            }
            SettingsButton {
                materialIcon: "bug_report"
                mainText: Translation.tr("Report a Bug")
                onClicked: Qt.openUrlExternally(SystemInfo.bugReportUrl)
            }
            SettingsButton {
                materialIcon: "policy"
                mainText: Translation.tr("Privacy Policy")
                onClicked: Qt.openUrlExternally(SystemInfo.privacyPolicyUrl)
            }
        }
    }

    SettingsCard {
        title: Translation.tr("Credits")

        SettingsRow {
            icon: "history_edu"
            title: Translation.tr("Based on illogical-impulse by end-4")

            SettingsButton {
                materialIcon: "code"
                mainText: Translation.tr("Original project")
                onClicked: Qt.openUrlExternally("https://github.com/end-4/dots-hyprland")
            }
            SettingsButton {
                materialIcon: "favorite"
                mainText: Translation.tr("Support")
                onClicked: Qt.openUrlExternally("https://github.com/sponsors/end-4")
            }
        }
    }
}
