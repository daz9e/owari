pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight
import qs.modules.owari.sidebarRight.calendar
import qs.modules.owari.sidebarRight.pomodoro

SidebarPage {
    id: root
    title: Translation.tr("Today")

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 320
        radius: Appearance.rounding.large
        color: Appearance.colors.colLayer2

        CalendarWidget {
            anchors.fill: parent
            anchors.margins: 12
        }
    }

    SidebarGroup {
        title: Translation.tr("Tasks")

        SidebarRow {
            icon: "add"
            clickable: false
            ToolbarTextField {
                Layout.fillWidth: true
                colBackground: "transparent"
                placeholderText: Translation.tr("Add task")
                onAccepted: {
                    if (text.trim().length === 0) return;
                    Todo.addTask(text.trim());
                    clear();
                }
            }
        }
        Repeater {
            // Unfinished first, `position` is the one in the saved list
            model: Todo.list.map((task, position) => Object.assign({ position }, task)).sort((a, b) => a.done - b.done || a.position - b.position)
            SidebarRow {
                id: row
                required property var modelData
                tone: 1
                on: modelData.done
                icon: modelData.done ? "check" : "radio_button_unchecked"
                title: modelData.content
                wrapTitle: true
                onClicked: modelData.done ? Todo.markUnfinished(modelData.position) : Todo.markDone(modelData.position)

                SidebarIconButton {
                    colBackground: "transparent"
                    buttonIcon: "delete"
                    tooltip: Translation.tr("Delete")
                    onClicked: Todo.deleteItem(row.modelData.position)
                }
            }
        }
    }

    SidebarGroup {
        title: Translation.tr("Timer")

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 330
            radius: Appearance.rounding.large
            color: Appearance.colors.colLayer2

            PomodoroWidget {
                anchors.fill: parent
                anchors.margins: 12
            }
        }
    }
}
