.intel_syntax noprefix
.section .note.GNU-stack,"",@progbits

.section .rodata
diamond_rows:
    .byte 6, 4, 2, 0, 0, 2, 4, 6
    .byte 4, 8, 12, 16, 16, 12, 8, 4
column_top:
    .byte 3, 3, 2, 2, 1, 1, 0, 0, 0, 0, 1, 1, 2, 2, 3, 3
glyphs:
    .byte 7, 5, 5, 5, 7
    .byte 2, 6, 2, 2, 7
    .byte 7, 1, 7, 4, 7
    .byte 7, 1, 7, 1, 7
    .byte 5, 5, 7, 1, 1
    .byte 7, 4, 7, 1, 7
    .byte 7, 4, 7, 5, 7
    .byte 7, 1, 2, 2, 2
    .byte 7, 5, 7, 5, 7
    .byte 7, 5, 7, 1, 7
    .balign 4
ride_colors:
    .long 0xC8785A, 0x40C4E8, 0x8C50E2, 0xBAC860, 0x808080
guest_colors:
    .long 0xFAFAFA, 0xA09696, 0x78D6FF

.set GRASS_LIGHT, 0x488C4A
.set GRASS_DARK,  0x428042
.set PATH,        0x8CA4B0
.set ENTRANCE,    0x3E5CD6
.set SKIN,        0xA0C4F0
.set LEGS,        0x463C3C
.set TEXT,        0xF0F0F0

.text

# rect(fb, px, py, width, height, color)
.type rect,@function
rect:
    test ecx, ecx
    jle .Lr_done
    test r8d, r8d
    jle .Lr_done
.Lr_row:
    cmp edx, 400
    jae .Lr_next
    mov eax, esi
    mov r10d, ecx
.Lr_col:
    cmp eax, 640
    jae .Lr_skip
    imul r11d, edx, 640
    add r11d, eax
    lea r11d, [r11 + r11*2]
    mov word ptr [rdi + r11], r9w
    ror r9d, 16
    mov byte ptr [rdi + r11 + 2], r9b
    rol r9d, 16
.Lr_skip:
    inc eax
    dec r10d
    jnz .Lr_col
.Lr_next:
    inc edx
    dec r8d
    jnz .Lr_row
.Lr_done:
    ret
.size rect, .-rect

# diamond(fb, sx, sy, color)
.type diamond,@function
diamond:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov r12, rdi
    mov r13d, esi
    mov r14d, edx
    mov ebp, ecx
    xor ebx, ebx
.Ld_loop:
    lea rax, [rip + diamond_rows]
    movzx esi, byte ptr [rax + rbx]
    add esi, r13d
    movzx ecx, byte ptr [rax + rbx + 8]
    lea edx, [r14 + rbx]
    mov r8d, 1
    mov r9d, ebp
    mov rdi, r12
    call rect
    inc ebx
    cmp ebx, 8
    jb .Ld_loop
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size diamond, .-diamond

# draw_cell(view, fb, x, y)
.type draw_cell,@function
draw_cell:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24
    mov r12, rdi
    mov r13, rsi
    mov r14d, edx
    mov r15d, ecx

    mov eax, edx
    sub eax, ecx
    mov r8d, [r12 + 4]
    dec r8d
    add eax, r8d
    shl eax, 3
    sub eax, [r12 + 8]
    mov [rsp], eax
    lea eax, [rdx + rcx]
    shl eax, 2
    add eax, 24
    sub eax, [r12 + 12]
    mov [rsp + 4], eax

    mov eax, [r12]
    imul eax, r15d
    add eax, r14d
    mov [rsp + 8], eax
    movzx ebx, byte ptr [r12 + rax + 288]

    cmp bl, '.'
    jne .Lc_not_grass
    mov eax, r14d
    shr eax, 1
    mov edx, r15d
    shr edx, 1
    add eax, edx
    mov ebp, GRASS_LIGHT
    mov edx, GRASS_DARK
    test eax, 1
    cmovnz ebp, edx
    jmp .Lc_ground
.Lc_not_grass:
    mov ebp, PATH
    mov edx, ENTRANCE
    cmp bl, '*'
    cmove ebp, edx
.Lc_ground:
    mov rdi, r13
    mov esi, [rsp]
    mov edx, [rsp + 4]
    mov ecx, ebp
    call diamond

    sub ebx, 'A'
    jb .Lc_guests
    movzx eax, byte ptr [r12 + rbx + 24]
    mov ecx, 4
    cmp eax, ecx
    cmova eax, ecx
    lea rdx, [rip + ride_colors]
    mov ebp, [rdx + rax*4]

    movzx eax, bpl
    lea eax, [rax + rax*2]
    shr eax, 2
    mov ecx, ebp
    shr ecx, 8
    movzx ecx, cl
    lea ecx, [rcx + rcx*2]
    shr ecx, 2
    shl ecx, 8
    or eax, ecx
    mov ecx, ebp
    shr ecx, 16
    movzx ecx, cl
    lea ecx, [rcx + rcx*2]
    shr ecx, 2
    shl ecx, 16
    or eax, ecx
    mov [rsp + 12], eax
    mov eax, ebp
    shr eax, 1
    and eax, 0x7F7F7F
    mov [rsp + 16], eax

    xor ebx, ebx
