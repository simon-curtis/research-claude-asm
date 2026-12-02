    .intel_syntax noprefix
    .text

    .globl prng_next
    .type prng_next, @function
prng_next:
    mov rax, qword ptr [rdi]
    mov rdx, rax
    shr rdx, 12
    xor rax, rdx
    mov rdx, rax
    shl rdx, 25
    xor rax, rdx
    mov rdx, rax
    shr rdx, 27
    xor rax, rdx
    mov qword ptr [rdi], rax
    movabs rdx, 0x2545F4914F6CDD1D
    imul rax, rdx
    ret
    .size prng_next, .-prng_next

    .globl isqrt64
    .type isqrt64, @function
isqrt64:
    xor eax, eax
    movabs rcx, 0x4000000000000000
.Lisq_shrink:
    cmp rcx, rdi
    jbe .Lisq_loop
    shr rcx, 2
    jnz .Lisq_shrink
    ret
.Lisq_loop:
    lea rdx, [rax + rcx]
    shr rax, 1
    cmp rdi, rdx
    jb .Lisq_skip
    sub rdi, rdx
    add rax, rcx
.Lisq_skip:
    shr rcx, 2
    jnz .Lisq_loop
    ret
    .size isqrt64, .-isqrt64

    .set OUT, 0
    .set N, 8
    .set MAXSPD, 16
    .set DROP, 24
    .set MAXDROP, 32
    .set INTENS, 40
    .set PREVV, 48

    .globl ride_rate
    .type ride_rate, @function
ride_rate:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    mov qword ptr [rsp + OUT], rdx
    mov esi, esi
    mov qword ptr [rsp + N], rsi
    xor eax, eax
    mov qword ptr [rsp + MAXSPD], rax
    mov qword ptr [rsp + DROP], rax
    mov qword ptr [rsp + MAXDROP], rax
    mov qword ptr [rsp + INTENS], rax
    mov qword ptr [rsp + PREVV], rax
    mov rbx, rdi
    xor ebp, ebp
    xor r12d, r12d
    xor r13d, r13d
    xor r14d, r14d
    xor r15d, r15d

.Lseg:
    cmp r12, qword ptr [rsp + N]
    jae .Lcompleted

    movsx rcx, word ptr [rbx]
    movzx edx, word ptr [rbx + 2]
    movzx esi, byte ptr [rbx + 4]
    mov edi, 7
    cmp esi, edi
    cmova esi, edi
    movzx edi, byte ptr [rbx + 5]

    cmp edi, 1
    jne .Lafter_lift
    lea rax, [rdx*8 + 400]
    cmp rbp, rax
    cmovl rbp, rax
.Lafter_lift:
    imul rax, rcx, 20
    sub rbp, rax
    lea rax, [rsi + 2]
    imul rax, rdx
    sub rbp, rax
    cmp edi, 3
    jne .Lafter_boost
    mov rax, rdx
    shl rax, 6
    add rbp, rax
.Lafter_boost:
    cmp edi, 2
    jne .Lafter_brake
    mov eax, 900
    cmp rbp, rax
    cmovg rbp, rax
.Lafter_brake:
    test rbp, rbp
    jle .Lstalled

    mov rdi, rbp
    call isqrt64

    movsx rcx, word ptr [rbx]
    movzx edx, word ptr [rbx + 2]
    movzx esi, byte ptr [rbx + 4]
    mov edi, 7
    cmp esi, edi
    cmova esi, edi

    cmp rax, qword ptr [rsp + MAXSPD]
    jbe .Lafter_maxspd
    mov qword ptr [rsp + MAXSPD], rax
.Lafter_maxspd:

    mov r8, qword ptr [rsp + DROP]
    sub r8, rcx
    xor r9d, r9d
    test rcx, rcx
    cmovns r8, r9
    mov qword ptr [rsp + DROP], r8
    cmp r8, qword ptr [rsp + MAXDROP]
    jbe .Lafter_maxdrop
    mov qword ptr [rsp + MAXDROP], r8
.Lafter_maxdrop:

    mov r8, rsi
    imul r8, rax
    shr r8, 2
    mov r9, rax
    sub r9, qword ptr [rsp + PREVV]
    jnc .Lvert_pos
    neg r9
.Lvert_pos:
    lea r8, [r8 + r9*2]
    cmp r8, qword ptr [rsp + INTENS]
    jbe .Lafter_intens
    mov qword ptr [rsp + INTENS], r8
.Lafter_intens:
    mov qword ptr [rsp + PREVV], rax

    mov r8, rax
    imul r8, rdx
    shr r8, 6
    add r13, r8
    mov r9, rcx
    neg r9
    cmovs r9, rcx
    imul r9, rax
    shr r9, 5
    add r13, r9

    mov r8, rsi
    imul r8, rsi
    imul r8, rdx
    shr r8, 3
    add r14, r8

    mov r8, rax
    mov rax, rdx
    shl rax, 8
    xor edx, edx
    div r8
    add r15, rax

    inc r12
    add rbx, 8
    jmp .Lseg

.Lcompleted:
    mov rdi, qword ptr [rsp + OUT]
    mov rcx, r14
    shr rcx, 4
    add rcx, 64
    mov rax, r13
    shl rax, 6
    xor edx, edx
    div rcx
    mov ecx, 9999
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi], eax
    mov dword ptr [rdi + 28], 1
    jmp .Lstore

.Lstalled:
    mov rdi, qword ptr [rsp + OUT]
    mov dword ptr [rdi], 0
    mov dword ptr [rdi + 28], 0

.Lstore:
    mov ecx, 0xFFFFFFFF

    mov rax, qword ptr [rsp + INTENS]
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi + 4], eax

    mov rax, r14
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi + 8], eax

    mov rax, qword ptr [rsp + MAXSPD]
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi + 12], eax

    mov rax, qword ptr [rsp + MAXDROP]
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi + 16], eax

    mov rax, r15
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi + 20], eax

    mov rax, r12
    cmp rax, rcx
    cmova rax, rcx
    mov dword ptr [rdi + 24], eax

    mov eax, dword ptr [rdi]
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
    .size ride_rate, .-ride_rate

    .section .note.GNU-stack,"",@progbits
