.intel_syntax noprefix
.section .note.GNU-stack,"",@progbits

.section .rodata
dia_start:  .byte 6,4,2,0,0,2,4,6
dia_len:    .byte 4,8,12,16,16,12,8,4
col_top:    .byte 3,3,2,2,1,1,0,0,0,0,1,1,2,2,3,3
col_bot:    .byte 4,4,5,5,6,6,7,7,7,7,6,6,5,5,4,4
.balign 4
ride_colors:
    .long 0xC8785A, 0x40C4E8, 0x8C50E2, 0xBAC860, 0x808080
guest_colors:
    .long 0xFAFAFA, 0xA09696, 0x78D6FF
sprite_tab:
    .byte 0,1,2,0
    .long 0xA0C4F0
    .byte 1,1,2,0
    .long 0xA0C4F0
    .byte 2,0,4,0
    .long 0
    .byte 3,1,2,0
    .long 0
    .byte 4,1,2,0
    .long 0
    .byte 5,0,1,0
    .long 0x463C3C
    .byte 5,3,1,0
    .long 0x463C3C
    .byte 6,0,1,0
    .long 0x463C3C
    .byte 6,3,1,0
    .long 0x463C3C
glyphs:
    .byte 7,5,5,5,7
    .byte 2,6,2,2,7
    .byte 7,1,7,4,7
    .byte 7,1,7,1,7
    .byte 5,5,7,1,1
    .byte 7,4,7,1,7
    .byte 7,4,7,5,7
    .byte 7,1,2,2,2
    .byte 7,5,7,5,7
    .byte 7,5,7,1,7

.text

# span(fb, px, py, len, color)
.type span,@function
span:
    test ecx, ecx
    jle .Lspan_done
    cmp edx, 400
    jae .Lspan_done
    imul eax, edx, 640
    mov r9d, r8d
    shr r9d, 16
.Lspan_loop:
    cmp esi, 640
    jae .Lspan_next
    lea r10d, [rax + rsi]
    lea r10, [r10 + r10*2]
    mov [rdi + r10], r8w
    mov [rdi + r10 + 2], r9b
.Lspan_next:
    inc esi
    dec ecx
    jnz .Lspan_loop
.Lspan_done:
    ret
.size span, .-span

# vspan(fb, px, py, len, color)
.type vspan,@function
vspan:
    test ecx, ecx
    jle .Lvspan_done
    cmp esi, 640
    jae .Lvspan_done
    mov r9d, r8d
    shr r9d, 16
.Lvspan_loop:
    cmp edx, 400
    jae .Lvspan_next
    imul eax, edx, 640
    add eax, esi
    lea rax, [rax + rax*2]
    mov [rdi + rax], r8w
    mov [rdi + rax + 2], r9b
.Lvspan_next:
    inc edx
    dec ecx
    jnz .Lvspan_loop
.Lvspan_done:
    ret
.size vspan, .-vspan

# diamond(fb, sx, sy, color)
.type diamond,@function
diamond:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    mov r14d, ecx
    xor ebp, ebp
.Ldia_loop:
    lea rax, [rip + dia_start]
    movzx esi, byte ptr [rax + rbp]
    add esi, r12d
    lea rax, [rip + dia_len]
    movzx ecx, byte ptr [rax + rbp]
    lea edx, [r13 + rbp]
    mov r8d, r14d
    mov rdi, rbx
    call span
    inc ebp
    cmp ebp, 8
    jb .Ldia_loop
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size diamond, .-diamond

# sides(fb, sx, sy, left_color, right_color)
.type sides,@function
sides:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    mov r14d, ecx
    mov r15d, r8d
    xor ebp, ebp
.Lsides_loop:
    lea rax, [rip + col_top]
    movzx edx, byte ptr [rax + rbp]
    lea rax, [rip + col_bot]
    movzx ecx, byte ptr [rax + rbp]
    sub ecx, edx
    add ecx, 13
    add edx, r13d
    sub edx, 12
    lea esi, [r12 + rbp]
    mov r8d, r14d
    cmp ebp, 8
    cmovae r8d, r15d
    mov rdi, rbx
    call vspan
    inc ebp
    cmp ebp, 16
    jb .Lsides_loop
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size sides, .-sides

# sprite(fb, x0, y0, body_color)
.type sprite,@function
sprite:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    mov r14d, ecx
    xor ebp, ebp
.Lsprite_loop:
    lea rax, [rip + sprite_tab]
    movzx edx, byte ptr [rax + rbp*8]
    add edx, r13d
    movzx esi, byte ptr [rax + rbp*8 + 1]
    add esi, r12d
    movzx ecx, byte ptr [rax + rbp*8 + 2]
    mov r8d, dword ptr [rax + rbp*8 + 4]
    test r8d, r8d
    cmovz r8d, r14d
    mov rdi, rbx
    call span
    inc ebp
    cmp ebp, 9
    jb .Lsprite_loop
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size sprite, .-sprite

# glyph(fb, px, digit)
.type glyph,@function
glyph:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    lea rax, [rip + glyphs]
    lea edx, [rdx + rdx*4]
    lea r13, [rax + rdx]
    xor ebp, ebp
.Lglyph_row:
    movzx r15d, byte ptr [r13 + rbp]
    xor r14d, r14d
.Lglyph_col:
    mov ecx, 2
    sub ecx, r14d
    bt r15d, ecx
    jnc .Lglyph_next
    lea esi, [r12 + r14*2]
    lea edx, [rbp*2 + 4]
    mov ecx, 2
    mov r8d, 0xF0F0F0
    mov rdi, rbx
    call span
    lea esi, [r12 + r14*2]
    lea edx, [rbp*2 + 5]
    mov ecx, 2
    mov r8d, 0xF0F0F0
    mov rdi, rbx
    call span
