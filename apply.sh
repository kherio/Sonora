#!/system/bin/sh
# Sonora - aplicar curvas sin reiniciar el movil (reinicia solo audioserver)
# Uso: apply.sh            -> aplica la ganancia general (fichero "gain")
#      apply.sh N          -> aplica N dB (usado por los perfiles Bluetooth)
MODDIR=${0%/*}
CFG=${CFG:-/data/adb/sonora}
ORIG=$MODDIR/orig
LOG=$CFG/log.txt

BB=/data/adb/ksu/bin/busybox
[ -x "$BB" ] || BB=$(command -v busybox)
if [ -n "$BB" ]; then SED="$BB sed"; else SED=sed; fi

. "$MODDIR/gen.sh"

if [ -f "$CFG/disable" ]; then
  echo "Sonora esta desactivado (modo seguro). Reactivalo desde el WebUI y reinicia."
  exit 1
fi
if [ ! -d "$ORIG" ] || [ ! -d "$MODDIR/system" ]; then
  echo "ERROR: el modulo aun no genero las curvas en el arranque. Reinicia una vez."
  exit 1
fi

read_abs
if [ -n "$1" ]; then
  echo "$(clamp_gain "$1")" > "$CFG/active_gain"
else
  read_gain_default
  echo "$GDEF" > "$CFG/active_gain"
fi
read_gain

echo "Apply (sin reiniciar) con +${G} dB" >> "$LOG"
gen_curves

# Volumen absoluto BT: si cambia, el Bluetooth tiene que reiniciarse para leerlo
BTRESET=$(cat "$CFG/bt_reset" 2>/dev/null)
[ -z "$BTRESET" ] && BTRESET=1
NEED_BT=0
WANT=false
[ "$ABS" = "1" ] && WANT=true
CUR=$(getprop persist.bluetooth.disableabsvol)
if [ "$CUR" != "$WANT" ]; then
  setp persist.bluetooth.disableabsvol "$WANT"
  NEED_BT=1
fi
[ "$BTRESET" = "1" ] && NEED_BT=1

echo "Reiniciando audioserver (corte de audio de 1-2 s)..."
killall audioserver 2>/dev/null || setprop ctl.restart audioserver

# Esperar a que el servicio de audio vuelva a estar en marcha
i=0
while [ "$i" -lt 20 ]; do
  sleep 1
  if pidof audioserver >/dev/null 2>&1; then break; fi
  i=$((i + 1))
done
sleep 3

# Tras reiniciar audioserver, la ruta de audio Bluetooth (A2DP) puede quedarse muda hasta
# reiniciar el Bluetooth. Solo se hace si el Bluetooth esta encendido.
if [ "$NEED_BT" = "1" ] && [ "$(settings get global bluetooth_on 2>/dev/null)" = "1" ]; then
  echo "Reiniciando Bluetooth para recuperar el audio (los auriculares se reconectan solos)..."
  svc bluetooth disable
  sleep 2
  svc bluetooth enable
fi
echo "Hecho: +${G} dB aplicado"
exit 0
