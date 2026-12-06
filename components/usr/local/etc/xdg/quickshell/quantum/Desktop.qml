import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "modules"
import "modules/bar"
import "modules/launcher"
import "modules/controlcenter"
import "modules/dashboard"
import "modules/wallpapers"
import "modules/notifications"
import "modules/personalize"
import "modules/assistant"
import "modules/snap"
import "modules/island"
import "modules/gamemode"
import "modules/osd"
import "modules/session"
import "modules/welcome"
import "modules/whatsnew"
import "modules/lock"
import "modules/serpantium"
import "modules/desktop"
import "modules/nimbus"
import "modules/updates"
import "modules/editmode"

Scope {
    id: desktopRoot
    property bool startupRevealed: false
    Background {}
    // íconos del escritorio: los de Quantum, o los de Aurora (ver Parts: se pueden mezclar)
    LazyLoader { active: Parts.desk !== "aurora"; DesktopIcons {} }   // (los íconos se ocultan con appearance.desktopIcons; el clic derecho sigue)
    BatteryWatch {}
    OutputsWatch {}
    // La barra de arriba y el dock salen de Parts: los del estilo, o mezclados (Personalizar → Estilos → Mezclar)
    LazyLoader { active: Parts.top === "caelestial" || Parts.top === "neon"; Scope { Bar {} DashboardZone {} } }
    // Nimbus: píldoras arriba (la del centro se vuelve el panel)
    LazyLoader { active: Parts.top === "nimbus"; NimbusBar {} }
    LazyLoader { active: Parts.top === "serpantium"; Scope { SerpBar {} SerpPanels {} SerpLauncher {} } }
    // abajo: el dock de Quantum (con los colores del estilo de arriba)
    LazyLoader { active: Parts.dock === "quantum"; Dock {} }
    Lock {}
    Popups {}
    Osd {}
    Launcher {}
    ControlCenter {}
    Dashboard {}
    WallpaperPicker {}
    Personalize {}
    Assistant {}
    SessionMenu {}
    SnapLayouts {}
    LazyLoader { active: !Aurora.bar; Island {} }   // con la barra de Aurora no hay isla
    GameModeFx {}
    LazyLoader { active: Shell.gameBarOpen && !Shell.locked; GameBar {} }
    CursorTrail {}
    LazyLoader { active: Shell.editMode; EditMode {} }   // «Editar escritorio» (clic derecho)
    LazyLoader { active: desktopRoot.startupRevealed && (!Settings.ui.welcomed || Shell.welcomeRequested); Welcome {} }
    IpcHandler {
        target: "welcome"
        function open(): void { if (Shell.welcome) Shell.welcome.show(); else Shell.welcomeRequested = true; }
        function close(): void { if (Shell.welcome) Shell.welcome.open = false; }
        function next(): void { if (Shell.welcome) Shell.welcome.step = Math.min(4, Shell.welcome.step + 1); }
        function step(n: int): void { if (Shell.welcome) Shell.welcome.step = n; }
        function shell(id: string): void { if (Shell.welcome) Serp.choose(id, Shell.welcome.lookTouched, true); }
        function pick(id: string): void { if (Shell.welcome) Shell.welcome.pick(id); }
    }
    // Novedades: una vez, después de actualizar a una versión nueva y reiniciar
    LazyLoader { active: desktopRoot.startupRevealed && Settings.ui.welcomed; WhatsNew {} }
    IpcHandler {
        target: "whatsnew"
        function open(): void { if (Shell.whatsNew) Shell.whatsNew.show(); }
    }
    // el aviso de reinicio solo existe cuando hace falta reiniciar
    LazyLoader { active: Updates.rebootNeeded; RebootPrompt {} }
}
