pragma ComponentBehavior: Bound
import QtQuick
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight.pages

Item {
    id: root
    property string page: "home"

    readonly property var pageComponents: ({
        home: homePage,
        wifi: wifiPage,
        bluetooth: bluetoothPage,
        sound: soundPage,
        display: displayPage,
        today: todayPage
    })

    function openPage(page) {
        root.page = page;
    }

    Keys.onEscapePressed: event => {
        event.accepted = page !== "home"; // On the home page Esc closes the sidebar
        openPage("home");
    }

    Connections {
        target: GlobalStates
        function onSidebarRightOpenChanged() {
            if (GlobalStates.sidebarRightOpen) pageLoader.focusPage();
            else root.openPage("home"); // Also stops looking for Bluetooth devices
        }
    }

    StyledRectangularShadow {
        target: background
    }
    Rectangle {
        id: background
        anchors.fill: parent
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        radius: Appearance.rounding.screenRounding - Appearance.sizes.gapsOut + 1

        Loader {
            id: pageLoader
            anchors.fill: parent
            anchors.margins: 10
            focus: true
            sourceComponent: root.pageComponents[root.page]

            function focusPage() {
                if (root.page === "home") item.focusSearch();
                else root.forceActiveFocus(); // For Esc
            }

            onLoaded: {
                if (!GlobalStates.sidebarRightOpen) return;
                focusPage();
                enterAnimation.restart();
            }
            transform: Translate {
                id: slide
            }

            ParallelAnimation {
                id: enterAnimation
                NumberAnimation {
                    target: slide
                    property: "x"
                    from: root.page === "home" ? -40 : 40 // Back or forward
                    to: 0
                    duration: Appearance.animation.elementMoveEnter.duration
                    easing.type: Appearance.animation.elementMoveEnter.type
                    easing.bezierCurve: Appearance.animation.elementMoveEnter.bezierCurve
                }
                NumberAnimation {
                    target: pageLoader
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Appearance.animation.elementMoveFast.duration
                }
            }
        }
    }

    Component {
        id: homePage
        HomePage {
            onPageRequested: page => root.openPage(page)
        }
    }
    Component {
        id: wifiPage
        WifiPage {
            onBack: root.openPage("home")
        }
    }
    Component {
        id: bluetoothPage
        BluetoothPage {
            onBack: root.openPage("home")
        }
    }
    Component {
        id: soundPage
        SoundPage {
            onBack: root.openPage("home")
        }
    }
    Component {
        id: displayPage
        DisplayPage {
            onBack: root.openPage("home")
        }
    }
    Component {
        id: todayPage
        TodayPage {
            onBack: root.openPage("home")
        }
    }
}
