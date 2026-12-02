.intel_syntax noprefix

.equ INCAP, 8388608
.equ INPAD, 256
.equ OUTCAP, 33619968
.equ WSIZE, 32768
.equ FASTBITS, 10
.equ FASTMASK, 1023
.equ H_COUNT, 0
.equ H_OFFS, 32
.equ H_SYMS, 64
.equ H_FAST, 704
.equ HSIZE, 2752

.section .note.GNU-stack,"",@progbits

.section .rodata
lbase:
    .short 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31
    .short 35,43,51,59,67,83,99,115,131,163,195,227,258
lext:
    .byte 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2
    .byte 3,3,3,3,4,4,4,4,5,5,5,5,0
    .balign 2
dbase:
    .short 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193
    .short 257,385,513,769,1025,1537,2049,3073,4097,6145
    .short 8193,12289,16385,24577
dext:
    .byte 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6
    .byte 7,7,8,8,9,9,10,10,11,11,12,12,13,13
clorder:
    .byte 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15

.section .bss
    .balign 64
inbuf:   .skip INCAP + INPAD
    .balign 64
outbuf:  .skip OUTCAP
    .balign 64
h_cl:    .skip HSIZE
h_lit:   .skip HSIZE
h_dist:  .skip HSIZE
h_flit:  .skip HSIZE
h_fdist: .skip HSIZE
    .balign 8
inlen:   .skip 8
bitpos:  .skip 8
outpos:  .skip 8
lens:    .skip 336
cllens:  .skip 24

.section .text
.globl _start

_start:
    call read_input
    test eax, eax
    jnz .Lstart_fail
    call inflate
    test eax, eax
    jnz .Lstart_fail
    lea rdi, [rip + outbuf]
    mov rsi, [rip + outpos]
    call write_all
    test eax, eax
    jnz .Lstart_fail
    mov edi, 0
    mov eax, 60
    syscall
.Lstart_fail:
    mov edi, 1
    mov eax, 60
    syscall

read_input:
    push rbx
    xor ebx, ebx
.Lread_loop:
    mov edx, INCAP
    sub rdx, rbx
    jz .Lread_done
    lea rsi, [rip + inbuf]
    add rsi, rbx
    mov edi, 0
    mov eax, 0
    syscall
    test rax, rax
    jz .Lread_done
    js .Lread_fail
    add rbx, rax
    jmp .Lread_loop
.Lread_done:
    mov [rip + inlen], rbx
    xor eax, eax
    pop rbx
    ret
.Lread_fail:
    mov eax, 1
    pop rbx
    ret

write_all:
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
.Lwrite_loop:
    test r12, r12
    jz .Lwrite_ok
    mov edi, 1
    mov rsi, rbx
    mov rdx, r12
    mov eax, 1
    syscall
    test rax, rax
    jle .Lwrite_fail
    add rbx, rax
    sub r12, rax
    jmp .Lwrite_loop
.Lwrite_ok:
    xor eax, eax
    pop r12
    pop rbx
    ret
.Lwrite_fail:
    mov eax, 1
    pop r12
    pop rbx
    ret

flush_window:
    push rbx
    mov rbx, [rip + outpos]
    lea rdi, [rip + outbuf]
    lea rsi, [rbx - WSIZE]
    call write_all
    test eax, eax
    jnz .Lflush_done
    lea rdi, [rip + outbuf]
    lea rsi, [rdi + rbx - WSIZE]
    mov ecx, WSIZE
    rep movsb
    mov qword ptr [rip + outpos], WSIZE
    xor eax, eax
.Lflush_done:
    pop rbx
    ret

getbits:
    mov rax, [rip + bitpos]
    mov rdx, rax
    shr rdx, 3
    lea rsi, [rip + inbuf]
    mov rsi, [rsi + rdx]
    mov ecx, eax
    and ecx, 7
    shr rsi, cl
    mov ecx, edi
    add rax, rcx
    mov [rip + bitpos], rax
    mov eax, 1
    shl eax, cl
    dec eax
    and eax, esi
    ret

decode:
    mov r8, [rip + bitpos]
    mov rdx, r8
    shr rdx, 3
    lea rsi, [rip + inbuf]
    mov rsi, [rsi + rdx]
    mov ecx, r8d
    and ecx, 7
    shr rsi, cl
    mov eax, esi
    and eax, FASTMASK
    movzx eax, word ptr [rdi + H_FAST + rax*2]
    test eax, eax
    jz .Ldecode_slow
    mov ecx, eax
    and ecx, 15
    add r8, rcx
    mov [rip + bitpos], r8
    shr eax, 4
    ret
