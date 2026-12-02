    .intel_syntax noprefix

    .set INMAX, 8388608
    .set OUTSZ, 4194304
    .set WINDOW, 32768
    .set LIMIT, OUTSZ - 258

    .macro PEEK
    mov rax, r12
    shr rax, 3
    mov rax, qword ptr [rbx + rax]
    mov ecx, r12d
    and ecx, 7
    shr rax, cl
    .endm

    .section .rodata
lbase:
    .short 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258
lext:
    .byte 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0
    .balign 2
dbase:
    .short 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577
dext:
    .byte 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13
clorder:
    .byte 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15

    .bss
    .balign 64
inbuf:
    .skip INMAX + 128
    .balign 64
outbuf:
    .skip OUTSZ
    .balign 64
littab:
    .skip 65536
disttab:
    .skip 65536
cltab:
    .skip 256
bl_count:
    .skip 64
bl_next:
    .skip 64
lens:
    .skip 320
cllens:
    .skip 20
litmask:
    .skip 4
distmask:
    .skip 4
nlen:
    .skip 4
ndist:
    .skip 4
final_flag:
    .skip 1
fixed_ready:
    .skip 1

    .text
    .globl _start
_start:
    call read_input
    mov rdi, rax
    call inflate
    mov edi, eax
    mov eax, 231
    syscall
1:
    jmp 1b

read_input:
    push rbx
    xor ebx, ebx
.Lri_loop:
    mov edx, INMAX
    sub rdx, rbx
    jz .Lri_done
    lea rsi, [rip + inbuf]
    add rsi, rbx
    xor edi, edi
    mov eax, 0
    syscall
    cmp rax, -4
    je .Lri_loop
    test rax, rax
    jle .Lri_done
    add rbx, rax
    jmp .Lri_loop
.Lri_done:
    mov rax, rbx
    pop rbx
    ret

write_all:
    push rbx
    push rbp
    mov rbx, rdi
    mov rbp, rsi
.Lwa_loop:
    test rbp, rbp
    jz .Lwa_ok
    mov edi, 1
    mov rsi, rbx
    mov rdx, rbp
    mov eax, 1
    syscall
    cmp rax, -4
    je .Lwa_loop
    test rax, rax
    jle .Lwa_fail
    add rbx, rax
    sub rbp, rax
    jmp .Lwa_loop
.Lwa_ok:
    xor eax, eax
    pop rbp
    pop rbx
    ret
.Lwa_fail:
    mov eax, 1
    pop rbp
    pop rbx
    ret

flush:
    push rbx
    mov rbx, rdi
    lea rdi, [rip + outbuf]
    lea rsi, [rbx - WINDOW]
    call write_all
    lea rsi, [rip + outbuf]
    lea rsi, [rsi + rbx - WINDOW]
    lea rdi, [rip + outbuf]
    mov ecx, WINDOW
    rep movsb
    mov eax, WINDOW
    pop rbx
    ret

build_table:
    push rbx
    push rbp
    push r12
    lea r8, [rip + bl_count]
    xor r9d, r9d
.Lbt_zero:
    mov dword ptr [r8 + r9*4], 0
    inc r9d
    cmp r9d, 16
    jb .Lbt_zero
    xor r9d, r9d
.Lbt_count:
    cmp r9d, esi
    jae .Lbt_counted
    movzx eax, byte ptr [rdi + r9]
    inc dword ptr [r8 + rax*4]
    inc r9d
    jmp .Lbt_count
.Lbt_counted:
    mov dword ptr [r8], 0
    mov r10d, 15
.Lbt_max:
    cmp dword ptr [r8 + r10*4], 0
    jne .Lbt_havemax
    dec r10d
    jnz .Lbt_max
    test ecx, ecx
    jnz .Lbt_fail
    mov dword ptr [rdx], 0
    mov eax, 1
    jmp .Lbt_ret
.Lbt_havemax:
    mov eax, 1
    mov r9d, 1
.Lbt_left:
    add eax, eax
    sub eax, dword ptr [r8 + r9*4]
    js .Lbt_fail
    inc r9d
    cmp r9d, 16
    jb .Lbt_left
    test eax, eax
    jz .Lbt_complete
    test ecx, ecx
    jnz .Lbt_fail
    cmp r10d, 1
    jne .Lbt_fail
.Lbt_complete:
    lea r11, [rip + bl_next]
    xor eax, eax
    mov r9d, 1
.Lbt_next:
    add eax, dword ptr [r8 + r9*4 - 4]
    add eax, eax
    mov dword ptr [r11 + r9*4], eax
    inc r9d
    cmp r9d, 16
    jb .Lbt_next
    mov ecx, r10d
    mov ebx, 1
    shl ebx, cl
    xor ecx, ecx
