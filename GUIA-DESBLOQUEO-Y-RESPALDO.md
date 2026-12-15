# Guía paso a paso: desbloqueo oficial y respaldo completo del HTC One A9s (Telcel)

Esta guía resume **exactamente lo que funcionó** en un **HTC One A9s de Telcel** (`htc_e36_ml_uhl`, `2PWD10000`, `HTC__332`, compilación `1.01.600.1`, Android 6.0), incluyendo los bloqueos reales que aparecieron y cómo se resolvieron.

> **Aviso:** Desbloquear el gestor de arranque **borra todos los datos del teléfono** y lo deja en Android 6 de fábrica. Haz respaldo de tus archivos personales antes de empezar.

---

## Requisitos

- PC con **ADB y Fastboot** (Android SDK Platform-Tools).
- Cable USB confiable.
- Cuenta gratuita en [HTCdev](https://www.htcdev.com/bootloader/).
- Imagen de TWRP verificada para `e36_ml` (`twrp-3.2.1-0-e36_ml_unofficial.img`, de [sabpprook/twrp_build_unofficial](https://github.com/sabpprook/twrp_build_unofficial/releases/tag/1.0.0), SHA-256 `956de859f5caa06cc535ff400e92508a4d567959d653b29cd8df55553356a251`).

---

## 1. Activar Opciones de desarrollador y OEM unlocking

1. En el HTC ve a **Ajustes → Acerca de → Información de software → Más**.
2. Toca **7 veces** en **Número de compilación** hasta activar las **Opciones de desarrollador**.
3. Entra a **Ajustes → Opciones de desarrollador** y activa:
   - **Depuración USB** (*USB debugging*).
   - **Desbloqueo OEM** (*OEM unlocking*).
4. Conecta el cel por USB y acepta el aviso de confianza en pantalla. Comprueba con:
   ```bash
   adb devices
   ```

---

## 2. Entrar a Download Mode y sacar el identificador

> **Importante:** En este modelo, `get_identifier_token` **solo funciona en Download Mode** (no en Bootloader Mode) y requiere **OEM unlocking** activado.

1. Reinicia a Download Mode:
   ```bash
   adb reboot download
   ```
   *(Alternativa manual: apaga el cel, mantén **Volumen abajo** y presiona **Encendido** hasta ver **HTC Download Mode**).*
2. Verifica la conexión:
   ```bash
   fastboot devices
   ```
3. Obtén el identificador:
   ```bash
   fastboot oem get_identifier_token
   ```
4. Copia **solo** el bloque desde `<<<< Identifier Token Start >>>>` hasta `<<<<< Identifier Token End >>>>>`, **sin** el prefijo `(bootloader)` ni espacios extra.

---

## 3. Pedir `Unlock_code.bin` en HTCdev

1. Inicia sesión en [HTCdev — Unlock Bootloader](https://www.htcdev.com/bootloader/).
2. En **Supported Devices**, como el A9s no aparece por nombre, selecciona **`All Other Supported Models`** (al final de la lista) y pulsa **Begin Unlock Bootloader**.
3. Acepta los avisos y avanza con **Proceed** hasta el cuadro **My Device Identifier Token** (*Enter Token*).
4. Pega el bloque limpio del paso anterior y pulsa **Submit**.
5. Descarga el archivo **`Unlock_code.bin`** (256 bytes) que HTCdev envía a tu correo.

---

## 4. Aplicar la llave (y solución real a `UnlockToken Verify Fail!!`)

1. Con el HTC en **Download Mode**, ejecuta:
   ```bash
   fastboot flash unlocktoken Unlock_code.bin
   ```
2. **Qué nos pasó y cómo se resolvió:**
   - Aunque el teléfono mostraba `(bootloader) [KillSwitch] Last Byte is 0X01, enable unlock`, devolvió `FAILED (remote: 'UnlockToken Verify Fail!!')`.
   - **Solución que sí funcionó:**
     1. Reiniciar el HTC a Android normal:
        ```bash
        fastboot reboot
        ```
     2. En **Ajustes → Opciones de desarrollador**, **apagar** **OEM unlocking** y **volverlo a prender**.
     3. Volver a **Download Mode**:
        ```bash
        adb reboot download
        ```
     4. Repetir el comando con el mismo `Unlock_code.bin`:
        ```bash
        fastboot flash unlocktoken Unlock_code.bin
        ```
   - Al hacerlo, respondió `(bootloader) unlock token check successfully` (`OKAY`).
3. En la pantalla del HTC aparece **Unlock bootloader?**:
   - Usa **Volumen arriba** para elegir **Yes** y presiona **Encendido** para confirmar.
4. El teléfono borra sus datos y reinicia solo a Android 6 limpio (el primer encendido tarda 2–5 minutos).
5. Tras terminar el asistente inicial y reactivar **Depuración USB**, puedes confirmar el desbloqueo con:
   ```bash
   adb shell getprop ro.boot.verifiedbootstate
   ```
   Debe responder **`orange`** (y en Bootloader Mode, `fastboot getvar unlocked` devuelve **`yes`**).

---

## 5. Sacar respaldo completo sin modificar el teléfono (TWRP en RAM)

> **Importante:** En este HTC, `fastboot boot` **se queda colgado en Download Mode**, pero **funciona en menos de 1 segundo en Bootloader Mode**. Arrancar con `fastboot boot` carga TWRP **solo en memoria RAM** sin sobrescribir la partición `recovery`.

1. Entra a **Bootloader Mode**:
   ```bash
   adb reboot bootloader
   ```
   *(Si ya estás en Download Mode, usa `fastboot reboot-bootloader`).*
2. Verifica que `twrp-3.2.1-0-e36_ml_unofficial.img` coincida con su SHA-256 antes de arrancarlo:
   ```bash
   sha256sum twrp-3.2.1-0-e36_ml_unofficial.img
   ```
3. Arranca TWRP temporalmente en RAM:
   ```bash
   fastboot boot twrp-3.2.1-0-e36_ml_unofficial.img
   ```
4. Cuando aparezca en modo recovery (`adb devices` muestra `<serial> recovery`), verifica que las particiones del sistema estén desmontadas (`adb shell mount | grep mmcblk`) y copia las particiones en solo lectura hacia tu PC:
   ```bash
   mkdir -p respaldo-telcel-1.01.600.1
   chmod 700 respaldo-telcel-1.01.600.1

   for p in boot recovery lk hosd logo nvram nvdata nvcfg persist protect1 protect2 proinfo secro seccfg md1img md1dsp md1arm7 md3img tee1 tee2 carrier cota apppreload system; do
     adb exec-out "dd if=/dev/block/platform/mtk-msdc.0/11230000.msdc0/by-name/$p bs=1048576 2>/dev/null" > "respaldo-telcel-1.01.600.1/${p}.img"
     chmod 600 "respaldo-telcel-1.01.600.1/${p}.img"
   done

   (cd respaldo-telcel-1.01.600.1 && sha256sum *.img > SHA256SUMS)
   ```
   El respaldo completo de las 24 particiones pesa **~3.7 GB** y tarda ~5 minutos por USB 2.0.
5. Al terminar, reinicia el teléfono a Android normal:
   ```bash
   adb reboot
   ```

---

## Notas de seguridad y Git

- **Nunca subas a Git ni compartas en repos públicos:**
  - `respaldo-telcel-*/` (contiene particiones únicas del equipo como `nvram`, `nvdata`, `proinfo`, `persist` con IMEI/calibración, además de superar el límite de 100 MB).
  - `Unlock_code.bin` ni el archivo de texto con tu identificador de HTCdev.
  - Binarios propietarios extraídos del sistema.
- Este repositorio ya incluye un `.gitignore` configurado para bloquear esos archivos automáticamente.
