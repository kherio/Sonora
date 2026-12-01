#!/system/bin/sh
SKIPUNZIP=0
CFG=/data/adb/sonora
OLD=/data/adb/headphone_boost

ui_print "- Sonora v2.0.3"
mkdir -p "$CFG"

# Migrar la configuracion del antiguo Headphone Boost
if [ -d "$OLD" ] && [ ! -f "$CFG/gain" ]; then
  cp "$OLD/gain" "$OLD/abs_off" "$CFG/" 2>/dev/null
  ui_print "- Configuracion migrada desde Headphone Boost"
fi
[ -f "$CFG/gain" ] || echo 3 > "$CFG/gain"
[ -f "$CFG/abs_off" ] || echo 1 > "$CFG/abs_off"
[ -f "$CFG/bt_reset" ] || echo 1 > "$CFG/bt_reset"
[ -f "$CFG/wired_controls" ] || printf 'RX_RX0 Digital Volume\nRX_RX1 Digital Volume\n' > "$CFG/wired_controls"
[ -f "$CFG/wired_detect" ] || echo 'HPHR_RDAC Switch' > "$CFG/wired_detect"
echo 0 > "$CFG/boot_try"
rm -f "$CFG/disable"

# El modulo antiguo parchea los mismos ficheros: lo desactivamos
if [ -d /data/adb/modules/headphone_boost ]; then
  touch /data/adb/modules/headphone_boost/disable
  ui_print "! Headphone Boost antiguo desactivado (puedes desinstalarlo)"
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/bin/tinymix" 0 0 0755
for s in post-fs-data.sh service.sh apply.sh action.sh btmac.sh uninstall.sh; do
  [ -f "$MODPATH/$s" ] && set_perm "$MODPATH/$s" 0 0 0755
done

ui_print "- Ganancia por defecto: +3 dB (cable y Bluetooth)"
ui_print "- Reinicia una vez; despues podras cambiarla sin reiniciar"
ui_print "- Emergencia: boton Accion del modulo, o  touch $CFG/disable"
