@ Faster drawing for the 3DS player (ARM11). Lives in the space of the unused 16-bit-colour routines.
    .syntax unified
    .arch armv6k
    .arm
    .text
base:
    bx      lr                      @ old src_0565_8888 entry: never used by the player

@ ------------------------------------------------------------------ screen conversion
@ ARGB main surface -> RGBA upload buffer, one rotate per pixel.  r3 = main surface object, r4 = renderer struct
    .global base
    .global conv
conv:
    push    {r4-r11, lr}
    sub     sp, sp, #12
    ldr     r5, [r3, #104]
    mov     r0, r5
    bl      get_height
    str     r0, [sp]                @ rows
    mov     r0, r5
    bl      get_stride
    str     r0, [sp, #4]            @ source pitch (bytes)
    mov     r0, r5
    bl      get_width
    mov     r6, r0
    mov     r0, r5
    bl      get_data
    ldr     r1, [r4, #32]           @ upload buffer
    ldrh    r2, [r4, #10]           @ texture width (height comes first in C3D_Tex)
    lsl     r2, r2, #2              @ upload pitch (bytes)
    add     r3, r6, #7
    bic     r3, r3, #7              @ whole groups of 8 (both buffers have room)
    ldr     r7, [sp, #4]
    sub     r7, r7, r3, lsl #2
    str     r7, [sp, #4]
    sub     r2, r2, r3, lsl #2
    str     r2, [sp, #8]
    mov     r12, r3
1:  mov     r2, r12
2:  pld     [r0, #96]
    ldmia   r0!, {r4-r11}
    ror     r4, r4, #24
    ror     r5, r5, #24
    ror     r6, r6, #24
    ror     r7, r7, #24
    ror     r8, r8, #24
    ror     r9, r9, #24
    ror     r10, r10, #24
    ror     r11, r11, #24
    subs    r2, r2, #8
    stmia   r1!, {r4-r11}
    bgt     2b
    ldr     r3, [sp, #4]
    ldr     r4, [sp, #8]
    add     r0, r0, r3
    ldr     r5, [sp]
    add     r1, r1, r4
    subs    r5, r5, #1
    str     r5, [sp]
    bgt     1b
    add     sp, sp, #12
    pop     {r4-r11, pc}

@ ------------------------------------------------------------------ see-through drawing (premultiplied "over")
@ r0 w, r1 h, r2 dst, r3 dst stride (px), [sp] src, [sp,#4] src stride (px)
    .global over
over:
    push    {r4-r11, lr}
    cmp     r1, #0
    ble     9f
    cmp     r0, #0
    ble     9f
    ldr     r4, [sp, #36]
    ldr     r5, [sp, #40]
    cmp     r0, #64
    blt     1f
    ldr     r6, [r4]
    ldr     r7, =MAGIC
    cmp     r6, r7
    .ifdef XP
    beq     tone
    ldr     r7, [r4, #4]
    cmp     r5, #576                @ the drifting fog is the only picture this wide: it is mixed in together with the tone
    bne     2f
    push    {r0-r3}
    mov     r2, r0
    mov     r3, r1
    mov     r0, r4
    ldr     r1, [sp, #8]
    bl      fog_hold
    cmp     r0, #0
    pop     {r0-r3}
    popne   {r4-r11, pc}
    b       1f
2:
    .irp    p, r6, r7               @ a light mask: red = blue = 255 - green, in the first two pixels
    eor     r8, \p, #0xff00
    uxtb    r9, r8
    orr     r9, r9, r9, lsl #8
    orr     r9, r9, r9, lsl #8
    orr     r9, r9, #0xff000000
    cmp     r8, r9
    bne     1f
    .endr
    b       dark
    .else
    beq     flat
    .endif
1:  sub     sp, sp, #16
    str     r0, [sp]                @ width
    str     r1, [sp, #4]            @ rows left
    sub     r3, r3, r0
    lsl     r3, r3, #2
    str     r3, [sp, #8]            @ dst skip
    sub     r5, r5, r0
    lsl     r5, r5, #2
    str     r5, [sp, #12]           @ src skip
    ldr     lr, =0x00800080
    mov     r12, #256
row:
    subs    r0, r0, #4
    blt     tail
quad:
    pld     [r4, #64]
    ldmia   r4!, {r5-r8}
    pld     [r2, #64]
    cmp     r5, #0
    beq     maybe_clear
    cmp     r5, #0xff000000
    bhs     maybe_solid
blend:
    ldmia   r2, {r10, r11}
    .macro two s0, s1
    sub     r1, r12, \s0, lsr #24
    sub     r1, r1, \s0, lsr #31    @ 256 - alpha - (alpha >> 7)
    uxtb16  r3, r10, ror #8
    uxtb16  r10, r10
    mla     r3, r3, r1, lr
    mla     r10, r10, r1, lr
    sub     r1, r12, \s1, lsr #24
    sub     r1, r1, \s1, lsr #31
    uxtb16  r9, r11, ror #8
    uxtb16  r11, r11
    mla     r9, r9, r1, lr
    uxtb16  r3, r3, ror #8
    mla     r11, r11, r1, lr
    uxtab16 \s0, \s0, r10, ror #8
    uxtb16  r9, r9, ror #8
    add     \s0, \s0, r3, lsl #8
    uxtab16 \s1, \s1, r11, ror #8
    add     \s1, \s1, r9, lsl #8
    .endm
    two     r5, r6
    ldr     r10, [r2, #8]
    ldr     r11, [r2, #12]
    two     r7, r8
    subs    r0, r0, #4
    stmia   r2!, {r5-r8}
    bge     quad
tail:
    adds    r0, r0, #4
    beq     4f
3:  ldr     r5, [r4], #4
    ldr     r10, [r2]
    sub     r1, r12, r5, lsr #24
    sub     r1, r1, r5, lsr #31
    uxtb16  r3, r10, ror #8
    uxtb16  r10, r10
    mla     r3, r3, r1, lr
    mla     r10, r10, r1, lr
    uxtb16  r3, r3, ror #8
    uxtab16 r5, r5, r10, ror #8
    add     r5, r5, r3, lsl #8
    str     r5, [r2], #4
    subs    r0, r0, #1
    bgt     3b
4:  ldr     r1, [sp, #4]
    ldr     r3, [sp, #8]
    ldr     r5, [sp, #12]
    ldr     r0, [sp]
    subs    r1, r1, #1
    add     r2, r2, r3
    str     r1, [sp, #4]
    add     r4, r4, r5
    bgt     row
    add     sp, sp, #16
9:  pop     {r4-r11, pc}

maybe_clear:
    orr     r9, r6, r7
    orrs    r9, r9, r8
    bne     blend
    subs    r0, r0, #4
    add     r2, r2, #16
    bge     quad
    b       tail

maybe_solid:
    and     r9, r6, r7
    and     r9, r9, r8
    cmp     r9, #0xff000000
    blo     blend
    subs    r0, r0, #4
    stmia   r2!, {r5-r8}
    bge     quad
    b       tail

.ifdef XP
@ ------------------------------------------------------------------ RPG Maker XP's screen tone: towards grey, then add and clamp
tone:
    push    {r0-r3}
    mov     r0, r4
    bl      tone_state              @ where the tone is now: k1 k2 keep pos neg, or 0 for "nothing to do"
    mov     r12, r0
    pop     {r0-r3}
    cmp     r12, #0
    popeq   {r4-r11, pc}
    sub     r3, r3, r0
    lsl     r3, r3, #2
    push    {r0, r1, r3}
    ldr     r4, [r12, #20]          @ fog waiting to be drawn?
    ldm     r12, {r5-r9}
    ldr     r10, =0xff00ff00
    cmp     r4, #0
    bne     fogtone
    cmp     r6, #0
    beq     3f
    mov     r11, #0                 @ last pixel and its result: flat areas are quick
    uqadd8  lr, r11, r8
    uqsub8  lr, lr, r9
1:  pld     [r2, #96]
    .rept   4
    ldr     r4, [r2]
    cmp     r4, r11
    beq     2f
    mov     r11, r4
    uxtb16  r3, r4
    uxtb16  r4, r4, ror #8
    smuad   r12, r3, r5             @ red and blue ...
    smlabb  r12, r4, r6, r12        @ ... and green: brightness times grey
    lsr     r12, r12, #7
    pkhbt   r12, r12, r12, lsl #16
    mla     r3, r3, r7, r12
    mla     r4, r4, r7, r12
    uxtb16  r3, r3, ror #8
    and     r4, r4, r10
    orr     r4, r4, r3
    uqadd8  r4, r4, r8
    uqsub8  lr, r4, r9
2:  str     lr, [r2], #4
    .endr
    subs    r0, r0, #4
    bgt     1b
    ldr     r1, [sp, #4]
    ldr     r3, [sp, #8]
    ldr     r0, [sp]
    subs    r1, r1, #1
    add     r2, r2, r3
    str     r1, [sp, #4]
    bgt     1b
    add     sp, sp, #12
    pop     {r4-r11, pc}

@ fog (one grey value per pixel, fixed strength) and tone in one go: colour * keep + brightness * grey + fog, then add and clamp
fogtone:
    cmp     r6, #0
    beq     7f
6:  pld     [r2, #96]
    pld     [r4, #96]
    .rept   8
    ldr     r3, [r2]
    ldr     r11, [r4], #4
    uxtb16  lr, r3, ror #8
    uxtb16  r3, r3
    and     r11, r11, #0xff00
    smuad   r12, r3, r5
    smlabb  r12, lr, r6, r12
    add     r12, r11, r12, lsr #7
    pkhbt   r12, r12, r12, lsl #16
    mla     lr, lr, r7, r12
    mla     r3, r3, r7, r12
    and     lr, lr, r10
    uxtb16  r3, r3, ror #8
    orr     r3, r3, lr
    uqadd8  r3, r3, r8
    uqsub8  r3, r3, r9
    str     r3, [r2], #4
    .endr
    subs    r0, r0, #8
    bgt     6b
    ldr     r1, [sp, #4]
    ldr     r3, [sp, #8]
    ldr     r0, [sp]
    subs    r1, r1, #1
    add     r2, r2, r3
    add     r4, r4, #1024           @ 576 - 320 pixels
    str     r1, [sp, #4]
    bgt     6b
    add     sp, sp, #12
    pop     {r4-r11, pc}
7:  pld     [r2, #96]               @ the same without grey
    pld     [r4, #96]
    .rept   4
    ldmia   r2, {r3, r5}
    ldmia   r4!, {r11, r12}
    uxtb16  lr, r3, ror #8
    uxtb16  r3, r3
    and     r11, r11, #0xff00
    pkhbt   r11, r11, r11, lsl #16
    mla     lr, lr, r7, r11
    mla     r3, r3, r7, r11
    uxtb16  r6, r5, ror #8
    uxtb16  r5, r5
    and     r12, r12, #0xff00
    pkhbt   r12, r12, r12, lsl #16
    mla     r6, r6, r7, r12
    mla     r5, r5, r7, r12
    and     lr, lr, r10
    uxtb16  r3, r3, ror #8
    orr     r3, r3, lr
    and     r6, r6, r10
    uxtb16  r5, r5, ror #8
    orr     r5, r5, r6
    uqadd8  r3, r3, r8
    uqadd8  r5, r5, r8
    uqsub8  r3, r3, r9
    uqsub8  r5, r5, r9
    stmia   r2!, {r3, r5}
    .endr
    subs    r0, r0, #8
    bgt     7b
    ldr     r1, [sp, #4]
    ldr     r3, [sp, #8]
    ldr     r0, [sp]
    subs    r1, r1, #1
    add     r2, r2, r3
    add     r4, r4, #1024
    str     r1, [sp, #4]
    bgt     7b
    add     sp, sp, #12
    pop     {r4-r11, pc}
3:  mov     r12, r3                 @ no grey: four pixels at a time
    ldr     lr, [sp]
4:  pld     [r2, #96]
    ldmia   r2, {r4-r7}
    uqadd8  r4, r4, r8
    uqadd8  r5, r5, r8
    uqadd8  r6, r6, r8
    uqadd8  r7, r7, r8
    uqsub8  r4, r4, r9
    uqsub8  r5, r5, r9
    uqsub8  r6, r6, r9
    uqsub8  r7, r7, r9
    subs    r0, r0, #4
    stmia   r2!, {r4-r7}
    bgt     4b
    subs    r1, r1, #1
    mov     r0, lr
    add     r2, r2, r12
    bgt     4b
    add     sp, sp, #12
    pop     {r4-r11, pc}

@ ------------------------------------------------------------------ darkness: subtract the light mask
dark:
    sub     r3, r3, r0
    lsl     r3, r3, #2
    sub     r5, r5, r0
    lsl     r5, r5, #2
    ldr     r12, =0xff00ff00
    mov     lr, r0
1:  subs    r0, r0, #4
    blt     3f
2:  pld     [r4, #64]
    ldmia   r4!, {r6-r9}
    pld     [r2, #64]
    ldmia   r2, {r10, r11}
    eor     r6, r6, r12
    eor     r7, r7, r12
    uqsub8  r10, r10, r6
    uqsub8  r11, r11, r7
    eor     r8, r8, r12
    eor     r9, r9, r12
    stmia   r2!, {r10, r11}
    ldmia   r2, {r10, r11}
    uqsub8  r10, r10, r8
    uqsub8  r11, r11, r9
    subs    r0, r0, #4
    stmia   r2!, {r10, r11}
    bge     2b
3:  adds    r0, r0, #4
    beq     5f
4:  ldr     r6, [r4], #4
    ldr     r10, [r2]
    eor     r6, r6, r12
    uqsub8  r10, r10, r6
    str     r10, [r2], #4
    subs    r0, r0, #1
    bgt     4b
5:  subs    r1, r1, #1
    mov     r0, lr
    add     r2, r2, r3
    add     r4, r4, r5
    bgt     1b
    pop     {r4-r11, pc}
.else
@ ------------------------------------------------------------------ one-colour wash (tints)
@ first three source pixels: MAGIC, strength 1..15 (sixteenths) in the blue byte, colour
flat:
    ldr     r6, [r4, #4]
    ldr     r12, [r4, #8]
    orr     r12, r12, #0xff000000
    and     r6, r6, #15
    bic     r0, r0, #3              @ whole groups of 4
    sub     r3, r3, r0
    lsl     r3, r3, #2
    mov     lr, r0
    adr     r7, table
    ldr     r6, [r7, r6, lsl #2]
    add     pc, r7, r6
    .align  2
table:
    .word   flat_end - table
    .irp    a, 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
    .word   flat_\a - table
    .endr
flat_end:
    pop     {r4-r11, pc}

    .macro  step a, bit, d, t
    .if     (\a) & ((1 << (\bit)) - 1)      @ already started: blend the running value
      .if   (\a) & (1 << (\bit))
        uhadd8 \t, \t, r12
      .else
        uhadd8 \t, \t, \d
      .endif
    .else
      .if   (\a) & (1 << (\bit))            @ first step
        uhadd8 \t, \d, r12
      .endif
    .endif
    .endm
    .macro  all a, bit
    step    \a, \bit, r4, r8
    step    \a, \bit, r5, r9
    step    \a, \bit, r6, r10
    step    \a, \bit, r7, r11
    .endm
    .irp    a, 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
flat_\a:
    pld     [r2, #96]
    ldmia   r2, {r4-r7}
    all     \a, 0
    all     \a, 1
    all     \a, 2
    all     \a, 3
    subs    r0, r0, #4
    stmia   r2!, {r8-r11}
    bgt     flat_\a
    subs    r1, r1, #1
    mov     r0, lr
    add     r2, r2, r3
    bgt     flat_\a
    pop     {r4-r11, pc}
    .endr

.endif
@ ------------------------------------------------------------------ see-through drawing at a fixed strength (fades)
@ r0 w, r1 h, r2 dst, r3 dst stride (px), [sp] src, [sp,#4] src stride (px), [sp,#12] strength (a8 in the top byte)
    .macro  mix2 s0, s1, d0, d1             @ both source pixels solid: s*m + d*(1-m), 11 instructions each
    uxtb16  r3, \s0, ror #8
    uxtb16  \s0, \s0
    uxtb16  r9, \d0, ror #8
    uxtb16  \d0, \d0
    mla     r3, r3, r12, lr
    mla     \s0, \s0, r12, lr
    uxtb16  r10, \s1, ror #8
    uxtb16  \s1, \s1
    mla     r3, r9, r1, r3
    mla     \s0, \d0, r1, \s0
    uxtb16  r11, \d1, ror #8
    uxtb16  \d1, \d1
    mla     r10, r10, r12, lr
    mla     \s1, \s1, r12, lr
    uxtb16  r3, r3, ror #8
    uxtb16  \s0, \s0, ror #8
    mla     r10, r11, r1, r10
    mla     \s1, \d1, r1, \s1
    orr     \s0, \s0, r3, lsl #8
    uxtb16  r10, r10, ror #8
    uxtb16  \s1, \s1, ror #8
    orr     \s1, \s1, r10, lsl #8
    .endm

    .macro  fade_head                       @ common set-up
    push    {r4-r11, lr}
    cmp     r1, #0
    cmpgt   r0, #0
    pople   {r4-r11, pc}
    ldr     r12, [sp, #44]
    ldr     r4, [sp, #36]
    ldr     r5, [sp, #40]
    lsr     r12, r12, #24
    add     r12, r12, r12, lsr #7           @ strength 0..256
    sub     sp, sp, #16
    str     r0, [sp]
    str     r1, [sp, #4]
    sub     r3, r3, r0
    lsl     r3, r3, #2
    str     r3, [sp, #8]
    sub     r5, r5, r0
    lsl     r5, r5, #2
    str     r5, [sp, #12]
    ldr     lr, =0x00800080
    rsb     r1, r12, #256                   @ what stays of the background under a solid pixel
    .endm
    .macro  fade_next row                   @ next line or return
    ldr     r5, [sp, #4]
    ldr     r3, [sp, #8]
    ldr     r7, [sp, #12]
    ldr     r0, [sp]
    subs    r5, r5, #1
    add     r2, r2, r3
    str     r5, [sp, #4]
    add     r4, r4, r7
    bgt     \row
    add     sp, sp, #16
    pop     {r4-r11, pc}
    .endm

    .global solid_n
solid_n:                                    @ source without an alpha channel
    fade_head
    cmp     r12, #161                       @ text box (160 of 255): five eighths, by halving three times
    tsteq   r0, #3
    bne     srow
brow:
    pld     [r4, #64]
    pld     [r2, #64]
    ldmia   r4!, {r5-r8}
    ldmia   r2, {r9-r11, lr}
    .macro  five s, d
    uhadd8  r3, \d, \s
    uhadd8  r3, r3, \d
    uhadd8  \d, r3, \s
    orr     \d, \d, #0xff000000
    .endm
    five    r5, r9
    five    r6, r10
    five    r7, r11
    five    r8, lr
    subs    r0, r0, #4
    stmia   r2!, {r9-r11, lr}
    bgt     brow
    fade_next brow
srow:
    subs    r0, r0, #4
    blt     stail
squad:
    pld     [r4, #64]
    ldmia   r4!, {r5, r6}
    pld     [r2, #64]
    ldmia   r2, {r7, r8}
    orr     r5, r5, #0xff000000
    orr     r6, r6, #0xff000000
    mix2    r5, r6, r7, r8
    stmia   r2!, {r5, r6}
    ldmia   r4!, {r5, r6}
    ldmia   r2, {r7, r8}
    orr     r5, r5, #0xff000000
    orr     r6, r6, #0xff000000
    mix2    r5, r6, r7, r8
    subs    r0, r0, #4
    stmia   r2!, {r5, r6}
    bge     squad
stail:
    adds    r0, r0, #4
    beq     2f
1:  ldr     r5, [r4], #4
    ldr     r7, [r2]
    orr     r5, r5, #0xff000000
    mov     r6, r5
    mov     r8, r7
    mix2    r5, r6, r7, r8
    str     r5, [r2], #4
    subs    r0, r0, #1
    bgt     1b
2:  fade_next srow

    .global over_n
over_n:                                     @ source with alpha
    fade_head
nrow:
    subs    r0, r0, #2
    blt     ntail
npair:
    pld     [r4, #64]
    ldmia   r4!, {r5, r6}
    pld     [r2, #64]
    and     r7, r5, r6
    cmp     r7, #0xff000000
    blo     nmixed
    ldmia   r2, {r7, r8}
    mix2    r5, r6, r7, r8
    subs    r0, r0, #2
    stmia   r2!, {r5, r6}
    bge     npair
ntail:
    adds    r0, r0, #2
    beq     4f
    ldr     r5, [r4], #4
    bl      one
4:  fade_next nrow
nmixed:
    orrs    r7, r5, r6
    addeq   r2, r2, #8
    beq     5f
    ldmia   r2, {r10, r11}
    uxtb16  r3, r5, ror #8                  @ scale both by the strength
    uxtb16  r5, r5
    uxtb16  r7, r6, ror #8
    uxtb16  r6, r6
    mla     r3, r3, r12, lr
    mla     r5, r5, r12, lr
    mla     r7, r7, r12, lr
    mla     r6, r6, r12, lr
    uxtb16  r3, r3, ror #8
    uxtb16  r5, r5, ror #8
    uxtb16  r7, r7, ror #8
    uxtb16  r6, r6, ror #8
    .macro  put s, ag, d
    lsr     r8, \ag, #16
    add     r8, r8, r8, lsr #7
    rsb     r8, r8, #256
    uxtb16  r9, \d, ror #8
    uxtb16  \d, \d
    mla     r9, r9, r8, lr
    mla     \d, \d, r8, lr
    uxtab16 \ag, \ag, r9, ror #8
    uxtab16 \s, \s, \d, ror #8
    orr     \s, \s, \ag, lsl #8
    .endm
    put     r5, r3, r10
    put     r6, r7, r11
    stmia   r2!, {r5, r6}
5:  subs    r0, r0, #2
    bge     npair
    b       ntail
one:                                        @ one pixel of any alpha: scale by the strength, then "over"
    mov     r11, lr
    ldr     lr, =0x00800080
    uxtb16  r3, r5, ror #8
    uxtb16  r5, r5
    mla     r3, r3, r12, lr
    mla     r5, r5, r12, lr
    ldr     r7, [r2]
    uxtb16  r3, r3, ror #8
    uxtb16  r5, r5, ror #8
    orr     r5, r5, r3, lsl #8
    lsr     r8, r5, #24
    add     r8, r8, r8, lsr #7
    rsb     r8, r8, #256
    uxtb16  r3, r7, ror #8
    uxtb16  r7, r7
    mla     r3, r3, r8, lr
    mla     r7, r7, r8, lr
    uxtb16  r3, r3, ror #8
    uxtab16 r5, r5, r7, ror #8
    add     r5, r5, r3, lsl #8
    str     r5, [r2], #4
    bx      r11

    .global wrap_solid
wrap_solid:                                 @ (implementation, info): the player's wrapper for 0x103948, calling solid_n
    mov     r3, r1
    push    {r4-r11, lr}
    ldr     r4, [r1, #12]
    ldr     r7, [r1, #4]
    ldr     r5, [r1, #16]
    add     r6, r3, #32
    ldr     r2, [r4, #100]
    ldr     r1, [r1, #8]
    sub     sp, sp, #20
    ldr     r9, [r3, #20]
    ldmia   r6, {r6, r8, r10, r11}
    bl      get_solid
    subs    r12, r0, #0
    beq     1f
    ldr     lr, [r7, #124]
    ldr     r3, [r4, #124]
    mla     r5, lr, r9, r5
    ldr     r2, [r4, #116]
    mla     r6, r3, r8, r6
    str     r12, [sp, #8]
    str     lr, [sp, #4]
    ldr     r12, [r7, #116]
    mov     r1, r11
    add     r12, r12, r5, lsl #2
    mov     r0, r10
    add     r2, r2, r6, lsl #2
    str     r12, [sp]
    bl      solid_n
1:  add     sp, sp, #20
    pop     {r4-r11, pc}

@ ------------------------------------------------------------------ memory copy and fill
    .global fast_memcpy
fast_memcpy:
    cmp     r2, #16
    bhs     1f
    mov     r12, r0                         @ short: byte by byte, nothing to save
0:  subs    r2, r2, #1
    ldrbhs  r3, [r1], #1
    strbhs  r3, [r12], #1
    bhs     0b
    bx      lr
1:  push    {r0, r4-r11, lr}
1:  tst     r0, #3                          @ line up the destination
    ldrbne  r3, [r1], #1
    strbne  r3, [r0], #1
    subne   r2, r2, #1
    bne     1b
    ands    r3, r1, #3
    bne     5f
    subs    r2, r2, #32
    blo     3f
2:  pld     [r1, #96]
    ldmia   r1!, {r4-r11}
    subs    r2, r2, #32
    stmia   r0!, {r4-r11}
    bhs     2b
3:  add     r2, r2, #32
4:  subs    r2, r2, #4
    ldrhs   r3, [r1], #4
    strhs   r3, [r0], #4
    bhs     4b
    add     r2, r2, #4
    b       8f
5:  bic     r1, r1, #3                      @ source not lined up: read whole words and shift
    ldr     r12, [r1], #4
    lsl     r3, r3, #3
    rsb     lr, r3, #32
    subs    r2, r2, #16
    blo     7f
6:  pld     [r1, #64]
    ldmia   r1!, {r4-r7}
    lsr     r8, r12, r3
    orr     r8, r8, r4, lsl lr
    lsr     r9, r4, r3
    orr     r9, r9, r5, lsl lr
    lsr     r10, r5, r3
    orr     r10, r10, r6, lsl lr
    lsr     r11, r6, r3
    orr     r11, r11, r7, lsl lr
    mov     r12, r7
    subs    r2, r2, #16
    stmia   r0!, {r8-r11}
    bhs     6b
7:  add     r2, r2, #16
    sub     r1, r1, #4
    add     r1, r1, r3, lsr #3
8:  subs    r2, r2, #1
    ldrbhs  r3, [r1], #1
    strbhs  r3, [r0], #1
    bhs     8b
    pop     {r0, r4-r11, pc}

    .global fast_memset
fast_memset:
    and     r1, r1, #255
    orr     r1, r1, r1, lsl #8
    orr     r1, r1, r1, lsl #16
    mov     r12, r0
    cmp     r2, #8
    blo     4f
1:  tst     r12, #3
    strbne  r1, [r12], #1
    subne   r2, r2, #1
    bne     1b
    subs    r2, r2, #32
    blo     2f
    push    {r4-r8, lr}
    mov     r3, r1
    mov     r4, r1
    mov     r5, r1
    mov     r6, r1
    mov     r7, r1
    mov     r8, r1
    mov     lr, r1
1:  subs    r2, r2, #32
    stmia   r12!, {r1, r3, r4, r5, r6, r7, r8, lr}
    bhs     1b
    pop     {r4-r8, lr}
2:  add     r2, r2, #32
3:  subs    r2, r2, #4
    strhs   r1, [r12], #4
    bhs     3b
    add     r2, r2, #4
4:  subs    r2, r2, #1
    strbhs  r1, [r12], #1
    bhs     4b
    bx      lr
    .ltorg
cave_end:
