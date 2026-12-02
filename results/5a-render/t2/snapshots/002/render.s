    .intel_syntax noprefix
    .text
    .globl render_frame
    .type render_frame, @function

render_frame:
    push rbp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    mov r12, rdi
    mov r13, rsi

    mov rdi, r13
    mov ecx, 256000
.Lsky:
    mov word ptr [rdi], 0x1E1C
    mov byte ptr [rdi + 2], 0x2E
    add rdi, 3
    dec ecx
    jnz .Lsky

    mov r14d, dword ptr [r12]
    mov r15d, dword ptr [r12 + 4]
    lea eax, [r14 + r15 - 2]
    mov dword ptr [rsp + 4], eax
    xor ebp, ebp
.Ls:
    mov eax, ebp
    sub eax, r15d
    inc eax
    xor ecx, ecx
    test eax, eax
    cmovs eax, ecx
    mov ebx, eax
    lea eax, [r14 - 1]
    cmp eax, ebp
    cmovg eax, ebp
    mov dword ptr [rsp + 12], eax
.Lx:
    cmp ebx, dword ptr [rsp + 12]
    jg .Lsnext

    mov eax, ebp
    sub eax, ebx
    mov dword ptr [rsp + 8], eax
    imul eax, r14d
    add eax, ebx
    mov dword ptr [rsp + 16], eax

    mov eax, ebx
    sub eax, dword ptr [rsp + 8]
    add eax, r15d
    dec eax
    shl eax, 3
    sub eax, dword ptr [r12 + 8]
    mov dword ptr [rsp + 20], eax

    lea eax, [rbp * 4 + 24]
    sub eax, dword ptr [r12 + 12]
    mov dword ptr [rsp + 24], eax

    mov eax, dword ptr [rsp + 16]
    movzx eax, byte ptr [r12 + rax + 288]
    mov dword ptr [rsp + 28], eax

    mov ecx, 0x8CA4B0
    cmp eax, 0x2A
    jne .Lnotent
    mov ecx, 0x3E5CD6
.Lnotent:
    cmp eax, 0x2E
    jne .Lground
    mov eax, ebx
    shr eax, 1
    mov edx, dword ptr [rsp + 8]
    shr edx, 1
    add eax, edx
    mov ecx, 0x488C4A
    test eax, 1
    jz .Lground
    mov ecx, 0x428042
.Lground:
    mov rdi, r13
    mov esi, dword ptr [rsp + 20]
    mov edx, dword ptr [rsp + 24]
    call draw_diamond

    mov eax, dword ptr [rsp + 28]
    cmp eax, 0x41
    jb .Lguests
    sub eax, 0x41
    movzx eax, byte ptr [r12 + rax + 24]
    lea rdx, [rip + ride_colours]
    mov ecx, dword ptr [rdx + rax * 4]
    mov dword ptr [rsp + 28], ecx
    mov rdi, r13
    mov esi, dword ptr [rsp + 20]
    mov edx, dword ptr [rsp + 24]
    call draw_sides
    mov rdi, r13
    mov esi, dword ptr [rsp + 20]
    mov edx, dword ptr [rsp + 24]
    sub edx, 12
    mov ecx, dword ptr [rsp + 28]
    call draw_diamond

.Lguests:
    mov dword ptr [rsp + 32], 0
.Lg:
    mov eax, dword ptr [rsp + 32]
    movzx ecx, byte ptr [r12 + rax * 4 + 34]
    dec ecx
    cmp ecx, 2
    ja .Lgnext
    movzx edx, word ptr [r12 + rax * 4 + 32]
    cmp edx, dword ptr [rsp + 16]
    jne .Lgnext
    lea rdx, [rip + guest_colours]
    mov ecx, dword ptr [rdx + rcx * 4]
    mov esi, eax
    and esi, 3
    lea esi, [rsi * 2 + 3]
    add esi, dword ptr [rsp + 20]
    mov edx, eax
    shr edx, 2
    and edx, 1
    add edx, dword ptr [rsp + 24]
    sub edx, 3
    mov rdi, r13
    call draw_guest
