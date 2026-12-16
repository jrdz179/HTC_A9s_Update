/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * e36io(): ioctl() con colchón de pila, solo para libcam.halsensor.so (32 bits).
 *
 * El kernel stock (3.18.22, arm64) atiende KDIMGSENSORIOC_X_GETRESOLUTION de
 * procesos de 32 bits con compat_alloc_user_space(8), pero escribe 16 bytes:
 * pisa 8 bytes justo encima del sp de usuario. En Nougat, ioctl() de bionic
 * tiene canario de pila en [sp+4] y cameraserver abortaba con
 * "stack corruption detected" (diagnóstico de Neon, fase3-logs/neon-camara.md).
 *
 * extract-files.sh renombra el import "ioctl" del blob a "e36io"; este shim
 * reserva 64 bytes antes de llamar a __ioctl, para que el exceso del kernel
 * caiga en el colchón y no en lr ni en ningún canario.
 * El contador local e36io_calls (leer por /proc/<pid>/mem) comprueba que se usa.
 */
    .text
    .syntax unified
    .arm
    .global e36io
    .type e36io, %function
e36io:
    push    {r4, lr}
    sub     sp, sp, #64
    ldr     r3, .Lcount
.Lpc:
    add     r3, pc, r3
    ldr     r4, [r3]
    add     r4, r4, #1
    str     r4, [r3]
    bl      __ioctl
    add     sp, sp, #64
    pop     {r4, pc}
.Lcount:
    .word   e36io_calls - (.Lpc + 8)
    .size e36io, .-e36io

    .data
    .align 2
    .hidden e36io_calls
    .type e36io_calls, %object
e36io_calls:
    .word 0
    .size e36io_calls, 4
