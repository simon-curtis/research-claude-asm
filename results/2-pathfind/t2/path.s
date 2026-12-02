    .intel_syntax noprefix
    .text
    .globl path_next
    .type path_next, @function
path_next:
    mov esi, esi
    mov edx, edx
    mov ecx, ecx
    mov r8d, r8d
    test byte ptr [rdi+rcx], 1
    jz .Lunreachable
    test byte ptr [rdi+r8], 1
    jz .Lunreachable
    cmp ecx, r8d
    je .Larrived

    push rbx
    push r12
    push r13
    push r14
    push r15

    mov r10d, esi
    imul r10d, edx
    xor eax, eax
.Linit:
    mov dword ptr [r9+rax*4], -1
    inc eax
    cmp eax, r10d
    jb .Linit

    lea r11, [r9+r10*4]
    mov dword ptr [r9+r8*4], 0
    mov dword ptr [r11], r8d
    xor r12d, r12d
    mov r13d, 1

.Lbfs:
    cmp r12d, r13d
    jae .Lsearched
    mov ebx, dword ptr [r11+r12*4]
    inc r12d
    mov r14d, dword ptr [r9+rbx*4]
    inc r14d
    mov eax, ebx
    xor edx, edx
    div esi

.Lnorth:
    cmp ebx, esi
    jb .Least
    mov r15d, ebx
    sub r15d, esi
    test byte ptr [rdi+r15], 1
    jz .Least
    cmp dword ptr [r9+r15*4], -1
    jne .Least
    mov dword ptr [r9+r15*4], r14d
    mov dword ptr [r11+r13*4], r15d
    inc r13d

.Least:
    lea r15d, [rdx+1]
    cmp r15d, esi
    jae .Lsouth
    lea r15d, [rbx+1]
    test byte ptr [rdi+r15], 1
    jz .Lsouth
    cmp dword ptr [r9+r15*4], -1
    jne .Lsouth
    mov dword ptr [r9+r15*4], r14d
    mov dword ptr [r11+r13*4], r15d
    inc r13d

.Lsouth:
    lea r15d, [rbx+rsi]
    cmp r15d, r10d
    jae .Lwest
    test byte ptr [rdi+r15], 1
    jz .Lwest
    cmp dword ptr [r9+r15*4], -1
    jne .Lwest
    mov dword ptr [r9+r15*4], r14d
    mov dword ptr [r11+r13*4], r15d
    inc r13d

.Lwest:
    test edx, edx
    jz .Lbfs
    lea r15d, [rbx-1]
    test byte ptr [rdi+r15], 1
    jz .Lbfs
    cmp dword ptr [r9+r15*4], -1
    jne .Lbfs
    mov dword ptr [r9+r15*4], r14d
    mov dword ptr [r11+r13*4], r15d
    inc r13d
    jmp .Lbfs

.Lsearched:
    mov r14d, dword ptr [r9+rcx*4]
    cmp r14d, -1
    je .Lfail
    lea r15d, [r14-1]
    mov eax, ecx
    xor edx, edx
    div esi

    xor r11d, r11d
    cmp ecx, esi
    jb .Lpick_east
    mov ebx, ecx
    sub ebx, esi
    cmp dword ptr [r9+rbx*4], r15d
    je .Lpicked

.Lpick_east:
    mov r11d, 1
    lea ebx, [rdx+1]
    cmp ebx, esi
    jae .Lpick_south
    lea ebx, [rcx+1]
    cmp dword ptr [r9+rbx*4], r15d
    je .Lpicked

.Lpick_south:
    mov r11d, 2
    lea ebx, [rcx+rsi]
    cmp ebx, r10d
    jae .Lpick_west
    cmp dword ptr [r9+rbx*4], r15d
    je .Lpicked

.Lpick_west:
    mov r11d, 3

.Lpicked:
    mov eax, r14d
    shl eax, 3
    or eax, r11d
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.Lfail:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
.Lunreachable:
    mov eax, -1
    ret

.Larrived:
    mov eax, 4
    ret
    .size path_next, .-path_next

    .section .note.GNU-stack,"",@progbits
