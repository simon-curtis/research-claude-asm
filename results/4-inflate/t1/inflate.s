.intel_syntax noprefix

.set INCAP, 8388608
.set INPAD, 8192
.set OUTCAP, 4194304
.set WIN, 32768
.set T_COUNT, 1024
.set T_SYM, 1056
.set T_SIZE, 1632

.section .rodata
lbase:  .short 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258
dbase:  .short 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577
lext:   .byte 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0
dext:   .byte 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13
clorder: .byte 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15

.section .bss
.align 64
inbuf:     .skip INCAP+INPAD
outbuf:    .skip OUTCAP
inlen:     .skip 8
bitpos:    .skip 8
outpos:    .skip 8
wpos:      .skip 8
discarded: .skip 8
.align 16
lens:      .skip 320
clens:     .skip 32
.align 16
lit_t:     .skip T_SIZE
.align 16
dist_t:    .skip T_SIZE
.align 16
cl_t:      .skip T_SIZE

.text

.globl _start
.type _start, @function
_start:
    call read_input
    call inflate_main
    call flush_out
    xor edi, edi
    mov eax, 60
    syscall
.size _start, .-_start

.type fail, @function
fail:
    mov edi, 1
    mov eax, 60
    syscall
    ret
.size fail, .-fail

.type read_input, @function
read_input:
    push rbx
    xor ebx, ebx
.Lr_loop:
    mov edx, INCAP
    sub rdx, rbx
    jz .Lr_done
    lea rsi, [rip+inbuf]
    add rsi, rbx
    xor edi, edi
    mov eax, 0
    syscall
    test rax, rax
    jz .Lr_done
    js .Lr_err
    add rbx, rax
    jmp .Lr_loop
.Lr_err:
    cmp rax, -4
    je .Lr_loop
    call fail
.Lr_done:
    mov [rip+inlen], rbx
    pop rbx
    ret
.size read_input, .-read_input

.type write_all, @function
write_all:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
.Lw_loop:
    test r12, r12
    jz .Lw_done
    mov edi, 1
    mov rsi, rbx
    mov rdx, r12
    mov eax, 1
    syscall
    cmp rax, -4
    je .Lw_loop
    test rax, rax
    jle .Lw_fail
    add rbx, rax
    sub r12, rax
    jmp .Lw_loop
.Lw_fail:
    call fail
.Lw_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
.size write_all, .-write_all

.type flush_out, @function
flush_out:
    sub rsp, 8
    lea rdi, [rip+outbuf]
    mov rax, [rip+wpos]
    add rdi, rax
    mov rsi, [rip+outpos]
    sub rsi, rax
    call write_all
    mov rcx, [rip+outpos]
    cmp rcx, WIN
    jbe .Lf_keep
    lea rdi, [rip+outbuf]
    lea rsi, [rdi+rcx-WIN]
    sub rcx, WIN
    add [rip+discarded], rcx
    mov ecx, WIN
    rep movsb
    mov qword ptr [rip+outpos], WIN
    mov qword ptr [rip+wpos], WIN
    add rsp, 8
    ret
.Lf_keep:
    mov [rip+wpos], rcx
    add rsp, 8
    ret
.size flush_out, .-flush_out

.type getbits, @function
getbits:
    mov rax, [rip+bitpos]
    mov edx, edi
    add rdx, rax
    mov [rip+bitpos], rdx
    mov rcx, rax
    shr rax, 3
    lea rdx, [rip+inbuf]
    mov rax, [rdx+rax]
    and ecx, 7
    shr rax, cl
    mov ecx, edi
    mov edx, 1
    shl rdx, cl
    dec rdx
    and rax, rdx
    ret
.size getbits, .-getbits

.type check_overrun, @function
check_overrun:
    mov rax, [rip+inlen]
    shl rax, 3
    cmp [rip+bitpos], rax
    jbe .Lco_ok
    sub rsp, 8
    call fail
    add rsp, 8
.Lco_ok:
    ret
.size check_overrun, .-check_overrun

