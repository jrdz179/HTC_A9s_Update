# Plan Técnico: Portabilidad de Android 7.1.2 (LineageOS 14.1) al HTC One A9s (Telcel)

> **Estado actual (Fase 6, 2026-12-16):** LineageOS 14.1 instalado y arrancando hasta el escritorio. Funcionan pantalla, touch, ADB, Wi-Fi (2.4 y 5 GHz), bocina, micrófono, sensores y brújula, batería/carga, política térmica de stock, cámara (trasera y frontal), **los 3 botones físicos** (inicio en el sensor de huella vía TEE Trustonic, atrás y recientes capacitivos), brillo automático, LED de notificación y **códecs de hardware MTK** (video H.264 y MP3 probados). GPS arranca (falta probarlo en exteriores). No se usan datos móviles ni llamadas (decisión del dueño). Detalle en las secciones 6.2, 7, 8 y 9.

---

## 1. Qué quedó construido en la Fase 1

Todos los archivos de código fuente, Makefiles, configuraciones y scripts están versionados en este repositorio **sin ningún binario propietario (`.img`, `.bin`, `.so`, `.ko`) ni datos privados**:

- **`device/htc/e36_ml/`**:
  - `AndroidProducts.mk`, `Android.mk`, `BoardConfig.mk`, `device.mk`, `lineage.mk`, `system.prop` y `configs/egl.cfg`.
  - `proprietary-files.txt`: catálogo de **338 rutas reales** verificadas al 100% en solo lectura contra `respaldo-telcel-1.01.600.1/system.img` (Audio/HTC/TFA98xx, Mali-T860/EGL/HWC, OMX/Codecs, Wi-Fi/WMT/BT/GPS/NFC, RIL/CCCI/NVRAM, Sensores/Thermal/Fuelgauge, Cámara y TEE/DRM/Huella).
  - `extract-files.sh`: extrae automáticamente los 338 blobs hacia `vendor/htc/e36_ml/` y el kernel precompilado (`Image.gz-dtb`) desde `boot.img` hacia `device/htc/e36_ml/prebuilt/kernel` usando `debugfs` (solo lectura, sin `sudo` ni montaje de imágenes). Incluye modo `--dry-run`.
  - `rootdir/`: `fstab.mt6755`, `init.mt6755.rc`, `init.project.rc`, `init.modem.rc`, `init.mt6755.usb.rc`, `ueventd.mt6755.rc` y `Android.mk`, adaptados del ramdisk stock de Telcel para LineageOS 14.1.
  - `shims/`: `Android.mk`, `libshim_xlog.c`, `libshim_audio.cpp` y `libshim_ui.cpp` (multilib 32 y 64 bits).
- **`docker/`**:
  - `Dockerfile`: imagen reproducible basada en **Ubuntu 18.04 LTS** con OpenJDK 8, Python 2.7/3, `repo`, `ccache`, `e2fsprogs` (`debugfs`), `gcc/g++-multilib` y dependencias de LineageOS 14.1.
  - `build-env.sh`: wrapper adaptado al host actual (20 cores, 22 GB RAM, ~433 GB libres) con límites seguros de memoria para Jack (`-Xmx6g`) y paralelismo por defecto (`BUILD_JOBS=10`) para evitar OOM, montando el respaldo Telcel **siempre en solo lectura (`:ro`)**.
- **`.gitignore`**: endurecido para bloquear `vendor/`, `out/`, `ccache/`, `*.img`, `*.bin`, `*.so`, `*.ko`, `device/htc/e36_ml/prebuilt/` y llaves/tokens de HTCdev.

---

## 2. Hallazgos técnicos verificados en el respaldo real Telcel `1.01.600.1`

### 2.1 Cabecera `boot.img` y tabla de particiones real

| Parámetro | Valor real verificado (`boot.img` / `partitions.txt`) |
| --- | --- |
| Firma (`magic`) | `ANDROID!` |
| `pagesize` | `2048` bytes |
| `base` | `0x40078000` (`kernel_addr = 0x40080000`) |
| `kernel_offset` | `0x00008000` |
| `ramdisk_offset` | `0x04f88000` (`ramdisk_addr = 0x45000000`) |
| `second_offset` | `0x00e88000` (`second_addr = 0x40f00000`) |
| `tags_offset` | `0x03f88000` (`tags_addr = 0x44000000`) |
| `board` (`name`) | `boot:0` |
| `cmdline` stock | `bootopt=64S3,32N2,64N2` (en Fase 2 se añade `androidboot.selinux=permissive`) |
| Partición `boot` (`mmcblk0p38`) | **25,165,824 bytes (24 MiB)** *(corrige los 32 MiB del árbol TWRP de `sabpprook`)* |
| Partición `recovery` (`mmcblk0p39`) | **25,165,824 bytes (24 MiB)** |
| Partición `cache` (`mmcblk0p40`) | `234,881,024` bytes (224 MiB, `ext4`) |
| Partición `system` (`mmcblk0p41`) | `3,229,614,080` bytes (~3.01 GiB, `ext4`) |
| Partición `userdata` (`mmcblk0p42`) | `26,902,265,856` bytes (~25.05 GiB, `ext4`) |

### 2.2 Kernel stock `3.18.22-perf-01049-g2f15fb2` y compatibilidad con Android 7.1.2

- **Formato del binario:** `Image.gz` (ARM64, 18.47 MB descomprimido) con **3 DTBs concatenados** (`MT6755`, offsets `0x74a16e`, `0x760af4`, `0x7774ec`).
- **`IKCONFIG`:** No está embebido (`CONFIG_IKCONFIG` deshabilitado en el kernel stock).
- **Características confirmadas por inspección directa del `Image` descomprimido y `sepolicy` del ramdisk:**
  - **SELinux policydb v30:** confirmado (`SE Linux policy v30 MLS`). Esto es clave porque Android 7.1.2 (Nougat) compila políticas v30; no requiere parches de retroceso de versión de política en el kernel.
  - **Soportado en kernel:** Binder IPC (64/32 bits), `ext4`, `FUSE` (`fuse_conn_init`/`fusectl`), `dm-verity`, `dm-crypt`, `seccomp`, `uid_cputime`, `cgroup`, `net_ns`, `ashmem`, drivers MTK (`wmt_dev`, `mali_kbase`, `mtk_cmdq`, `mtk_disp`, `ccci_modem`) y drivers HTC (`htc-acoustic`, `tfa98xx`).
  - **Ausente en kernel:** `sdcardfs` y `f2fs`. Por eso `BoardConfig.mk` fija `TARGET_USERIMAGES_USE_F2FS := false` y `system.prop` mantiene `persist.fuse_sdcard=true`.
- **Fuentes del kernel:** No se encontró código fuente oficial publicado para `htc_e36_ml_uhl` (Telcel `1.01.600.1`) ni en HTCdev ni en GitHub (el árbol público `sabpprook/android_device_htc_e36_ml` también usa kernel precompilado). Por tanto, **el plan usa el kernel precompilado exacto de `boot.img` de Telcel**.

### 2.3 Ramdisk, `fstab.mt6755` y `build.prop`

