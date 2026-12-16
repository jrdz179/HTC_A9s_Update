# Prueba de bocina + micrófono por ADB

Reproduce un tono de 1 kHz por la bocina mientras graba del micrófono, y mide la energía a 1 kHz (Goertzel).

```bash
# dentro del contenedor (docker/build-env.sh exec), con el árbol LOS en /workspace:
javac -encoding UTF-8 -source 1.7 -target 1.7 -bootclasspath /workspace/prebuilts/sdk/current/android.jar AudioTest.java
/workspace/out/host/linux-x86/bin/dx --dex --output=audiotest.jar AudioTest.class
# en la PC:
adb root && adb push audiotest.jar /data/local/tmp/
adb shell 'CLASSPATH=/data/local/tmp/audiotest.jar app_process /system/bin AudioTest 3'      # tono + grabación
adb shell 'CLASSPATH=/data/local/tmp/audiotest.jar app_process /system/bin AudioTest 3 rec'  # solo grabación (silencio)
```

Resultado esperado: con tono, `rms` en miles y `goertzel1k` muy por encima de `goertzel700`/`goertzel1300`; en silencio, `rms` < 200.
La grabación queda en `/data/local/tmp/mic.raw` (PCM s16le, 44.1 kHz, mono): bórrala después.