.Lbt_clear:
    mov word ptr [rdx + rcx*2], 0
    inc ecx
    cmp ecx, ebx
    jb .Lbt_clear
    xor r9d, r9d
.Lbt_fill:
    cmp r9d, esi
    jae .Lbt_done
    movzx ecx, byte ptr [rdi + r9]
    test ecx, ecx
    jz .Lbt_fillnext
    mov eax, dword ptr [r11 + rcx*4]
    lea ebp, [rax + 1]
    mov dword ptr [r11 + rcx*4], ebp
    xor r12d, r12d
    mov ebp, ecx
.Lbt_rev:
    shr eax, 1
    adc r12d, r12d
    dec ebp
    jnz .Lbt_rev
    mov eax, r9d
    shl eax, 4
    or eax, ecx
    mov ebp, 1
    shl ebp, cl
.Lbt_store:
    mov word ptr [rdx + r12*2], ax
    add r12d, ebp
    cmp r12d, ebx
    jb .Lbt_store
.Lbt_fillnext:
    inc r9d
    jmp .Lbt_fill
.Lbt_done:
    mov eax, r10d
    jmp .Lbt_ret
.Lbt_fail:
    mov eax, -1
.Lbt_ret:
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
    lea rbx, [rip + inbuf]
    xor r12d, r12d
    lea r15, [rdi*8]
    lea r13, [rip + outbuf]
    xor r14d, r14d
    mov byte ptr [rip + fixed_ready], 0

.Lblock:
    PEEK
    and eax, 7
    add r12, 3
    mov ecx, eax
    and ecx, 1
    mov byte ptr [rip + final_flag], cl
    shr eax, 1
    cmp eax, 1
    je .Lfixed
    cmp eax, 2
    je .Ldynamic
    ja .Lerr

    add r12, 7
    and r12, -8
    lea rax, [r12 + 32]
    cmp rax, r15
    ja .Lerr
    mov rax, r12
    shr rax, 3
    movzx ebp, word ptr [rbx + rax]
    movzx ecx, word ptr [rbx + rax + 2]
    xor ecx, 0xffff
    cmp ebp, ecx
    jne .Lerr
    add r12, 32
    lea rax, [r12 + rbp*8]
    cmp rax, r15
    ja .Lerr
.Lstored_copy:
    test ebp, ebp
    jz .Lblkend
    cmp r14, LIMIT
    jbe 1f
    mov rdi, r14
    call flush
    mov r14, rax
1:
    mov ecx, OUTSZ
    sub ecx, r14d
    cmp ecx, ebp
    cmova ecx, ebp
    mov rsi, r12
    shr rsi, 3
    add rsi, rbx
    lea rdi, [r13 + r14]
    lea r12, [r12 + rcx*8]
    add r14, rcx
    sub ebp, ecx
    rep movsb
    jmp .Lstored_copy

.Lfixed:
    cmp byte ptr [rip + fixed_ready], 0
    jne .Lhuff
    lea rdi, [rip + lens]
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
    lea rdi, [rip + lens]
    mov esi, 288
    lea rdx, [rip + littab]
    xor ecx, ecx
    call build_table
    lea rdi, [rip + lens + 288]
    mov esi, 32
    lea rdx, [rip + disttab]
    xor ecx, ecx
    call build_table
    mov dword ptr [rip + litmask], 511
    mov dword ptr [rip + distmask], 31
    mov byte ptr [rip + fixed_ready], 1
    jmp .Lhuff

.Ldynamic:
    mov byte ptr [rip + fixed_ready], 0
    PEEK
    add r12, 14
    mov edx, eax
    and edx, 31
    add edx, 257
    mov dword ptr [rip + nlen], edx
    cmp edx, 286
    ja .Lerr
    mov edx, eax
    shr edx, 5
    and edx, 31
    inc edx
    mov dword ptr [rip + ndist], edx
    cmp edx, 30
    ja .Lerr
    shr eax, 10
    and eax, 15
    lea r9d, [rax + 4]
    lea r11, [rip + cllens]
    xor r8d, r8d
.Lclzero:
    mov byte ptr [r11 + r8], 0
    inc r8d
    cmp r8d, 19
    jb .Lclzero
    lea r10, [rip + clorder]
    xor r8d, r8d
.Lclread:
    PEEK
    and eax, 7
    add r12, 3
    movzx edx, byte ptr [r10 + r8]
    mov byte ptr [r11 + rdx], al
    inc r8d
    cmp r8d, r9d
    jb .Lclread
    cmp r12, r15
    ja .Lerr
    lea rdi, [rip + cllens]
    mov esi, 19
    lea rdx, [rip + cltab]
    mov ecx, 1
    call build_table
    test eax, eax
    js .Lerr
    mov ecx, eax
    mov ebp, 1
    shl ebp, cl
    dec ebp
    mov r9d, dword ptr [rip + nlen]
    add r9d, dword ptr [rip + ndist]
    lea r11, [rip + lens]
    lea r10, [rip + cltab]
    xor r8d, r8d
