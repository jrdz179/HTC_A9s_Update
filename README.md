# Android 7 en el HTC One A9s de Telcel

> **Guía práctica:** Consulta [GUIA-DESBLOQUEO-Y-RESPALDO.md](GUIA-DESBLOQUEO-Y-RESPALDO.md) para ver los pasos exactos que funcionaron para desbloquear el gestor de arranque y sacar el respaldo completo de 24 particiones sin modificar el recovery.

**Resultado del 15 de diciembre de 2026.** La adaptación sigue siendo experimental. El mismo procesador ejecuta Android 7 en otros equipos. La placa, el arranque y los controladores de este HTC requieren verificación propia. Dos catálogos publican un ZIP cuyo nombre coincide con la variante y la compilación Telcel. La copia completa, su procedencia y su firma siguen pendientes de verificar.

## Equipo comprobado por USB

| Dato | Valor |
| --- | --- |
| Producto | `e36_ml_uhl_00600` |
| Dispositivo | `htc_e36_ml_uhl` |
| Procesador | MediaTek `MT6755` |
| Android instalado | 6.0, API 23 |
| Compilación y CID | `1.01.600.1` · `HTC__332` |
| Identificador de modelo en Download Mode | `2PWD10000` |
| Kernel instalado | `3.18.22-perf-01049-g2f15fb2` |

## Firmware original

