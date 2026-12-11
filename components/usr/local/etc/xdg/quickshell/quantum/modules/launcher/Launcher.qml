import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.components

// Menú de apps (Super) y historial del portapapeles (Super + V).
// Seis estilos (Personalizar → Barra de tareas → Menú de apps):
//   quantum   tarjeta sobre la barra, al centro (como Windows 11)
//   windows   desde la esquina, como Windows 10: lista A-Z, fijadas en cuadros y el buscador abajo
//   full      pantalla completa con las apps en grande (como el Launchpad)
//   spotlight solo una barra de búsqueda al centro, con resultados en lista
//   side      panel alto desde el borde izquierdo
//   top       baja desde arriba como una cortina
// El portapapeles siempre usa el estilo quantum.
PanelWindow {
    id: win

    readonly property bool clipMode: Shell.clipboardMode
    readonly property string style: clipMode ? "quantum" : Parts.metro ? "metro" : (Settings.layout.launcher || "quantum")
    readonly property bool metro: style === "metro"
    readonly property bool listMode: clipMode || style === "windows" || style === "spotlight" || style === "side"
    readonly property bool dockTop: !Serp.on && Settings.dock.position === "top"
    readonly property int barSpace: Math.round(56 * Theme.dockScale) + 22     // alto de la barra + aire

    // con Serpantium, el menú de apps es SerpLauncher (aquí queda el portapapeles)
    readonly property bool open: Shell.launcherOpen && (!Serp.on || Shell.clipboardMode)
    visible: open || card.enter > 0.001
    screen: Wm.screen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quantum-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.alpha(Theme.scrim, (style === "full" ? 0.55 : 0.22) * card.enter)

    readonly property string user: Quickshell.env("USER") ?? ""

    onOpenChanged: {
        menuIndex = -1;
        enterAnim.to = open ? 1 : 0;
        enterAnim.duration = open ? 340 : 170;
        enterAnim.easing.type = open ? (style === "side" || style === "top" ? Easing.OutCubic : Easing.OutBack) : Easing.InCubic;
        enterAnim.restart();
        if (!open)
            return;
        search.text = "";
        search.forceActiveFocus();
        if (clipMode)
            Clipboard.refresh();
    }

    readonly property var results: clipMode
        ? Clipboard.entries.filter(e => Apps.normalize(e.text).includes(Apps.normalize(search.text)))
        : Apps.search(search.text)
    // estilo Windows: las apps fijadas en la barra, como los cuadros del menú Inicio
    readonly property var pinnedApps: (Settings.dock.pinned ?? []).map(id => Apps.all.find(a => a.id === id)).filter(a => !!a)

    // clic derecho sobre una app: anclar al escritorio o fijar en la barra
    property int menuIndex: -1
    property var menuEntry: null
    property point menuPos: Qt.point(0, 0)
    readonly property var menuApp: menuEntry ?? (menuIndex >= 0 && !clipMode ? (results[menuIndex] ?? null) : null)
    function openMenu(item: Item, x: real, y: real, index: int, entry: var): void {
        const p = item.mapToItem(card, x, y);
        menuPos = Qt.point(Math.min(p.x, card.width - appMenu.width - 10), Math.min(p.y, card.height - appMenu.height - 10));
        menuIndex = index; menuEntry = entry ?? null;
    }
    function closeMenu(): void { menuIndex = -1; menuEntry = null; }

    function activate(index: int): void {
        const item = results[index];
        if (!item)
            return;
        if (clipMode)
            Clipboard.copy(item);
        else
            Apps.launch(item);
        Shell.launcherOpen = false;
    }

    // Clic fuera de la tarjeta: cerrar
    MouseArea {
        anchors.fill: parent
        enabled: win.open
        onClicked: Shell.launcherOpen = false
    }

    Card {
        id: card

        property real enter: 0
        readonly property real sw: win.width
        readonly property real sh: win.height
        // dónde y de qué tamaño, según el estilo
        readonly property rect box: {
            switch (win.style) {
            case "windows": {
                const w = Math.min(680, sw - 24), h = Math.min(620, sh - win.barSpace - 40);
                return Qt.rect(10, win.dockTop ? win.barSpace : sh - h - win.barSpace, w, h);
            }
            case "full":
            case "metro":
                return Qt.rect(0, 0, sw, sh);
            case "spotlight": {
                const w = Math.min(680, sw - 40);
                // márgenes (36) + buscador (60) y, al escribir, separación (14) + una fila de 50 por resultado (máx. 8)
                const n = search.text ? Math.max(1, Math.min(8, win.results.length)) : 0;
                return Qt.rect((sw - w) / 2, sh * 0.2, w, 96 + (n ? 14 + n * 50 + 6 : 0));
            }
            case "side": {
                const w = Math.min(420, sw - 20);
                return Qt.rect(10, win.dockTop ? win.barSpace : 10, w, sh - win.barSpace - 20);
            }
            case "top": {
                const w = Math.min(1180, sw - 40);
                return Qt.rect((sw - w) / 2, win.dockTop ? win.barSpace : 10, w, Math.min(500, sh * 0.55));
            }
            default: {
                const w = Math.min(720, sw - 40), h = Math.min(640, sh - 78 - 70);
                return Qt.rect((sw - w) / 2, win.dockTop ? 78 : sh - h - 78, w, h);
            }
            }
        }
        x: box.x; y: box.y; width: box.width; height: box.height
        Behavior on height { enabled: win.style === "spotlight"; NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        radius: win.metro || win.style === "full" ? 0 : Theme.radiusLarge
        color: win.metro ? "#141618" : win.style === "full" ? "transparent" : Theme.alpha(Theme.panelBase, 0.94)
        border.width: win.metro || win.style === "full" ? 0 : 1
        opacity: Math.min(1, enter * 1.3)
        // entrada: cada estilo llega desde su lado
        scale: win.style === "full" ? 1.06 - 0.06 * enter : win.style === "spotlight" ? 0.94 + 0.06 * enter
             : win.style === "side" || win.style === "top" ? 1 : 0.96 + 0.04 * enter
        transformOrigin: win.style === "windows" ? (win.dockTop ? Item.TopLeft : Item.BottomLeft) : win.dockTop ? Item.Top : Item.Bottom
        transform: Translate {
            x: win.style === "side" ? -(1 - card.enter) * (card.width + 20) : 0
            y: win.style === "side" || win.style === "full" || win.style === "spotlight" ? 0
             : win.style === "top" ? -(1 - card.enter) * (card.height + 20)
             : (1 - card.enter) * (win.dockTop ? -40 : 40)
        }
        NumberAnimation { id: enterAnim; target: card; property: "enter"; easing.overshoot: 1.05 }

        // línea de color de Quantum arriba
        Rectangle {
            visible: !win.metro && win.style !== "full"
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 2 * parent.radius
            height: 1
            opacity: 0.6
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.25; color: win.metro ? Theme.metroTiles[0] : Theme.brandCyan }
                GradientStop { position: 0.5; color: win.metro ? Theme.metroTiles[0] : Theme.brandIndigo }
                GradientStop { position: 0.75; color: win.metro ? Theme.metroTiles[0] : Theme.brandViolet }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        // no cerrar al hacer clic dentro (en pantalla completa, el espacio vacío sí cierra)
        MouseArea { anchors.fill: parent; onClicked: { win.closeMenu(); if (win.style === "full") Shell.launcherOpen = false; } }

        // ------------------------------------------------------------ buscador (se usa en todos los estilos)
        Component {
            id: searchBoxC
            Rectangle {
                readonly property bool big: win.style === "full" || win.style === "spotlight" || win.style === "top"
                implicitHeight: big ? 60 : 50
                radius: win.metro ? 0 : win.style === "windows" ? Theme.radiusSmall : height / 2
                color: win.metro ? "#272b2f" : Theme.surfaceHigh
                border.width: search.activeFocus ? 2 : 0
                border.color: Theme.primary
            }
        }
        // el TextInput es uno solo: se mueve al lugar del buscador del estilo
        Item {
            id: searchSlot
            parent: (win.style === "windows" ? winSearch.item : topSearch.item) ?? card
            anchors.fill: parent
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 12
                Icon { text: win.clipMode ? "content_paste" : "search"; size: searchSlot.height > 55 ? 26 : 22; color: Theme.fgMuted }
                TextInput {
                    id: search
                    Layout.fillWidth: true
                    font.family: Theme.font
                    font.pixelSize: searchSlot.height > 55 ? Theme.textLarge + 3 : Theme.textLarge
                    color: Theme.fg
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.primaryFg
                    clip: true
                    onTextChanged: grid.currentIndex = 0
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !search.text
                        text: win.clipMode ? I18n.t("Busca en lo que copiaste…") : win.style === "windows" ? I18n.t("Escribe aquí para buscar")
                                                                         : I18n.t("Busca apps, juegos o ajustes…")
                        font.pixelSize: search.font.pixelSize
                        color: Theme.fgMuted
                    }
                    Keys.onEscapePressed: Shell.launcherOpen = false
                    Keys.onReturnPressed: win.activate(grid.currentIndex)
                    Keys.onEnterPressed: win.activate(grid.currentIndex)
                    Keys.onPressed: e => {
                        const cols = win.listMode ? 1 : grid.columns;
                        if (e.key === Qt.Key_Down) grid.currentIndex = Math.min(win.results.length - 1, grid.currentIndex + cols);
                        else if (e.key === Qt.Key_Up) grid.currentIndex = Math.max(0, grid.currentIndex - cols);
                        else if (e.key === Qt.Key_Right && !win.listMode && search.cursorPosition === search.text.length) grid.currentIndex = Math.min(win.results.length - 1, grid.currentIndex + 1);
                        else if (e.key === Qt.Key_Left && !win.listMode && search.cursorPosition === 0) grid.currentIndex = Math.max(0, grid.currentIndex - 1);
                        else return;
                        e.accepted = true;
                    }
                }
                Txt {
                    visible: win.clipMode && Clipboard.entries.length > 0
                    text: I18n.t("Borrar todo")
                    color: Theme.primary
                    font.weight: Font.DemiBold
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Clipboard.clear() }
                }
            }
        }

        // ------------------------------------------------------------ disposición
        RowLayout {
            anchors.fill: parent
            anchors.margins: win.style === "full" ? 0 : win.style === "windows" ? 0 : 18
            spacing: 0

            // Windows 10: franja con usuario, ajustes y apagado
            Rectangle {
                visible: win.style === "windows"
                Layout.fillHeight: true
                Layout.preferredWidth: 52
                color: win.metro ? "#202327" : Theme.alpha(Theme.surfaceLow, 0.9)
                topLeftRadius: card.radius; bottomLeftRadius: card.radius
                ColumnLayout {
                    anchors.fill: parent; anchors.topMargin: 10; anchors.bottomMargin: 10
                    spacing: 4
                    IconButton { Layout.alignment: Qt.AlignHCenter; icon: "menu" }
                    Item { Layout.fillHeight: true }
                    Avatar { Layout.alignment: Qt.AlignHCenter; size: 30 }
                    IconButton { Layout.alignment: Qt.AlignHCenter; icon: "folder"; onClicked: { Shell.launcherOpen = false; Quickshell.execDetached(["quantum-files"]); } }
                    IconButton { Layout.alignment: Qt.AlignHCenter; icon: "settings"; onClicked: { Shell.launcherOpen = false; Quickshell.execDetached(["quantum-center", "--page", "ajustes"]); } }
                    IconButton { Layout.alignment: Qt.AlignHCenter; icon: "power_settings_new"; onClicked: { Shell.launcherOpen = false; Shell.toggleSession(); } }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: win.style === "windows" ? 14 : 0
                // pantalla completa: todo al centro
                Layout.leftMargin: win.style === "full" ? Math.max(60, (card.width - 1200) / 2) : Layout.margins
                Layout.rightMargin: win.style === "full" ? Math.max(60, (card.width - 1200) / 2) : Layout.margins
                Layout.topMargin: win.metro ? Math.min(40, card.height * 0.06) : win.style === "full" ? Math.max(60, card.height * 0.1) : win.style === "windows" ? 14 : 0
                spacing: 14

                Txt {
                    visible: win.metro
                    Layout.fillWidth: true
                    text: I18n.t("Aplicaciones")
                    font.pixelSize: Math.round(34 * Theme.textScale)
                    font.weight: Font.Normal
                    color: "white"
                }

                // buscador arriba (todos menos Windows)
                Loader {
                    id: topSearch
                    visible: win.style !== "windows"
                    Layout.fillWidth: true
                    Layout.leftMargin: win.style === "full" ? Math.max(0, (parent.width - 640) / 2) : 0
                    Layout.rightMargin: win.style === "full" ? Math.max(0, (parent.width - 640) / 2) : 0
                    sourceComponent: searchBoxC
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: win.style !== "spotlight" || search.text !== ""
                    spacing: 14

                    // Resultados (cuadrícula o lista)
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: win.style === "windows" ? 260 : -1
                        spacing: 6
                        Txt { visible: win.style === "windows" && !search.text; text: I18n.t("Todas las apps"); font.weight: Font.Bold; font.pixelSize: Theme.textNormal }
                        GridView {
                            id: grid

                            readonly property int columns: win.listMode ? 1 : Math.max(1, Math.floor(width / (win.style === "full" ? 150 : 132)))

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: win.results
                            cellWidth: win.listMode ? width : width / columns
                            cellHeight: win.metro ? cellWidth : win.clipMode ? 52 : win.listMode ? 50 : win.style === "full" ? 140 : 118
                            currentIndex: 0
                            highlightFollowsCurrentItem: true
                            highlightMoveDuration: Theme.animFast
                            boundsBehavior: Flickable.StopAtBounds

                            highlight: Rectangle {
                                visible: !win.metro
                                radius: win.listMode ? Theme.radiusSmall : Theme.radius
                                color: Theme.alpha(Theme.primary, 0.16)
                                border.width: 1
                                border.color: Theme.alpha(Theme.primary, 0.4)
                            }

                            delegate: Item {
                                id: cell
                                required property var modelData
                                required property int index

                                width: grid.cellWidth
                                height: grid.cellHeight
                                // Windows 10: la letra al empezar cada grupo (solo sin buscar)
                                readonly property string letter: win.clipMode ? "" : (cell.modelData.name ?? "").charAt(0).toUpperCase()
                                readonly property bool firstOfLetter: win.style === "windows" && !search.text && cell.index >= 0
                                    && (cell.index === 0 || (win.results[cell.index - 1]?.name ?? "").charAt(0).toUpperCase() !== cell.letter)

                                Rectangle {
                                    visible: win.metro
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    color: Theme.metroTiles[cell.index % Theme.metroTiles.length]
                                    border.width: grid.currentIndex === cell.index ? 2 : 0
                                    border.color: "white"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: win.metro ? 4 : 3
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onEntered: grid.currentIndex = cell.index
                                    onClicked: e => {
                                        if (e.button === Qt.RightButton && !win.clipMode) win.openMenu(cell, e.x, e.y, cell.index, null);
                                        else { win.closeMenu(); win.activate(cell.index); }
                                    }
                                }

                                // cuadrícula: ícono grande y nombre
                                ColumnLayout {
                                    visible: !win.listMode
                                    anchors.centerIn: parent
                                    width: parent.width - 16
                                    spacing: 8
                                    AppIcon {
                                        Layout.alignment: Qt.AlignHCenter
                                        size: win.style === "full" ? 68 : 52
                                        name: win.clipMode ? "" : cell.modelData.icon
                                    }
                                    Txt {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: win.clipMode ? "" : cell.modelData.name
                                        font.pixelSize: Theme.textSmall + (win.style === "full" ? 2 : 1)
                                        color: win.metro || win.style === "full" ? "white" : Theme.fg
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                    }
                                }

                                // lista: ícono chico, nombre y descripción
                                RowLayout {
                                    visible: win.listMode && !win.clipMode
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 12
                                    spacing: 12
                                    Txt {
                                        visible: win.style === "windows" && !search.text
                                        Layout.preferredWidth: 14
                                        text: cell.firstOfLetter ? cell.letter : ""
                                        font.weight: Font.Bold; color: Theme.primary
                                    }
                                    AppIcon { size: 30; name: win.clipMode ? "" : cell.modelData.icon }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Txt { Layout.fillWidth: true; text: win.clipMode ? "" : cell.modelData.name; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                        Txt {
                                            Layout.fillWidth: true
                                            visible: win.style !== "windows" && text !== ""
                                            text: win.clipMode ? "" : (cell.modelData.genericName || cell.modelData.comment || "")
                                            font.pixelSize: Theme.textSmall; color: Theme.fgMuted; elide: Text.ElideRight
                                        }
                                    }
                                }

                                // portapapeles: una línea por elemento
                                RowLayout {
                                    visible: win.clipMode
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 12
                                    Icon { text: win.clipMode && cell.modelData.isImage ? "image" : "notes"; color: Theme.fgMuted }
                                    Txt {
                                        Layout.fillWidth: true
                                        text: win.clipMode ? (cell.modelData.isImage ? I18n.t("Imagen") : cell.modelData.text) : ""
                                        maximumLineCount: 1
                                    }
                                }
                            }

                            // Sin resultados
                            Txt {
                                anchors.centerIn: parent
                                visible: win.results.length === 0
                                text: win.clipMode ? I18n.t("Aún no has copiado nada") : I18n.t("No encontré nada con «") + search.text + I18n.t("»… supongo")
                                color: win.metro || win.style === "full" ? "white" : Theme.fgMuted
                            }
                        }
                    }

                    // Windows 10: las apps fijadas en cuadros
                    ColumnLayout {
                        visible: win.style === "windows" && !search.text
                        Layout.fillHeight: true
                        Layout.preferredWidth: 3 * 104 + 2 * 6
                        spacing: 6
                        Txt { text: I18n.t("Fijadas"); font.weight: Font.Bold; font.pixelSize: Theme.textNormal }
                        Grid {
                            columns: 3; spacing: 6
                            Repeater {
                                model: win.pinnedApps
                                Rectangle {
                                    id: tile
                                    required property var modelData
                                    width: 104; height: 96; radius: Theme.radiusSmall
                                    color: tileArea.containsMouse ? Theme.alpha(Theme.primary, 0.28) : Theme.alpha(Theme.primary, 0.14)
                                    border.width: 1; border.color: Theme.alpha(Theme.primary, 0.3)
                                    AppIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: -10; size: 38; name: tile.modelData.icon }
                                    Txt {
                                        anchors.bottom: parent.bottom; anchors.bottomMargin: 8; x: 8; width: parent.width - 16
                                        text: tile.modelData.name; font.pixelSize: Theme.textSmall; elide: Text.ElideRight
                                    }
                                    MouseArea {
                                        id: tileArea
                                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        onClicked: e => {
                                            if (e.button === Qt.RightButton) win.openMenu(tile, e.x, e.y, -1, tile.modelData);
                                            else { Apps.launch(tile.modelData); Shell.launcherOpen = false; }
                                        }
                                    }
                                }
                            }
                        }
                        Txt {
                            visible: win.pinnedApps.length === 0
                            Layout.preferredWidth: 300
                            text: I18n.t("Fija apps con clic derecho → «Fijar en la barra».")
                            color: Theme.fgMuted; wrapMode: Text.WordWrap
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                // Windows 10: buscador abajo
                Loader {
                    id: winSearch
                    visible: win.style === "windows"
                    Layout.fillWidth: true
                    sourceComponent: searchBoxC
                }

                // Pie: usuario, ayuda y apagado (quantum, panel lateral y desde arriba)
                Rectangle {
                    visible: win.metro || win.style === "quantum" || win.style === "side" || win.style === "top"
                    Layout.fillWidth: true
                    Layout.leftMargin: -18
                    Layout.rightMargin: -18
                    Layout.bottomMargin: -18
                    implicitHeight: 60
                    color: win.metro ? "#202327" : Theme.alpha(Theme.surfaceLow, 0.9)
                    bottomLeftRadius: card.radius
                    bottomRightRadius: card.radius
                    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Theme.alpha(Theme.fg, 0.06) }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 14
                        spacing: 10
                        Avatar { size: 34 }
                        Txt { text: win.user; font.weight: Font.DemiBold }
                        Txt {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: win.clipMode ? I18n.t("Enter para copiar · Esc para cerrar") : I18n.t("Enter para abrir · Esc para cerrar")
                            font.pixelSize: Theme.textSmall
                            color: Theme.alpha(Theme.fgMuted, 0.75)
                            elide: Text.ElideRight
                        }
                        IconButton {
                            icon: "settings"
                            onClicked: { Shell.launcherOpen = false; Quickshell.execDetached(["quantum-center", "--page", "ajustes"]); }
                        }
                        IconButton {
                            icon: "power_settings_new"
                            onClicked: { Shell.launcherOpen = false; Shell.toggleSession(); }
                        }
                    }
                }
            }
        }

        // menú de clic derecho de una app
        Rectangle {
            id: appMenu
            visible: win.menuApp !== null
            x: win.menuPos.x; y: win.menuPos.y; z: 50
            width: 240; height: amCol.implicitHeight + 12
            radius: Theme.radius
            color: Theme.alpha(Theme.surface, 0.98)
            border.width: 1; border.color: Theme.outlineVariant
            readonly property bool pinned: win.menuApp ? (Settings.dock.pinned ?? []).indexOf(win.menuApp.id) >= 0 : false
            Column {
                id: amCol
                x: 6; y: 6; width: parent.width - 12
                Repeater {
                    model: [
                        { i: "desktop_windows", t: I18n.t("Anclar al escritorio"),
                          f: () => { Desktop.pinApp(win.menuApp.id); Shell.launcherOpen = false; } },
                        { i: appMenu.pinned ? "keep_off" : "keep", t: appMenu.pinned ? I18n.t("Quitar de la barra") : I18n.t("Fijar en la barra"),
                          f: () => Wm.togglePin(win.menuApp.id) },
                        { i: "visibility_off", t: I18n.t("Quitar del menú"),
                          f: () => Apps.hide(win.menuApp.id) },
                    ]
                    Rectangle {
                        id: amRow
                        required property var modelData
                        width: amCol.width; height: 38; radius: Theme.radiusSmall
                        color: amArea.containsMouse ? Theme.surfaceHigh : "transparent"
                        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; text: amRow.modelData.i; size: 19; color: Theme.fgMuted }
                        Txt { x: 42; anchors.verticalCenter: parent.verticalCenter; text: amRow.modelData.t }
                        MouseArea {
                            id: amArea
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { const f = amRow.modelData.f; f(); win.closeMenu(); }
                        }
                    }
                }
            }
        }
    }

    // círculo con la inicial del usuario
    component Avatar: Rectangle {
        property int size: 34
        implicitWidth: size; implicitHeight: size; radius: win.metro ? 0 : size / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: win.metro ? Theme.metroTiles[0] : Theme.brandCyan }
            GradientStop { position: 0.5; color: win.metro ? Theme.metroTiles[0] : Theme.brandIndigo }
            GradientStop { position: 1; color: win.metro ? Theme.metroTiles[0] : Theme.brandViolet }
        }
        Txt { anchors.centerIn: parent; text: win.user.charAt(0).toUpperCase(); color: "white"; font.weight: Font.Bold }
    }
}