.type decode, @function
decode:
    mov rax, [rip+bitpos]
    mov rcx, rax
    shr rax, 3
    lea rdx, [rip+inbuf]
    mov rax, [rdx+rax]
    and ecx, 7
    shr rax, cl
    mov edx, eax
    and edx, 511
    movzx edx, word ptr [rdi+rdx*2]
    test edx, edx
    jz .Ld_slow
    mov ecx, edx
    and ecx, 15
    add [rip+bitpos], rcx
    mov eax, edx
    shr eax, 4
    ret
.Ld_slow:
    xor r8d, r8d
    xor r9d, r9d
    xor r10d, r10d
    mov r11d, 1
.Ld_loop:
    mov esi, eax
    and esi, 1
    shr rax, 1
    or r8d, esi
    movzx esi, word ptr [rdi+T_COUNT+r11*2]
    mov edx, r8d
    sub edx, r9d
    cmp edx, esi
    jb .Ld_found
    add r10d, esi
    add r9d, esi
    shl r9d, 1
    shl r8d, 1
    inc r11d
    cmp r11d, 15
    jbe .Ld_loop
    mov eax, -1
    ret
.Ld_found:
    add [rip+bitpos], r11
    add edx, r10d
    movzx eax, word ptr [rdi+T_SYM+rdx*2]
    ret
.size decode, .-decode

.type build, @function
build:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    sub rsp, 64
    mov rbx, rdi
    mov r12d, esi
    mov rbp, rdx
    mov r13d, ecx
    xor eax, eax
    mov [rbp+T_COUNT], rax
    mov [rbp+T_COUNT+8], rax
    mov [rbp+T_COUNT+16], rax
    mov [rbp+T_COUNT+24], rax
    xor ecx, ecx
.Lb_count:
    cmp ecx, r12d
    jae .Lb_counted
    movzx eax, byte ptr [rbx+rcx]
    inc word ptr [rbp+T_COUNT+rax*2]
    inc ecx
    jmp .Lb_count
.Lb_counted:
    mov rdi, rbp
    xor eax, eax
    mov ecx, 128
    rep stosq
    mov r14d, 15
.Lb_max:
    movzx eax, word ptr [rbp+T_COUNT+r14*2]
    test eax, eax
    jnz .Lb_hasmax
    dec r14d
    jnz .Lb_max
    xor eax, eax
    jmp .Lb_ret
.Lb_hasmax:
    mov eax, 1
    mov ecx, 1
.Lb_left:
    shl eax, 1
    movzx edx, word ptr [rbp+T_COUNT+rcx*2]
    sub eax, edx
    js .Lb_err
    inc ecx
    cmp ecx, 15
    jbe .Lb_left
    test eax, eax
    jz .Lb_complete
    test r13d, r13d
    jnz .Lb_err
    cmp r14d, 1
    jne .Lb_err
.Lb_complete:
    xor eax, eax
    mov ecx, 1
.Lb_offs:
    mov [rsp+rcx*4], eax
    movzx edx, word ptr [rbp+T_COUNT+rcx*2]
    add eax, edx
    inc ecx
    cmp ecx, 15
    jbe .Lb_offs
    xor ecx, ecx
.Lb_sort:
    cmp ecx, r12d
    jae .Lb_sorted
    movzx eax, byte ptr [rbx+rcx]
    test eax, eax
    jz .Lb_sort_next
    mov edx, [rsp+rax*4]
    mov [rbp+T_SYM+rdx*2], cx
    inc edx
    mov [rsp+rax*4], edx
.Lb_sort_next:
    inc ecx
    jmp .Lb_sort
.Lb_sorted:
    xor r8d, r8d
    xor r9d, r9d
    mov r10d, 1
.Lb_len:
    movzx r11d, word ptr [rbp+T_COUNT+r10*2]
.Lb_sym:
    test r11d, r11d
    jz .Lb_len_next
    xor eax, eax
    mov edx, r8d
    mov ecx, r10d
.Lb_rev:
    shl eax, 1
    mov esi, edx
    and esi, 1
    or eax, esi
    shr edx, 1
    dec ecx
    jnz .Lb_rev
    movzx esi, word ptr [rbp+T_SYM+r9*2]
    shl esi, 4
    or esi, r10d
    mov ecx, r10d
    mov edx, 1
    shl edx, cl
.Lb_fill:
    mov [rbp+rax*2], si
    add eax, edx
    cmp eax, 512
    jb .Lb_fill
    inc r8d
    inc r9d
    dec r11d
    jmp .Lb_sym