.Ldecode_slow:
    xor edx, edx
    xor r9d, r9d
    xor r10d, r10d
    mov ecx, 1
.Ldecode_bit:
    mov eax, esi
    and eax, 1
    or edx, eax
    shr rsi, 1
    movzx eax, word ptr [rdi + H_COUNT + rcx*2]
    mov r11d, edx
    sub r11d, r9d
    cmp r11d, eax
    jb .Ldecode_found
    add r10d, eax
    add r9d, eax
    add r9d, r9d
    add edx, edx
    inc ecx
    cmp ecx, 15
    jbe .Ldecode_bit
    mov eax, -1
    ret
.Ldecode_found:
    add r10d, r11d
    movzx eax, word ptr [rdi + H_SYMS + r10*2]
    add r8, rcx
    mov [rip + bitpos], r8
    ret

build:
    push rbx
    push r12
    push r13
    push r14
    push r15
    xor eax, eax
    mov [rdi + H_COUNT], rax
    mov [rdi + H_COUNT + 8], rax
    mov [rdi + H_COUNT + 16], rax
    mov [rdi + H_COUNT + 24], rax
    xor r8d, r8d
.Lbuild_count:
    cmp r8d, edx
    jae .Lbuild_counted
    movzx eax, byte ptr [rsi + r8]
    inc word ptr [rdi + H_COUNT + rax*2]
    inc r8d
    jmp .Lbuild_count
.Lbuild_counted:
    mov r9d, 1
    xor r10d, r10d
    mov r8d, 1
.Lbuild_left:
    add r9d, r9d
    movzx eax, word ptr [rdi + H_COUNT + r8*2]
    test eax, eax
    jz .Lbuild_left_next
    mov r10d, r8d
.Lbuild_left_next:
    sub r9d, eax
    js .Lbuild_bad
    inc r8d
    cmp r8d, 15
    jbe .Lbuild_left
    test r10d, r10d
    jnz .Lbuild_nonempty
    test ecx, ecx
    jz .Lbuild_bad
    jmp .Lbuild_offsets
.Lbuild_nonempty:
    test r9d, r9d
    jz .Lbuild_offsets
    test ecx, ecx
    jz .Lbuild_bad
    cmp r10d, 1
    jne .Lbuild_bad
.Lbuild_offsets:
    xor eax, eax
    mov r8d, 1
.Lbuild_offs_loop:
    mov [rdi + H_OFFS + r8*2], ax
    add ax, [rdi + H_COUNT + r8*2]
    inc r8d
    cmp r8d, 15
    jbe .Lbuild_offs_loop
    xor r8d, r8d
.Lbuild_syms:
    cmp r8d, edx
    jae .Lbuild_clear
    movzx eax, byte ptr [rsi + r8]
    test eax, eax
    jz .Lbuild_syms_next
    movzx r9d, word ptr [rdi + H_OFFS + rax*2]
    mov [rdi + H_SYMS + r9*2], r8w
    inc r9d
    mov [rdi + H_OFFS + rax*2], r9w
.Lbuild_syms_next:
    inc r8d
    jmp .Lbuild_syms
.Lbuild_clear:
    xor eax, eax
    xor r8d, r8d
.Lbuild_clear_loop:
    mov [rdi + H_FAST + r8*8], rax
    inc r8d
    cmp r8d, 256
    jb .Lbuild_clear_loop
    xor r11d, r11d
    xor r12d, r12d
    mov r13d, 1
.Lbuild_len:
    movzx r14d, word ptr [rdi + H_COUNT + r13*2]
.Lbuild_sym:
    test r14d, r14d
    jz .Lbuild_len_next
    movzx r15d, word ptr [rdi + H_SYMS + r12*2]
    inc r12d
    xor eax, eax
    mov r8d, r11d
    mov ecx, r13d
.Lbuild_rev:
    add eax, eax
    mov r9d, r8d
    and r9d, 1
    or eax, r9d
    shr r8d, 1
    dec ecx
    jnz .Lbuild_rev
    shl r15d, 4
    or r15d, r13d
    mov ecx, r13d
    mov r9d, 1
    shl r9d, cl
.Lbuild_fill:
    cmp eax, FASTMASK
    ja .Lbuild_filled
    mov [rdi + H_FAST + rax*2], r15w
    add eax, r9d
    jmp .Lbuild_fill
.Lbuild_filled:
    inc r11d
    dec r14d
    jmp .Lbuild_sym
