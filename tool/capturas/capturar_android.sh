#!/usr/bin/env bash
# Genera las capturas de Android del README con la demostración (datos ficticios, sin Firebase ni red) en un móvil conectado por USB.
#
# Antes: instalar la demostración (`flutter build apk --release -t lib/main_dev.dart` y `adb install -r` sobre el APK generado).
# Cambia en el móvil y lo restaura al terminar aunque algo falle (trap): la escala de fuente (a 1,0), el modo oscuro del sistema, «mantener
# encendida» con el USB y el tema guardado de la app (Apariencia; el original se indica en TEMA_ORIGINAL, por defecto Oscuro).
# La barra de estado es la real: One UI ignora el modo demostración de SystemUI, así que se ve la hora y la batería del momento.
# No toca la app ni el repositorio: solo escribe PNG en docs/capturas/android/{claro,oscuro}/.
#
# Las versiones para el README (readme/, 360 px de ancho, ≤ 120 kB) salen de las capturas nativas sin la franja de la barra de estado: se mide
# su alto con `dumpsys window` (95 px en la Samsung A54) y se recorta igual de todas.
#
# Con SOLO="09-deudas 05-nuevo-movimiento" solo se escriben esas capturas (el recorrido es el mismo).
#
# Uso: [TEMA_ORIGINAL=Claro|Oscuro|Sistema] tool/capturas/capturar_android.sh [serie_adb]
#      [ALTO_BARRA=95] tool/capturas/capturar_android.sh --readme    (solo regenera readme/ desde las capturas nativas, sin móvil)
set -u

PAQUETE=dev.ivanmendez.cuadra
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
SALIDA="$RAIZ/docs/capturas/android"

versiones_readme() {
  local alto="${ALTO_BARRA:?falta ALTO_BARRA}"
  mkdir -p "$SALIDA/readme"
  rm -f "$SALIDA/readme/"*.png
  python3 - "$SALIDA" "$alto" <<'PY'
import glob, os, sys
from PIL import Image

salida, alto = sys.argv[1], int(sys.argv[2])
for tema in ("claro", "oscuro"):
    for ruta in sorted(glob.glob(f"{salida}/{tema}/*.png")):
        nombre = os.path.basename(ruta)[:-4]
        imagen = Image.open(ruta).convert("RGB")
        imagen = imagen.crop((0, alto, imagen.width, imagen.height))
        imagen = imagen.resize((360, round(imagen.height * 360 / imagen.width)), Image.LANCZOS)
        imagen = imagen.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
        destino = f"{salida}/readme/{nombre}-{tema}.png"
        imagen.save(destino, optimize=True)
        if os.path.getsize(destino) > 120_000:
            sys.exit(f"{destino} pesa más de 120 kB")
PY
}

if [ "${1:-}" = "--readme" ]; then
  ALTO_BARRA="${ALTO_BARRA:-95}" versiones_readme
  exit
fi

SERIE="${1:-$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')}"
[ -n "$SERIE" ] || { echo "No hay ningún móvil autorizado conectado" >&2; exit 1; }
A() { adb -s "$SERIE" "$@"; }
TMP="$(mktemp -d)"
TEMA_ORIGINAL="${TEMA_ORIGINAL:-Oscuro}"

ORIG_FUENTE="$(A shell settings get system font_scale | tr -d '\r')"
ORIG_ENCENDIDA="$(A shell settings get global stay_on_while_plugged_in | tr -d '\r')"
ORIG_NOCHE="$(A shell cmd uimode night | tr -d '\r' | awk '{print $NF}')"

restaurar() {
  trap - EXIT INT TERM
  fijar_tema "$TEMA_ORIGINAL" >/dev/null 2>&1
  A shell settings put system font_scale "$ORIG_FUENTE" >/dev/null 2>&1
  A shell settings put global stay_on_while_plugged_in "${ORIG_ENCENDIDA:-0}" >/dev/null 2>&1
  A shell cmd uimode night "$ORIG_NOCHE" >/dev/null 2>&1
  A shell am force-stop "$PAQUETE" >/dev/null 2>&1
  A shell input keyevent KEYCODE_HOME >/dev/null 2>&1
  rm -rf "$TMP"
  echo "Restaurado: fuente $ORIG_FUENTE, modo oscuro del sistema $ORIG_NOCHE, tema de la app $TEMA_ORIGINAL, encendida con USB $ORIG_ENCENDIDA"
}
trap restaurar EXIT INT TERM

