#!/bin/sh
# Ejecutar desde el directorio del canal descargado, en QuantumBSD instalado.
set -eu

[ "$(id -u)" = 0 ] || { echo "Ejecutá este instalador con sudo." >&2; exit 1; }
[ "$(uname -s):$(uname -m)" = "FreeBSD:amd64" ] || exit 1
[ ! -e /etc/quantumbsd-live ] || { echo "Abrí QuantumBSD instalado." >&2; exit 1; }
[ -x /usr/local/libexec/quantum-bsd/game-capture ] && [ -x /usr/local/libexec/quantum-bsd/update-system ] &&
    [ -x /usr/local/etc/rc.d/quantum_offline_update ] ||
    { echo "Se requiere QuantumBSD 2.0 Pulsar con la Barra de Juego." >&2; exit 1; }

pkg=/usr/local/sbin/pkg-static
updater=/usr/local/libexec/quantum-bsd/update-system
notifier=/usr/local/libexec/quantum-bsd/updates
key=/usr/local/etc/pkg/keys/quantumbsd-desktop.pub
conf=/usr/local/etc/pkg/repos/QuantumDesktop.conf
src=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
case "$("$updater" status)" in
    ready|applying|downloading) echo "Terminá la actualización pendiente primero." >&2; exit 1 ;;
esac
if [ -f "$conf" ] && ! cmp -s "$conf" "$src/client/QuantumDesktop.conf"; then
    # Recognize the earlier repository URL while preserving all other settings.
    if ! sed 's|raw.githubusercontent.com/interactivewindows-sketch/quantumbsd-updates|raw.githubusercontent.com/Interactiveproyects/quantumbsd-updates|' "$conf" | cmp -s - "$src/client/QuantumDesktop.conf"; then
        echo "El canal instalado tiene una configuración distinta." >&2
        exit 1
    fi
fi
if [ -f "$key" ] && ! cmp -s "$key" "$src/keys/repository.pub"; then
    echo "La clave instalada no coincide con la del canal." >&2
    exit 1
fi
(
    cd "$src/bootstrap"
    read -r wanted member < seed.sha256
    [ "$member" = quantum-game-bar-3.pkg ]
    [ "$(sha256 -q "$member")" = "$wanted" ]
)

umask 077
check=$(mktemp -d /var/tmp/quantumbsd-channel.XXXXXX)
trap '/usr/local/bin/python3.12 -c "import shutil,sys; shutil.rmtree(sys.argv[1])" "$check"' EXIT
mkdir "$check/repos" "$check/db"
sed "s|/usr/local/etc/pkg/keys/quantumbsd-desktop.pub|$src/keys/repository.pub|" "$src/client/QuantumDesktop.conf" > "$check/repos/QuantumDesktop.conf"
"$pkg" -o "PKG_DBDIR=$check/db" -R "$check/repos" update -f -r QuantumDesktop
"$pkg" -o "PKG_DBDIR=$check/db" -R "$check/repos" rquery -r QuantumDesktop "%n %v" quantum-game-bar

install -d -m 0755 /usr/local/etc/pkg/keys /usr/local/etc/pkg/repos
backup=$(mktemp -d /var/backups/quantumbsd-channel.XXXXXX)
for path in "$updater" "$notifier" "$key" "$conf"; do
    [ ! -e "$path" ] || cp -p "$path" "$backup/${path##*/}"
done
if ! "$pkg" info -e quantum-game-bar; then
    "$pkg" add "$src/bootstrap/quantum-game-bar-3.pkg"
fi
switch_file() {
    staged=$(mktemp "$(dirname "$2")/.quantum-stage.XXXXXX")
    if install -m "$3" "$1" "$staged"; then mv -f "$staged" "$2"; else unlink "$staged"; return 1; fi
}
if ! (
    switch_file "$src/client/update-system" "$updater" 0755 &&
    switch_file "$src/client/updates" "$notifier" 0755 &&
    switch_file "$src/keys/repository.pub" "$key" 0644 &&
    switch_file "$src/client/QuantumDesktop.conf" "$conf" 0644
); then
    for path in "$updater" "$notifier" "$key" "$conf"; do
        if [ -e "$backup/${path##*/}" ]; then
            cp -p "$backup/${path##*/}" "$path"
        elif [ -e "$path" ]; then
            unlink "$path"
        fi
    done
    exit 1
fi
printf '%s\n' 'Canal firmado de QuantumBSD habilitado. Abrí Actualizaciones para descargar el paquete.'