.Lbuild_len_next:
    add r11d, r11d
    inc r13d
    cmp r13d, FASTBITS
    jbe .Lbuild_len
    xor eax, eax
    jmp .Lbuild_ret
.Lbuild_bad:
    mov eax, 1
.Lbuild_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

codes:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rbx, rdi
    mov rbp, rsi
    lea r12, [rip + outbuf]
    mov r13, [rip + inlen]
    shl r13, 3
.Lcodes_loop:
    cmp [rip + bitpos], r13
    ja .Lcodes_bad
    cmp qword ptr [rip + outpos], OUTCAP - 258
    jbe .Lcodes_decode
    call flush_window
    test eax, eax
    jnz .Lcodes_bad
.Lcodes_decode:
    mov rdi, rbx
    call decode
    cmp eax, 256
    jb .Lcodes_literal
    je .Lcodes_end
    sub eax, 257
    cmp eax, 29
    jae .Lcodes_bad
    lea rcx, [rip + lbase]
    movzx r14d, word ptr [rcx + rax*2]
    lea rcx, [rip + lext]
    movzx edi, byte ptr [rcx + rax]
    call getbits
    add r14d, eax
    mov rdi, rbp
    call decode
    cmp eax, 30
    jae .Lcodes_bad
    lea rcx, [rip + dbase]
    movzx r15d, word ptr [rcx + rax*2]
    lea rcx, [rip + dext]
    movzx edi, byte ptr [rcx + rax]
    call getbits
    add r15d, eax
    mov rax, [rip + outpos]
    cmp r15, rax
    ja .Lcodes_bad
    lea rdi, [r12 + rax]
    mov rsi, rdi
    sub rsi, r15
    mov ecx, r14d
    add rax, r14
    mov [rip + outpos], rax
.Lcodes_copy:
    movzx edx, byte ptr [rsi]
    mov [rdi], dl
    inc rsi
    inc rdi
    dec ecx
    jnz .Lcodes_copy
    jmp .Lcodes_loop
.Lcodes_literal:
    mov rcx, [rip + outpos]
    mov [r12 + rcx], al
    inc rcx
    mov [rip + outpos], rcx
    jmp .Lcodes_loop
.Lcodes_end:
    xor eax, eax
    jmp .Lcodes_ret
.Lcodes_bad:
    mov eax, 1
.Lcodes_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

inflate:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    lea rdi, [rip + lens]
    xor ecx, ecx
.Linf_fix_lit:
    mov eax, 8
    cmp ecx, 144
    jb .Linf_fix_store
    mov eax, 9
    cmp ecx, 256
    jb .Linf_fix_store
    mov eax, 7
    cmp ecx, 280
    jb .Linf_fix_store
    mov eax, 8
.Linf_fix_store:
    mov [rdi + rcx], al
    inc ecx
    cmp ecx, 288
    jb .Linf_fix_lit
    lea rdi, [rip + h_flit]
    lea rsi, [rip + lens]
    mov edx, 288
    mov ecx, 1
    call build
    lea rdi, [rip + lens]
    xor ecx, ecx
.Linf_fix_dist:
    mov byte ptr [rdi + rcx], 5
    inc ecx
    cmp ecx, 32
    jb .Linf_fix_dist
    lea rdi, [rip + h_fdist]
    lea rsi, [rip + lens]
    mov edx, 32
    mov ecx, 1
    call build
.Linf_block:
    mov rax, [rip + bitpos]
    mov rdx, [rip + inlen]
    shl rdx, 3
    cmp rax, rdx
    ja .Linf_bad
    mov edi, 1
    call getbits
    mov r15d, eax
    mov edi, 2
    call getbits
    test eax, eax
    jz .Linf_stored
    cmp eax, 1
    je .Linf_fixed
    cmp eax, 2
    je .Linf_dynamic
    jmp .Linf_bad

.Linf_fixed:
    lea rdi, [rip + h_flit]
    lea rsi, [rip + h_fdist]
    call codes
    test eax, eax
    jnz .Linf_bad
    jmp .Linf_next

.Linf_stored:
    mov rax, [rip + bitpos]
    add rax, 7
    shr rax, 3
    lea rdx, [rax + 4]
    cmp rdx, [rip + inlen]
    ja .Linf_bad
    lea rsi, [rip + inbuf]
    movzx ecx, word ptr [rsi + rax]
    movzx edx, word ptr [rsi + rax + 2]
    xor edx, 0xffff
    cmp ecx, edx
    jne .Linf_bad
    add rax, 4
    lea rdx, [rax + rcx]
    cmp rdx, [rip + inlen]
    ja .Linf_bad
    shl rdx, 3
    mov [rip + bitpos], rdx
    lea r12, [rsi + rax]
    mov r13, rcx
