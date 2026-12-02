    .intel_syntax noprefix
    .text
    .globl path_next
    .type path_next, @function

    .macro VISIT skip
    test byte ptr [rdi + rax], 1
    jz \skip
    cmp dword ptr [r9 + rax*4], -1
    jne \skip
    mov dword ptr [r9 + rax*4], ebx
    cmp eax, ecx
    je .Lfound
    mov dword ptr [r12 + r11*4], eax
    inc r11d
\skip:
    .endm

    .macro PROBE dir, skip
    test byte ptr [rdi + rax], 1
    jz \skip
    cmp dword ptr [r9 + rax*4], r13d
    jne \skip
    lea eax, [rbx*8 + \dir]
    jmp .Ldone
\skip:
    .endm

path_next:
    mov esi, esi
    mov edx, edx
    mov ecx, ecx
    mov r8d, r8d
    test byte ptr [rdi + rcx], 1
    jz .Lfail
    test byte ptr [rdi + r8], 1
    jz .Lfail
    cmp ecx, r8d
    jne .Lsearch
    mov eax, 4
    ret

.Lsearch:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r15d, esi
    imul r15d, edx
    lea r12, [r9 + r15*4]
    xor eax, eax
.Linit:
    mov dword ptr [r9 + rax*4], -1
    inc eax
    cmp eax, r15d
    jb .Linit
    mov dword ptr [r9 + r8*4], 0
    mov dword ptr [r12], r8d
    xor r10d, r10d
    mov r11d, 1

.Lloop:
    cmp r10d, r11d
    jae .Lunreachable
    mov r13d, dword ptr [r12 + r10*4]
    inc r10d
    mov ebx, dword ptr [r9 + r13*4]
    inc ebx
    mov eax, r13d
    xor edx, edx
    div esi
    mov r14d, edx

    cmp r13d, esi
    jb .LnoN
    mov eax, r13d
    sub eax, esi
    VISIT .LnoN

    lea edx, [r14 + 1]
    cmp edx, esi
    jae .LnoE
    lea eax, [r13 + 1]
    VISIT .LnoE

    mov eax, r13d
    add eax, esi
    cmp eax, r15d
    jae .LnoS
    VISIT .LnoS

    test r14d, r14d
    jz .LnoW
    lea eax, [r13 - 1]
    VISIT .LnoW
    jmp .Lloop

.Lfound:
    lea r13d, [rbx - 1]
    mov eax, ecx
    xor edx, edx
    div esi
    mov r14d, edx

    cmp ecx, esi
    jb .LpN
    mov eax, ecx
    sub eax, esi
    PROBE 0, .LpN

    lea edx, [r14 + 1]
    cmp edx, esi
    jae .LpE
    lea eax, [rcx + 1]
    PROBE 1, .LpE

    mov eax, ecx
    add eax, esi
    cmp eax, r15d
    jae .LpS
    PROBE 2, .LpS

    test r14d, r14d
    jz .LpW
    lea eax, [rcx - 1]
    PROBE 3, .LpW

.Lunreachable:
    mov eax, -1
.Ldone:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.Lfail:
    mov eax, -1
    ret

    .size path_next, .-path_next
    .section .note.GNU-stack,"",@progbits