- **HalabTech** publica un ZIP de Telcel para `E36_ML_UHL`, compilación `1.01.600.1`, marcado como `M60` (Android 6.0). El botón de descarga devuelve una página de inicio de sesión. [Ficha del ZIP](https://support.halabtech.com/index.php?a=downloads&b=file&id=59291)
- **RomDevelopers** lista el mismo nombre de archivo. Su botón también redirige al inicio de sesión y la ficha anuncia un plan de descargas. Los dos catálogos muestran tamaños distintos. La coincidencia del nombre y la compilación es preliminar hasta poder comparar los bytes, los metadatos internos y la procedencia. [Ficha del ZIP](https://romdevelopers.com/index.php?a=downloads&b=file&id=41117)
- La búsqueda adicional por `E36_ML_UHL`, `1.01.600.1` y `488250` no produjo una copia pública verificable. El catálogo de GEM-FLASH para la variante contiene una compilación para India y archivos de prueba, sin el ZIP de Telcel. Tampoco encontré ese ZIP en el índice RUU de HTCdev ni en la búsqueda del catálogo de Internet Archive. HTC conserva una página de soporte para el A9s y Telcel publica una vía de servicio técnico. Esas vías todavía no confirman que puedan facilitar el archivo. [GEM-FLASH](https://firmware.gem-flash.com/index.php?a=downloads&b=folder&id=7808) · [Índice HTCdev](https://www.htcdev.com/ruu/) · [Soporte HTC](https://www.htc.com/latam/support/htc-one-a9s/) · [Servicio técnico Telcel](https://www.telcel.com/personas/politicas-y-codigos/garantia-equipos-terminales)
- En `firmware/extraido-por-adb/` están once archivos originales legibles desde Android, entre ellos los módulos de audio y gráficos de 32 y 64 bits, ambas variantes de `libmedia.so`, la configuración de audio y un binario Wi-Fi. `firmware/SHA256SUMS` contiene sus sumas verificadas. Estos archivos permiten estudiar el hardware. Para restaurar el teléfono hace falta el paquete completo. La sesión USB normal no tiene permiso para leer las particiones `boot`, `recovery` y `system` como imágenes.

**Verificación pendiente del ZIP completo.** Antes de descargar, comprobar la procedencia y descartar enlaces o archivos con alertas de malware. Si hay una huella SHA-256 pública, consultar primero los reportes existentes sobre ese archivo. Con un ZIP obtenido de una fuente confiable, verificar su firma de HTC si se dispone de una clave de confianza, calcular su SHA-256 y escanear el contenido sin ejecutarlo. La ausencia de detecciones por sí sola no acredita la autenticidad del firmware. [Consulta por hash en VirusTotal](https://docs.virustotal.com/docs/searching)

## Viabilidad de adaptar Android 7

### Gestor de arranque

El selector público de HTCdev ofrece `HTC One A9` y una opción general de otros modelos compatibles. El A9s de Telcel no figura por nombre en ese selector. HTC advierte que el operador puede limitar el desbloqueo, así que la elegibilidad de `e36_ml_uhl_00600` queda sin confirmar. Fastboot confirmó en modo de descarga el producto `htc_e36_ml_uhl`, el MID `2PWD10000`, el CID `HTC__332` y la compilación `1.01.600.1`. Las consultas USB no expusieron el estado de bloqueo. El dueño leyó **LOCKED** en la pantalla. El estado `S-ON` o `S-OFF` sigue sin confirmar. [Desbloqueo oficial de HTCdev](https://www.htcdev.com/bootloader/)

Al revisar la solicitud de desbloqueo, Download Mode aceptó la consulta del identificador sin devolverlo mientras **OEM unlocking** estaba desactivado. Una vez activado **OEM unlocking** en Android, Download Mode devolvió el identificador oficial y **HTCdev** emitió la llave `Unlock_code.bin` (256 bytes). En el primer intento, `fastboot flash unlocktoken` reconoció el interruptor (`[KillSwitch] Last Byte is 0X01, enable unlock`) pero devolvió `UnlockToken Verify Fail!!`. Tras reiniciar a Android, apagar y volver a activar **OEM unlocking** y entrar de nuevo a Download Mode, `fastboot flash unlocktoken` respondió `unlock token check successfully`. El dueño confirmó **Yes** en pantalla y el equipo completó el desbloqueo oficial y arrancó limpio en Android 6.0 (`ro.boot.verifiedbootstate=orange`, `unlocked: yes`). [Proceso de HTC](https://www.htcdev.com/images/uploads/bootloader/Unlock_Bootloader_Workflow.pdf) · [Confirmación de borrado de HTC](https://www.htcdev.com/process/continue)

### Respaldo completo local (TWRP temporal en RAM)

Con el gestor desbloqueado, se descargó y verificó la imagen no oficial de TWRP para `e36_ml` publicada por `sabpprook` (`twrp-3.2.1-0-e36_ml_unofficial.img`, SHA-256 `956de859f5caa06cc535ff400e92508a4d567959d653b29cd8df55553356a251`, kernel `3.18.22-perf-01092-gecf871c` con FDT). En Download Mode `fastboot boot` agotó el tiempo de espera, pero al cambiar a **Bootloader Mode** (`fastboot reboot-bootloader`) `fastboot boot` arrancó TWRP **solo en memoria RAM** sin modificar la partición `recovery` del teléfono. [Publicación de TWRP e36_ml](https://github.com/sabpprook/twrp_build_unofficial/releases/tag/1.0.0) · [Árbol TWRP](https://github.com/sabpprook/android_device_htc_e36_ml)

Desde ADB en modo recovery (solo lectura, con las particiones desmontadas) se guardó un respaldo local completo de **24 particiones** (~3.7 GB) del sistema original Telcel `1.01.600.1`: `boot`, `recovery`, `lk`, `hosd`, `logo`, `nvram`, `nvdata`, `nvcfg`, `persist`, `protect1`, `protect2`, `proinfo`, `secro`, `seccfg`, `md1img`, `md1dsp`, `md1arm7`, `md3img`, `tee1`, `tee2`, `carrier`, `cota`, `apppreload` y `system`. Se verificaron los tamaños exactos, las sumas SHA-256 locales y las cabeceras (`boot.img` y `recovery.img` con firma `ANDROID!`; `system.img` con superbloque `ext4` `0xef53`). Este respaldo, los binarios propietarios y las llaves de desbloqueo se mantienen **solo en disco local** y quedan excluidos de Git mediante `.gitignore` por tamaño y por contener particiones únicas del dispositivo.

### Compatibilidad del sistema

1. **El procesador admite Nougat.** El Xperia XA también usa el `MT6755` y Sony publicó Android 7.0 para él. Sirve para comparar implementaciones del mismo procesador. La placa y los controladores del HTC requieren una adaptación propia. [Actualización de Sony](https://www.sony.com/electronics/support/mobile-phones-tablets-mobile-phones/xperia-z/articles/SX594701) · [Código del kernel del Xperia XA](https://github.com/SonyCustoms/kernel_sony_tuba)
2. **El arranque sigue por resolver.** El proyecto público de TWRP del A9s usa un kernel precompilado. No encontré el código fuente del kernel de la variante Telcel ni una compilación de Android 7 que arranque en ella. Con el ZIP original se pueden identificar el kernel, la configuración de arranque y los binarios de HTC que podrían reutilizarse. [Configuración de TWRP](https://github.com/sabpprook/android_device_htc_e36_ml/blob/android-6.0/BoardConfig.mk#L26) · [Catálogo HTCdev](https://www.htcdev.com/devcenter/downloads)
3. **El audio necesita una prueba real.** El módulo de audio de 64 bits depende de bibliotecas de Android como `libmedia.so` y de bibliotecas específicas como `libaudio_param_parser.so` y `libspeech_enh_lib.so`. Eso deja pendiente comprobar si se pueden cargar en Android 7. Para que el equipo sirva para Gemelo Fiscal, hay que verificar arranque, ADB, Wi-Fi, micrófono y bocina, y después una conversación con Orbi. [Compatibilidad de audio en Android 7](https://source.android.com/docs/compatibility/7.0/android-7.0-cdd#54_audio_recording)

### Análisis del controlador original

Con `readelf --dyn-syms --wide` verifiqué que los módulos de audio de 32 y 64 bits importan nueve métodos de `AudioSystem`. Ocho de ellos, entre ellos `ReadRefFromRing` y `startVoiceUnlockDL`, no aparecen en el encabezado ni en la implementación de `AudioSystem` de AOSP `android-7.0.0_r1` y `android-7.1.2_r39`. El cargador de módulos de Android 7.1.2 usa `RTLD_NOW`, por lo que esos métodos tendrán que poder resolverse al cargar el controlador. [AudioSystem de AOSP 7.0](https://android.googlesource.com/platform/frameworks/av/+/android-7.0.0_r1/media/libmedia/AudioSystem.cpp) · [AudioSystem de AOSP 7.1.2](https://android.googlesource.com/platform/frameworks/av/+/android-7.1.2_r39/media/libmedia/AudioSystem.cpp) · [Cargador de módulos](https://android.googlesource.com/platform/hardware/libhardware/+/android-7.1.2_r39/hardware.c#78)

Las dos variantes de `libmedia.so` copiadas del equipo exportan los **nueve métodos** requeridos por el controlador de su arquitectura. La comparación se hizo sobre los símbolos ELF sin ejecutar los binarios. Queda por comprobar cómo integrar las funciones faltantes con Android 7 sin romper el servicio multimedia. Todavía falta probar el arranque y el audio en ese sistema.

La `libmedia.so` original de 64 bits exporta más de mil funciones y enlaza bibliotecas de cámara, video, gráficos y audio. Al desensamblar dos de las funciones de audio que faltan, comprobé que delegan en el servicio `AudioFlinger`. Android 7 separó el servicio de audio del proceso multimedia de Android 6 y requiere adaptar los componentes del fabricante a ese cambio. Sustituir toda `libmedia.so` es una vía de alto riesgo. [Arquitectura multimedia de Android 7](https://source.android.com/docs/core/media/framework-hardening)

En ambos controladores, de 32 y 64 bits, las llamadas directas encontradas a los ocho métodos faltantes salen de `WriteRoutine` y de `AudioVUnlockDL::stopWrite`. En el binario de 32 bits cotejé cada destino de llamada con su entrada `R_ARM_JUMP_SLOT`. Android 7.1.2 compila el servicio de audio en 32 bits por defecto, salvo que la configuración del equipo elija otra arquitectura. El resultado orienta el estudio hacia la ruta de voz del fabricante. El análisis estático todavía no demuestra si esa ruta se activa al grabar y reproducir audio normal, como necesita Orbi. [Configuración del servicio de audio de AOSP 7.1.2](https://android.googlesource.com/platform/frameworks/av/+/android-7.1.2_r39/media/audioserver/Android.mk#35)

### Revisión independiente de Antigravity Neon

La revisión encontró dependencias adicionales de audio y gráficos. Cotejé en los binarios originales de 64 bits que el controlador de audio importa `__htclog_init_mask` y `__xlog_buf_printf`, que el compositor gráfico también importa `__xlog_buf_printf`, y que los módulos gráficos enlazan bibliotecas del fabricante como `libgralloc_extra.so` y `libion_mtk.so`. El binario de audio referencia `/dev/htc-acoustic`, el amplificador TFA98xx y archivos de configuración de HTC. Esas referencias deben comprobarse junto con la ruta real del micrófono y la bocina. La presencia de un nombre en el binario por sí sola no confirma cuándo se usa.

El gestor de arranque ya quedó **UNLOCKED** (`ro.boot.verifiedbootstate=orange`, `unlocked: yes`) y existe un respaldo local completo y verificado de 24 particiones de la compilación original Telcel `1.01.600.1`. La compilación y adaptación de Android 7 siguen pendientes. [Estados del gestor de arranque de Android](https://source.android.com/docs/security/features/verifiedboot/device-state)

Para verificar los once archivos copiados, ejecuta `sha256sum --check firmware/SHA256SUMS` desde esta carpeta. La evaluación se hizo por lectura USB y análisis local de los binarios.
