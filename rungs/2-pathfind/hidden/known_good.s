    .intel_syntax noprefix
    .section .note.GNU-stack,"",@progbits
    .text

    .macro VISIT
    test byte ptr [rbx + rcx], 1
    jz 9f
    cmp dword ptr [r14 + rcx*4], -1
    jne 9f
    mov [r14 + rcx*4], edi
    mov [r9 + r11*4], ecx
    inc r11d
9:
    .endm

    .macro PROBE dir
    test byte ptr [rbx + rcx], 1
    jz 8f
    cmp [r14 + rcx*4], r10d
    jne 8f
    mov esi, \dir
    jmp .Lret
8:
    .endm

    .globl path_next
    .type path_next, @function
path_next:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    mov ebp, ecx
    mov r10d, r8d
    mov r14, r9
    mov eax, r12d
    imul eax, r13d
    mov r15d, eax
    test byte ptr [rbx + rbp], 1
    jz .Lfail
    test byte ptr [rbx + r10], 1
    jz .Lfail
    cmp ebp, r10d
    je .Lsame
    mov rdi, r14
    mov ecx, r15d
    mov eax, -1
    rep stosd
    lea r9, [r14 + r15*4]
    mov dword ptr [r14 + r10*4], 0
    mov [r9], r10d
    xor r8d, r8d
    mov r11d, 1
.Lbfs:
    cmp dword ptr [r14 + rbp*4], -1
    jne .Lfound
    cmp r8d, r11d
    jae .Lfound
    mov esi, [r9 + r8*4]
    inc r8d
    mov eax, esi
    xor edx, edx
    div r12d
    mov edi, [r14 + rsi*4]
    inc edi
    test eax, eax
    jz 1f
    mov ecx, esi
    sub ecx, r12d
    VISIT
1:
    lea ecx, [rdx + 1]
    cmp ecx, r12d
    jae 2f
    lea ecx, [rsi + 1]
    VISIT
2:
    lea ecx, [rax + 1]
    cmp ecx, r13d
    jae 3f
    lea ecx, [rsi + r12]
    VISIT
3:
    test edx, edx
    jz .Lbfs
    lea ecx, [rsi - 1]
    VISIT
    jmp .Lbfs
.Lfound:
    mov edi, [r14 + rbp*4]
    cmp edi, -1
    je .Lfail
    lea r10d, [rdi - 1]
    mov eax, ebp
    xor edx, edx
    div r12d
    test eax, eax
    jz 1f
    mov ecx, ebp
    sub ecx, r12d
    PROBE 0
1:
    lea ecx, [rdx + 1]
    cmp ecx, r12d
    jae 2f
    lea ecx, [rbp + 1]
    PROBE 1
2:
    lea ecx, [rax + 1]
    cmp ecx, r13d
    jae 3f
    lea ecx, [rbp + r12]
    PROBE 2
3:
    test edx, edx
    jz .Lfail
    lea ecx, [rbp - 1]
    PROBE 3
.Lfail:
    mov eax, -1
    jmp .Lout
.Lsame:
    mov eax, 4
    jmp .Lout
.Lret:
    mov eax, edi
    shl eax, 3
    or eax, esi
.Lout:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
    .size path_next, . - path_next
