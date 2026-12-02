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
    mov rax, rdi
    xor edx, edx
    movabs rcx, 0x4000000000000000
.Lsq_shrink:
    cmp rcx, rax
    jbe .Lsq_loop
    shr rcx, 2
    jnz .Lsq_shrink
    jmp .Lsq_done
.Lsq_loop:
    lea rsi, [rdx+rcx]
    shr rdx, 1
    cmp rax, rsi
    jb .Lsq_skip
    sub rax, rsi
    add rdx, rcx
.Lsq_skip:
    shr rcx, 2
    jnz .Lsq_loop
.Lsq_done:
    mov eax, edx
    ret
.size isqrt64, .-isqrt64

.globl ride_rate
.type ride_rate, @function
ride_rate:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 24
    mov [rsp], rdx
    mov esi, esi
    mov [rsp+16], rsi
    mov qword ptr [rsp+8], 0
    xor ebx, ebx
    xor r8d, r8d
    xor r9d, r9d
    xor r10d, r10d
    xor r11d, r11d
    xor r12d, r12d
    xor r13d, r13d
    xor r14d, r14d
    xor r15d, r15d

.Lloop:
    cmp r8, rsi
    jae .Lcompleted

    movzx ecx, word ptr [rdi+2]
    movzx eax, byte ptr [rdi+5]
    cmp eax, 1
    jne .Lnolift
    lea rdx, [rcx*8+400]
    cmp rbx, rdx
    cmovl rbx, rdx
.Lnolift:
    movsx rdx, word ptr [rdi]
    imul rdx, rdx, 20
    sub rbx, rdx
    movzx edx, byte ptr [rdi+4]
    mov ebp, 7
    cmp edx, ebp
    cmova edx, ebp
    add edx, 2
    imul rdx, rcx
    sub rbx, rdx
    cmp eax, 3
    jne .Lnoboost
    mov rdx, rcx
    shl rdx, 6
    add rbx, rdx
.Lnoboost:
    cmp eax, 2
    jne .Lnobrake
    mov edx, 900
    cmp rbx, rdx
    cmovg rbx, rdx
.Lnobrake:
    test rbx, rbx
    jle .Lstall

    mov rax, rbx
    xor edx, edx
    movabs rcx, 0x4000000000000000
.Lrs_shrink:
    cmp rcx, rax
    jbe .Lrs_loop
    shr rcx, 2
    jmp .Lrs_shrink
.Lrs_loop:
    lea rbp, [rdx+rcx]
    shr rdx, 1
    cmp rax, rbp
    jb .Lrs_skip
    sub rax, rbp
    add rdx, rcx
.Lrs_skip:
    shr rcx, 2
    jnz .Lrs_loop
    mov rbp, rdx

    cmp rbp, [rsp+8]
    jbe .Lnomax
    mov [rsp+8], rbp
.Lnomax:
    movsx rax, word ptr [rdi]
    test rax, rax
    jns .Lclimb
    neg rax
    add r12, rax
    jmp .Ldropped
.Lclimb:
    xor r12d, r12d
.Ldropped:
    cmp r12, r13
    cmova r13, r12

    imul rax, rbp
    shr rax, 5
    add r9, rax

    movzx ecx, byte ptr [rdi+4]
    mov eax, 7
    cmp ecx, eax
    cmova ecx, eax

    mov rax, rcx
    imul rax, rbp
    shr rax, 2
    mov rdx, rbp
    sub rdx, r11
    jns .Lvpos
    neg rdx
.Lvpos:
    lea rax, [rax+rdx*2]
    cmp rax, r14
    cmova r14, rax

    imul rcx, rcx
    movzx eax, word ptr [rdi+2]
    imul rcx, rax
    shr rcx, 3
    add r15, rcx

    mov rcx, rax
    imul rax, rbp
    shr rax, 6
    add r9, rax

    mov rax, rcx
    shl rax, 8
    xor edx, edx
    div rbp
    add r10, rax

    mov r11, rbp
    inc r8
    add rdi, 8
    jmp .Lloop

.Lstall:
    mov [rsp+16], r8
    xor eax, eax
    xor ecx, ecx
    jmp .Lstore

.Lcompleted:
    mov rcx, r15
    shr rcx, 4
    add rcx, 64
    mov rax, r9
    shl rax, 6
    xor edx, edx
    div rcx
    mov ecx, 9999
    cmp rax, rcx
    cmova rax, rcx
    mov ecx, 1

.Lstore:
    mov rdi, [rsp]
    mov [rdi], eax
    mov [rdi+28], ecx
    mov edx, 0xFFFFFFFF

    mov rsi, r14
    cmp rsi, rdx
    cmova rsi, rdx
    mov [rdi+4], esi

    mov rsi, r15
    cmp rsi, rdx
    cmova rsi, rdx
    mov [rdi+8], esi

    mov rsi, [rsp+8]
    cmp rsi, rdx
    cmova rsi, rdx
    mov [rdi+12], esi

    mov rsi, r13
    cmp rsi, rdx
    cmova rsi, rdx
    mov [rdi+16], esi

    mov rsi, r10
    cmp rsi, rdx
    cmova rsi, rdx
    mov [rdi+20], esi

    mov rsi, [rsp+16]
    mov [rdi+24], esi

    add rsp, 24
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.size ride_rate, .-ride_rate

.section .note.GNU-stack,"",@progbits
