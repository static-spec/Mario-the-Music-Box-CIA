@ entry points for hooks.c: keep the registers the player's code still needs
    .syntax unified
    .arm
    .text
    .global h_delay, h_newcmd, h_toward, h_away, h_refresh, h_corner, h_skip, h_talk, h_tick, h_camx, h_camy, h_panx, h_pany, h_pictone, h_flash, h_map
@ after an autonomous step at full frequency: 1.5 frames of rest on average, as XP has (r1 data, r3 = scripted route); the flags must stay "gt"
h_delay:
    cmp     r3, #0
    movne   r2, #0
    bne     1f
    ldr     r2, [r1, #8]
    ldr     ip, [r1, #12]
    add     r2, r2, ip
    and     r2, r2, #1
    add     r2, r2, #1
1:  cmp     lr, #0
    bx      lr
@ route commands 42 march on, 43 march off, 44 step back (r2 = command - 23, r9 data, fp character)
h_newcmd:
    cmp     r2, #21
    bhi     a_1b65f8
    beq     1f
    push    {r2, r3}
    rsb     r1, r2, #20
    mov     r0, r9
    bl      march
    pop     {r2, r3}
    b       a_1b65f8
1:  str     r3, [sp, #4]
    str     r2, [sp, #8]
    mov     r0, fp
    bl      back
    b       a_1b65b4
h_toward:
    mov     r1, #0
    b       1f
h_away:
    mov     r1, #1
1:  str     r3, [sp, #4]
    str     r2, [sp, #8]
    mov     r0, fp
    bl      chase
    b       a_1b65b4
h_refresh:
    push    {r2, lr}
    mov     r0, r5
    bl      a_1b640c
    pop     {r2, lr}
    ldr     r3, [r2, #68]
    bx      lr
h_corner:
    mov     r6, lr
    bl      a_221a44
    mov     r0, r4
    bl      corner
    bx      r6
h_skip:
    push    {r2, lr}
    mov     r0, r4
    bl      msg_skip
    ldr     r3, [r4, #420]
    pop     {r2, pc}
h_talk:
    push    {r0, r1, r2, r3, ip, lr}
    bl      talk
    pop     {r0, r1, r2, r3, ip, lr}
    str     ip, [r0, #420]
    b       a_33592c
@ the callers were compiled knowing that these two only touch r0, r2 and r3
h_camx:
    push    {r1, r2, r3, r4, ip, lr}
    mov     r0, #0
    b       1f
h_camy:
    push    {r1, r2, r3, r4, ip, lr}
    mov     r0, #1
1:  bl      cam
    pop     {r1, r2, r3, r4, ip, pc}
h_panx:
    push    {r1, r2, r3, r4, ip, lr}
    mov     r0, #0
    b       1f
h_pany:
    push    {r1, r2, r3, r4, ip, lr}
    mov     r0, #1
1:  bl      pan
    pop     {r1, r2, r3, r4, ip, pc}
h_tick:
    ldr     r0, =0x9cff00
    ldr     r1, [r0]
    add     r1, r1, #1
    str     r1, [r0]
    mov     r4, #0
    b       a_250db4
    .ltorg

@ Bitmap::ToneBlit after its copy: r7 bitmap, r5 x, fp y, sl rectangle, r8 tone
h_pictone:
    mov     r0, r7
    mov     r1, r5
    mov     r2, fp
    mov     r3, sl
    str     r8, [sp]
    bl      pic_tone
    b       a_142a30
@ Screen::Draw with a flash going on: r5 target, r3 colour
h_flash:
    mov     r0, r5
    mov     r1, r3
    bl      flash
    b       a_2cf880

@ Game_Map::Update (r0 where to resume, r1 before the first frame)
h_map:
    push    {r0, r1, r4, lr}
    bl      still
    cmp     r0, #0
    pop     {r0, r1, r4, lr}
    bxne    lr
    push    {r4, r5, r6, r7, r8, r9, sl, lr}
    b       a_2064e8
