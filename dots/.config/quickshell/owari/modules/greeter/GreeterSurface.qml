pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * One big Material shape that is the whole login: it shows the clock, morphs
 * with every typed character, spins while checking, blushes on a wrong password
 * and pops away on success while the wallpaper comes into focus.
 */
MouseArea {
    id: root
    required property GreeterContext context

    readonly property bool checking: context.phase === GreeterContext.Phase.Checking
    readonly property bool failed: context.phase === GreeterContext.Phase.Failed
    readonly property bool success: context.phase === GreeterContext.Phase.Success
    readonly property bool typing: (context.text.length > 0 || context.awaitingAnswer || checking) && !success

    readonly property real shapeSize: Math.min(width, height) * 0.46
    readonly property color shapeColor: failed ? Appearance.colors.colErrorContainer : Appearance.colors.colPrimaryContainer
    readonly property color contentColor: failed ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnPrimaryContainer

    readonly property list<var> shapeCycle: [
        MaterialShape.Shape.Cookie9Sided,
        MaterialShape.Shape.Cookie7Sided,
        MaterialShape.Shape.Cookie6Sided,
        MaterialShape.Shape.Sunny,
        MaterialShape.Shape.Cookie4Sided,
        MaterialShape.Shape.Clover8Leaf,
        MaterialShape.Shape.Cookie12Sided,
        MaterialShape.Shape.Flower,
    ]

    function focusInput() {
        input.forceActiveFocus();
    }
    onPressed: {
        sessionMenuOpen = false;
        focusInput();
    }
    Component.onCompleted: {
        focusInput();
        appeared = true;
    }

    property bool appeared: false

    property bool sessionMenuOpen: false
    readonly property bool busy: context.busy
    onBusyChanged: if (busy) sessionMenuOpen = false

    function stepSession(step) {
        if (busy || context.sessions.length < 2)
            return;
        sessionMenuOpen = true;
        const count = context.sessions.length;
        context.selectSession((context.sessionIndex + step + count) % count);
    }

    // Success: 0 is the login screen, 1 is the bare sharp wallpaper
    property real leave: 0
    property real shapeLeave: 0
    onSuccessChanged: {
        if (success) {
            leaveAnim.restart();
        } else {
            leaveAnim.stop();
            leave = 0;
            shapeLeave = 0;
        }
    }
    SequentialAnimation {
        id: leaveAnim
        PauseAnimation { duration: 200 } // Morph into a circle first
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "shapeLeave"
                from: 0
                to: 1
                duration: 450
                easing.type: Easing.InBack
                easing.overshoot: 2
            }
            NumberAnimation {
                target: root
                property: "leave"
                from: 0
                to: 1
                duration: 750
                easing.type: Easing.InOutCubic
            }
        }
        ScriptAction { script: root.context.finish() }
    }

    // Background
    Rectangle {
        anchors.fill: parent
        color: Appearance.m3colors.m3background
    }
    Image {
        id: wallpaper
        anchors.fill: parent
        readonly property string path: Config.options.background.wallpaperPath
        readonly property bool isVideo: /\.(mp4|webm|mkv|avi|mov)$/.test(path)
        source: Config.ready ? Qt.resolvedUrl(isVideo ? Config.options.background.thumbnailPath : path) : ""
        sourceSize.width: root.width * Screen.devicePixelRatio
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: 600 }
        }
        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: root.leave < 1
            blur: 1 - root.leave
            blurMax: 64
        }
    }
    Rectangle {
        anchors.fill: parent
        color: ColorUtils.transparentize(Appearance.m3colors.m3background, 0.45)
        opacity: 1 - root.leave
    }

    // The shape and everything inside
    Item {
        id: center
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: shakeOffset
        width: root.shapeSize
        height: root.shapeSize
        property real shakeOffset: 0

        scale: root.appeared ? 1 : 0.6
        opacity: root.appeared ? 1 : 0
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveSlowSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveSlowSpatial
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: 300 }
        }

        MaterialShape {
            id: shape
            anchors.centerIn: parent
            implicitSize: root.shapeSize
            shape: root.success ? MaterialShape.Shape.Circle
                : root.failed ? MaterialShape.Shape.SoftBurst
                : root.shapeCycle[root.context.text.length % root.shapeCycle.length]
            color: root.shapeColor
            scale: Math.max(0, 1 - root.shapeLeave)
            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }

            property real speed: root.checking ? 220 : 6 // Degrees per second
            Behavior on speed {
                NumberAnimation {
                    duration: 500
                    easing.type: Easing.InOutQuad
                }
            }
            FrameAnimation {
                running: root.visible && !root.success
                onTriggered: shape.rotation = (shape.rotation + shape.speed * Math.min(frameTime, 0.05)) % 360
            }
        }

        // Clock: big in the middle, moves up to make room for the password
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.typing ? parent.height * 0.17 : (parent.height - height) / 2
            spacing: 0
            opacity: root.success ? 0 : 1
            scale: root.typing ? 0.42 : 1
            transformOrigin: Item.Top
            Behavior on y {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }
            Behavior on scale {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: DateTime.time
                color: root.contentColor
                renderType: Text.QtRendering // Stays smooth while scaling
                font {
                    family: Appearance.font.family.expressive
                    pixelSize: root.shapeSize * 0.24
                    weight: Font.Bold
                }
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: DateTime.longDate
                color: root.contentColor
                opacity: root.typing ? 0 : 0.8
                renderType: Text.QtRendering
                font.pixelSize: root.shapeSize * 0.05
                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
            }
        }

        // Password characters
        Item {
            anchors.centerIn: parent
            width: parent.width * 0.62
            height: charSize * 1.5
            clip: true
            opacity: root.typing ? 1 : 0
            readonly property real charSize: root.shapeSize * 0.075
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }

            ListModel {
                id: chars
                readonly property int target: root.context.text.length
                onTargetChanged: {
                    while (count > target)
                        remove(count - 1);
                    while (count < target)
                        append({});
                }
            }
            Row {
                id: charRow
                spacing: parent.charSize * 0.25
                anchors.verticalCenter: parent.verticalCenter
                // Centered until it overflows, then the end stays visible
                x: width > parent.width ? parent.width - width : (parent.width - width) / 2
                Behavior on x {
                    animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                }
                Repeater {
                    model: chars
                    delegate: MaterialShape {
                        id: charShape
                        required property int index
                        implicitSize: charRow.parent.charSize
                        shape: [
                            MaterialShape.Shape.Clover4Leaf,
                            MaterialShape.Shape.Triangle,
                            MaterialShape.Shape.Pill,
                            MaterialShape.Shape.SoftBurst,
                            MaterialShape.Shape.Diamond,
                            MaterialShape.Shape.ClamShell,
                            MaterialShape.Shape.Pentagon,
                        ][index % 7]
                        color: root.contentColor
                        scale: 0
                        NumberAnimation on scale {
                            to: 1
                            duration: 300
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
                        }
                    }
                }
            }
        }

        // User, click to switch
        RippleButton {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.71
            implicitWidth: userRow.implicitWidth + 24
            implicitHeight: 34
            buttonRadius: height / 2
            enabled: root.context.users.length > 1
            opacity: root.success ? 0 : 1
            colBackground: "transparent"
            onClicked: {
                root.context.nextUser();
                root.focusInput();
            }
            contentItem: Item {
                Row {
                    id: userRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "account_circle"
                        fill: 1
                        iconSize: 20
                        color: root.contentColor
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.context.user
                        color: root.contentColor
                        font.pixelSize: Appearance.font.pixelSize.large
                    }
                }
            }
        }

        SequentialAnimation {
            id: shake
            NumberAnimation { target: center; property: "shakeOffset"; to: -36; duration: 55 }
            NumberAnimation { target: center; property: "shakeOffset"; to: 30; duration: 70 }
            NumberAnimation { target: center; property: "shakeOffset"; to: -18; duration: 60 }
            NumberAnimation { target: center; property: "shakeOffset"; to: 10; duration: 55 }
            NumberAnimation { target: center; property: "shakeOffset"; to: 0; duration: 50 }
        }
    }

    onFailedChanged: if (failed) shake.restart()

    // Error or extra PAM prompt
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: center.bottom
        anchors.topMargin: 24
        readonly property string message: root.failed ? (root.context.errorText || Translation.tr("Incorrect password")) : root.context.prompt
        text: message
        opacity: message !== "" && !root.success ? 1 : 0
        color: root.failed ? Appearance.colors.colError : Appearance.colors.colOnLayer0
        font.pixelSize: Appearance.font.pixelSize.large
        Behavior on opacity {
            NumberAnimation { duration: 150 }
        }
    }

    // Status and power
    RowLayout {
        id: statusRow
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 24
        }
        height: 40
        spacing: 14
        opacity: 0.75 * (1 - root.leave)

        StyledText {
            text: Xkb.currentLayoutCode.length <= 3 ? Xkb.currentLayoutCode.toUpperCase() : Xkb.currentLayoutCode
            visible: text !== ""
            color: Appearance.colors.colOnLayer0
        }
        Row {
            visible: UPower.displayDevice.isLaptopBattery
            spacing: 4
            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                fill: 1
                iconSize: 20
                text: UPower.displayDevice.state === UPowerDeviceState.Charging ? "bolt" : "battery_android_full"
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: `${Math.round(UPower.displayDevice.percentage * 100)}%`
                color: Appearance.colors.colOnLayer0
            }
        }
        IconAndTextToolbarButton {
            visible: root.context.sessions.length > 1
            implicitWidth: contentItem.implicitWidth + 24
            iconText: "desktop_windows"
            text: root.context.session.name
            colBackground: "transparent"
            colText: Appearance.colors.colOnLayer0
            onClicked: {
                if (!root.busy)
                    root.sessionMenuOpen = !root.sessionMenuOpen;
                root.focusInput();
            }
        }
        PowerButton {
            text: "dark_mode"
            verb: "suspend"
        }
        PowerButton {
            text: "restart_alt"
            verb: "reboot"
        }
        PowerButton {
            text: "power_settings_new"
            verb: "poweroff"
        }
    }

    // Session menu, also driven by the up and down keys
    Rectangle {
        id: sessionMenu
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: statusRow.top
            bottomMargin: root.sessionMenuOpen ? 8 : -4
        }
        width: sessionColumn.width + 16
        height: sessionColumn.height + 16
        radius: Appearance.rounding.normal
        color: Appearance.m3colors.m3surfaceContainer
        opacity: root.sessionMenuOpen ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 150 }
        }
        Behavior on anchors.bottomMargin {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        ColumnLayout {
            id: sessionColumn
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: root.context.sessions
                delegate: RippleButton {
                    id: sessionButton
                    required property var modelData
                    required property int index
                    readonly property color colText: toggled ? Appearance.colors.colOnSecondaryContainer : Appearance.m3colors.m3onSurface
                    Layout.fillWidth: true
                    Layout.minimumWidth: 180
                    implicitWidth: sessionName.implicitWidth + 64
                    implicitHeight: 40
                    buttonRadius: Appearance.rounding.small
                    toggled: index === root.context.sessionIndex
                    colBackgroundToggled: Appearance.colors.colSecondaryContainer
                    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                    colRippleToggled: Appearance.colors.colSecondaryContainerActive
                    onClicked: {
                        root.context.selectSession(index);
                        root.sessionMenuOpen = false;
                        root.focusInput();
                    }
                    contentItem: Item {
                        StyledText {
                            id: sessionName
                            anchors {
                                left: parent.left
                                leftMargin: 8
                                verticalCenter: parent.verticalCenter
                            }
                            text: sessionButton.modelData.name
                            color: sessionButton.colText
                        }
                        MaterialSymbol {
                            anchors {
                                right: parent.right
                                rightMargin: 4
                                verticalCenter: parent.verticalCenter
                            }
                            visible: sessionButton.toggled
                            text: "check"
                            iconSize: 20
                            color: sessionButton.colText
                        }
                    }
                }
            }
        }
    }

    component PowerButton: IconToolbarButton {
        required property string verb
        implicitHeight: 40
        colBackground: "transparent"
        colText: Appearance.colors.colOnLayer0
        onClicked: {
            if (root.context.demo)
                console.log("[Greeter] demo:", verb);
            else
                Quickshell.execDetached(["systemctl", verb]);
            root.focusInput();
        }
    }

    // Invisible, the shapes above are the visual feedback
    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData
        readOnly: root.context.busy
        onTextChanged: {
            if (text !== "")
                root.sessionMenuOpen = false;
            if (root.context.text !== text)
                root.context.text = text;
        }
        // With the menu open, Enter and Escape only close it
        onAccepted: {
            if (root.sessionMenuOpen)
                root.sessionMenuOpen = false;
            else
                root.context.submit();
        }
        Keys.onEscapePressed: {
            if (root.sessionMenuOpen)
                root.sessionMenuOpen = false;
            else
                root.context.cancel();
        }
        Keys.onUpPressed: root.stepSession(-1)
        Keys.onDownPressed: root.stepSession(1)
        Connections {
            target: root.context
            function onTextChanged() {
                if (input.text !== root.context.text)
                    input.text = root.context.text;
            }
        }
    }
}
