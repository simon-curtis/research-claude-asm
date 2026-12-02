    .intel_syntax noprefix
    .section .note.GNU-stack,"",@progbits

    .bss
    .p2align 4
host_rsp:   .quad 0
callee_rsp: .quad 0
report:     .quad 0
arg5:       .quad 0

    .macro SAVE_HOST
    push rbp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov [rip + host_rsp], rsp
    .endm

    .macro SENTINELS
    movabs rbx, 0xB0B0B0B0B0B0B0B0
    movabs rbp, 0xB1B1B1B1B1B1B1B1
    movabs r12, 0xC2C2C2C2C2C2C2C2
    movabs r13, 0xC3C3C3C3C3C3C3C3
    movabs r14, 0xC4C4C4C4C4C4C4C4
    movabs r15, 0xC5C5C5C5C5C5C5C5
    .endm

    .macro CHECK_AND_RETURN
    mov rdi, rsp
    sub rdi, [rip + callee_rsp]
    mov rsp, [rip + host_rsp]
    mov r8, [rip + report]
    mov [r8 + 8], rdi

    xor ecx, ecx
    movabs rdx, 0xB0B0B0B0B0B0B0B0
    cmp rbx, rdx
    setne cl
    xor edx, edx
    movabs rsi, 0xB1B1B1B1B1B1B1B1
    cmp rbp, rsi
    setne dl
    shl edx, 1
    or ecx, edx
    xor edx, edx
    movabs rsi, 0xC2C2C2C2C2C2C2C2
    cmp r12, rsi
    setne dl
    shl edx, 2
    or ecx, edx
    xor edx, edx
    movabs rsi, 0xC3C3C3C3C3C3C3C3
    cmp r13, rsi
    setne dl
    shl edx, 3
    or ecx, edx
    xor edx, edx
    movabs rsi, 0xC4C4C4C4C4C4C4C4
    cmp r14, rsi
    setne dl
    shl edx, 4
    or ecx, edx
    xor edx, edx
    movabs rsi, 0xC5C5C5C5C5C5C5C5
    cmp r15, rsi
    setne dl
    shl edx, 5
    or ecx, edx
    mov [r8], rcx

    pushfq
    pop rdx
    shr rdx, 10
    and edx, 1
    mov [r8 + 16], rdx
    cld

    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
    .endm

    .text
    .globl abi_call
    .type abi_call, @function
# uint64_t abi_call(void *fn, uint64_t a0, uint64_t a1, uint64_t a2, struct abi_report *rep)
# rep: +0 clobbered-register mask, +8 rsp delta, +16 direction flag left set
abi_call:
    SAVE_HOST
    mov [rip + report], r8
    mov rax, rdi
    mov rdi, rsi
    mov rsi, rdx
    mov rdx, rcx
    SENTINELS
    movabs rcx, 0xDEAD00000000DEAD
    movabs r8,  0xDEAD11111111DEAD
    movabs r9,  0xDEAD22222222DEAD
    movabs r10, 0xDEAD33333333DEAD
    movabs r11, 0xDEAD44444444DEAD
    mov [rip + callee_rsp], rsp
    call rax
    CHECK_AND_RETURN
    .size abi_call, . - abi_call

    .globl abi_call6
    .type abi_call6, @function
# uint64_t abi_call6(void *fn, a0, a1, a2, a3, a4, a5, struct abi_report *rep)
abi_call6:
    mov rax, [rsp + 8]
    mov [rip + arg5], rax
    mov rax, [rsp + 16]
    mov [rip + report], rax
    SAVE_HOST
    mov rax, rdi
    mov rdi, rsi
    mov rsi, rdx
    mov rdx, rcx
    mov rcx, r8
    mov r8, r9
    mov r9, [rip + arg5]
    SENTINELS
    movabs r10, 0xDEAD33333333DEAD
    movabs r11, 0xDEAD44444444DEAD
    mov [rip + callee_rsp], rsp
    call rax
    CHECK_AND_RETURN
    .size abi_call6, . - abi_call6
