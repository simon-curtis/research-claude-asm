    .intel_syntax noprefix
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
    .size prng_next, .-prng_next

    .globl isqrt64
    .type isqrt64, @function
isqrt64:
    xor eax, eax
    movabs rcx, 0x4000000000000000
.Lsq_scale:
    cmp rcx, rdi
    jbe .Lsq_ready
    shr rcx, 2
    jmp .Lsq_scale
.Lsq_ready:
    test rcx, rcx
    jz .Lsq_done
.Lsq_step:
    lea rdx, [rax + rcx]
    shr rax, 1
    cmp rdi, rdx
    jb .Lsq_next
    sub rdi, rdx
    add rax, rcx
.Lsq_next:
    shr rcx, 2
    jnz .Lsq_step
.Lsq_done:
    ret
    .size isqrt64, .-isqrt64

    .equ MAX_SPEED, 0
    .equ DROP, 8
    .equ MAX_DROP, 16
    .equ INTENSITY, 24
    .equ EXC, 32
    .equ NAUSEA, 40
    .equ DURATION, 48
    .equ FRAME, 72

    .globl ride_rate
    .type ride_rate, @function
ride_rate:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, FRAME

    mov rbx, rdi
    mov r13d, esi
    mov r14, rdx
    xor r12d, r12d
    xor r15d, r15d
    xor ebp, ebp
    xor eax, eax
    mov [rsp + MAX_SPEED], rax
    mov [rsp + DROP], rax
    mov [rsp + MAX_DROP], rax
    mov [rsp + INTENSITY], rax
    mov [rsp + EXC], rax
    mov [rsp + NAUSEA], rax
    mov [rsp + DURATION], rax

.Lloop:
    cmp r12, r13
    jae .Lcompleted

    movsx r8, word ptr [rbx + r12*8]
    movzx r9d, word ptr [rbx + r12*8 + 2]
    movzx r10d, byte ptr [rbx + r12*8 + 4]
    mov eax, 7
    cmp r10d, eax
    cmova r10d, eax
    movzx r11d, byte ptr [rbx + r12*8 + 5]

    cmp r11d, 1
    jne .Lnot_lift
    lea rax, [r9*8 + 400]
    cmp r15, rax
    cmovl r15, rax
.Lnot_lift:
    imul rax, r8, 20
    sub r15, rax
    lea rax, [r10 + 2]
    imul rax, r9
    sub r15, rax
    cmp r11d, 3
    jne .Lnot_booster
    mov rax, r9
    shl rax, 6
    add r15, rax
.Lnot_booster:
    cmp r11d, 2
    jne .Lnot_brake
    mov eax, 900
    cmp r15, rax
    cmovg r15, rax
.Lnot_brake:
    test r15, r15
    jle .Lstalled

    mov rdi, r15
    call isqrt64
    mov eax, eax

    movsx r8, word ptr [rbx + r12*8]
    movzx r9d, word ptr [rbx + r12*8 + 2]
    movzx r10d, byte ptr [rbx + r12*8 + 4]
    mov ecx, 7
    cmp r10d, ecx
    cmova r10d, ecx

    mov rcx, [rsp + MAX_SPEED]
    cmp rcx, rax
    cmovb rcx, rax
    mov [rsp + MAX_SPEED], rcx

    mov rcx, [rsp + DROP]
    sub rcx, r8
    xor edx, edx
    test r8, r8
    cmovns rcx, rdx
    mov [rsp + DROP], rcx
    mov rdx, [rsp + MAX_DROP]
    cmp rdx, rcx
    cmovb rdx, rcx
    mov [rsp + MAX_DROP], rdx

    mov rcx, r10
    imul rcx, rax
    shr rcx, 2
    mov rdx, rax
    sub rdx, rbp
    mov rsi, rdx
    neg rsi
    cmovns rdx, rsi
    lea rcx, [rcx + rdx*2]
    mov rdx, [rsp + INTENSITY]
    cmp rdx, rcx
    cmovb rdx, rcx
    mov [rsp + INTENSITY], rdx

    mov rcx, rax
    imul rcx, r9
    shr rcx, 6
    mov rdx, r8
    mov rsi, r8
    neg rsi
    cmovns rdx, rsi
    imul rdx, rax
    shr rdx, 5
    add rcx, rdx
    add [rsp + EXC], rcx

    mov rcx, r10
    imul rcx, r10
    imul rcx, r9
    shr rcx, 3
    add [rsp + NAUSEA], rcx

    mov rbp, rax
    mov rax, r9
    shl rax, 8
    xor edx, edx
    div rbp
    add [rsp + DURATION], rax

    inc r12
    jmp .Lloop

.Lcompleted:
    mov rcx, [rsp + NAUSEA]
    shr rcx, 4
    add rcx, 64
    mov rax, [rsp + EXC]
    shl rax, 6
    xor edx, edx
    div rcx
    mov ecx, 9999
    cmp rax, rcx
    cmova rax, rcx
    mov [r14], eax
    mov [r14 + 24], r13d
    mov dword ptr [r14 + 28], 1
    jmp .Lstore

.Lstalled:
    mov dword ptr [r14], 0
    mov [r14 + 24], r12d
    mov dword ptr [r14 + 28], 0

.Lstore:
    mov ecx, 0xFFFFFFFF
    mov rax, [rsp + INTENSITY]
    cmp rax, rcx
    cmova rax, rcx
    mov [r14 + 4], eax
    mov rax, [rsp + NAUSEA]
    cmp rax, rcx
    cmova rax, rcx
    mov [r14 + 8], eax
    mov rax, [rsp + MAX_SPEED]
    cmp rax, rcx
    cmova rax, rcx
    mov [r14 + 12], eax
    mov rax, [rsp + MAX_DROP]
    cmp rax, rcx
    cmova rax, rcx
    mov [r14 + 16], eax
    mov rax, [rsp + DURATION]
    cmp rax, rcx
    cmova rax, rcx
    mov [r14 + 20], eax

    mov eax, [r14]
    add rsp, FRAME
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
    .size ride_rate, .-ride_rate

    .section .note.GNU-stack,"",@progbits
