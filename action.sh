#!/system/bin/sh
# Boton "Accion" del gestor: emergencia, deja todo a 0 dB
MODDIR=${0%/*}
CFG=/data/adb/sonora
mkdir -p "$CFG"
echo 0 > "$CFG/gain"
rm -f "$CFG/wired"
[ -f "$CFG/profiles" ] && mv "$CFG/profiles" "$CFG/profiles.bak"
echo "Sonora: ganancia puesta a 0 dB, ajuste de cable y perfiles quitados"
sh "$MODDIR/apply.sh"
