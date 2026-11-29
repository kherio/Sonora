#!/system/bin/sh
# Funciones compartidas por post-fs-data.sh (arranque) y apply.sh (en caliente).
# Requiere definidos: MODDIR CFG ORIG SED LOG  (ORIG = copia de los XML originales)

CAND="/vendor/etc /odm/etc /system/etc /system_ext/etc /product/etc"

log() { echo "$*" >> "$LOG"; }
setp() { if command -v resetprop >/dev/null 2>&1; then resetprop "$1" "$2"; else setprop "$1" "$2"; fi; }

clamp_gain() {
  case "$1" in ''|*[!0-9]*) echo 0; return ;; esac
  [ "$1" -gt 9 ] && { echo 9; return; }
  echo "$1"
}

# Ganancia por defecto (la del slider general)
read_gain_default() { GDEF=$(clamp_gain "$(cat "$CFG/gain" 2>/dev/null)"); }

# Ganancia de la curva realmente aplicada (puede ser la de un perfil BT)
read_gain() {
  G=$(cat "$CFG/active_gain" 2>/dev/null)
  [ -z "$G" ] && G=$(cat "$CFG/gain" 2>/dev/null)
  G=$(clamp_gain "$G")
  MB=$((G * 100))
}

read_abs() {
  ABS=$(cat "$CFG/abs_off" 2>/dev/null)
  [ -z "$ABS" ] && ABS=1
}

# Desplaza una curva: 0 dB extra en el indice minimo y +MB mB en el maximo (progresivo)
shift_points() {
  pts=$(echo "$1" | grep -o '<point>[^<]*</point>' | $SED 's/<[^>]*>//g')
  imin=999999; imax=-999999
  for p in $pts; do
    i=${p%%,*}
    [ "$i" -lt "$imin" ] && imin=$i
    [ "$i" -gt "$imax" ] && imax=$i
  done
  span=$((imax - imin))
  [ "$span" -le 0 ] && span=1
  for p in $pts; do
    i=${p%%,*}
    v=${p##*,}
    printf '<point>%s,%s</point>' "$i" "$((v + MB * (i - imin) / span))"
  done
}

# Busca <reference name="$1"> en cualquier *volume*.xml original y escribe su contenido
find_ref_block() {
  for d in $CAND; do
    for f in "$ORIG$d"/*volume*.xml; do
      [ -f "$f" ] || continue
      b=$(tr '\n' ' ' < "$f" | $SED -n "s#.*\(<reference[^>]*name=\"$1\".*\)#\1#p")
      b=${b%%</reference>*}
      if [ -n "$b" ]; then echo "$b"; return 0; fi
    done
  done
  return 1
}

# Genera los XML parcheados en $MODDIR/system a partir de las copias originales de $ORIG.
# Escribe EN el mismo fichero (misma inode) para que el montaje existente vea los cambios.
gen_curves() {
  REFS_DONE=
  PATCHED=0
  for d in $CAND; do
    for f in "$ORIG$d"/*volume*.xml; do
      [ -f "$f" ] || continue
      FLAT=$(tr '\n' ' ' < "$f")
      echo "$FLAT" | grep -o '<volume [^>]*>' | grep 'AUDIO_STREAM_MUSIC' | grep -q 'DEVICE_CATEGORY_HEADSET' || continue
      log "Fichero con curva MUSIC/HEADSET: ${f#$ORIG}"

      REST=$FLAT
      OUTTXT=
      NEWREFS=
      while :; do
        ELEM=$(echo "$REST" | grep -o '<volume [^>]*>' | grep 'AUDIO_STREAM_MUSIC' | grep 'DEVICE_CATEGORY_HEADSET' | head -n1)
        [ -z "$ELEM" ] && break
        BEFORE=${REST%%"$ELEM"*}
        AFTER=${REST#*"$ELEM"}
        OUTTXT="$OUTTXT$BEFORE"
        case "$ELEM" in
          *"/>")
            REF=$(echo "$ELEM" | $SED -n 's/.*ref="\([^"]*\)".*/\1/p')
            if [ -z "$REF" ]; then log "  elemento sin ref, lo dejo"; OUTTXT="$OUTTXT$ELEM"; REST=$AFTER; continue; fi
            NEWNAME="HPBOOST_$REF"
            case " $REFS_DONE " in
              *" $REF "*) ;;
              *)
                BLOCK=$(find_ref_block "$REF")
                if [ -n "$BLOCK" ]; then
                  NEWREFS="$NEWREFS<reference name=\"$NEWNAME\">$(shift_points "$BLOCK")</reference>"
                  REFS_DONE="$REFS_DONE $REF"
                  log "  curva por referencia: $REF (parcheada)"
                else
                  log "  ERROR: no encuentro la definicion de $REF"
                  OUTTXT="$OUTTXT$ELEM"; REST=$AFTER; continue
                fi
                ;;
            esac
            NEWELEM=$(echo "$ELEM" | $SED "s/ref=\"$REF\"/ref=\"$NEWNAME\"/")
            OUTTXT="$OUTTXT$NEWELEM"
            REST=$AFTER
            ;;
          *)
            INLINE=${AFTER%%</volume>*}
            NEWPTS=$(shift_points "$INLINE")
            if [ -z "$NEWPTS" ]; then
              log "  curva inline sin puntos, la dejo"
              OUTTXT="$OUTTXT$ELEM"; REST=$AFTER
            else
              log "  curva inline (parcheada)"
              OUTTXT="$OUTTXT$ELEM$NEWPTS</volume>"
              REST=${AFTER#*</volume>}
            fi
            ;;
        esac
      done
      OUTTXT="$OUTTXT$REST"
      if [ -n "$NEWREFS" ]; then
        OUTTXT=$(echo "$OUTTXT" | $SED "s#</volumes>#${NEWREFS}</volumes>#")
      fi

      REL=${f#$ORIG}
      case "$REL" in /system/*) REL=${REL#/system} ;; esac
      OUT=$MODDIR/system$REL
      mkdir -p "$(dirname "$OUT")"
      echo "$OUTTXT" > "$OUT"
      log "  escrito: system$REL"
      PATCHED=$((PATCHED + 1))
    done
  done
  if [ "$PATCHED" -gt 0 ]; then
    log "OK: +${G} dB (progresivo, maximo en el volumen tope) en $PATCHED fichero(s)"
  else
    log "ERROR: no encuentro ninguna curva MUSIC/HEADSET en *volume*.xml"
  fi
}
