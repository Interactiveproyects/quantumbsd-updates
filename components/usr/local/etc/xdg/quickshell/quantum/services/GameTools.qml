pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string helper: Quickshell.env("QUANTUM_GAME_CAPTURE") || "/usr/local/libexec/quantum-bsd/game-capture"
    property string mode: ""
    property string pending: ""
    property string output: ""
    property string status: ""
    readonly property bool recording: recorder.running && mode === "record"
    readonly property bool replaying: recorder.running && mode === "replay"

    function action(name: string): void {
        if (Shell.locked || delayed.running || utility.running)
            return;
        if ((name === "record" && recording) || (name === "replay" && replaying)) {
            recorder.signal(2);
            return;
        }
        if ((name === "record" && replaying) || (name === "replay" && recording)) {
            status = I18n.t("Detené la captura activa para cambiar de modo.");
            return;
        }
        if (name === "save" && !replaying) {
            status = I18n.t("Activá primero la repetición.");
            Quickshell.execDetached(["notify-send", "QuantumBSD", status]);
            return;
        }
        output = Wm.screen?.name ?? "";
        pending = name;
        status = "";
        if (name !== "folder")
            Shell.gameBarOpen = false;
        delayed.restart();
    }

    Connections {
        target: Shell
        function onLockedChanged() {
            if (Shell.locked) {
                delayed.stop();
                if (recorder.running)
                    recorder.signal(2);
            }
        }
    }

    Timer {
        id: delayed
        interval: 220
        onTriggered: {
            const command = [root.helper, root.pending, "--output", root.output];
            if (root.pending === "record" || root.pending === "replay") {
                root.mode = root.pending;
                recorder.command = command;
                recorder.running = true;
            } else {
                utility.operation = root.pending;
                utility.command = command;
                utility.running = true;
            }
        }
    }

    Process {
        id: recorder
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (code, status) => {
            const file = stdout.text.trim();
            if (code !== 0)
                root.finish(false, stderr.text.trim());
            else if (file)
                root.finish(true, file);
            root.mode = "";
        }
    }

    Process {
        id: utility
        property string operation: ""
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (code, status) => {
            if (code !== 0)
                root.finish(false, stderr.text.trim());
            else if (operation !== "folder")
                root.finish(true, stdout.text.trim());
        }
    }

    function finish(success: bool, description: string): void {
        status = success ? I18n.t("Guardado en ") + description : I18n.t("Error de captura") + (description ? " · " + description.split("\n").slice(-1)[0] : "");
        Quickshell.execDetached(["notify-send", "-a", "QuantumBSD", I18n.t("Barra de juego"), status]);
    }
}
