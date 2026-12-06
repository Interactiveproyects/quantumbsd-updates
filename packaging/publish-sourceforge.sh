#!/bin/sh
# Publica el canal en SourceForge (proyecto quantumbsd).
# Requiere la clave ~/.ssh/quantumbsd_sourceforge_ed25519 y los alias sf-git/sf-web
# de ~/.ssh/config. Se ejecuta desde Linux después de confirmar los cambios.
set -eu

repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
remote=${SOURCEFORGE_REMOTE:-sourceforge}
branch=${SOURCEFORGE_BRANCH:-main}
web=/home/project-web/quantumbsd/htdocs

cd "$repo"

[ -z "$(git status --porcelain)" ] || {
    echo "Hay cambios sin confirmar. Confirmalos antes de publicar." >&2
    exit 1
}

# El ZIP que descargan los usuarios contiene el instalador y el catálogo actual.
zip=$(mktemp /tmp/quantumsd-updates.XXXXXX.zip)
trap 'rm -f "$zip"' EXIT
git archive --format=zip --prefix=quantumsd-updates/ -o "$zip" "$branch"

git push "$remote" "$branch:$branch"

{
    printf '%s\n' "-mkdir $web/updates" "cd $web/updates"
    for file in "$repo"/repository/*; do
        printf 'put %s\n' "$file"
    done
    for file in "$repo"/repository/*; do
        printf 'chmod 644 %s\n' "${file##*/}"
    done
    printf '%s\n' "cd $web" "put $zip quantumsd-updates.zip" "chmod 644 quantumsd-updates.zip"
} | sftp -b - sf-web

echo "Canal publicado en SourceForge."
