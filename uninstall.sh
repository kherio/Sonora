#!/system/bin/sh
rm -rf /data/adb/sonora
if command -v resetprop >/dev/null 2>&1; then
  resetprop --delete persist.bluetooth.disableabsvol
fi