.Lgnext:
    inc dword ptr [rsp + 32]
    cmp dword ptr [rsp + 32], 64
    jl .Lg

    inc ebx
    jmp .Lx
.Lsnext:
    inc ebp
    cmp ebp, dword ptr [rsp + 4]
    jle .Ls

    mov eax, dword ptr [r12 + 16]
    xor ecx, ecx
    mov r8d, 10
.Ldiv:
    xor edx, edx
    div r8d
    mov byte ptr [rsp + rcx + 40], dl
    inc ecx
    test eax, eax
    jnz .Ldiv

    mov ebp, ecx
    xor ebx, ebx
.Lk:
    mov eax, ebp
    sub eax, ebx
    dec eax
    movzx edx, byte ptr [rsp + rax + 40]
    lea esi, [rbx * 8 + 4]
    mov rdi, r13
    call draw_digit
    inc ebx
    cmp ebx, ebp
    jl .Lk

    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
    .size render_frame, .-render_frame

    .type fill_span, @function
fill_span:
    cmp edx, 0
    jl .Lfs_done
    cmp edx, 400
    jge .Lfs_done
    movsxd rsi, esi
    mov eax, ecx
    lea r9, [rsi + rax]
    test rsi, rsi
    jns .Lfs_left
    xor esi, esi
.Lfs_left:
    cmp r9, 640
    jle .Lfs_right
    mov r9d, 640
.Lfs_right:
    cmp rsi, r9
    jge .Lfs_done
    imul edx, edx, 640
    add rdx, rsi
    lea rdx, [rdx + rdx * 2]
    add rdx, rdi
    sub r9, rsi
    mov eax, r8d
    shr eax, 16
.Lfs_loop:
    mov word ptr [rdx], r8w
    mov byte ptr [rdx + 2], al
    add rdx, 3
    dec r9
    jnz .Lfs_loop
.Lfs_done:
    ret
    .size fill_span, .-fill_span

    .type vspan, @function
vspan:
    cmp esi, 0
    jl .Lvs_done
    cmp esi, 640
    jge .Lvs_done
    mov esi, esi
    movsxd rdx, edx
    mov eax, ecx
    lea r9, [rdx + rax]
    test rdx, rdx
    jns .Lvs_top
    xor edx, edx
.Lvs_top:
    cmp r9, 400
    jle .Lvs_bottom
    mov r9d, 400
.Lvs_bottom:
    cmp rdx, r9
    jge .Lvs_done
    sub r9, rdx
    imul rdx, rdx, 640
    add rdx, rsi
    lea rdx, [rdx + rdx * 2]
    add rdx, rdi
    mov eax, r8d
    shr eax, 16
.Lvs_loop:
    mov word ptr [rdx], r8w
    mov byte ptr [rdx + 2], al
    add rdx, 1920
    dec r9
    jnz .Lvs_loop
.Lvs_done:
    ret
    .size vspan, .-vspan

    .type draw_diamond, @function
draw_diamond:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13d, esi
    mov r14d, edx
    mov r15d, ecx
    xor ebx, ebx
.Ldd_row:
    lea rax, [rip + diamond_start]
    movzx esi, byte ptr [rax + rbx]
    add esi, r13d
    movzx ecx, byte ptr [rax + rbx + 8]
    lea edx, [r14 + rbx]
    mov rdi, r12
    mov r8d, r15d
    call fill_span
    inc ebx
    cmp ebx, 8
    jl .Ldd_row
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size draw_diamond, .-draw_diamond

    .type draw_sides, @function