.Lglyph_next:
    inc r14d
    cmp r14d, 3
    jb .Lglyph_col
    inc ebp
    cmp ebp, 5
    jb .Lglyph_row
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size glyph, .-glyph

# render_frame(view, fb)
# locals: [rsp] smax, [rsp+4] xend, [rsp+8] sx, [rsp+12] sy, [rsp+16] cell, [rsp+24..33] digits
.globl render_frame
.type render_frame,@function
render_frame:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40
    mov r12, rdi
    mov r13, rsi

    mov rdi, r13
    mov ecx, 256000
.Lsky:
    mov word ptr [rdi], 0x1E1C
    mov byte ptr [rdi + 2], 46
    add rdi, 3
    dec ecx
    jnz .Lsky

    mov eax, [r12]
    mov ecx, [r12 + 4]
    lea eax, [rax + rcx - 2]
    mov [rsp], eax
    xor r14d, r14d
.Ls_loop:
    mov eax, r14d
    mov ecx, [r12 + 4]
    dec ecx
    sub eax, ecx
    xor edx, edx
    test eax, eax
    cmovs eax, edx
    mov r15d, eax
    mov eax, [r12]
    dec eax
    cmp eax, r14d
    cmova eax, r14d
    mov [rsp + 4], eax
.Lx_loop:
    cmp r15d, [rsp + 4]
    jg .Lx_done

    mov ebx, r14d
    sub ebx, r15d
    mov eax, [r12]
    imul eax, ebx
    add eax, r15d
    mov [rsp + 16], eax
    movzx ebp, byte ptr [r12 + rax + 288]
    mov eax, r15d
    sub eax, ebx
    mov ecx, [r12 + 4]
    dec ecx
    add eax, ecx
    shl eax, 3
    sub eax, [r12 + 8]
    mov [rsp + 8], eax
    lea eax, [r14*4 + 24]
    sub eax, [r12 + 12]
    mov [rsp + 12], eax

    cmp ebp, '.'
    jne .Lnot_grass
    mov eax, r15d
    shr eax, 1
    mov ecx, ebx
    shr ecx, 1
    add eax, ecx
    mov ecx, 0x488C4A
    mov edx, 0x428042
    test eax, 1
    cmovnz ecx, edx
    jmp .Lground
.Lnot_grass:
    mov ecx, 0x3E5CD6
    cmp ebp, '*'
    je .Lground
    mov ecx, 0x8CA4B0
.Lground:
    mov rdi, r13
    mov esi, [rsp + 8]
    mov edx, [rsp + 12]
    call diamond

    cmp ebp, 'A'
    jb .Lguests
    sub ebp, 'A'
    and ebp, 7
    movzx eax, byte ptr [r12 + rbp + 24]
    mov edx, 4
    cmp eax, edx
    cmova eax, edx
    lea rdx, [rip + ride_colors]
    mov eax, [rdx + rax*4]
    mov [rsp + 20], eax

    mov edx, eax
    and edx, 0xFF
    lea edx, [rdx + rdx*2]
    shr edx, 2
    mov ecx, eax
    shr ecx, 8
    and ecx, 0xFF
    lea ecx, [rcx + rcx*2]
    shr ecx, 2
    shl ecx, 8
    or edx, ecx
    mov ecx, eax
    shr ecx, 16
    and ecx, 0xFF
    lea ecx, [rcx + rcx*2]
    shr ecx, 2
    shl ecx, 16
    or ecx, edx
    mov r8d, eax
    shr r8d, 1
    and r8d, 0x7F7F7F
    mov rdi, r13
    mov esi, [rsp + 8]
    mov edx, [rsp + 12]
    call sides

    mov rdi, r13
    mov esi, [rsp + 8]
    mov edx, [rsp + 12]
    sub edx, 12
    mov ecx, [rsp + 20]
    call diamond

.Lguests:
    xor ebp, ebp
.Lg_loop:
    movzx eax, byte ptr [r12 + rbp*4 + 34]
    dec eax
    cmp eax, 2
    ja .Lg_next
    movzx edx, word ptr [r12 + rbp*4 + 32]
    cmp edx, [rsp + 16]
    jne .Lg_next
    lea rdx, [rip + guest_colors]
    mov ecx, [rdx + rax*4]
    mov esi, ebp
    and esi, 3
    add esi, esi
    add esi, [rsp + 8]
    add esi, 3
    mov edx, ebp
    shr edx, 2
    and edx, 1
    add edx, [rsp + 12]
    sub edx, 3
    mov rdi, r13
    call sprite
.Lg_next:
    inc ebp
    cmp ebp, 64
    jb .Lg_loop

    inc r15d
    jmp .Lx_loop
.Lx_done:
    inc r14d
    cmp r14d, [rsp]
    jle .Ls_loop

    mov eax, [r12 + 16]
    xor ecx, ecx
    mov r8d, 10
.Ldigits:
    xor edx, edx
    div r8d
    mov [rsp + rcx + 24], dl
    inc ecx
    test eax, eax
    jnz .Ldigits
    mov ebx, ecx
    xor r14d, r14d
.Ldraw:
    mov eax, ebx
    sub eax, r14d
    dec eax
    movzx edx, byte ptr [rsp + rax + 24]
    lea esi, [r14*8 + 4]
    mov rdi, r13
    call glyph
    inc r14d
    cmp r14d, ebx
    jb .Ldraw

    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size render_frame, .-render_frame
