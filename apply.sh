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

# Volumen absoluto BT: si cambia, hay que reiniciar el Bluetooth para que lo lea
WANT=false
[ "$ABS" = "1" ] && WANT=true
CUR=$(getprop persist.bluetooth.disableabsvol)
if [ "$CUR" != "$WANT" ]; then
  setp persist.bluetooth.disableabsvol "$WANT"
  echo "Reiniciando Bluetooth para aplicar el volumen absoluto..."
  svc bluetooth disable
  sleep 2
  svc bluetooth enable
fi

echo "Reiniciando audioserver (corte de audio de 1-2 s)..."
killall audioserver 2>/dev/null || setprop ctl.restart audioserver
echo "Hecho: +${G} dB aplicado"
exit 0
