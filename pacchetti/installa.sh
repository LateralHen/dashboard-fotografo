#!/bin/sh
# Mette la dashboard nel menu delle applicazioni, solo per il tuo utente.
# Per toglierla: ./installa.sh togli
set -e
cd "$(dirname "$0")"
dati="${XDG_DATA_HOME:-$HOME/.local/share}"
app="$dati/dashboard-fotografo"
voce="$dati/applications/io.github.lateralhen.dashboard_fotografo.desktop"
icona="$dati/icons/hicolor/512x512/apps/io.github.lateralhen.dashboard_fotografo.png"

if [ "$1" = togli ]; then
	rm -rf "$app" "$voce" "$icona"
	echo "Dashboard del fotografo tolta dal menu."
	exit
fi

if [ ! -f dashboard_fotografo ]; then
	echo "Lancia questo script dalla cartella estratta dall'archivio." >&2
	exit 1
fi
rm -rf "$app"
mkdir -p "$app" "$(dirname "$voce")" "$(dirname "$icona")"
install -m 644 icona.png "$icona"
cp -r dashboard_fotografo data lib LICENSE "$app/"
cat > "$voce" <<FINE
[Desktop Entry]
Type=Application
Name=Dashboard del fotografo
Comment=Come fotografi, a partire dai dati delle tue foto
Exec="$app/dashboard_fotografo"
Icon=io.github.lateralhen.dashboard_fotografo
Categories=Graphics;Photography;
FINE
echo "Fatto: cerca Dashboard del fotografo nel menu delle applicazioni."
