/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * Shim para los 8 métodos de android::AudioSystem importados por
 * /system/lib{,64}/hw/audio.primary.mt6755.so (Android 6.0 Telcel 1.01.600.1)
 * que NO existen en AOSP / LineageOS 14.1 (Android 7.1.2).
 *
 * Símbolos exactos verificados con readelf --dyn-syms --wide:
 *   1. _ZN7android11AudioSystem15ReadRefFromRingEPvjS1_
 *   2. _ZN7android11AudioSystem17SetVoiceUnlockSRCEjj
 *   3. _ZN7android11AudioSystem17stopVoiceUnlockDLEv
 *   4. _ZN7android11AudioSystem18startVoiceUnlockDLEv
 *   5. _ZN7android11AudioSystem20GetVoiceUnlockULTimeEPv
 *   6. _ZN7android11AudioSystem23GetVoiceUnlockDLLatencyEv
 *   7. _ZN7android11AudioSystem24getVoiceUnlockDLInstanceEv
 *   8. _ZN7android11AudioSystem25freeVoiceUnlockDLInstanceEv
 *
 * Análisis de riesgo (ver README.md y PLAN-ANDROID-7.md):
 *  - SEGURO COMO STUB: Los 8 métodos pertenecen a la extensión propietaria
 *    MediaTek VoiceUnlock (AudioVUnlockDL::stopWrite / WriteRoutine). Si el
 *    desbloqueo por voz MTK no se usa, devolver NO_ERROR / false permite que
 *    dlopen(..., RTLD_NOW) cargue audio.primary.mt6755.so en audioserver.
 *  - REQUIERE VALIDACIÓN EN HARDWARE REAL: Aunque estos 8 símbolos se
 *    resuelvan, la reproducción y grabación real de audio en Android 7.1.2
 *    depende de la interacción de audio.primary.mt6755.so con audioserver
 *    (separado de mediaserver en Nougat), /dev/htc-acoustic y TFA98xx.
 */

#define LOG_TAG "libshim_audio"

#include <stdint.h>
#include <utils/Errors.h>
#include <cutils/log.h>

namespace android {

class AudioSystem {
public:
    static int ReadRefFromRing(void *buf, unsigned int datasz, void *DLtime);
    static int GetVoiceUnlockULTime(void *DLtime);
    static int SetVoiceUnlockSRC(unsigned int outSR, unsigned int outChannel);
    static bool startVoiceUnlockDL();
    static bool stopVoiceUnlockDL();
    static void freeVoiceUnlockDLInstance();
    static int GetVoiceUnlockDLLatency();
    static bool getVoiceUnlockDLInstance();
};

int AudioSystem::ReadRefFromRing(void *buf, unsigned int datasz, void *DLtime) {
    (void)buf;
    (void)datasz;
    (void)DLtime;
    ALOGV("stub ReadRefFromRing()");
    return INVALID_OPERATION;
}

int AudioSystem::GetVoiceUnlockULTime(void *DLtime) {
    (void)DLtime;
    ALOGV("stub GetVoiceUnlockULTime()");
    return INVALID_OPERATION;
}

int AudioSystem::SetVoiceUnlockSRC(unsigned int outSR, unsigned int outChannel) {
    (void)outSR;
    (void)outChannel;
    ALOGV("stub SetVoiceUnlockSRC()");
    return NO_ERROR;
}

bool AudioSystem::startVoiceUnlockDL() {
    ALOGV("stub startVoiceUnlockDL()");
    return false;
}

bool AudioSystem::stopVoiceUnlockDL() {
    ALOGV("stub stopVoiceUnlockDL()");
    return true;
}

void AudioSystem::freeVoiceUnlockDLInstance() {
    ALOGV("stub freeVoiceUnlockDLInstance()");
}

int AudioSystem::GetVoiceUnlockDLLatency() {
    ALOGV("stub GetVoiceUnlockDLLatency()");
    return 0;
}

bool AudioSystem::getVoiceUnlockDLInstance() {
    ALOGV("stub getVoiceUnlockDLInstance()");
    return false;
}

} // namespace android
