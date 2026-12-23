pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

/**
 * Login state shared by the greeter surfaces on every screen.
 * Passwords are only forwarded to greetd, never stored or checked here.
 */
Scope {
    id: root

    enum Phase { Idle, Checking, Failed, Success }

    // Demo mode fakes the login so that the greeter can be previewed in a window.
    property bool demo: false
    readonly property string demoPassword: "demo"

    // Installed sessions, the default one first
    property var sessions: demo ? [
        { id: "niri", name: "Niri", command: "niri-session", desktop: "niri" },
        { id: "plasma", name: "Plasma (Wayland)", command: "startplasma-wayland", desktop: "KDE" },
        { id: "gnome", name: "GNOME", command: "gnome-session", desktop: "GNOME" },
    ] : [
        { id: "niri", name: "Niri", command: "niri-session", desktop: "niri" },
    ]
    // Session id by user name, remembered between logins
    property var userSessions: ({})
    readonly property int sessionIndex: Math.max(0, sessions.findIndex(s => s.id === userSessions[user]))
    readonly property var session: sessions[sessionIndex]
    property bool launched: false
    property var users: []
    property int userIndex: 0
    readonly property string user: users[userIndex] ?? ""

    property int phase: GreeterContext.Phase.Idle
    property string text: ""
    // Extra question or message from PAM, e.g. a one-time code
    property string prompt: ""
    property string errorText: ""
    property bool awaitingAnswer: false
    property bool passwordSent: false
    readonly property bool busy: phase === GreeterContext.Phase.Checking || phase === GreeterContext.Phase.Success

    function nextUser() {
        if (root.busy || root.users.length < 2)
            return;
        root.cancel();
        root.userIndex = (root.userIndex + 1) % root.users.length;
    }

    function selectSession(index) {
        if (root.busy || root.user === "" || !root.sessions[index])
            return;
        root.userSessions = Object.assign({}, root.userSessions, { [root.user]: root.sessions[index].id });
    }

    function cancel() {
        if (root.phase === GreeterContext.Phase.Success || (root.demo && root.busy))
            return;
        if (root.awaitingAnswer || root.phase === GreeterContext.Phase.Checking) {
            Greetd.cancelSession();
            root.phase = GreeterContext.Phase.Idle;
        }
        root.awaitingAnswer = false;
        root.prompt = "";
        root.text = "";
    }

    function submit() {
        if (root.busy || root.user === "")
            return;
        root.errorText = "";
        failedTimer.stop();
        root.phase = GreeterContext.Phase.Checking;

        if (root.demo) {
            demoTimer.restart();
        } else if (root.awaitingAnswer) {
            root.awaitingAnswer = false;
            root.prompt = "";
            root.answer();
        } else if (!Greetd.available) {
            root.fail("greetd is not available");
        } else {
            root.passwordSent = false;
            Greetd.createSession(root.user);
        }
    }

    function answer() {
        const response = root.text;
        root.text = "";
        root.passwordSent = true;
        Greetd.respond(response);
    }

    function fail(message) {
        root.text = "";
        root.prompt = "";
        root.awaitingAnswer = false;
        root.errorText = message;
        root.phase = GreeterContext.Phase.Failed;
        failedTimer.restart();
    }

    onTextChanged: {
        if (text.length > 0 && phase === GreeterContext.Phase.Failed) {
            failedTimer.stop();
            phase = GreeterContext.Phase.Idle;
        }
    }

    // Called by the surface once the success animation covered the screen
    function finish() {
        if (root.phase !== GreeterContext.Phase.Success)
            return;
        if (root.demo) {
            demoResetTimer.restart();
        } else if (!root.launched) { // Every screen reports the end of its animation
            root.launched = true;
            const environment = ["XDG_SESSION_TYPE=wayland"];
            if (root.session.desktop)
                environment.push(`XDG_SESSION_DESKTOP=${root.session.id}`, `XDG_CURRENT_DESKTOP=${root.session.desktop}`);
            // greetd runs this in a shell, so the command line needs no splitting
            Greetd.launch([root.session.command], environment);
        }
    }

    Connections {
        target: Greetd
        enabled: !root.demo

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) {
                root.prompt = message;
                return;
            }
            if (!root.passwordSent) {
                root.answer();
                return;
            }
            // Anything after the password needs another answer from the user
            root.prompt = message;
            root.awaitingAnswer = true;
            root.phase = GreeterContext.Phase.Idle;
        }
        function onAuthFailure(message) {
            root.fail("");
        }
        function onReadyToLaunch() {
            if (root.phase !== GreeterContext.Phase.Checking) // Canceled meanwhile
                return;
            lastUserFile.setText(root.user);
            lastSessionsFile.setText(JSON.stringify(root.userSessions));
            root.text = "";
            root.prompt = "";
            root.phase = GreeterContext.Phase.Success;
        }
        function onError(error) {
            console.warn("[Greeter] greetd error:", error);
            // greetd also complains while tearing down a failed or canceled login
            if (!root.busy)
                return;
            root.launched = false;
            root.fail(error);
        }
    }

    Timer {
        id: failedTimer
        interval: 2500
        onTriggered: root.phase = GreeterContext.Phase.Idle
    }
    Timer {
        id: demoTimer
        interval: 1400
        onTriggered: {
            if (root.text === root.demoPassword) {
                root.text = "";
                root.phase = GreeterContext.Phase.Success;
            } else {
                root.fail("");
            }
        }
    }
    Timer {
        id: demoResetTimer
        interval: 900
        onTriggered: root.phase = GreeterContext.Phase.Idle
    }

    FileView {
        path: root.demo ? "" : (Quickshell.env("OWARI_GREETER_SESSIONS") || "")
        printErrors: false
        onLoaded: root.sessions = JSON.parse(text())
    }
    FileView {
        id: lastSessionsFile
        path: Quickshell.env("OWARI_GREETER_LAST_SESSIONS") || ""
        blockWrites: true // The greeter quits right after the login
        printErrors: false
        onLoaded: {
            try {
                root.userSessions = JSON.parse(text()) ?? {};
            } catch (e) {
                console.warn("[Greeter] ignoring the remembered sessions:", e);
            }
        }
    }

    // Regular accounts that can log in
    FileView {
        path: "/etc/passwd"
        onLoaded: {
            root.users = text().split("\n").map(line => line.split(":")).filter(f => {
                const uid = parseInt(f[2]);
                return uid >= 1000 && uid < 60000 && !/(nologin|false)$/.test(f[6] ?? "");
            }).map(f => f[0]);
            root.selectLastUser();
        }
    }

    function selectLastUser() {
        const index = root.users.indexOf(lastUserFile.text().trim());
        if (index >= 0)
            root.userIndex = index;
    }
    FileView {
        id: lastUserFile
        path: Quickshell.env("OWARI_GREETER_LAST_USER") || ""
        blockWrites: true // The greeter quits right after the login
        printErrors: false
        onLoaded: root.selectLastUser()
    }
}
