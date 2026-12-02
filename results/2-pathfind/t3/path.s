    .intel_syntax noprefix
    .text
    .globl path_next
    .type path_next, @function

    .macro VISIT skip
    cmp dword ptr [r9 + r11*4], -1
    jne \skip
    test byte ptr [rdi + r11], 1
    jz \skip
    mov dword ptr [r9 + r11*4], r14d
    mov dword ptr [rbp + r12*4], r11d
    inc r12d
    cmp r11d, ecx
    je .Lfound
    .endm

    .macro PROBE dir, skip
    cmp dword ptr [r9 + r11*4], eax
    jne \skip
    lea eax, [r14d*8 + \dir]
    jmp .Lreturn
    .endm

path_next:
    mov esi, esi
    mov edx, edx
    mov ecx, ecx
    mov r8d, r8d
    test byte ptr [rdi + rcx], 1
    jz .Lunreachable_noframe
    test byte ptr [rdi + r8], 1
    jz .Lunreachable_noframe
    cmp ecx, r8d
    jne .Lsearch
    mov eax, 4
    ret
.Lunreachable_noframe:
    mov eax, -1
    ret

.Lsearch:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r10d, esi
    imul r10d, edx
    xor eax, eax
.Lclear:
    mov dword ptr [r9 + rax*4], -1
    inc eax
    cmp eax, r10d
    jb .Lclear

    lea rbp, [r9 + r10*4]
    mov dword ptr [r9 + r8*4], 0
    mov dword ptr [rbp], r8d
    xor ebx, ebx
    mov r12d, 1

.Lloop:
    cmp ebx, r12d
    jae .Lunreachable
    mov r13d, dword ptr [rbp + rbx*4]
    inc ebx
    mov r14d, dword ptr [r9 + r13*4]
    inc r14d
    mov eax, r13d
    xor edx, edx
    div esi
    mov r15d, edx

    cmp r13d, esi
    jb .Lnorth_done
    mov r11d, r13d
    sub r11d, esi
    VISIT .Lnorth_done
.Lnorth_done:
    lea eax, [r15d + 1]
    cmp eax, esi
    jae .Least_done
    lea r11d, [r13d + 1]
    VISIT .Least_done
.Least_done:
    lea r11d, [r13d + esi]
    cmp r11d, r10d
    jae .Lsouth_done
    VISIT .Lsouth_done
.Lsouth_done:
    test r15d, r15d
    jz .Lloop
    lea r11d, [r13d - 1]
    VISIT .Lloop
    jmp .Lloop

.Lfound:
    mov eax, ecx
    xor edx, edx
    div esi
    mov r15d, edx
    lea eax, [r14d - 1]

    cmp ecx, esi
    jb .Lprobe_east
    mov r11d, ecx
    sub r11d, esi
    PROBE 0, .Lprobe_east
.Lprobe_east:
    lea edx, [r15d + 1]
    cmp edx, esi
    jae .Lprobe_south
    lea r11d, [ecx + 1]
    PROBE 1, .Lprobe_south
.Lprobe_south:
    lea r11d, [ecx + esi]
    cmp r11d, r10d
    jae .Lprobe_west
    PROBE 2, .Lprobe_west
.Lprobe_west:
    test r15d, r15d
    jz .Lunreachable
    lea r11d, [ecx - 1]
    PROBE 3, .Lunreachable

.Lunreachable:
    mov eax, -1
.Lreturn:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
    .size path_next, .-path_next

    .section .note.GNU-stack,"",@progbits