- En `fstab.mt6755` original, `/system` tenía el flag `verify` (dm-verity) y `/data` tenía `forceencrypt=/dev/block/.../metadata`. En `device/htc/e36_ml/rootdir/fstab.mt6755` se retiró `verify` y se cambió a `encryptable=...` para permitir arranque personalizado en Fase 2.
- `build.prop` confirmó arquitectura `arm64-v8a` + `armeabi-v7a` sobre núcleos `cortex-a53`, densidad `320` dpi (5.0" 720p), GPU OpenGL ES 3.0+ (`ro.opengles.version=196608`), Wi-Fi `CONSYS_MT6755` y Single SIM (`ro.telephony.sim.count=1`, `rild.libpath=mtk-ril.so`).

### 2.4 Dependencias ELF y estrategia de Shims (`TARGET_LD_SHIM_LIBS`)

El análisis con `readelf --dyn-syms --wide` sobre los binarios reales de `system.img` demostró:

1. **`__htclog_init_mask`** es importado por prácticamente **todos los HALs** (`audio.primary.mt6755.so`, `sensors.mt6755.so`, `lights.mt6755.so`, `gps.mt6755.so`, `camera.mt6755.so`, `mtk-ril.so`, `libgem.so`, `libMtkOmxCore.so`).
2. **`__xlog_buf_printf`** es importado por `audio.primary.mt6755.so`, `hwcomposer.mt6755.so`, `libgem.so` y `libMtkOmxVdecEx.so`.
   - **Solución segura:** `libshim_xlog.c` (inyectado en `liblog.so` 32 y 64 bits) redirige `__xlog_buf_printf` a `__android_log_vprint` y resuelve `__htclog_init_mask` como no-op seguro (devolviendo `0`).
3. **8 métodos de `android::AudioSystem`** (`ReadRefFromRing`, `SetVoiceUnlockSRC`, `startVoiceUnlockDL`, `stopVoiceUnlockDL`, `GetVoiceUnlockULTime`, `GetVoiceUnlockDLLatency`, `getVoiceUnlockDLInstance`, `freeVoiceUnlockDLInstance`) son importados por `audio.primary.mt6755.so` y no existen en AOSP 7.1.2.
   - **Solución:** `libshim_audio.cpp` implementa sus firmas C++ exactas como stubs seguros para `VoiceUnlock`, permitiendo que `dlopen(..., RTLD_NOW)` cargue el HAL.
4. **Símbolos UI/Fence** (`GraphicBufferMapper::lock`, `Fence::wait`) en `hwcomposer.mt6755.so` y `libMtkOmxVdecEx.so`: cubiertos preventivamente por `libshim_ui.cpp` (a validar con `logcat` en Fase 2).

---

## 3. Riesgos abiertos a validar en hardware real (Fase 2/3)

1. **Audio HTC (`audioserver` + `/dev/htc-acoustic` + TFA98xx):**
   - Aunque `libshim_audio.so` y `libshim_xlog.so` resuelvan la carga ELF, en Android 7.1.2 `audioserver` corre separado de `mediaserver` (con usuario `audioserver:audio` y en 32 bits por defecto). Habrá que verificar en hardware real que micrófono, bocina y amplificador TFA98xx funcionen (crítico para pruebas de voz).
2. **Gráficos Mali-T860 / `hwcomposer.mt6755.so` / SurfaceFlinger:**
   - Los blobs gráficos de Marshmallow (`libGLES_mali.so`, `gralloc.mt6755.so`, `hwcomposer.mt6755.so`, `libgem.so`, `libdpframework.so`) suelen requerir ajustes puntuales en `frameworks/native` (parches clásicos de MTK Nougat para `GraphicBuffer`/`SurfaceFlinger`) si el arranque se queda en pantalla negra o bootloop gráfico.
3. **Wi-Fi (`CONSYS_MT6755`) / WMT:**
   - Depende de que `wmt_loader` y `6620_launcher -p /system/etc/firmware/` inicialicen `/dev/wmtWifi` antes de que `wpa_supplicant` levante `wlan0`, y de que `lib_driver_cmd_mt66xx` esté presente o adaptado en el árbol LineageOS 14.1.
4. **SELinux:**
   - El kernel soporta `policydb v30`, pero se arrancará inicialmente con `androidboot.selinux=permissive` para recolectar los `avc: denied` con `audit2allow` antes de escribir `device/htc/e36_ml/sepolicy/` y pasar a `enforcing`.
5. **RIL / Módem MTK (`mtkrild` + `ccci_mdinit`):**
   - Los blobs RIL de MediaTek M suelen requerir `BOARD_RIL_CLASS` / adaptación menor en `frameworks/opt/telephony` si se busca telefonía celular además de Wi-Fi.

---

## 4. Comandos exactos para lanzar la Fase 2

### Paso 1: Construir la imagen Docker (si aún no está construida)

```bash
./docker/build-env.sh build
```

### Paso 2: Inicializar y sincronizar LineageOS 14.1 (`cm-14.1`)

> Requiere ~100–120 GB libres en `$HOME/android/lineage-14.1` (este equipo dispone de ~433 GB libres).

```bash
./docker/build-env.sh shell
```

Ya **dentro del contenedor** (`/workspace`):

```bash
git config --global user.name "HTC A9s Builder"
git config --global user.email "builder@localhost"
git config --global color.ui false

repo init -u https://github.com/LineageOS/android.git -b cm-14.1 --depth=1
repo sync -c --no-clone-bundle --no-tags -j4
```

### Paso 3: Extraer los 338 blobs propietarios y el kernel precompilado

Dentro del contenedor (el respaldo Telcel está montado en **solo lectura** en `/backup`):

```bash
/workspace/device/htc/e36_ml/extract-files.sh /backup
```

Esto poblará `/workspace/vendor/htc/e36_ml/` y `/workspace/device/htc/e36_ml/prebuilt/kernel` sin tocar el respaldo ni ensuciar Git.

### Paso 4: Configurar `ccache` y lanzar la primera compilación

Dentro del contenedor (respetando los límites de 22 GB RAM: `JACK_SERVER_VM_ARGUMENTS` ya está en `-Xmx6g` y `BUILD_JOBS=10`):

```bash
ccache -M 50G
source build/envsetup.sh
lunch lineage_e36_ml-userdebug

# Primera prueba rápida: verificar que boot.img compila y empaca con los offsets exactos
make -j"${BUILD_JOBS}" bootimage

# Compilación completa del paquete LineageOS 14.1
make -j"${BUILD_JOBS}" bacon
```

### Paso 5: Verificación previa antes de tocar el teléfono

1. Inspeccionar la cabecera del nuevo `out/target/product/e36_ml/boot.img` y confirmar que `pagesize=2048`, `kernel_addr=0x40080000`, `ramdisk_addr=0x45000000`, `tags_addr=0x44000000` y tamaño ≤ 24 MiB (`25165824` bytes).
2. No flashear directamente `boot` sin antes probar arranque temporal o tener listo el TWRP temporal en RAM (`fastboot boot twrp-3.2.1-0-e36_ml_unofficial.img` desde Bootloader Mode) y el respaldo verificado de 24 particiones para restauración inmediata.

---

## 5. Resultados reales de la Fase 2 (compilación completada)

### 5.1 Artefactos compilados (fuera del repo Git, en `~/android/lineage-14.1/out/target/product/e36_ml/`)

| Artefacto | Tamaño real | Límite partición | SHA-256 |
| --- | --- | --- | --- |
| `boot.img` | **9,533,440 bytes (9.1 MiB)** | 25,165,824 bytes (24 MiB, 37.88%) | `71945830fe115191cb3f8c4fc26d0e40d47ae335d1a2adc12013187ee09759fa` |
| `system.img` | **1,011,963,008 bytes (966 MiB sparse)** | 3,229,614,080 bytes (~3.01 GiB) | `fbb40d76d8ffdbcf41080add771d93bda6874e16eaa644a65b2b1babe114f941` |
| `recovery.img` | **13,950,976 bytes (14 MiB)** | 25,165,824 bytes (24 MiB) | — |
| `lineage-14.1-20261215-UNOFFICIAL-e36_ml.zip` | **462,363,037 bytes (441 MiB)** | ZIP flasheable TWRP/OTA | `bcc88e36a839f8c84fb8671c01dadfc6dd3de78da4728822811b6e9c711b02d5` |

- **Cabecera `boot.img` verificada:** `ANDROID!`, `pagesize=2048`, `kernel_addr=0x40080000`, `ramdisk_addr=0x45000000`, `second_addr=0x40f00000`, `tags_addr=0x44000000`, `name='boot:0'`, `cmdline='bootopt=64S3,32N2,64N2 androidboot.selinux=permissive buildvariant=userdebug'`.
- **Shims multilib (32 y 64 bits) verificados con `readelf --dyn-syms`:**
  - `system/lib/libshim_{xlog,audio,ui}.so` (32 bits) y `system/lib64/libshim_{xlog,audio,ui}.so` (64 bits).
  - `libshim_xlog.so` exporta `__xlog_buf_printf` y `__htclog_init_mask` en ambas arquitecturas.
  - `libshim_audio.so` exporta los 8 métodos `android::AudioSystem` de VoiceUnlock en ambas arquitecturas.
- **Uso de disco medido:** `~/android/lineage-14.1` = **100 GiB**, `~/android/ccache-e36_ml` = **2.7 GiB** (**323 GiB libres** en `/`).

### 5.2 Correcciones aplicadas durante la Fase 2 (versionadas en esta rama)

1. **`docker/Dockerfile`**:
   - Se añadió `git-lfs` para el checkout real de `external/chromium-webview/prebuilt/{arm,arm64}/webview.apk` (en `cm-14.1` están alojados vía Git LFS).
   - Se removió `TLSv1, TLSv1.1,` de `jdk.tls.disabledAlgorithms` en `/etc/java-8-openjdk/security/java.security` (OpenJDK 8u362 deshabilita TLSv1/1.1 por defecto, lo que impedía la conexión SSL del servidor Jack de Android 7.1.2).
2. **`docker/build-env.sh`**:
   - Se corrigió `shift` en `run_container()` para el subcomando `exec`.
   - Se pre-crea `${LOS_ROOT}/device/htc/e36_ml` como usuario antes del bind-mount de Docker (evita que Docker cree `device/` como `root:root`).
   - Se exporta `-e "USER=$(id -un)"` (requerido por el script `jack`).
3. **`device/htc/e36_ml/extract-files.sh`**:
   - Se eliminó carácter no-ASCII en el `print()` de Python para compatibilidad con `LC_ALL=C`.
4. **`device/htc/e36_ml/proprietary-files.txt`**:
   - Se retiraron 10 archivos que pertenecen a AOSP/LineageOS 14.1 (`libcamera_client.so`, `libcamera_metadata.so`, `libcameraservice.so` 32/64 bits, `etc/audio_effects.conf`, `etc/bluetooth/bt_{did,stack}.conf`, `lib64/hw/nfc_nci.pn54x.default.so`), quedando **328 blobs propietarios puros** sin sobreescribir targets de compilación.
5. **`device/htc/e36_ml/Android.mk`, `BoardConfig.mk`, `device.mk`**:
   - Se añadió la regla `$(TARGET_OUT_INTERMEDIATES)/KERNEL_OBJ/usr` en `Android.mk` para satisfacer dependencias de `libtinyalsa` usando cabeceras UAPI estándar con kernel precompilado.
   - Se retiró `BOARD_WLAN_DEVICE := MediaTek` y `BOARD_{WPA_SUPPLICANT,HOSTAPD}_PRIVATE_LIB := lib_driver_cmd_mt66xx` en `BoardConfig.mk` porque `cm-14.1` no incluye `libwifi-hal-mt66xx` ni `lib_driver_cmd_mt66xx` por defecto (se enlaza `libwifi-hal` estándar con `NL80211` y `/dev/wmtWifi`).
   - Se eliminó la copia duplicada de `egl.cfg` en `device.mk` (ya instalada vía `BOARD_EGL_CFG`).

### 5.3 Preparación para Fase 3 (primera prueba controlada en hardware)

El paquete `lineage-14.1-20261215-UNOFFICIAL-e36_ml.zip` está listo para la primera prueba controlada **cuando el dueño lo autorice**, manteniendo el protocolo seguro:
1. Arrancar TWRP temporal en RAM desde Bootloader Mode (`fastboot boot twrp-3.2.1-0-e36_ml_unofficial.img`) sin sobrescribir la partición `recovery`.
2. Hacer Wipe de `/data` y `/cache` (sin tocar `nvram`/`persist`/`proinfo`/`protect1`/`protect2`).
3. Instalar `lineage-14.1-20261215-UNOFFICIAL-e36_ml.zip` vía `adb sideload` o memoria interna y capturar `adb logcat` + `dmesg` del primer arranque (en `permissive`, `userdebug` con ADB habilitado).
4. En caso de bootloop o fallo, restaurar inmediatamente `boot.img` y `system.img` desde el respaldo verificado de 24 particiones.


---

## 6. Fase 3: instalación de prueba en el teléfono

### 6.1 Ruta de regreso a Android 6, escrita antes de flashear

**Qué hay en el disco (fuera del repo):** `~/Documents/Projects/HTC_One_A9s_Android_7/respaldo-telcel-1.01.600.1/`
- Las 24 particiones de la Fase 1 pasan `sha256sum -c SHA256SUMS`.
- Antes de borrar se añadieron, en solo lectura desde TWRP en RAM: `userdata.img` (25 GiB, cifrado de stock), `metadata.img` (llave de cifrado de `/data`), `cache.img`, `frp.img`, `keystore.img` y `oemkeystore.img`. Su SHA-256 se calculó **en el teléfono** y en la PC, y quedó en `SHA256SUMS-fase3`.
- TWRP usado: `~/Documents/Projects/HTC_One_A9s_Android_7/recovery/twrp-3.2.1-0-e36_ml_unofficial.img`, SHA-256 `956de859f5caa06cc535ff400e92508a4d567959d653b29cd8df55553356a251`.

**Qué se escribe en la Fase 3:** solo `boot` y `system`, mediante el ZIP. `userdata` y `cache` se formatean con `mke2fs` desde TWRP. **No** se usa *Format Data* de TWRP, porque también borra la llave en `metadata`. `recovery` se queda con el de stock. El resto de las particiones no se tocan.

**Pasos para regresar a Android 6.** Ya están probados el arranque de TWRP en RAM, la lectura con `dd` y la escritura con `adb exec-in … dd of=`:
- `cache` se formateó con `make_ext4fs` (SHA-256 `dd8d2a95…`);
- luego se restauró desde `cache.img`;
- el SHA-256 en el teléfono volvió a `21a5f0cc…`, idéntico al respaldo.

Antes de instalar, `boot` y `system` en el teléfono coincidían con el respaldo (`8c6d3de4…` y `1dcf8289…`).
1. Llevar el teléfono a **Bootloader Mode**:
   - si ADB responde, con `adb reboot bootloader`;
   - si no, a mano: mantener Encendido + Volumen abajo hasta *Download Mode* y luego `fastboot reboot-bootloader`.
2. Arrancar TWRP en RAM: `fastboot boot twrp-3.2.1-0-e36_ml_unofficial.img`.
3. Escribir las imágenes de stock con `dd` por ADB (`D=/dev/block/platform/mtk-msdc.0/11230000.msdc0/by-name`):
   ```bash
   for p in boot system userdata cache; do
     adb shell "umount /$p /data /sdcard 2>/dev/null"
     adb exec-in "dd of=$D/$p bs=1048576" < respaldo-telcel-1.01.600.1/$p.img   # adb >= 1.0.36 (shell v2)
     adb shell "sha256sum $D/$p"   # debe coincidir con SHA256SUMS / SHA256SUMS-fase3
   done
   ```
   - Para devolver `/data` a como estaba se necesita también `metadata.img`, pero solo si su SHA-256 en el teléfono ya no coincide (en esta fase no se escribe).
   - Plan B si falla la escritura de `userdata`: formatear `userdata` con `mke2fs -t ext4`. Android 6 lo vuelve a cifrar en el primer arranque, igual que después del desbloqueo; solo se pierden las apps de Telcel/Gameloft que ya venían.
4. `adb reboot`: Android 6 stock (`1.01.600.1`) arranca con `verifiedbootstate=orange`.

### 6.2 Resultados reales de la Fase 3

**Intento 1** (`lineage-14.1-20261215`): bucle de arranque. La sepolicy v30 de Nougat no carga en el kernel stock 3.18.22 (logs en `~/android/fase3-logs/intento1-captura2/`).

**Intento 2** (instalado con format de `userdata`/`cache`): `POLICYVERS := 29` + parche de xperms (`patches/system_sepolicy/0001`), `LINKER_FORCED_SHIM_LIBS` (cm-14.1 ignora `TARGET_LD_SHIM_LIBS`), `libion`, 82 blobs que faltaban, `libshim_icu`, `libshim_ifc`, fstab sin `encryptable=metadata`, sin keystore HW y servicio `charger`. Arrancaba hasta zygote, que abortaba. Se terminó de arreglar en caliente (`adb root` + `adb remount`, sin reflashear):

| Síntoma | Causa | Arreglo (ya en el device tree) |
|---|---|---|
| zygote64 aborta: `Not whitelisted : /proc/ged` | la precarga de GL abre `/proc/ged` (libGLES_mali) | `ro.zygote.disable_gl_preload=1` (`device.mk`) |
| procesos de 32 bits: `cannot locate symbol "__pthread_gettid"` (libvcodecdrv, libMtkOmxVdecEx, libmtkjpeg) | N exporta el símbolo como `LIBC_PRIVATE` y el blob pide `@LIBC` | `shims/libshim_pthread.c`, compilado dentro de `libshim_xlog` (ya forzado sobre `liblog.so`) |
| system_server se queda en `phase 100`; `hwcomposer: Failed to open display device: Permission denied` | `/dev/mtk_disp_mgr`, `/dev/sw_sync`, etc. quedaban `root:root 0600`: faltaban los chmod/chown de stock | `rootdir/etc/init.e36_ml.perms.rc` → `/system/etc/init/` (418 líneas de permisos de `/dev`, `/sys` y `/proc` del init de stock) |
| audioserver se cae al grabar (`RecordThread::threadLoop`, salto a heap) | el HAL MTK de Android 6 deja `get_capture_position` con basura | `patches/frameworks_av/0001` + `TARGET_AUDIO_HAL_NO_CAPTURE_POSITION := true` |
| el asistente de configuración se relanzaba en cada HOME (parpadeo) | se saltó el asistente con `settings put`, pero su actividad HOME seguía activa | en el teléfono: `pm disable com.cyanogenmod.setupwizard/.SetupWizardActivity` (lo mismo que hace el asistente al terminar normalmente) |
| la tecla capacitiva HOME no hacía nada | el driver manda `KEY_HOME` (102) y `Generic.kl` lo mapea a `MOVE_HOME` | `configs/keylayout/himax-touchscreen-cap.kl` (+ `ACCDET.kl` y `himax-touchscreen.idc` de stock) |

Respaldo del intento 2 funcional (antes del intento 3): `~/android/fase3-logs/intento2-funcional/{boot,system}.img`, SHA-256 `d6c4d1c5…` y `623c9aea…`, iguales a los calculados en el teléfono.

**Intento 3** (`lineage-14.1-20261216-UNOFFICIAL-e36_ml.zip`, SHA-256 `1ad0033d…`): compilado con todo lo anterior y con el shim de cámara (`GraphicBuffer(w,h,fmt,usage)` de M en `libshim_ui`, forzado sobre libcam_utils, libcam.client, libcam.camnode, libmtk_mmutils y libMtkOmxVenc). Se instaló solo `boot` y `system` con TWRP en RAM (`twrp install`), **sin formatear data**. Arranca (`sys.boot_completed=1`) y conserva los datos y la red Wi-Fi.

Verificado por ADB en el intento 3:
- **Pantalla:** escritorio Trebuchet estable (8 capturas seguidas sin alternar), hwcomposer y vsync OK.
- **Touch y teclas:** `himax-touchscreen` como `touchScreen` 720x1280. HOME, BACK y APP_SWITCH probados inyectando eventos en `/dev/input/event10`.
- **ADB:** `adb root` y `remount` funcionan (userdebug).
- **Wi-Fi:** escanea 2.4 y 5 GHz; conectado a la red del dueño (WPA2-PSK, 5 GHz, RSSI −45, 135 Mbps). Obtiene IP por DHCP, ping 0 % de pérdida y HTTP 204/200. La descarga fue lenta (~13 KB/s), sin comparar en la misma red. Se reconecta solo al reiniciar.
- **Audio:** prueba con `app_process` (AudioTrack + AudioRecord, `tools/fase3-audiotest/`): un tono de 1 kHz por la bocina (salida SPEAKER) se capta en el micrófono con RMS ≈ 17 000–20 000; en silencio, RMS ≈ 85. Goertzel 1 kHz ≈ 10 600 contra < 3 en 700/1300 Hz.
- **Sensores:** 7 sensores (BMA253, CM36282 proximidad/luz, AKM09916 brújula + virtuales); el acelerómetro da ≈ 9.7 m/s² en Z.
- **No funciona:**
  - **datos móviles y llamadas:** `ril-daemon` (rild de AOSP) se reinicia en bucle con `RIL_Init not defined or exported in mtk-ril.so`. El de MediaTek (`ril-daemon-mtk`/`mtkrild`, que arranca `gsm0710muxd`) no llega a arrancar, y el framework usaría `RIL.java` de AOSP sin la clase RIL de MediaTek.
  - **cámara:** el HAL carga y enumera 2 cámaras (trasera y frontal), pero al abrirlas falla con `Camera3-Device: Could not open camera: No such device (-19)` (HAL3, versión de dispositivo 0x302). Ver "Cámara" más abajo.
  - **batería:** el kernel reporta nivel fijo en 50 % y `usb online=0`.
- **Riesgo encontrado y corregido:** el fstab de stock tenía `voldmanaged=sdcard0` sobre `11230000.msdc0` (la eMMC interna). El vold de AOSP N la mostraba como 16 avisos de "SD card corrupta" con opción de formatear (riesgo para preloader, nvram, etc.). Se quitó esa línea (`rootdir/fstab.mt6755`) y se escribió **solo `boot`** con el `boot.img` corregido (SHA-256 `7e5ef3f9…`, leído de vuelta igual antes de reiniciar; boot anterior respaldado en `intento3/boot-intento3-antes.img`, `907ff68d…`). Resultado: `sm list-disks` vacío, sin avisos, `/data` ext4 sin cifrar. La línea de la microSD (`11240000.msdc1`) sigue, pero no se probó porque el teléfono no tiene microSD.

**Cámara (diagnóstico de Neon, `~/android/fase3-logs/neon-camara.md`).** `cameraserver` abortaba con `stack corruption detected` en `ioctl+66`, llamado desde `ImgSensorDrv::getResolution`. El driver del sensor del kernel stock atiende `KDIMGSENSORIOC_X_GETRESOLUTION` de procesos de 32 bits con `compat_alloc_user_space(8)` y escribe 16 bytes, que pisan el canario de pila del `ioctl()` de Nougat. Arreglo:
- `shims/libshim_ioctl.S`: `e36io()` reserva 64 bytes de colchón y llama a `__ioctl`.
- `extract-files.sh`: renombra el import `ioctl` → `e36io` en `lib/libcam.halsensor.so` (idempotente).
- `LINKER_FORCED_SHIM_LIBS`: `/system/lib/libcam.halsensor.so|libshim_ioctl.so`.

Se aplicó por `adb remount`: nuevo `linker` de 32 bits (reemplazado con `mv`, no en sitio), blob renombrado y shim. Los originales con SHA-256 están en `intento3/camara-originales/`. El contador del shim marcó 60 llamadas dentro de `cameraserver`, que ya no se cae y lista 2 cámaras. Pendiente: abrir la cámara (`-19` en el open del HAL3 de MTK). Logs del intento de abrirla en `intento3/camara-open/`. Pista: en N el HAL corre en `cameraserver` (uid 1047, grupos audio, input, camera y drmrpc), no en mediaserver (uid media), y no puede abrir `/dev/MTK_SMI` (media:media 0660) ni `/dev/CAM_CAL_DRV` (0600).

Logs: `~/android/fase3-logs/intento2/` (arranque OK, Wi-Fi, audio, capturas) e `~/android/fase3-logs/intento3/` (logcat, dmesg, crash, tombstones, `twrp-install.log`, `boot-fstabfix.img`). Builds: `build-intento3.log`, `build-intento3b.log` y `build-intento3-bootfix.log`.

---

## 7. Fase 4: GitHub y batería

**GitHub:** `main` hizo fast-forward a los commits de Fase 3 (`46fc031`, `aff15a6`, `3704eb6`) y se subió a `origin`. Antes se revisó el diff completo: sin binarios, IMEI, serial ni claves.

**Batería.** Diagnóstico de Claude revisado por Neon; logs en `~/android/fase4-logs/bateria/` (`hipotesis-claude.md`, `neon-bateria.md`).

| Síntoma | Causa | Arreglo |
|---|---|---|
| `fuelgauged` en `restarting` cada 5 s (sale con estado 0, sin tombstone); `capacity=50` fijo; `status=Not charging`; `usb/online=0` | fuelgauged hace `dlopen("/system/lib/libfgauge.so")`, y ese blob de stock faltaba en `proprietary-files.txt` (dmesg: `MTK_FG: Can't load library`). Sin él, el gauge no se inicializa (`UI_SOC -100`) y `htc_battery` deja `batt_state=0` y `charging_source=NONE` | `lib/libfgauge.so` agregado a `proprietary-files.txt` (no necesita shim) |
| `dumpsys battery` marcaba `voltage: 4` | healthd usa `batt_vol`, que ya está en mV, y `BatteryMonitor` lo divide entre 1000 | `libhealthd/` (`libhealthd.mt6755` = `libhealthd.cm` de LineageOS + voltaje en mV), `WITH_CM_CHARGER := false` y `BOARD_HAL_STATIC_LIBRARIES := libhealthd.mt6755` |

Resultado verificado (libfgauge por `adb remount`; healthd en un `boot.img` nuevo, escrito solo en `boot` y leído de vuelta, SHA-256 `094bf29e…`; el boot anterior es `7e5ef3f9…`, respaldado en `~/android/fase4-logs/flash/`):
- `fuelgauged` estable;
- dmesg: `[BATT] Probe process done`, `init_flag = 1`, `UI_SOC 90`;
- `batt_state=1`, `status=Charging`, `usb/online=1`, `charging_source=USB`;
- `dumpsys battery`: `USB powered: true`, `status: 2`, nivel real (91 → 92 → …), `voltage: 4384`, `temperature: 270`.

Muestreo de carga cada 60 s (`bateria/monitor-carga.txt`):
- `capacity` subió de 92 a 94 % en 14 min por USB de PC (500 mA), siempre igual a `dumpsys battery`;
- `status=Charging` y `usb/online=1` todo el tiempo;
- `htc_eoc_ever_reached=1`, y el kernel alterna `Charging_state` 0x1001 y 0x1004 a ~4.40 V con corriente casi cero: el corte y la recarga por software de HTC funcionan.

Falta ver una carga completa hasta 100 % (`Full`) y el modo cargador con el teléfono apagado.

Nota de Neon (bq24296): `VREG = 4.400 V` correcto, pero `EN_TERM = 0`: el corte de fin de carga lo hace el software de HTC (`htc_battery`), que ahora sí corre porque el gauge está inicializado.

**Cámara (sin resolver).** Se dejaron bien los permisos (recomendación de Neon):
- `chmod 0660` en `/dev/CAM_CAL_DRV*`, `FM50AF` y `BU6429AF` (`init.mt6755.rc`);
- grupo `media` en `cameraserver.rc` (`patches/frameworks_av/0002`), para `/dev/MTK_SMI` y `/dev/mtk_disp` (media:media 0660).

El `open` sigue devolviendo `-19` tanto con HAL3 (0x302) como forzando HAL1 (`debug.camera.force_device=1`, 0x100), incluso con los nodos en 0666 como prueba. El fallo está más abajo (encendido o sondeo del sensor), no en DAC. Logs en `~/android/fase4-logs/camara/`.

**Otro blob faltante detectado:** `thermal_src` no puede cargar `/system/lib/libthermalalgo.so` y el daemon térmico se reinicia en bucle. Resuelto en la Fase 5 (sección 8).


---

## 8. Fase 5: temperatura, RIL, cámara y botones

### 8.1 Temperatura

Logs: `~/android/fase5-logs/thermal/`.

| Síntoma | Causa | Arreglo |
|---|---|---|
| `thermalloadalgod` (tag `thermal_src`) se reinicia cada 5 s: `dlopen failed: library "/system/lib/libthermalalgo.so" not found` | el blob faltaba en `proprietary-files.txt` | `lib/libthermalalgo.so` |
| `thermal_manager` (oneshot) termina sin cargar la política: el kernel deja `tzbattery`, `tzbts` y `tzpmic` sin enfriamiento (`cooldev*=` vacío, `time_ms=0`), y `tzcpu` solo trae los valores por defecto | faltaban `lib/libmtcloader.so` (lo abre con `dlopen`) y los 7 archivos de `/system/etc/.tp/` (`thermal.conf` y las políticas). Además, `/data/.tp` no existía. Este problema no aparece en dmesg; se encontró con `strings` y `/proc/driver/thermal/` | `lib/libmtcloader.so` y `etc/.tp/*`. `rootdir/etc/init.e36_ml.thermal.rc` (en `/system/etc/init`) crea `/data/.tp` en `post-fs-data` |
| no corría el monitor térmico de HTC | `bin/thermal-monitor` y su servicio (`init.power.mt6755.rc` de stock) faltaban | `bin/thermal-monitor` y el servicio en `init.e36_ml.thermal.rc` |

Revisado con `readelf`: todos los símbolos se resuelven contra las bibliotecas de N del teléfono. `__aeabi_mem*@LIBC_PRIVATE` existe en la libc de N. `__htclog_init_mask` de `thermal-monitor` lo da `libshim_xlog`. Los 10 archivos son de stock y se instalaron por `adb remount`; no se reemplazó ninguno, porque no existían. El SHA-256 de cada uno en el teléfono es igual al de stock (`instalado.sha256`).

Verificado después de reiniciar:
- `thermalloadalgod`, `thermal`, `thermald` y `thermal-monitor` corren y no cambian de pid;
- `thermal_manager`: `mtcloader open pass`, `default thermal policy`;
- `tzbattery` con `abcct` y `time_ms=1000`;
- `tzcpu` con `cpu_adaptive_0` a 66 °C;
- `tzbts` con `mtk-cl-shutdown00`, `mtk-cl-cam00` y `mtk-cl-adp-fps`.

Comparación en `proc-thermal-antes.txt` y `proc-thermal-despues.txt`. Queda pendiente el `htc_thermal` de stock (`thermal_manager.sh`): solo se activa cuando una app de HTC fija `htc.thermal_table`, y en LineageOS no hay ninguna que lo haga.

### 8.2 Cámara

Diagnóstico de Neon: `~/android/fase4-logs/camara/neon-camara2.md`. Aplicación y logs: `~/android/fase5-logs/camara/` (`claude-camara-fase5.md`).

| Síntoma | Causa | Arreglo |
|---|---|---|
| `open` → `-19` (`-ENODEV`) en HAL1 y HAL3, sin errores en logcat | `CamDeviceManagerBase::getPlatform()` hace `dlopen("libcam_platform.so")`, y falla porque faltan 17 símbolos de `android::CameraParameters_EXT` (extensión de HTC en la `libcamera_client.so` de M). Los importan `libcam.device1`, `libcam.paramsmgr`, `libcam.client` y `libcam.camadapter`, y `libcam_platform` enlaza `device1` y `device3` con `BIND_NOW` | `shims/libshim_camera.cpp` (32 bits) forzado sobre `/system/lib/libcamera_client.so` (requiere un `linker` de 32 bits nuevo) |
| los HALs de HTC/MTK no registran ni errores | `__htclog_init_mask` devolvía 0. Su firma real (desensamblada de la `liblog.so` de stock) es `(tag, index, unsigned char *cache)` | `libshim_xlog.c`: guarda y devuelve `0x18` (error + warning) |
| Camera2 aborta: `Could not find supported video qualities` | stock no trae `media_profiles.xml`, y el perfil por defecto de N no cubre la cámara 1. `CamcorderProfile` se precarga en zygote: hay que reiniciar | `configs/media_profiles.xml`: 1080p, 720p y 480p en H.264/AAC para las 2 cámaras, según `availableStreamConfigurations` |
| `cameraserver` SIGSEGV en `libcamalgo TsfCore::Shading_TSF_int_gain` (`LscMgr2`), precedido de `calLscConfig u1XNum(0)` y `NVRAM ... Permission denied` | el HAL corre en `cameraserver` (uid 1047, sin grupo `system`) y no puede leer su calibración de `/nvdata/APCFG/APRDCL` (`root:system 0660`). En M corría en `mediaserver` con grupo `system` | `init.e36_ml.perms.rc` (`post-fs-data`): `chown root camera` solo en `CAMERA_3A`, `CAMERA_DEFECT`, `CAMERA_VERSION` y `HTC_CAMERA_MFG1`. No se cambian directorios ni el contenido |

Revisado con `readelf` (script de cierre en el scratchpad; resultado en `cierre-con-shim*.txt`): `camera.mt6755.so`, `libcam_platform.so` y `mmsdk.mt6755.so`, más las bibliotecas que abren con `dlopen`, suman 148 bibliotecas. No falta ninguna biblioteca ni ningún símbolo. Sin el shim salen exactamente los 17 de Neon.

Instalado por `adb remount`, con respaldo y SHA-256 de lo reemplazado (`originales/`): `linker` (32 bits), `libshim_xlog` (32 y 64), `init.e36_ml.perms.rc`, y además `libshim_camera.so` y `media_profiles.xml` nuevos. `linker64` se dejó igual, porque la regla nueva es solo de 32 bits.

Antes de cambiar permisos en `/nvdata` se sacó un `dd` de solo lectura de `nvdata` y `nvram` (`nvdata-antes/`); `nvram` es idéntica al stock. También se guardó el SHA-256 de los 1123 archivos de `/nvdata`. Después de las pruebas, ningún contenido cambió.

Al reiniciar, el módem reescribe solo `md/NVRAM/NVD_DATA/{MT80A103,MT80B103,UM04_020,UM05_019}` (`radio:radio`). Después del último arranque quedaron iguales al respaldo de stock.

Verificado después de reiniciar, con la app Camera2:
- vista previa y foto con la trasera (3008x4000) y la frontal (2560x1920);
- `cameraserver` no se cae.

Falta probar video, flash y enfoque con una escena real.

### 8.3 RIL y datos móviles

Logs: `~/android/fase5-logs/ril/`.

- **NVRAM del módem:** el módem (por `ccci_fsd`, como `radio:radio`) reescribe `/nvdata/md/NVRAM/NVD_DATA` en cada arranque. En las pruebas cambiaron `MT80A103`, `MT80B103`, `UM04_020` y `UM05_019`, y después del último arranque quedaron iguales al respaldo de stock del 15/12. Es comportamiento normal del módem, igual que en stock; no se restauran.

**Por qué no arrancaba `mtkrild`:** faltaba `mkdir /dev/radio 0770 radio radio` (stock: `init.mt6755.rc:277`). `gsm0710muxd` abre `/dev/ttyC0`, negocia CMUX y publica los canales del módem como enlaces en `/dev/radio`. Sin ese directorio no termina, y nunca hace `ctl.start ril-daemon-mtk`. Mientras tanto, el `ril-daemon` de AOSP se reinicia cada 5 s con `RIL_Init not defined or exported in mtk-ril.so`.

**Prueba en caliente:** se creó `/dev/radio` y se reinició `gsm0710muxd`. Como el módem ya estaba en CMUX, `muxreport` lo reinició (`case=1`); luego muxd creó los enlaces y arrancó `mtkrild`, y el `ril-daemon` de AOSP quedó `stopped`. Resultados:
- `dumpsys` y `service call iphonesubinfo 1` dan un IMEI válido (Luhn), que no se guarda;
- `gsm.version.baseband=1.1634V1P20T13.3100.610121_EH`, `ril-impl=mtk gemini ril 1.0`;
- `gsm.sim.state=ABSENT` (sin chip);
- RILJ recibe OPERATOR `334020`, registro de voz 10 (`EmergOnly=true`) y señal GSM.

El `RIL.java` de AOSP no reconoce algunos unsol de MTK (p. ej. 3001); falta la clase RIL de MediaTek, pero no hace falta para la meta mínima.

**Arreglo:** `rootdir/init.mt6755.rc` (`post-fs-data`). Solo se escribió `boot`:
- imagen `14379346…`, igual al leerla de vuelta;
- el kernel es idéntico, y el ramdisk solo agrega esa línea y la fecha de compilación;
- el boot anterior es `ab70ab7f…` (partición completa), en `~/android/fase5-logs/flash/`.

**Nota:** `mtkrild` abre `para` (`mmcblk0p22`, el entorno `lk_env` de MTK) para leer `KL_ENV`, igual que en stock.

**Decisión del dueño:** no necesita módem, llamadas ni datos. El RIL se deja así: no hace daño y quita el bucle del `ril-daemon` de AOSP.

### 8.4 Detalle conocido: ID USB en modo "solo carga + depuración"

N 7.1 quita `mtp` de `persist.sys.usb.config` en cada arranque, así que el teléfono arranca con `sys.usb.config=adb`. En ese modo, la PC lo ve como `18d1:4ee7` (Google) y no como HTC, aunque `/sys/class/android_usb/android0/idVendor` diga `0bb4` e `idProduct` `0c81`. Hay dos handlers para `adb`: el de `init.usb.rc` de AOSP (`18d1:4EE7`) y el de `init.mt6755.usb.rc` (`0BB4:0C81`). Además, el gadget de MTK parece aplicar el VID solo en cierto momento del `enable`.

Con MTP (`mtp,adb`) sale como `0bb4:0f90`. adb funciona en los dos casos si la PC tiene regla de udev para `18d1`. Se decidió no seguir con esto.

**Cuidado:** no escribir `0` en `/sys/class/android_usb/android0/enable` desde una sesión de adb por USB. Corta la sesión antes de volver a habilitar el USB, y deja el teléfono sin USB hasta reiniciar.

### 8.5 Botones: inicio, atrás y recientes

**Qué es cada botón.** El botón de en medio es el **sensor de huella FPC** (`/sys/devices/fp_interrupt/id_pin` = 0), no una tecla del himax. El chip `himax-touchscreen-cap` (0-004b) solo tiene 2 canales (RX=2, TX=1). En stock, su `.kl` tiene solo `BACK` y `APP_SWITCH`: son las teclas capacitivas de los lados.

**Cómo funciona el inicio en stock.** El kernel no genera la tecla por sí solo:

1. `fingerprintd` carga `fingerprint.fpc.so`, que elige `init.htc.fp.sh` según `id_pin`.
2. El HAL le pide al TEE Trustonic que espere el dedo: `mcDriverDaemon` (servicio `mobicore` de `init.trustonic.rc`) con el trustlet `0401…tlbin` de `/system/app/mcRegistry`.
3. `htcReportFingerprintKey` (en `lib_fpc_tac_shared.so`) escribe un `EV_KEY 143` en el nodo evdev de `fp_irq`.
4. `fp_irq.kl` de stock lo mapea a `FINGERPRINT`, una tecla propia del framework de HTC.

En nuestro build no corren `mobicore` ni `fingerprintd`, y falta `mcRegistry`. Por eso una captura con `getevent` mientras el dueño presionaba el botón no mostró ningún evento de `fp_irq`, y `fp_interrupt` sigue en 0 en `/proc/interrupts`.

**Aplicado (fase B):**
- `etc/firmware/cs_HMX.img`, el firmware de las teclas capacitivas. Faltaba, y el driver lo pide al arrancar. Su cabecera, `CS_HIMAX8527E_1C,04,06`, es igual a lo que ya tiene el chip, así que el driver registra `[FW] Update Bypass` y no lo reprograma.
- `configs/keylayout/fp_irq.kl` con `key 143 HOME`, listo para cuando la huella mande la tecla.
- `qemu.hw.mainkeys=0` en `system.prop`: barra de navegación en pantalla. Se probó con `input tap` (2026-12-16): inicio y atrás regresan al launcher, y recientes abre `RecentsActivity`.

Instalado por remount con sha256. El original de `build.prop` está en `~/android/fase5-logs/boton/originales/`.

**Actualización (Fase 6):** la fase A quedó hecha (sección 9.2): el botón de en medio ya es inicio, `config_deviceHardwareKeys` es 83 y se quitó la barra en pantalla (`qemu.hw.mainkeys=0`), como en stock.

**Pendiente original (fase A):** levantar el TEE (`mcDriverDaemon` y `mcRegistry`), `fingerprintd` y el HAL fpc. `mcDriverDaemon` usa `/persist/tee`. Antes de tocarlo hay un dd de solo lectura de `persist` (sha256 `b4908a7d…`) y una lista de `/persist` con sha256 en `~/android/fase5-logs/tee/persist-antes/`. Al comparar, solo puede cambiar `/persist/tee`.

Logs: `~/android/fase5-logs/boton/`.

---

## 9. Fase 6: arreglos de la auditoría, TEE y huella

Auditoría en solo lectura (4 subagentes): `~/android/fase5-logs/auditoria/RESUMEN.md`. Logs de esta fase: `~/android/fase6-logs/` (`parte1/`, `codecs/`, `tee/`, `final/`).

### 9.1 Lote de bajo riesgo (Parte 1)

| Punto | Cambio | Verificado |
|---|---|---|
| GPS | `mkdir` de stock (`/data/gps_mnl`, `/data/misc/gps`, `/data/mpe_mnl`, `/data/agps_supl`); mnld con grupos `system radio` (se conserva `nvram`) | `init.svc.mnld=running`, sin `bind failed`. Falta probar fix en exteriores |
| ged_srv | `disabled` + `on property:sys.boot_completed=1` | Corre, sin tombstones nuevos |
| Overlay (`overlay/`) | Brillo automático con niveles/valores LCD de stock; mínimo y dim 30, default 142; `config_virtualKeyQuietTimeMillis=250`; `config_wifi_dual_band_support=true` (`iw list` muestra Band 2 con 5 GHz); `config_deviceHardwareKeys=83` | IDs de `framework-res` iguales al anterior; `mUseSoftwareAutoBrightnessConfig=true` |
| Brújula | Servicio `akmd` de stock y `/data/misc/akmd` (chip AKM09916) | 20 lecturas del magnetómetro con una prueba temporal (no versionada) |
| LED | `chown`/`chmod` de stock del LED verde/ámbar (`on boot`) | `amber/brightness` acepta 255/0; ahora `system:system 0660` |
| Props | `ro.mtk_pq_support=2`, `ro.mtk_pq_color_mode=1`, `ro.mtk_deinterlace_support=1`; se quitó de `device.mk` el bloque repetido de `system.prop` (mismos valores; además el bloque generaba una línea rota `rild.libargs=-d` / `/dev/ttyC0`) | `build.prop` con los mismos valores efectivos |
| `/dev/mtk_disp` | **Sin cambio.** En stock la línea `chmod 0444` de `init.mt6755.rc` la pisa después `init.project.rc` (`0660 media media`), porque init procesa los `import` al final del archivo. Eso es lo que ya teníamos | `crw-rw---- media media` |
| Archivos sueltos | `AK8789_HALL_SENSOR.kl` (sus etiquetas `HALL_N_POLE`/`HALL_S_POLE` son de HTC y no existen en N: quedan comentadas para que el parser no rechace el archivo) y `android.software.midi.xml` | `pm list features` muestra midi |
| NFC | Ya no se anuncian `android.hardware.nfc` ni `.hce`. **Opcional para después:** activarlo bien requiere el HAL `nfc_nci.pn54x`, la app NfcNci y `/data/nfc_socket 0771 nfc radio` | `pm list features` sin nfc |
| Radio FM | No se tocó (fuera de alcance) | — |

### 9.2 TEE Trustonic y huella: botón de en medio = inicio (Parte 2)

- **Piezas:**
  - `rootdir/init.trustonic.rc`, de stock sin `restorecon /persist` ni `chown`/`chmod` de `/persist`.
  - `rootdir/init.mt6755.fp.rc`, de stock con `exec --` y el servicio `fingerprintd`.
  - `init.htc.fp.sh` de stock, que pone `ro.hardware.fingerprint=fpc` según `id_pin`.
  - `fingerprintd` de AOSP en `PRODUCT_PACKAGES`.
  - En `proprietary-files.txt`: `app/mcRegistry/*` (58 archivos), `libMcRegistry` (32 y 64 bits) y `libTBaseProvisioning`.
- **HAL 2.0 con `fingerprintd` de N:** LineageOS ya acepta el HAL 2.0 (solo registra `Wrong fp version. Expected 513, got 512`). Entre 2.0 y 2.1 solo cambió `enumerate()`, y en N 7.1 nadie la llama (`EnumerateClient` no se usa).
- **Cómo funciona:**
  1. Mientras el HAL fpc está inactivo, su tarea por defecto espera el dedo a través del TEE (`htc_tee_wait_finger_down`).
  2. Luego `htcReportFingerprintKey` escribe `EV_KEY KEY_WAKEUP` (143) en `/dev/input/event1` (`fp_irq`).
  3. `fp_irq.kl` lo convierte en `HOME`.
  4. No hace falta registrar ninguna huella.
- **Verificado:**
  - `mobicore` y `fingerprintd` están `running`, sin `MOBICORE_OPEN err` en dmesg.
  - Durante la prueba del dueño, getevent en el teléfono (`tee/getevent-telefono.txt`) registró 6 toques como `KEY_WAKEUP` en event1, más `KEY_APPSELECT` y `KEY_BACK` en event10.
  - El dueño confirmó que el botón va a inicio y que atrás y recientes funcionan.
  - Sin barra en pantalla, la simulación con `sendevent` en event1 y event10 lleva a inicio, atrás y recientes.
- **`/persist`:** dd de solo lectura previo en `~/android/fase5-logs/tee/persist-antes/`. Listas con sha256 y `ls -Z` antes y después: **sin ningún cambio**, ni siquiera en `/persist/tee`.
- **No se tocaron gatekeeper ni keystore:** gatekeeperd sigue por software, porque no hay `gatekeeper.*.so`.
- **Detalle conocido:** el PackageManager de N borra `/data/app/mcRegistry` en cada arranque (`Missing base APK`). A la tecla de inicio no le afecta. Si después se quiere registrar huellas o usar DRM del TEE, habrá que revisarlo.
- **Barra en pantalla:** se quitó `qemu.hw.mainkeys=0`, como en stock.
- **`config_deviceHardwareKeys`:** 83 = inicio 1 + atrás 2 + recientes 16 + volumen 64.

### 9.3 Códecs de hardware MTK

- **Blobs:** `libstagefrighthw.so` (32 y 64 bits) y los `dlopen` de `libvcodecdrv`/`libvcodec_oal`: `libh264enc_sa/sb.ca7`, `libHEVCdec_sa.ca7.android`, `liblic_divx`, `liblic_s263`, `libmp4enc_xa.ca7` y `libvp9dec_sa.ca7`. El cierre de símbolos está completo con los shims existentes (`libshim_xlog`, `libshim_ui`).
- **Primer intento (revertido):** media.codec se reiniciaba cada ~5 s. minijail bloqueaba `sched_getparam`, que llaman los hilos de `MtkOmxVenc`/`MtkOmxAudio`.
- **Arreglo de seccomp:** `seccomp/mediacodec-seccomp.policy` con `BOARD_SECCOMP_POLICY`. Se agrega a la política **arm**, porque media.codec es ELF32. Lleva:
  - `sched_getparam` (aprobado);
  - `fsync`, que apareció bloqueada al decodificar H.264 con `OMX.MTK.VIDEO.DECODER.AVC` (se anotó antes de agregarla).
  - `sched_getscheduler`, que apareció en la prueba del dueño (ver abajo).
- **Permisos:** en N los códecs corren en media.codec (uid `mediacodec`), no en mediaserver (uid `media`). Por eso `/dev/Vcodec`, `/dev/MTK_SMI` y `mem_bw_ctrl/concurrency_scenario` pasan a grupo `camera`; el dueño `media` se conserva.
- **Verificado después de reiniciar:**
  - Video H.264 720p con `OMX.MTK.VIDEO.DECODER.AVC` (113 cuadros) y MP3 con `OMX.MTK.AUDIO.DECODER.MP3`.
  - 0 `blocked syscall`, 0 caídas de media.codec.
- **Detalle conocido:** `media_codecs.xml` declara `OMX.dolby.ac3/ec3.decoder` sin lib (`InvalidComponentName` al arrancar). Es anterior a esta fase.
- **Video de la cámara 1080p (prueba del dueño):** se grabó bien, pero Galería decía "Can't play video".
  - **Causa:** al sacar la miniatura, el decodificador convierte el cuadro con MDP (`MtkOmxVdec::ConvertFrameToYV12` → `libdpframework` → `DpCommandRecorder::getPriority`). Eso llama `sched_getscheduler`, minijail la bloqueaba y mataba media.codec. Los 8 tombstones tenían la misma causa, incluido el de las 04:27 (miniatura de un ScreenRecord). La reproducción normal a superficie no pasa por ahí.
  - **Arreglo:** `sched_getscheduler: 1` en la política. No se bajó la prioridad de los decodificadores MTK.
  - **Verificado después de reiniciar:**
    - Galería borrada y abierta: miniatura del video 1080p sin caída. El video se reproduce con `OMX.MTK.VIDEO.DECODER.AVC` hasta EOS.
    - H.264 descargado (720p): se reproduce con el decodificador MTK.
    - Grabación nueva 1080p H.264 Baseline con `OMX.MTK.VIDEO.ENCODER.AVC`: se grabó y se reproduce.
    - 0 tombstones, 0 `blocked syscall`.

### 9.3.1 Video grabado que "se regresa" (cuadros viejos en la grabación)

- **Síntoma:** el video de la cámara se veía cortado y como si se agitara hacia atrás. Con `detectar-regresos.py` (cuadro casi igual al de 2 atrás y distinto del anterior): 13 de 85 cuadros en el video del dueño y 63 de 390 en una grabación por adb. screenrecord con el mismo encoder: 0.
- **Causa:**
  - La cámara es HAL3, así que `CameraSource` usa `VIDEO_BUFFER_MODE_BUFFER_QUEUE` y manda cada cuadro como `kMetadataBufferTypeANWBuffer`.
  - En N, ACodec (mediaserver) envuelve el búfer en un `GraphicBuffer` nuevo por cuadro y media.codec lo importa de nuevo. El `native_handle` cae en una dirección nueva que después se reutiliza.
  - `libMtkOmxVenc` (Android 6) cachea la MVA **por dirección de handle**: `OmxMVAManager::getMapIndexFromHndl` compara punteros (lo confirmó Codex desensamblando el blob). Cuando una dirección se reutilizaba, codificaba otro de los ~9 búferes de cámara, es decir, un cuadro viejo.
- **Arreglo:** parche `patches/frameworks_av/0003-stagefright-stable-camera-GraphicBuffer-handles-for-MTK-encoder.patch`.
  - ACodec manda el `GraphicBuffer` original de `CameraSource` (`static_cast`, como `GraphicBuffer::from` de O), con `mId` estable por búfer.
  - `OMXNodeInstance::updateGraphicBufferInMeta` guarda, por nodo y solo en el puerto de entrada, la primera importación de cada `mId` y la reutiliza.
  - Así el encoder ve siempre el mismo handle para el mismo búfer. No se expulsa nada mientras vive el nodo; hay un tope de 64 entradas y, pasado ese tope, se usa el búfer sin caché.
- **Verificado después de reiniciar**, con movimiento fuerte (patrón "life" de ffplay en la pantalla de la PC):
  - 1080p H.264: 327 cuadros, **0 regresos**, 30,00 fps y hueco máximo de 34 ms.
  - 8 handles, cada uno siempre con la misma PA.
  - El detector sí marca 19 de 20 repeticiones inyectadas en ese mismo tipo de video.
  - Galería: 0 cuadros tirados.
  - Foto, H.264 descargado y screenrecord siguen funcionando. 0 tombstones.
- **Alternativa no usada:** el blob tiene `OMX.MTK.index.param.video.SetVencScenario` (`0x7f000025`). Con el valor 4 libera la MVA por handle en cada cuadro (remapeo por cuadro). Quedó como plan B.

### 9.4 Para el dueño

- GPS en exteriores.
- ~~Grabar un video con la cámara (encoder MTK)~~: hecho (ver 9.3).
- Brillo automático: activarlo en Ajustes > Pantalla.
