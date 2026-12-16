/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * Los blobs de Android 6.0 (libaudio_param_parser.so, mtk_agpsd) se enlazaron
 * contra ICU 55 y piden símbolos con sufijo _55. LineageOS 14.1 trae ICU 56
 * (ucnv_open_56, ...). Este shim reexporta los nombres _55 y los delega a la
 * versión actual vía los macros de renombrado de los encabezados de ICU.
 */
#include <unicode/ucnv.h>
#include <unicode/ucnv_err.h>

extern "C" {

UConverter* ucnv_open_55(const char* name, UErrorCode* err) {
    return ucnv_open(name, err);
}

void ucnv_close_55(UConverter* cnv) {
    ucnv_close(cnv);
}

void ucnv_convertEx_55(UConverter* targetCnv, UConverter* sourceCnv,
                       char** target, const char* targetLimit,
                       const char** source, const char* sourceLimit,
                       UChar* pivotStart, UChar** pivotSource,
                       UChar** pivotTarget, const UChar* pivotLimit,
                       UBool reset, UBool flush, UErrorCode* pErrorCode) {
    ucnv_convertEx(targetCnv, sourceCnv, target, targetLimit, source, sourceLimit,
                   pivotStart, pivotSource, pivotTarget, pivotLimit, reset, flush,
                   pErrorCode);
}

void ucnv_setFromUCallBack_55(UConverter* converter, UConverterFromUCallback newAction,
                              const void* newContext, UConverterFromUCallback* oldAction,
                              const void** oldContext, UErrorCode* err) {
    ucnv_setFromUCallBack(converter, newAction, newContext, oldAction, oldContext, err);
}

void ucnv_setToUCallBack_55(UConverter* converter, UConverterToUCallback newAction,
                            const void* newContext, UConverterToUCallback* oldAction,
                            const void** oldContext, UErrorCode* err) {
    ucnv_setToUCallBack(converter, newAction, newContext, oldAction, oldContext, err);
}

void UCNV_FROM_U_CALLBACK_STOP_55(const void* context, UConverterFromUnicodeArgs* fromUArgs,
                                  const UChar* codeUnits, int32_t length, UChar32 codePoint,
                                  UConverterCallbackReason reason, UErrorCode* err) {
    UCNV_FROM_U_CALLBACK_STOP(context, fromUArgs, codeUnits, length, codePoint, reason, err);
}

void UCNV_TO_U_CALLBACK_STOP_55(const void* context, UConverterToUnicodeArgs* toUArgs,
                                const char* codeUnits, int32_t length,
                                UConverterCallbackReason reason, UErrorCode* err) {
    UCNV_TO_U_CALLBACK_STOP(context, toUArgs, codeUnits, length, reason, err);
}

}  // extern "C"
