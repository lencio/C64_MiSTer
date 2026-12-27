# C64 para MiSTer con centrado CRT

Fork **no oficial** del core de Commodore 64 para
[MiSTer](https://github.com/MiSTer-devel/Main_MiSTer/wiki) de
[MiSTer-devel/C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer),
con un añadido: controles de **centrado horizontal y vertical** de la
imagen en el OSD, pensados para televisores CRT antiguos.

Modificación de **LencioAsimov**, sobre el commit base
[`ba3d793`](https://github.com/MiSTer-devel/C64_MiSTer/commit/ba3d7934d4e1720af0115244e34425f0e2e8f4b5)
del proyecto original (diciembre de 2026). Todo lo demás —características,
uso, teclado, discos, cartuchos…— es el core oficial tal cual; su
documentación completa está en el
[README del proyecto original](https://github.com/MiSTer-devel/C64_MiSTer#readme).

## El problema

Muchos CRT viejos no tienen controles de posición/centrado de imagen, o
están escondidos en un menú de servicio. Al conectar el MiSTer por
**RGB SCART a 15 kHz** (vídeo directo, sin scandoubler), la imagen del C64
puede salir desplazada: por ejemplo, pegada al borde izquierdo con una
franja de borde enorme a la derecha, o corrida hacia arriba o abajo. Sin
controles en el televisor, no había forma de corregirlo desde el core.

## La solución: submenú «CRT Centering»

El OSD gana un submenú nuevo, **CRT Centering**, justo encima de
«Audio & Video», con dos controles:

| Control | Rango | Paso |
|---|---|---|
| **H Position** | −24 a +24 dots (píxeles del VIC-II) | 2 |
| **V Position** | −16 a +16 líneas | 1 |

- El valor **0** es la posición original del core oficial.
- Los ajustes se guardan con la configuración del core, como el resto de
  opciones del OSD, y se aplican al cambiar de frame, así que puedes
  ajustarlos en directo sin que la imagen se desincronice a mitad de
  pantalla.
- **Sentido de los ajustes:**
  - **H Position negativo** mueve la imagen a la **derecha**; positivo, a
    la **izquierda**. (Si tu imagen está pegada a la izquierda, empieza
    probando valores negativos, por ejemplo −12.)
  - **V Position positivo** mueve la imagen hacia **arriba**; negativo,
    hacia **abajo**.
- Funciona en **PAL y NTSC**.
- Está pensado para la salida analógica a 15 kHz. La salida **HDMI no se
  ve afectada**: el desplazamiento horizontal no toca la ventana de
  captura del scaler.
- Ojo con los extremos: un CRT viejo puede perder el enganche horizontal
  o vertical si el desplazamiento es excesivo para él. Si la imagen rueda
  o se desengancha, vuelve hacia el 0 hasta que enganche de nuevo.

## Cómo funciona por dentro

No se toca el VIC-II ni el timing interno del C64 emulado. Lo que se
desplaza es el **sincronismo de salida** respecto a la imagen: en un CRT,
el tubo coloca el raster según el sync, así que adelantándolo o
retrasándolo se mueve la imagen entera —borde incluido— sin recortar
contenido. Es el mismo principio que los controles de posición de un
monitor.

Cambios, en solo dos ficheros:

- **`c64.sv`**
  - Nueva página `P4,CRT Centering` en la cadena de configuración del
    OSD, insertada encima de `P1,Audio & Video` sin renumerar las páginas
    existentes.
  - `H Position` usa los bits de estado `status[103:99]` (25 valores:
    0, +2…+24, −24…−2) y `V Position` los `status[109:104]` (33 valores:
    0, +1…+16, −16…−1), que estaban libres.
  - Decodificación de ambos índices a offsets con signo y paso al módulo
    de sincronismo.
- **`rtl/video_sync.vhd`**
  - Nuevos puertos `hoff` (dots) y `voff` (líneas).
  - Los offsets se **latchean al empezar cada frame**, para que ajustar
    desde el OSD nunca desincronice a mitad de imagen.
  - Los umbrales de `hsync_out`, `vsync_out` y `vblank` se desplazan con
    una función `wrap` módulo el total de la norma: PAL 504 dots/línea y
    312 líneas; NTSC 520 dots/línea y 263 líneas. El `vblank` se mueve
    junto al vsync para que el pulso siga dentro de la zona de borrado.
  - El `hblank` queda **intacto**, para no alterar la ventana que captura
    el scaler HDMI.

## Instalación

1. Descarga el `.rbf` ya compilado desde las
   [releases de este fork](https://github.com/lencio/C64_MiSTer/releases)
   (`C64-centrado-crt-20261227.rbf`, 3.976.212 bytes, sha256
   `340aa31876609a05b2c49bc5111d002c87bf303cd471146d0ee64c3f547e7822`),
   o compila el core tú mismo (abajo).
2. Copia el `.rbf` a la raíz de la tarjeta SD del MiSTer. Si quieres
   conservar el core oficial al lado, dale un nombre distinto, por
   ejemplo `C64-CRT.rbf`, y selecciónalo desde el menú principal.
3. Para CRT por RGB SCART: en «Audio & Video», **Scandoubler Fx en
   None** (vídeo directo a 15 kHz).
4. Abre el OSD, entra en **CRT Centering** y ajusta H/V Position hasta
   centrar la imagen. Guarda la configuración del core si quieres que
   persista.

## Compilación

Se compila igual que el core oficial, con **Quartus Prime Lite 17.0.2**
y soporte de **Cyclone V** (la versión que usa MiSTer; versiones
posteriores pueden dar bitstreams mayores o problemas de timing en cores
de esta época):

```sh
quartus_sh --flow compile C64
```

El resultado queda en `output_files/C64.rbf`.

Datos de la primera compilación de este fork (27/12/2026): **0 errores**,
ALM 28.133/41.910 (67 %), bloques RAM 431/553 (78 %), DSP 53/112
(47 %) y peor slack de setup **+0,581 ns** — sin regresión de recursos ni
de timing frente al core sin modificar.

## Estado

Primera versión, recién compilada. El autor aún está probándola en su
CRT real (extremos del rango sin perder enganche y comportamiento en
HDMI). Si la pruebas en tu televisor, cualquier comentario sobre el rango
útil o el sentido de los ajustes es bienvenido en los *issues* de este
fork.

## Créditos y licencia

- Core original: [MiSTer-devel/C64_MiSTer](https://github.com/MiSTer-devel/C64_MiSTer),
  basado en FPGA64 de Peter Wendrich, con modificaciones posteriores de
  mucha gente (Sorgelig y la comunidad de MiSTer). Todo el mérito del
  core es suyo; este fork solo añade el centrado CRT descrito arriba.
- Licencia: la del proyecto original, **GNU GPL v2 o posterior** (ver las
  cabeceras de los ficheros fuente).
- Centrado CRT y documentación de este fork: **LencioAsimov**,
  con la ayuda de **Muse** (asistente personal de Meta), que
  implementó el centrado y preparó la release. El core sigue
  siendo obra de sus autores originales, citados arriba.