draw_sides:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov r12, rdi
    mov r13d, esi
    mov r14d, edx

    mov eax, ecx
    and eax, 0xFF
    lea eax, [rax + rax * 2]
    shr eax, 2
    mov r9d, ecx
    shr r9d, 8
    and r9d, 0xFF
    lea r9d, [r9 + r9 * 2]
    shr r9d, 2
    shl r9d, 8
    or eax, r9d
    mov r9d, ecx
    shr r9d, 16
    and r9d, 0xFF
    lea r9d, [r9 + r9 * 2]
    shr r9d, 2
    shl r9d, 16
    or eax, r9d
    mov r15d, eax

    mov ebp, ecx
    shr ebp, 1
    and ebp, 0x7F7F7F

    xor ebx, ebx
.Lds_col:
    lea rax, [rip + column_top]
    movzx eax, byte ptr [rax + rbx]
    lea edx, [r14 + rax - 12]
    mov ecx, 20
    sub ecx, eax
    sub ecx, eax
    lea esi, [r13 + rbx]
    mov r8d, r15d
    cmp ebx, 8
    cmovge r8d, ebp
    mov rdi, r12
    call vspan
    inc ebx
    cmp ebx, 16
    jl .Lds_col

    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
    .size draw_sides, .-draw_sides

    .type draw_guest, @function
draw_guest:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13d, esi
    mov r14d, edx
    mov r15d, ecx
    xor ebx, ebx
.Ldg_px:
    lea rax, [rip + guest_sprite]
    movzx eax, byte ptr [rax + rbx]
    test eax, eax
    jz .Ldg_next
    mov r8d, r15d
    cmp eax, 1
    jne .Ldg_notskin
    mov r8d, 0xA0C4F0
.Ldg_notskin:
    cmp eax, 3
    jne .Ldg_notlegs
    mov r8d, 0x463C3C
.Ldg_notlegs:
    mov esi, ebx
    and esi, 3
    add esi, r13d
    mov edx, ebx
    shr edx, 2
    add edx, r14d
    mov ecx, 1
    mov rdi, r12
    call fill_span
.Ldg_next:
    inc ebx
    cmp ebx, 28
    jl .Ldg_px
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size draw_guest, .-draw_guest

    .type draw_digit, @function
draw_digit:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r13d, esi
    lea r14, [rip + digit_glyphs]
    lea edx, [rdx + rdx * 4]
    add r14, rdx
    xor r15d, r15d
.Ldig_row:
    xor ebx, ebx
.Ldig_col:
    movzx eax, byte ptr [r14 + r15]
    mov ecx, 2
    sub ecx, ebx
    shr eax, cl
    test eax, 1
    jz .Ldig_next
    mov rdi, r12
    lea esi, [r13 + rbx * 2]
    lea edx, [r15 * 2 + 4]
    mov ecx, 2
    mov r8d, 0xF0F0F0
    call fill_span
    mov rdi, r12
    lea esi, [r13 + rbx * 2]
    lea edx, [r15 * 2 + 5]
    mov ecx, 2
    mov r8d, 0xF0F0F0
    call fill_span
.Ldig_next:
    inc ebx
    cmp ebx, 3
    jl .Ldig_col
    inc r15d
    cmp r15d, 5
    jl .Ldig_row
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size draw_digit, .-draw_digit

    .section .rodata
diamond_start:
    .byte 6, 4, 2, 0, 0, 2, 4, 6
diamond_len:
    .byte 4, 8, 12, 16, 16, 12, 8, 4
column_top:
    .byte 3, 3, 2, 2, 1, 1, 0, 0, 0, 0, 1, 1, 2, 2, 3, 3
guest_sprite:
    .byte 0, 1, 1, 0
    .byte 0, 1, 1, 0
    .byte 2, 2, 2, 2
    .byte 0, 2, 2, 0
    .byte 0, 2, 2, 0
    .byte 3, 0, 0, 3
    .byte 3, 0, 0, 3
digit_glyphs:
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
ride_colours:
    .long 0xC8785A, 0x40C4E8, 0x8C50E2, 0xBAC860, 0x808080
guest_colours:
    .long 0xFAFAFA, 0xA09696, 0x78D6FF

    .section .note.GNU-stack,"",@progbits