.Linf_stored_copy:
    test r13, r13
    jz .Linf_next
    mov rax, [rip + outpos]
    mov rcx, OUTCAP
    sub rcx, rax
    jnz .Linf_stored_room
    call flush_window
    test eax, eax
    jnz .Linf_bad
    jmp .Linf_stored_copy
.Linf_stored_room:
    cmp rcx, r13
    cmova rcx, r13
    lea rdi, [rip + outbuf]
    add rdi, rax
    mov rsi, r12
    add r12, rcx
    sub r13, rcx
    add rax, rcx
    mov [rip + outpos], rax
    rep movsb
    jmp .Linf_stored_copy

.Linf_dynamic:
    mov edi, 5
    call getbits
    lea r12d, [rax + 257]
    mov edi, 5
    call getbits
    lea r13d, [rax + 1]
    mov edi, 4
    call getbits
    lea r14d, [rax + 4]
    cmp r12d, 286
    ja .Linf_bad
    cmp r13d, 30
    ja .Linf_bad
    lea rdi, [rip + cllens]
    xor eax, eax
    mov [rdi], rax
    mov [rdi + 8], rax
    mov [rdi + 16], rax
    xor ebx, ebx
.Linf_cl_read:
    cmp ebx, r14d
    jae .Linf_cl_build
    mov edi, 3
    call getbits
    lea rcx, [rip + clorder]
    movzx ecx, byte ptr [rcx + rbx]
    lea rdx, [rip + cllens]
    mov [rdx + rcx], al
    inc ebx
    jmp .Linf_cl_read
.Linf_cl_build:
    lea rdi, [rip + h_cl]
    lea rsi, [rip + cllens]
    mov edx, 19
    xor ecx, ecx
    call build
    test eax, eax
    jnz .Linf_bad
    lea r14d, [r12 + r13]
    xor ebx, ebx
.Linf_len_read:
    cmp ebx, r14d
    jae .Linf_len_done
    mov rax, [rip + bitpos]
    mov rdx, [rip + inlen]
    shl rdx, 3
    cmp rax, rdx
    ja .Linf_bad
    lea rdi, [rip + h_cl]
    call decode
    cmp eax, 16
    jb .Linf_len_single
    cmp eax, 18
    ja .Linf_bad
    je .Linf_len_r18
    cmp eax, 17
    je .Linf_len_r17
    test ebx, ebx
    jz .Linf_bad
    lea rcx, [rip + lens]
    movzx ebp, byte ptr [rcx + rbx - 1]
    mov edi, 2
    call getbits
    add eax, 3
    jmp .Linf_len_repeat
.Linf_len_r17:
    xor ebp, ebp
    mov edi, 3
    call getbits
    add eax, 3
    jmp .Linf_len_repeat
.Linf_len_r18:
    xor ebp, ebp
    mov edi, 7
    call getbits
    add eax, 11
.Linf_len_repeat:
    lea ecx, [rbx + rax]
    cmp ecx, r14d
    ja .Linf_bad
    lea rdx, [rip + lens]
.Linf_len_fill:
    mov [rdx + rbx], bpl
    inc ebx
    dec eax
    jnz .Linf_len_fill
    jmp .Linf_len_read
.Linf_len_single:
    lea rcx, [rip + lens]
    mov [rcx + rbx], al
    inc ebx
    jmp .Linf_len_read
.Linf_len_done:
    lea rcx, [rip + lens]
    cmp byte ptr [rcx + 256], 0
    je .Linf_bad
    lea rdi, [rip + h_lit]
    lea rsi, [rip + lens]
    mov edx, r12d
    mov ecx, 1
    call build
    test eax, eax
    jnz .Linf_bad
    lea rdi, [rip + h_dist]
    lea rsi, [rip + lens]
    add rsi, r12
    mov edx, r13d
    mov ecx, 1
    call build
    test eax, eax
    jnz .Linf_bad
    lea rdi, [rip + h_lit]
    lea rsi, [rip + h_dist]
    call codes
    test eax, eax
    jnz .Linf_bad

.Linf_next:
    test r15d, r15d
    jz .Linf_block
    mov rax, [rip + bitpos]
    mov rdx, [rip + inlen]
    shl rdx, 3
    cmp rax, rdx
    ja .Linf_bad
    xor eax, eax
    jmp .Linf_ret
.Linf_bad:
    mov eax, 1
.Linf_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
