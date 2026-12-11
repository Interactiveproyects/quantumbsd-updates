// Barra de juego de QuantumBSD · diseño v3 de Quantum Linux (port a Quickshell).
// Adaptación del proyecto «barra-de-juego» de MoonOS/Quantum Linux: misma
// disposición, tarjetas y funciones, usando los servicios nativos de QuantumBSD.
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.services
import qs.components

PanelWindow {
    id: bar
    screen: Wm.screen
    color: "transparent"
    anchors { top: true; left: true; bottom: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quantum-game-bar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    // ---- paleta del diseño v3
    readonly property color night: "#0c0b12"
    readonly property color panel: "#16151f"
    readonly property color panel2: "#1f1d2b"
    readonly property color panel3: "#292638"
    readonly property color line: "#2c2a3a"
    readonly property color fg: "#f1f0f7"
    readonly property color fg2: "#d8d5e6"
    readonly property color muted: "#aaa6bd"
    readonly property color acc: "#c3b1ff"
    readonly property color accInk: "#1a1530"
    readonly property color cele: "#a6dcff"
    readonly property color rosa: "#ffb3c6"

    // ---- datos
    readonly property bool demo: Quickshell.env("QUANTUM_GAMEBAR_DEMO") === "1"
    readonly property var appAudio: Pipewire.nodes.values.filter(node => node.isStream && node.isSink && node.audio)
    property var gpu: ({})
    property real fps: 0
    property var fpsHistory: []
    property var thumbs: []
    property string clock: Qt.formatTime(new Date(), "HH:mm")

    readonly property var discordNode: nodeMatching(["discord", "webcord", "vesktop"])
    readonly property var musicNode: nodeMatching(["spotify", "rhythmbox", "elisa", "strawberry", "vlc"])
    readonly property var gameNode: appAudio.find(node => node !== discordNode && node !== musicNode) ?? null

    readonly property real cpu: demo ? 0.38 : SysInfo.cpu
    readonly property real cpuTemp: demo ? 62 : SysInfo.temp
    readonly property real gpuUse: demo ? 71 : (gpu.utilization ?? -1)
    readonly property real gpuTemp: demo ? 68 : (gpu.temperature ?? 0)
    readonly property real ramUse: demo ? 0.58 : SysInfo.ram
    readonly property real ramUsedGb: demo ? 9.2 : SysInfo.ramUsedGb
    readonly property string gameName: (Wm.active?.title ?? "").trim().slice(0, 40)

    // ---- estado de la interfaz
    property bool showPerf: true
    property bool showCaps: true
    property bool showAudio: true
    property bool shown: false
    property bool closing: false

    function nodeMatching(keys): var {
        for (const node of appAudio) {
            const name = String(node.properties?.["application.name"] ?? node.description ?? node.name ?? "").toLowerCase();
            if (keys.some(key => name.includes(key)))
                return node;
        }
        return null;
    }

    function closeBar(): void {
        if (closing)
            return;
        closing = true;
        closeAnim.start();
    }

    function toggleReplay(): void {
        if (GameTools.replaying)
            GameTools.action("save");
        else
            GameTools.action("replay");
    }

    PwObjectTracker { objects: bar.appAudio }
    Component.onCompleted: {
        SysInfo.users += 1;
        shownTimer.start();
        thumbnailProbe.running = true;
        revealPerf.start();
        revealCaps.start();
        revealAudio.start();
        fpsTimer.start();
    }
    Component.onDestruction: SysInfo.users -= 1

    Timer {
        id: shownTimer
        interval: 40
        onTriggered: bar.shown = true
    }

    Timer {
        id: revealPerf
        interval: 300
        onTriggered: perfCard.revealed = true
    }
    Timer {
        id: revealCaps
        interval: 420
        onTriggered: capsCard.revealed = true
    }
    Timer {
        id: revealAudio
        interval: 540
        onTriggered: audioCard.revealed = true
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: bar.clock = Qt.formatTime(new Date(), "HH:mm")
    }

    // GPU: se consulta solo mientras la barra está abierta.
    Timer {
        interval: 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!gpuProbe.running) gpuProbe.running = true
    }
    Process {
        id: gpuProbe
        command: [GameTools.helper, "gpu"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { bar.gpu = JSON.parse(text); } catch (error) { bar.gpu = {}; }
            }
        }
    }

    // FPS: MangoHud puede escribir el valor en este archivo; si no existe, se muestra «—».
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: if (!fpsProbe.running) fpsProbe.running = true
    }
    Process {
        id: fpsProbe
        command: ["/bin/sh", "-c", "cat \"${XDG_RUNTIME_DIR:-/tmp}/quantum-fps\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = parseFloat(text.trim());
                if (!bar.demo)
                    bar.fps = isNaN(value) ? 0 : value;
            }
        }
    }
    Timer {
        id: fpsTimer
        interval: 650
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (bar.demo) {
                const base = 140 + Math.floor(Math.random() * 9) - 4;
                bar.fps = base;
            }
            if (bar.fps > 0)
                bar.fpsHistory = bar.fpsHistory.concat([bar.fps]).slice(-49);
        }
    }

    Connections {
        target: GameTools
        function onStatusChanged() {
            if (!thumbnailProbe.running)
                thumbnailProbe.running = true;
        }
    }

    Process {
        id: thumbnailProbe
        command: ["/bin/sh", "-c", "d=\"$(xdg-user-dir VIDEOS 2>/dev/null || echo \"$HOME/Videos\")/QuantumBSD\"; [ -d \"$d\" ] && ls -t \"$d\"/*.png 2>/dev/null | head -3"]
        stdout: StdioCollector {
            onStreamFinished: bar.thumbs = text.split("\n").filter(line => line.length > 0)
        }
    }

    // Animación de salida antes de desmontar la ventana.
    ParallelAnimation {
        id: closeAnim
        NumberAnimation { target: dim; property: "opacity"; to: 0; duration: 380; easing.type: Easing.InCubic }
        NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 380; easing.type: Easing.InCubic }
        ScriptAction { script: Shell.gameBarOpen = false }
    }

    // ---- fondo oscurecido
    Rectangle {
        id: dim
        anchors.fill: parent
        color: bar.night
        opacity: bar.shown ? 0.74 : 0
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: bar.closeBar()
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: bar.closeBar()
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_M && (event.modifiers & Qt.AltModifier)) {
                Audio.toggleMic();
                event.accepted = true;
            }
        }

        // Lienzo de 1920 × 1080 escalado a la pantalla (como el diseño original).
        Item {
            id: stage
            width: 1720
            height: 1080
            anchors.centerIn: parent
            scale: Math.min(1, (parent.width - 24) / width, (parent.height - 120) / height)
            transformOrigin: Item.Center

            // ================= barra superior =================
            Row {
                id: topRow
                anchors.horizontalCenter: parent.horizontalCenter
                y: 26 + (bar.shown ? 0 : -30)
                spacing: 12
                Behavior on y { NumberAnimation { duration: 500; easing.type: Easing.OutBack } }

                // marca
                Rectangle {
                    width: brandRow.implicitWidth + 28
                    height: 62
                    radius: 22
                    color: bar.panel
                    Row {
                        id: brandRow
                        anchors.centerIn: parent
                        spacing: 12
                        Rectangle {
                            width: 46; height: 46; radius: 14; color: bar.acc
                            Icon { anchors.centerIn: parent; text: "sports_esports"; size: 24; color: bar.accInk }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0
                            Text { text: I18n.t("Barra de juego"); color: bar.fg; font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Bold }
                            Text {
                                visible: bar.gameName.length > 0
                                text: bar.gameName
                                color: bar.muted
                                font.family: Theme.font
                                font.pixelSize: 15
                                elide: Text.ElideRight
                                width: 260
                            }
                        }
                    }
                }

                // pestañas
                Rectangle {
                    width: tabsRow.implicitWidth + 16
                    height: 62
                    radius: 22
                    color: bar.panel
                    Row {
                        id: tabsRow
                        anchors.centerIn: parent
                        spacing: 6
                        Chip {
                            label: I18n.t("Rendimiento"); glyph: "monitoring"
                            checked: bar.showPerf
                            onClicked: bar.showPerf = !bar.showPerf
                        }
                        Chip {
                            label: I18n.t("Capturas"); glyph: "photo_camera"
                            checked: bar.showCaps
                            onClicked: bar.showCaps = !bar.showCaps
                        }
                        Chip {
                            label: I18n.t("Audio"); glyph: "volume_up"
                            checked: bar.showAudio
                            onClicked: bar.showAudio = !bar.showAudio
                        }
                        Chip {
                            label: I18n.t("Modo juego"); glyph: "bolt"
                            checked: Shell.gameMode
                            enabled: !Shell.gameModePending
                            onClicked: Shell.requestGameMode(!Shell.gameMode)
                        }
                        Chip {
                            label: I18n.t("No molestar"); glyph: "dark_mode"
                            checked: Settings.notifications.dnd
                            onClicked: Settings.set("notifications", "dnd", !Settings.notifications.dnd)
                        }
                    }
                }

                // micrófono + hora + ajustes
                Rectangle {
                    width: rightRow.implicitWidth + 16
                    height: 62
                    radius: 22
                    color: bar.panel
                    Row {
                        id: rightRow
                        anchors.centerIn: parent
                        spacing: 6
                        Chip {
                            label: I18n.t("Micrófono"); glyph: Audio.micMuted ? "mic_off" : "mic"
                            checked: Audio.micMuted
                            pink: true
                            enabled: !!Audio.source?.audio
                            onClicked: Audio.toggleMic()
                        }
                        Text {
                            text: bar.clock
                            color: bar.fg2
                            font.family: "DejaVu Sans Mono"
                            font.pixelSize: 17
                            leftPadding: 8; rightPadding: 8
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Rectangle {
                            width: 46; height: 46; radius: 15
                            color: gearHover.hovered ? bar.panel2 : "transparent"
                            Icon { anchors.centerIn: parent; text: "settings"; size: 23; color: bar.fg2 }
                            HoverHandler { id: gearHover }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { bar.closeBar(); Shell.personalize(); }
                            }
                        }
                    }
                }
            }

            // ================= tarjetas =================
            Row {
                id: cardsRow
                anchors.horizontalCenter: parent.horizontalCenter
                y: 138
                spacing: ((bar.showPerf ? 1 : 0) + (bar.showCaps ? 1 : 0) + (bar.showAudio ? 1 : 0)) > 1 ? 20 : 0

                // ---------- Rendimiento ----------
                Item {
                    width: bar.showPerf ? 560 : 0
                    height: 450
                    clip: true
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Rectangle {
                    id: perfCard
                    property bool revealed: false
                    width: 560; height: parent.height; radius: 28; color: bar.panel
                    visible: width > 0
                    opacity: revealed ? 1 : 0
                    y: revealed ? 0 : 36
                    Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 26
                        spacing: 16

                        CardHead { title: I18n.t("Rendimiento"); pinned: true }

                        Item {
                            width: parent.width; height: 96
                            Text {
                                id: fpsText
                                text: bar.fps > 0 ? Math.round(bar.fps) : "—"
                                color: bar.fg
                                font.family: Theme.font
                                font.pixelSize: 86
                                font.weight: Font.ExtraBold
                            }
                            Text {
                                text: "FPS"
                                color: bar.muted
                                font.family: Theme.font
                                font.pixelSize: 19
                                font.weight: Font.DemiBold
                                anchors.left: fpsText.right
                                anchors.leftMargin: 10
                                anchors.baseline: fpsText.baseline
                            }
                        }

                        Canvas {
                            id: fpsGraph
                            width: parent.width
                            height: 56
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                ctx.lineWidth = 2.5;
                                ctx.lineJoin = "round";
                                const values = bar.fpsHistory;
                                if (values.length < 2) {
                                    ctx.strokeStyle = bar.line;
                                    ctx.beginPath();
                                    ctx.moveTo(0, height - 12);
                                    ctx.lineTo(width, height - 12);
                                    ctx.stroke();
                                    return;
                                }
                                let lo = Math.min(...values) - 5;
                                let hi = Math.max(...values) + 5;
                                ctx.strokeStyle = bar.acc;
                                ctx.beginPath();
                                for (let i = 0; i < values.length; i++) {
                                    const px = i * width / (values.length - 1);
                                    const py = 2 + (height - 4) - (values[i] - lo) / (hi - lo) * (height - 4);
                                    if (i === 0)
                                        ctx.moveTo(px, py);
                                    else
                                        ctx.lineTo(px, py);
                                }
                                ctx.stroke();
                            }
                        }

                        MeterRow {
                            width: parent.width
                            caption: I18n.t("Procesador")
                            level: bar.cpu
                            reading: Math.round(bar.cpu * 100) + " %"
                            temperature: bar.cpuTemp > 0 ? bar.cpuTemp : -1
                            entry: perfCard.revealed ? 1 : 0
                        }
                        MeterRow {
                            width: parent.width
                            caption: I18n.t("Gráfica")
                            level: bar.gpuUse >= 0 ? bar.gpuUse / 100 : 0
                            reading: bar.gpuUse >= 0 ? Math.round(bar.gpuUse) + " %" : "—"
                            temperature: bar.gpuTemp > 0 ? bar.gpuTemp : -1
                            entry: perfCard.revealed ? 1 : 0
                        }
                        MeterRow {
                            width: parent.width
                            caption: I18n.t("Memoria")
                            level: bar.ramUse
                            reading: bar.ramUsedGb.toFixed(1).replace(".", ",") + " GB"
                            temperature: -1
                            entry: perfCard.revealed ? 1 : 0
                        }
                    }
                }
                }

                // ---------- Capturas ----------
                Item {
                    width: bar.showCaps ? 560 : 0
                    height: 450
                    clip: true
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Rectangle {
                    id: capsCard
                    property bool revealed: false
                    width: 560; height: 410; radius: 28; color: bar.panel
                    visible: width > 0
                    opacity: revealed ? 1 : 0
                    y: revealed ? 0 : 36
                    Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 26
                        spacing: 16

                        CardHead { title: I18n.t("Capturas") }

                        Row {
                            width: parent.width
                            spacing: 12
                            CaptureButton {
                                width: (parent.width - 24) / 3
                                title: I18n.t("Últimos 30 s")
                                shortcut: "Super Alt G"
                                glyph: "replay"
                                primary: true
                                active: GameTools.replaying
                                onClicked: bar.toggleReplay()
                            }
                            CaptureButton {
                                width: (parent.width - 24) / 3
                                title: I18n.t("Captura")
                                shortcut: "Super Alt S"
                                glyph: "image"
                                onClicked: GameTools.action("screenshot")
                            }
                            CaptureButton {
                                width: (parent.width - 24) / 3
                                title: GameTools.recording ? I18n.t("Detener") : I18n.t("Grabar")
                                shortcut: "Super Alt R"
                                glyph: "radio_button_checked"
                                active: GameTools.recording
                                onClicked: GameTools.action("record")
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 10
                            Rectangle {
                                width: 10; height: 10; radius: 5; color: bar.cele
                                anchors.verticalCenter: parent.verticalCenter
                                SequentialAnimation on opacity {
                                    loops: Animation.Infinite
                                    running: true
                                    NumberAnimation { to: 0.45; duration: 650 }
                                    NumberAnimation { to: 1.0; duration: 650 }
                                }
                            }
                            Text {
                                text: GameTools.status.length > 0 ? GameTools.status
                                    : GameTools.replaying ? I18n.t("Guardando los últimos 30 s en segundo plano")
                                    : I18n.t("La repetición se activa con Últimos 30 s.")
                                color: bar.fg2
                                font.family: Theme.font
                                font.pixelSize: 16
                                elide: Text.ElideRight
                                width: parent.width - 44
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: bar.line }

                        Row {
                            width: parent.width
                            spacing: 10
                            Repeater {
                                model: 3
                                Rectangle {
                                    width: 84; height: 48; radius: 10
                                    color: bar.panel2
                                    clip: true
                                    Image {
                                        anchors.fill: parent
                                        visible: index < bar.thumbs.length
                                        source: index < bar.thumbs.length ? "file://" + bar.thumbs[index] : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                }
                            }
                            Item { width: Math.max(0, parent.width - 3 * 84 - 6 * 10 - folderButton.width); height: 1 }
                            Rectangle {
                                id: folderButton
                                width: folderRow.implicitWidth + 32
                                height: 48
                                radius: 15
                                color: folderHover.hovered ? bar.panel3 : bar.panel2
                                Row {
                                    id: folderRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Icon { text: "folder_open"; size: 21; color: bar.acc; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: I18n.t("Abrir carpeta"); color: bar.fg; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                                }
                                HoverHandler { id: folderHover }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: GameTools.action("folder")
                                }
                            }
                        }
                    }
                }
                }

                // ---------- Audio ----------
                Item {
                    width: bar.showAudio ? 560 : 0
                    height: 450
                    clip: true
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Rectangle {
                    id: audioCard
                    property bool revealed: false
                    width: 560; height: 450; radius: 28; color: bar.panel
                    visible: width > 0
                    opacity: revealed ? 1 : 0
                    y: revealed ? 0 : 36
                    Behavior on opacity { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 26
                        spacing: 16

                        CardHead { title: I18n.t("Audio") }

                        ChannelRow {
                            width: parent.width
                            caption: I18n.t("Juego"); glyph: "sports_esports"
                            node: bar.gameNode
                        }
                        ChannelRow {
                            width: parent.width
                            caption: "Discord"; glyph: "chat_bubble"
                            node: bar.discordNode
                        }
                        ChannelRow {
                            width: parent.width
                            caption: I18n.t("Música"); glyph: "music_note"
                            node: bar.musicNode
                        }
                        ChannelRow {
                            width: parent.width
                            caption: I18n.t("Micrófono"); glyph: Audio.micMuted ? "mic_off" : "mic"
                            node: Audio.source
                            mic: true
                            muted: Audio.micMuted
                        }
                        Item { width: 1; height: 1 }
                    }
                }
                }
            }

            // ================= ayuda =================
            Row {
                id: helpRow
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - 26 - 34
                spacing: 10
                KeyCap { text: "Esc" }
                Text { text: I18n.t("o"); color: bar.fg2; font.family: "DejaVu Sans Mono"; font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }
                KeyCap { text: "Super G" }
                Text { text: I18n.t("para cerrar"); color: bar.fg2; font.family: "DejaVu Sans Mono"; font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    // ================= componentes =================
    component Chip: Rectangle {
        id: chip
        property string label: ""
        property string glyph: ""
        property bool checked: false
        property bool pink: false
        signal clicked()
        width: chipRow.implicitWidth + 36
        height: 46
        radius: 15
        color: checked ? (pink ? Qt.rgba(1, 0.70, 0.78, 0.18) : bar.acc)
             : (chipHover.hovered ? bar.panel2 : "transparent")
        opacity: enabled ? 1 : 0.55
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 9
            Icon {
                text: chip.glyph
                size: 22
                color: chip.checked ? (chip.pink ? bar.rosa : bar.accInk) : bar.muted
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: chip.label
                color: chip.checked ? (chip.pink ? bar.rosa : bar.accInk) : bar.muted
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        HoverHandler { id: chipHover; enabled: chip.enabled }
        MouseArea {
            anchors.fill: parent
            enabled: chip.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component CardHead: Item {
        property string title: ""
        property bool pinned: false
        width: parent.width
        height: 38
        Text {
            text: parent.title
            color: bar.fg
            font.family: Theme.font
            font.pixelSize: 22
            font.weight: Font.Bold
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle {
            width: 38; height: 38; radius: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            color: parent.pinned ? Qt.rgba(0.76, 0.69, 1, 0.16) : (pinHover.hovered ? bar.panel2 : "transparent")
            Icon {
                anchors.centerIn: parent
                text: "push_pin"
                size: 19
                color: parent.parent.pinned ? bar.acc : bar.muted
            }
            HoverHandler { id: pinHover }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: parent.parent.pinned = !parent.parent.pinned
            }
        }
    }

    component MeterRow: Item {
        id: meter
        property string caption: ""
        property real level: 0
        property string reading: "—"
        property real temperature: -1
        property real entry: 0
        width: parent ? parent.width : 0
        height: 52
        Rectangle { width: parent.width; height: 1; color: bar.line; y: 0 }
        Text {
            text: meter.caption
            color: bar.fg2
            font.family: Theme.font
            font.pixelSize: 18
            font.weight: Font.DemiBold
            width: 128
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle {
            x: 142
            width: parent.width - 142 - 78 - 58
            height: 8
            radius: 4
            color: bar.panel3
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, meter.level * meter.entry))
                height: parent.height
                radius: 4
                color: bar.acc
                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            }
        }
        Text {
            text: meter.reading
            color: bar.fg
            font.family: "DejaVu Sans Mono"
            font.pixelSize: 17
            width: 78
            horizontalAlignment: Text.AlignRight
            anchors.right: temperatureText.left
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: temperatureText
            text: meter.temperature > 0 ? Math.round(meter.temperature) + "°" : ""
            color: bar.muted
            font.family: "DejaVu Sans Mono"
            font.pixelSize: 17
            width: 58
            horizontalAlignment: Text.AlignRight
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    component CaptureButton: Rectangle {
        id: capture
        property string title: ""
        property string shortcut: ""
        property string glyph: ""
        property bool primary: false
        property bool active: false
        signal clicked()
        height: 150
        radius: 22
        color: primary ? bar.acc : bar.panel2
        Rectangle {
            width: 56; height: 56; radius: 17
            anchors.horizontalCenter: parent.horizontalCenter
            y: 18
            color: capture.primary ? Qt.rgba(26 / 255, 21 / 255, 48 / 255, 0.14) : bar.panel3
            Icon {
                anchors.centerIn: parent
                text: capture.glyph
                size: 26
                color: capture.primary ? bar.accInk : bar.fg
            }
        }
        Text {
            text: capture.title
            anchors.horizontalCenter: parent.horizontalCenter
            y: 82
            color: capture.primary ? bar.accInk : bar.fg
            font.family: Theme.font
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }
        Text {
            text: capture.shortcut
            anchors.horizontalCenter: parent.horizontalCenter
            y: 110
            color: capture.primary ? Qt.rgba(26 / 255, 21 / 255, 48 / 255, 0.68) : bar.muted
            font.family: "DejaVu Sans Mono"
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        Rectangle {
            visible: capture.active && !capture.primary
            width: parent.width; height: parent.height; radius: parent.radius
            color: "transparent"
            border.width: 2
            border.color: bar.acc
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: capture.clicked()
        }
    }

    component ChannelRow: Item {
        id: channel
        property string caption: ""
        property string glyph: ""
        property var node: null
        property bool mic: false
        property bool muted: false
        width: parent ? parent.width : 0
        height: 56 + 16
        Rectangle {
            width: 46; height: 46; radius: 14
            color: channel.mic && channel.muted ? Qt.rgba(1, 0.70, 0.78, 0.18) : bar.panel3
            anchors.verticalCenter: parent.verticalCenter
            Icon {
                anchors.centerIn: parent
                text: channel.glyph
                size: 22
                color: channel.mic && channel.muted ? bar.rosa : bar.fg2
            }
        }
        Text {
            text: channel.caption
            color: bar.fg2
            font.family: Theme.font
            font.pixelSize: 18
            font.weight: Font.DemiBold
            x: 60
            width: 108
            anchors.verticalCenter: parent.verticalCenter
        }
        Slider {
            id: slider
            x: 178
            width: parent.width - 178 - 44
            anchors.verticalCenter: parent.verticalCenter
            from: 0
            to: 1
            value: channel.node?.audio?.volume ?? 0
            enabled: !!channel.node?.audio && !(channel.mic && channel.muted)
            background: Rectangle {
                x: slider.leftPadding
                y: slider.topPadding + slider.availableHeight / 2 - height / 2
                width: slider.availableWidth
                height: 8
                radius: 4
                color: bar.panel3
                Rectangle {
                    width: slider.visualPosition * parent.width
                    height: parent.height
                    radius: 4
                    color: channel.mic && channel.muted ? Qt.rgba(1, 0.70, 0.78, 0.45) : bar.acc
                }
            }
            handle: Rectangle {
                x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                y: slider.topPadding + slider.availableHeight / 2 - height / 2
                width: 20; height: 20; radius: 10
                color: bar.fg
            }
            onMoved: if (channel.node?.audio) channel.node.audio.volume = value
        }
        Text {
            text: channel.node?.audio ? (channel.mic && channel.muted ? "0" : Math.round(slider.value * 100)) : "—"
            color: channel.mic && channel.muted ? bar.rosa : bar.muted
            font.family: "DejaVu Sans Mono"
            font.pixelSize: 17
            width: 44
            horizontalAlignment: Text.AlignRight
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    component KeyCap: Rectangle {
        property string text: ""
        width: label.implicitWidth + 20
        height: 34
        radius: 8
        color: bar.panel2
        Text {
            id: label
            anchors.centerIn: parent
            text: parent.text
            color: bar.fg
            font.family: "DejaVu Sans Mono"
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }
    }
}
