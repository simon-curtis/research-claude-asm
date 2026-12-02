    .intel_syntax noprefix
    .section .note.GNU-stack,"",@progbits
    .text

    .globl prng_next
    .type prng_next, @function
prng_next:
    mov rax, [rdi]
    mov rdx, rax
    shr rdx, 12
    xor rax, rdx
    mov rdx, rax
    shl rdx, 25
    xor rax, rdx
    mov rdx, rax
    shr rdx, 27
    xor rax, rdx
    mov [rdi], rax
    movabs rdx, 0x2545F4914F6CDD1D
    imul rax, rdx
    ret
    .size prng_next, . - prng_next

    .globl isqrt64
    .type isqrt64, @function
isqrt64:
    xor eax, eax
    mov ecx, 31
.Lsq_loop:
    mov edx, 1
    shl rdx, cl
    or rdx, rax
    mov r8, rdx
    imul r8, rdx
    cmp r8, rdi
    ja .Lsq_skip
    mov rax, rdx
.Lsq_skip:
    dec ecx
    jns .Lsq_loop
    ret
    .size isqrt64, . - isqrt64

    .globl ride_rate
    .type ride_rate, @function
ride_rate:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 88
    mov rbx, rdi
    mov r13d, esi
    mov r14, rdx
    xor ebp, ebp
    xor r12d, r12d
    xor r15d, r15d
    xor eax, eax
    mov [rsp], rax
    mov [rsp + 8], rax
    mov [rsp + 16], rax
    mov [rsp + 24], rax
    mov [rsp + 32], rax
    mov [rsp + 40], rax
    mov [rsp + 48], rax
    test r13, r13
    jz .Lrr_done
.Lrr_loop:
    movsx r8, word ptr [rbx + r12*8]
    movzx r9d, word ptr [rbx + r12*8 + 2]
    movzx r10d, byte ptr [rbx + r12*8 + 4]
    mov eax, 7
    cmp r10d, 7
    cmova r10d, eax
    movzx r11d, byte ptr [rbx + r12*8 + 5]
    cmp r11d, 1
    jne 1f
    lea rax, [r9*8 + 400]
    cmp rbp, rax
    jge 1f
    mov rbp, rax
1:
    imul rax, r8, 20
    sub rbp, rax
    lea rax, [r10 + 2]
    imul rax, r9
    sub rbp, rax
    cmp r11d, 3
    jne 2f
    mov rax, r9
    shl rax, 6
    add rbp, rax
2:
    cmp r11d, 2
    jne 3f
    cmp rbp, 900
    jle 3f
    mov ebp, 900
3:
    test rbp, rbp
    jle .Lrr_done
    mov [rsp + 56], r8
    mov [rsp + 64], r9
    mov [rsp + 72], r10
    mov rdi, rbp
    call isqrt64
    mov ecx, eax
    mov r8, [rsp + 56]
    mov r9, [rsp + 64]
    mov r10, [rsp + 72]
    cmp rcx, [rsp + 24]
    jbe 4f
    mov [rsp + 24], rcx
4:
    test r8, r8
    jns 5f
    mov rax, r8
    neg rax
    add [rsp + 40], rax
    jmp 6f
5:
    mov qword ptr [rsp + 40], 0
6:
    mov rax, [rsp + 40]
    cmp rax, [rsp + 32]
    jbe 7f
    mov [rsp + 32], rax
7:
    mov rax, r10
    imul rax, rcx
    shr rax, 2
    mov rdx, rcx
    sub rdx, r15
    jae 8f
    neg rdx
8:
    lea rax, [rax + rdx*2]
    cmp rax, [rsp + 8]
    jbe 9f
    mov [rsp + 8], rax
9:
    mov rax, rcx
    imul rax, r9
    shr rax, 6
    add [rsp], rax
    mov rdx, r8
    sar rdx, 63
    mov rax, r8
    xor rax, rdx
    sub rax, rdx
    imul rax, rcx
    shr rax, 5
    add [rsp], rax
    mov rax, r10
    imul rax, r10
    imul rax, r9
    shr rax, 3
    add [rsp + 16], rax
    mov rax, r9
    shl rax, 8
    xor edx, edx
    div rcx
    add [rsp + 48], rax
    mov r15, rcx
    inc r12
    cmp r12, r13
    jb .Lrr_loop
.Lrr_done:
    mov [r14 + 24], r12d
    xor eax, eax
    xor ecx, ecx
    cmp r12, r13
    jne .Lrr_write
    mov ecx, 1
    mov r8, [rsp + 16]
    shr r8, 4
    add r8, 64
    mov rax, [rsp]
    shl rax, 6
    xor edx, edx
    div r8
    cmp rax, 9999
    jbe .Lrr_write
    mov eax, 9999
.Lrr_write:
    mov [r14], eax
    mov [r14 + 28], ecx
    mov r8d, 0xFFFFFFFF
    mov rdx, [rsp + 8]
    cmp rdx, r8
    cmova rdx, r8
    mov [r14 + 4], edx
    mov rdx, [rsp + 16]
    cmp rdx, r8
    cmova rdx, r8
    mov [r14 + 8], edx
    mov rdx, [rsp + 24]
    cmp rdx, r8
    cmova rdx, r8
    mov [r14 + 12], edx
    mov rdx, [rsp + 32]
    cmp rdx, r8
    cmova rdx, r8
    mov [r14 + 16], edx
    mov rdx, [rsp + 48]
    cmp rdx, r8
    cmova rdx, r8
    mov [r14 + 20], edx
    add rsp, 88
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
    .size ride_rate, . - ride_rate
