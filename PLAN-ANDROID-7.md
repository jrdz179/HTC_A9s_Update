# Plan Técnico: Portabilidad de Android 7.1.2 (LineageOS 14.1) al HTC One A9s (Telcel)

> **Estado actual (Fase 2 completada):** Compilación completa de LineageOS 14.1 (`cm-14.1`, Android 7.1.2, `NJH47F`) exitosa para `lineage_e36_ml-userdebug`: `boot.img`, `system.img`, `recovery.img` y ZIP flasheable `lineage-14.1-20261215-UNOFFICIAL-e36_ml.zip` generados fuera del repo Git en `~/android/lineage-14.1/out/target/product/e36_ml/`. **No se ha flasheado ni modificado el teléfono.**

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