.Lc_side:
    lea rax, [rip + column_top]
    movzx r8d, byte ptr [rax + rbx]
    mov edx, [rsp + 4]
    add edx, r8d
    sub edx, 12
    neg r8d
    lea r8d, [r8*2 + 20]
    mov esi, [rsp]
    add esi, ebx
    mov ecx, 1
    mov r9d, [rsp + 12]
    cmp ebx, 8
    jb .Lc_side_draw
    mov r9d, [rsp + 16]
.Lc_side_draw:
    mov rdi, r13
    call rect
    inc ebx
    cmp ebx, 16
    jb .Lc_side

    mov rdi, r13
    mov esi, [rsp]
    mov edx, [rsp + 4]
    sub edx, 12
    mov ecx, ebp
    call diamond

.Lc_guests:
    xor ebx, ebx
.Lg_loop:
    movzx eax, byte ptr [r12 + rbx*4 + 34]
    dec eax
    cmp eax, 2
    ja .Lg_next
    movzx edx, word ptr [r12 + rbx*4 + 32]
    cmp edx, [rsp + 8]
    jne .Lg_next
    lea rdx, [rip + guest_colors]
    mov ebp, [rdx + rax*4]
    mov r14d, ebx
    and r14d, 3
    add r14d, r14d
    add r14d, [rsp]
    add r14d, 3
    mov r15d, ebx
    shr r15d, 2
    and r15d, 1
    add r15d, [rsp + 4]
    sub r15d, 3

    mov rdi, r13
    lea esi, [r14 + 1]
    mov edx, r15d
    mov ecx, 2
    mov r8d, 2
    mov r9d, SKIN
    call rect
    mov rdi, r13
    mov esi, r14d
    lea edx, [r15 + 2]
    mov ecx, 4
    mov r8d, 1
    mov r9d, ebp
    call rect
    mov rdi, r13
    lea esi, [r14 + 1]
    lea edx, [r15 + 3]
    mov ecx, 2
    mov r8d, 2
    mov r9d, ebp
    call rect
    mov rdi, r13
    mov esi, r14d
    lea edx, [r15 + 5]
    mov ecx, 1
    mov r8d, 2
    mov r9d, LEGS
    call rect
    mov rdi, r13
    lea esi, [r14 + 3]
    lea edx, [r15 + 5]
    mov ecx, 1
    mov r8d, 2
    mov r9d, LEGS
    call rect
.Lg_next:
    inc ebx
    cmp ebx, 64
    jb .Lg_loop

    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size draw_cell, .-draw_cell

# render_frame(view, fb)
.globl render_frame
.type render_frame,@function
render_frame:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    mov r12, rdi
    mov r13, rsi

    mov rdi, r13
    mov ecx, 256000
.Lf_sky:
    mov word ptr [rdi], 0x1E1C
    mov byte ptr [rdi + 2], 0x2E
    add rdi, 3
    dec ecx
    jnz .Lf_sky

    mov eax, [r12]
    mov [rsp], eax
    mov edx, [r12 + 4]
    mov [rsp + 4], edx
    lea eax, [rax + rdx - 2]
    mov [rsp + 8], eax

    xor r14d, r14d
.Lf_diag:
    mov eax, r14d
    mov edx, [rsp + 4]
    dec edx
    sub eax, edx
    xor ecx, ecx
    test eax, eax
    cmovs eax, ecx
    mov r15d, eax
    mov eax, [rsp]
    dec eax
    cmp eax, r14d
    cmovg eax, r14d
    mov [rsp + 12], eax
.Lf_cell:
    cmp r15d, [rsp + 12]
    jg .Lf_diag_next
    mov rdi, r12
    mov rsi, r13
    mov edx, r15d
    mov ecx, r14d
    sub ecx, r15d
    call draw_cell
    inc r15d
    jmp .Lf_cell
.Lf_diag_next:
    inc r14d
    cmp r14d, [rsp + 8]
    jle .Lf_diag

    mov eax, [r12 + 16]
    mov r8d, 10
    xor ecx, ecx
.Lf_digits:
    xor edx, edx
    div r8d
    mov [rsp + rcx + 16], dl
    inc ecx
    test eax, eax
    jnz .Lf_digits
    mov r14d, ecx

    xor r15d, r15d
.Lf_tick_digit:
    mov eax, r14d
    sub eax, r15d
    dec eax
    movzx eax, byte ptr [rsp + rax + 16]
    lea eax, [rax + rax*4]
    mov [rsp + 32], eax
    xor ebx, ebx
.Lf_tick_row:
    lea rdx, [rip + glyphs]
    mov eax, [rsp + 32]
    add eax, ebx
    movzx ebp, byte ptr [rdx + rax]
    xor r12d, r12d
.Lf_tick_col:
    test ebp, 4
    jz .Lf_tick_col_next
    mov rdi, r13
    lea esi, [r15*8 + 4]
    lea esi, [rsi + r12*2]
    lea edx, [rbx*2 + 4]
    mov ecx, 2
    mov r8d, 2
    mov r9d, TEXT
    call rect
.Lf_tick_col_next:
    shl ebp, 1
    inc r12d
    cmp r12d, 3
    jb .Lf_tick_col
    inc ebx
    cmp ebx, 5
    jb .Lf_tick_row
    inc r15d
    cmp r15d, r14d
    jb .Lf_tick_digit

    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size render_frame, .-render_frame