.Lb_len_next:
    shl r8d, 1
    inc r10d
    cmp r10d, 9
    jbe .Lb_len
    xor eax, eax
    jmp .Lb_ret
.Lb_err:
    mov eax, 1
.Lb_ret:
    add rsp, 64
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size build, .-build

.type inflate_codes, @function
inflate_codes:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov rbx, rdi
    mov rbp, rsi
    lea r12, [rip+outbuf]
.Lc_top:
    call check_overrun
    cmp qword ptr [rip+outpos], OUTCAP-300
    jb .Lc_room
    call flush_out
.Lc_room:
    mov rdi, rbx
    call decode
    test eax, eax
    js .Lc_fail
    cmp eax, 256
    jb .Lc_lit
    je .Lc_end
    sub eax, 257
    cmp eax, 29
    jae .Lc_fail
    mov r14d, eax
    lea rcx, [rip+lbase]
    movzx r13d, word ptr [rcx+r14*2]
    lea rcx, [rip+lext]
    movzx edi, byte ptr [rcx+r14]
    call getbits
    add r13d, eax
    mov rdi, rbp
    call decode
    cmp eax, 30
    jae .Lc_fail
    mov r14d, eax
    lea rcx, [rip+dext]
    movzx edi, byte ptr [rcx+r14]
    call getbits
    lea rcx, [rip+dbase]
    movzx ecx, word ptr [rcx+r14*2]
    add eax, ecx
    mov rdx, [rip+outpos]
    mov rcx, [rip+discarded]
    add rcx, rdx
    cmp rax, rcx
    ja .Lc_fail
    lea rdi, [r12+rdx]
    mov rsi, rdi
    sub rsi, rax
    mov ecx, r13d
    add rdx, rcx
    mov [rip+outpos], rdx
    rep movsb
    jmp .Lc_top
.Lc_lit:
    mov rdx, [rip+outpos]
    mov [r12+rdx], al
    inc rdx
    mov [rip+outpos], rdx
    jmp .Lc_top
.Lc_fail:
    call fail
.Lc_end:
    call check_overrun
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size inflate_codes, .-inflate_codes

.type inflate_stored, @function
inflate_stored:
    push rbx
    push r12
    push r13
    mov rax, [rip+bitpos]
    add rax, 7
    and rax, -8
    mov [rip+bitpos], rax
    mov edi, 16
    call getbits
    mov ebx, eax
    mov edi, 16
    call getbits
    not eax
    and eax, 0xffff
    cmp eax, ebx
    jne .Ls_fail
    call check_overrun
    mov r12, [rip+bitpos]
    shr r12, 3
    mov rax, r12
    add rax, rbx
    cmp rax, [rip+inlen]
    ja .Ls_fail
    mov rax, rbx
    shl rax, 3
    add [rip+bitpos], rax
.Ls_loop:
    test rbx, rbx
    jz .Ls_done
    mov eax, OUTCAP
    sub rax, [rip+outpos]
    jnz .Ls_room
    call flush_out
    jmp .Ls_loop
.Ls_room:
    cmp rax, rbx
    cmova rax, rbx
    lea rsi, [rip+inbuf]
    add rsi, r12
    lea rdi, [rip+outbuf]
    add rdi, [rip+outpos]
    mov rcx, rax
    rep movsb
    add [rip+outpos], rax
    add r12, rax
    sub rbx, rax
    jmp .Ls_loop
.Ls_fail:
    call fail
.Ls_done:
    pop r13
    pop r12
    pop rbx
    ret
.size inflate_stored, .-inflate_stored

.type inflate_fixed, @function
inflate_fixed:
    sub rsp, 8
    lea rdi, [rip+lens]
    mov al, 8
    mov ecx, 144
    rep stosb
    mov al, 9
    mov ecx, 112
    rep stosb
    mov al, 7
    mov ecx, 24
    rep stosb
    mov al, 8
    mov ecx, 8
    rep stosb
    mov al, 5
    mov ecx, 32
    rep stosb
    lea rdi, [rip+lens]
    mov esi, 288
    lea rdx, [rip+lit_t]
    xor ecx, ecx
    call build
    lea rdi, [rip+lens+288]
    mov esi, 32
    lea rdx, [rip+dist_t]
    xor ecx, ecx
    call build
    lea rdi, [rip+lit_t]
    lea rsi, [rip+dist_t]
    call inflate_codes
    add rsp, 8
    ret
