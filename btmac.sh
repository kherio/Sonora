#!/system/bin/sh
# Escribe el identificador (MAC, a veces anonimizada) del dispositivo Bluetooth de audio activo.
# Android 14 anonimiza las MAC en dumpsys (XX:XX:XX:XX:AB:CD); sirve igual como clave.
dumpsys bluetooth_manager 2>/dev/null \
  | grep -i -E 'active.?device' \
  | grep -o -E '([0-9A-Fa-fXx]{2}:){5}[0-9A-Fa-fXx]{2}' \
  | head -n 1
