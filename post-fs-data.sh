#!/system/bin/sh
# Sonora - arranque: modo seguro, copia de los XML originales y curvas parcheadas
MODDIR=${0%/*}
CFG=${CFG:-/data/adb/sonora}
PREFIX=${PREFIX:-}
ORIG=$MODDIR/orig
LOG=$CFG/log.txt
mkdir -p "$CFG"
: > "$LOG"

BB=/data/adb/ksu/bin/busybox
[ -x "$BB" ] || BB=$(command -v busybox)
if [ -n "$BB" ]; then SED="$BB sed"; else SED=sed; fi

. "$MODDIR/gen.sh"

# --- Modo seguro ---------------------------------------------------------
if [ -f "$CFG/disable" ]; then
  rm -rf "$MODDIR/system"
  log "DESACTIVADO (existe $CFG/disable). Sin cambios de audio."
  exit 0
fi
N=$(cat "$CFG/boot_try" 2>/dev/null)
case "$N" in ''|*[!0-9]*) N=0 ;; esac
if [ "$N" -ge 3 ]; then
  touch "$CFG/disable"
  echo 0 > "$CFG/boot_try"
  rm -rf "$MODDIR/system"
  log "MODO SEGURO: 3 arranques seguidos sin completar. Sonora se ha desactivado."
  exit 0
fi
echo $((N + 1)) > "$CFG/boot_try"

# --- Config --------------------------------------------------------------
read_abs
read_gain_default
G=$GDEF
MB=$((G * 100))
echo "$G" > "$CFG/active_gain"

if [ -z "$PREFIX" ]; then
  if [ "$ABS" = "1" ]; then
    setp persist.bluetooth.disableabsvol true
    log "Volumen absoluto BT desactivado"
  else
    setp persist.bluetooth.disableabsvol false
    log "Volumen absoluto BT sin tocar (activo)"
  fi
fi

# En el arranque /vendor/etc aun es el original: copia para regenerar en caliente
rm -rf "$MODDIR/system" "$ORIG"
for d in $CAND; do
  for f in "$PREFIX$d"/*volume*.xml; do
    [ -f "$f" ] || continue
    mkdir -p "$ORIG$d"
    cp "$f" "$ORIG$d/"
  done
done

gen_curves
exit 0