.size inflate_fixed, .-inflate_fixed

.type inflate_dynamic, @function
inflate_dynamic:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    mov edi, 5
    call getbits
    lea ebx, [rax+257]
    mov edi, 5
    call getbits
    lea ebp, [rax+1]
    mov edi, 4
    call getbits
    lea r12d, [rax+4]
    cmp ebx, 286
    ja .Ly_fail
    cmp ebp, 30
    ja .Ly_fail
    lea rdi, [rip+clens]
    xor eax, eax
    mov ecx, 19
    rep stosb
    xor r13d, r13d
.Ly_cl:
    cmp r13d, r12d
    jae .Ly_cl_done
    mov edi, 3
    call getbits
    lea rcx, [rip+clorder]
    movzx ecx, byte ptr [rcx+r13]
    lea rdx, [rip+clens]
    mov [rdx+rcx], al
    inc r13d
    jmp .Ly_cl
.Ly_cl_done:
    lea rdi, [rip+clens]
    mov esi, 19
    lea rdx, [rip+cl_t]
    mov ecx, 1
    call build
    test eax, eax
    jnz .Ly_fail
    lea r14d, [rbx+rbp]
    xor r13d, r13d
.Ly_len:
    cmp r13d, r14d
    jae .Ly_len_done
    lea rdi, [rip+cl_t]
    call decode
    test eax, eax
    js .Ly_fail
    cmp eax, 16
    jb .Ly_lit
    je .Ly_rep16
    cmp eax, 17
    je .Ly_rep17
    mov edi, 7
    call getbits
    add eax, 11
    xor edx, edx
    jmp .Ly_fill
.Ly_rep17:
    mov edi, 3
    call getbits
    add eax, 3
    xor edx, edx
    jmp .Ly_fill
.Ly_rep16:
    test r13d, r13d
    jz .Ly_fail
    mov edi, 2
    call getbits
    add eax, 3
    lea rcx, [rip+lens]
    movzx edx, byte ptr [rcx+r13-1]
.Ly_fill:
    lea ecx, [r13+rax]
    cmp ecx, r14d
    ja .Ly_fail
    lea rdi, [rip+lens]
    add rdi, r13
    mov r13d, ecx
    mov ecx, eax
    mov eax, edx
    rep stosb
    jmp .Ly_len
.Ly_lit:
    lea rcx, [rip+lens]
    mov [rcx+r13], al
    inc r13d
    jmp .Ly_len
.Ly_fail:
    call fail
.Ly_len_done:
    call check_overrun
    lea rax, [rip+lens]
    cmp byte ptr [rax+256], 0
    je .Ly_fail
    lea rdi, [rip+lens]
    mov esi, ebx
    lea rdx, [rip+lit_t]
    xor ecx, ecx
    call build
    test eax, eax
    jnz .Ly_fail
    lea rdi, [rip+lens]
    add rdi, rbx
    mov esi, ebp
    lea rdx, [rip+dist_t]
    xor ecx, ecx
    call build
    test eax, eax
    jnz .Ly_fail
    lea rdi, [rip+lit_t]
    lea rsi, [rip+dist_t]
    call inflate_codes
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size inflate_dynamic, .-inflate_dynamic

.type inflate_main, @function
inflate_main:
    push rbx
.Lm_block:
    mov edi, 1
    call getbits
    mov ebx, eax
    mov edi, 2
    call getbits
    cmp eax, 1
    je .Lm_fixed
    jb .Lm_stored
    cmp eax, 2
    je .Lm_dynamic
    call fail
.Lm_stored:
    call inflate_stored
    jmp .Lm_next
.Lm_fixed:
    call inflate_fixed
    jmp .Lm_next
.Lm_dynamic:
    call inflate_dynamic
.Lm_next:
    call check_overrun
    test ebx, ebx
    jz .Lm_block
    pop rbx
    ret
.size inflate_main, .-inflate_main

.section .note.GNU-stack,"",@progbits
