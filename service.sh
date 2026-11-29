#!/system/bin/sh
# Sonora - servicio: confirma el arranque, ajuste propio del cable (tinymix) y perfiles Bluetooth
MODDIR=${MODDIR:-${0%/*}}
CFG=${CFG:-/data/adb/sonora}
ORIG=$MODDIR/orig
LOG=$CFG/log.txt
TM=${TM:-$MODDIR/bin/tinymix}
INTERVAL=${INTERVAL:-4}

BB=/data/adb/ksu/bin/busybox
[ -x "$BB" ] || BB=$(command -v busybox)
if [ -n "$BB" ]; then SED="$BB sed"; else SED=sed; fi

. "$MODDIR/gen.sh"
[ -x "$TM" ] || chmod 755 "$TM" 2>/dev/null

if [ -z "$SONORA_ONESHOT" ]; then
  while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
  sleep 40
  # Arranque completado y el servicio de audio responde: reiniciar el contador de modo seguro
  if dumpsys media.audio_flinger >/dev/null 2>&1; then
    echo 0 > "$CFG/boot_try"
  fi
fi

get_val() { "$TM" get "$1" 2>/dev/null | head -n1 | $SED 's/[^0-9].*//'; }

hp_on() {
  det=$(head -n1 "$CFG/wired_detect" 2>/dev/null)
  [ -z "$det" ] && det='HPHR_RDAC Switch'
  v=$("$TM" get "$det" 2>/dev/null | head -n1)
  case "$v" in On*|on*|1*) return 0 ;; esac
  return 1
}

# Ajuste del codec con auriculares de cable: $1 = desplazamiento en dB (puede ser negativo)
# Se apoya en los controles listados en wired_controls (1 paso = 1 dB; se comprueba en el diagnostico)
WIRED_APPLIED=0
apply_wired() {
  off=$1
  n=0
  while IFS= read -r ctl; do
    [ -z "$ctl" ] && continue
    n=$((n + 1))
    cur=$(get_val "$ctl")
    [ -z "$cur" ] && continue
    eval base=\$BASE_$n
    eval last=\$LAST_$n
    if [ "$off" -ne 0 ]; then
      [ "$cur" != "$last" ] && base=$cur
      if [ "$base" -lt 40 ] || [ "$base" -gt 110 ]; then continue; fi
      t=$((base + off))
      [ "$cur" != "$t" ] && "$TM" set "$ctl" "$t" 2>/dev/null
      eval BASE_$n=$base
      eval LAST_$n=$t
      WIRED_APPLIED=1
    else
      if [ -n "$last" ] && [ "$cur" = "$last" ] && [ -n "$base" ]; then
        "$TM" set "$ctl" "$base" 2>/dev/null
      fi
      eval LAST_$n=
    fi
  done < "$CFG/wired_controls"
}

PEND=
PENDN=0

tick() {
  if [ -f "$CFG/disable" ]; then return; fi
  read_gain_default
  W=$(cat "$CFG/wired" 2>/dev/null)
  case "$W" in ''|*[!0-9]*) W= ;; esac
  [ -n "$W" ] && W=$(clamp_gain "$W")
  HAS_PROF=0
  [ -s "$CFG/profiles" ] && HAS_PROF=1
  NEED=0
  [ -n "$W" ] && [ "$W" != "$GDEF" ] && NEED=1
  [ "$HAS_PROF" = "1" ] && NEED=1
  if [ "$NEED" = "0" ]; then
    [ "$WIRED_APPLIED" = "1" ] && { apply_wired 0; WIRED_APPLIED=0; }
    return
  fi

  WIRED=0
  hp_on && WIRED=1

  # 1) cable: desplazamiento respecto a la ganancia general (que es la de la curva con cable)
  if [ "$WIRED" = "1" ] && [ -n "$W" ]; then
    apply_wired $((W - GDEF))
  else
    apply_wired 0
  fi

  # 2) perfiles Bluetooth: la curva se regenera si cambia el dispositivo activo
  [ "$HAS_PROF" = "1" ] || return
  ACT=$(cat "$CFG/active_gain" 2>/dev/null)
  [ -z "$ACT" ] && ACT=$GDEF
  WANT=$ACT
  if [ "$WIRED" = "1" ]; then
    WANT=$GDEF
  else
    MAC=$(sh "$MODDIR/btmac.sh")
    if [ -n "$MAC" ]; then
      PG=$(grep -i "^$MAC=" "$CFG/profiles" | head -n1 | cut -d= -f2)
      case "$PG" in ''|*[!0-9]*) WANT=$GDEF ;; *) WANT=$(clamp_gain "$PG") ;; esac
    fi
  fi
  if [ "$WANT" != "$ACT" ]; then
    # antirrebote: debe repetirse dos lecturas seguidas
    if [ "$WANT" = "$PEND" ]; then PENDN=$((PENDN + 1)); else PEND=$WANT; PENDN=1; fi
    if [ "$PENDN" -ge 2 ]; then
      echo "Perfil BT ${MAC:-cable}: +${WANT} dB" >> "$LOG"
      sh "$MODDIR/apply.sh" "$WANT" >> "$LOG" 2>&1
      PEND=; PENDN=0
    fi
  else
    PEND=; PENDN=0
  fi
}

[ -n "$SONORA_SOURCE_ONLY" ] && return 0
if [ -n "$SONORA_ONESHOT" ]; then
  tick
  exit 0
fi

while true; do
  tick
  sleep "$INTERVAL"
done