preparar() {
  A shell settings put system font_scale 1.0
  A shell settings put global stay_on_while_plugged_in 3
  A shell input keyevent KEYCODE_WAKEUP
  A shell wm dismiss-keyguard
}

# Vuelca la jerarquía de accesibilidad y devuelve "x y" del centro del elemento cuya etiqueta empieza por $1 (el primero, o el último con
# "ultimo", como los botones de la barra inferior, que repiten el título de la pantalla; con "exacto" la etiqueta debe ser igual).
centro() {
  A shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  A exec-out cat /sdcard/ui.xml | python3 -c '
import re, sys
buscada, modo = sys.argv[1], sys.argv[2]
hallados = []
for nodo in re.findall(r"<node [^>]*>", sys.stdin.read()):
    desc = re.search(r" content-desc=\"([^\"]*)\"", nodo).group(1).replace("&#10;", "\n")
    if desc == buscada or (modo != "exacto" and desc.startswith(buscada)):
        x0, y0, x1, y1 = map(int, re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", nodo).groups())
        hallados.append(((x0 + x1) // 2, (y0 + y1) // 2))
if not hallados:
    sys.exit(1)
print(*(hallados[-1] if modo == "ultimo" else hallados[0]))
' "$1" "${2:-primero}"
}

pulsar() {
  local xy
  xy="$(centro "$1" "${2:-primero}")" || { echo "No aparece «$1» en la pantalla; me detengo" >&2; exit 1; }
  A shell input tap $xy
}

esperar() { sleep "${1:-2.5}"; }

capturar() {
  local tema="$1" nombre="$2"
  [ -z "${SOLO:-}" ] || [[ " $SOLO " == *" $nombre "* ]] || return 0
  mkdir -p "$SALIDA/$tema"
  A exec-out screencap -p > "$SALIDA/$tema/$nombre.png"
  echo "  $tema/$nombre"
}

atras() { A shell input keyevent KEYCODE_BACK; esperar 2; }

arrancar() {
  A shell am force-stop "$PAQUETE"
  A shell monkey -p "$PAQUETE" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  esperar 5
}

# Guarda el tema de la app (Sistema, Claro u Oscuro) desde Más > Apariencia, entrando con el acceso de la demostración.
fijar_tema() {
  arrancar
  pulsar "Continuar con Google" || return 1
  esperar 3.5
  pulsar "Más" ultimo; esperar
  pulsar "Preferencias"; esperar
  pulsar "$1" exacto; esperar 1.5
}

recorrido() {
  local tema="$1" noche="$2"
  echo "Tema $tema"
  A shell cmd uimode night "$noche"
  fijar_tema "$3"
  arrancar
  capturar "$tema" 01-acceso
  pulsar "¿No tienes cuenta?"; esperar
  capturar "$tema" 02-registro
  atras
  pulsar "Continuar con Google"; esperar 3.5
  capturar "$tema" 03-resumen
  pulsar "Movimientos" ultimo; esperar
  capturar "$tema" 04-movimientos
  pulsar "Nuevo movimiento" ultimo; esperar
  for tecla in 1 2 Coma 5 0; do pulsar "$tecla" exacto; sleep 0.4; done
  esperar 1
  capturar "$tema" 05-nuevo-movimiento
  pulsar "Cerrar" ultimo; esperar
  pulsar "Espacios" ultimo; esperar
  capturar "$tema" 06-espacios
  pulsar "Viaje a Dublín"; esperar
  capturar "$tema" 07-espacio-detalle
  atras
  pulsar "Más" ultimo; esperar
  local n=8 destino
  for destino in Cuentas:cuentas Deudas:deudas Ahorros:ahorros Presupuestos:presupuestos Estadísticas:estadisticas; do
    pulsar "${destino%%:*}"; esperar 3
    capturar "$tema" "$(printf '%02d' $n)-${destino##*:}"
    atras
    n=$((n + 1))
  done
  capturar "$tema" 13-mas
}

preparar
recorrido claro no Claro
recorrido oscuro yes Oscuro
ALTO_BARRA="$(A shell dumpsys window | grep -m1 'type=statusBars frame' | sed -E 's/.*frame=\[0,0\]\[[0-9]+,([0-9]+)\].*/\1/')" versiones_readme