.Lcl:
    cmp r8d, r9d
    jae .Lcldone
    cmp r12, r15
    ja .Lerr
    PEEK
    mov rdx, rax
    and eax, ebp
    movzx eax, word ptr [r10 + rax*2]
    mov ecx, eax
    and ecx, 15
    jz .Lerr
    add r12, rcx
    shr rdx, cl
    shr eax, 4
    cmp eax, 16
    jb .Lcllit
    je .Lrep16
    cmp eax, 17
    je .Lrep17
    mov ecx, edx
    and ecx, 127
    add ecx, 11
    add r12, 7
    xor eax, eax
    jmp .Lclfill
.Lrep17:
    mov ecx, edx
    and ecx, 7
    add ecx, 3
    add r12, 3
    xor eax, eax
    jmp .Lclfill
.Lrep16:
    test r8d, r8d
    jz .Lerr
    mov ecx, edx
    and ecx, 3
    add ecx, 3
    add r12, 2
    movzx eax, byte ptr [r11 + r8 - 1]
.Lclfill:
    lea edx, [r8 + rcx]
    cmp edx, r9d
    ja .Lerr
.Lclfill_loop:
    mov byte ptr [r11 + r8], al
    inc r8d
    dec ecx
    jnz .Lclfill_loop
    jmp .Lcl
.Lcllit:
    mov byte ptr [r11 + r8], al
    inc r8d
    jmp .Lcl
.Lcldone:
    cmp r12, r15
    ja .Lerr
    cmp byte ptr [r11 + 256], 0
    je .Lerr
    lea rdi, [rip + lens]
    mov esi, dword ptr [rip + nlen]
    lea rdx, [rip + littab]
    xor ecx, ecx
    call build_table
    test eax, eax
    js .Lerr
    mov ecx, eax
    mov eax, 1
    shl eax, cl
    dec eax
    mov dword ptr [rip + litmask], eax
    lea rdi, [rip + lens]
    mov eax, dword ptr [rip + nlen]
    add rdi, rax
    mov esi, dword ptr [rip + ndist]
    lea rdx, [rip + disttab]
    xor ecx, ecx
    call build_table
    test eax, eax
    js .Lerr
    mov ecx, eax
    mov eax, 1
    shl eax, cl
    dec eax
    mov dword ptr [rip + distmask], eax

.Lhuff:
    mov ebp, dword ptr [rip + litmask]
.Lsym:
    cmp r14, LIMIT
    jbe 1f
    mov rdi, r14
    call flush
    mov r14, rax
1:
    cmp r12, r15
    ja .Lerr
    PEEK
    mov rdx, rax
    and eax, ebp
    lea rsi, [rip + littab]
    movzx eax, word ptr [rsi + rax*2]
    mov ecx, eax
    and ecx, 15
    jz .Lerr
    add r12, rcx
    shr rdx, cl
    shr eax, 4
    cmp eax, 256
    jb .Lliteral
    je .Lblkend
    sub eax, 257
    cmp eax, 29
    jae .Lerr
    lea rsi, [rip + lext]
    movzx ecx, byte ptr [rsi + rax]
    lea rsi, [rip + lbase]
    movzx r8d, word ptr [rsi + rax*2]
    add r12, rcx
    mov eax, 1
    shl eax, cl
    dec eax
    and eax, edx
    add r8d, eax

    PEEK
    mov rdx, rax
    and eax, dword ptr [rip + distmask]
    lea rsi, [rip + disttab]
    movzx eax, word ptr [rsi + rax*2]
    mov ecx, eax
    and ecx, 15
    jz .Lerr
    add r12, rcx
    shr rdx, cl
    shr eax, 4
    cmp eax, 30
    jae .Lerr
    lea rsi, [rip + dext]
    movzx ecx, byte ptr [rsi + rax]
    lea rsi, [rip + dbase]
    movzx r9d, word ptr [rsi + rax*2]
    add r12, rcx
    mov eax, 1
    shl eax, cl
    dec eax
    and eax, edx
    add r9d, eax
    cmp r9, r14
    ja .Lerr
    lea rdi, [r13 + r14]
    mov rsi, rdi
    sub rsi, r9
    mov ecx, r8d
    add r14, r8
    rep movsb
    jmp .Lsym
.Lliteral:
    mov byte ptr [r13 + r14], al
    inc r14
    jmp .Lsym

.Lblkend:
    cmp r12, r15
    ja .Lerr
    cmp byte ptr [rip + final_flag], 0
    je .Lblock
    mov rdi, r13
    mov rsi, r14
    call write_all
    jmp .Lret
.Lerr:
    mov eax, 1
.Lret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

    .section .note.GNU-stack,"",@progbits
