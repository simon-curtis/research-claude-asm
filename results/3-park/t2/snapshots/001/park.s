    .intel_syntax noprefix

    .equ INCAP, 270336
    .equ OUTCAP, 65536
    .equ MAXCELLS, 4096
    .equ NSLOTS, 64
    .equ QMAX, 16

    .equ R_STATE, 0
    .equ R_OPEN, 4
    .equ R_QCNT, 8
    .equ R_NRID, 12
    .equ R_TIMER, 16
    .equ R_CAP, 20
    .equ R_DUR, 24
    .equ R_PRICE, 28
    .equ R_ENT, 32
    .equ R_EXC, 36
    .equ R_INT, 40
    .equ R_NAU, 44
    .equ R_TOTAL, 48
    .equ R_INCOME, 56
    .equ R_QUEUE, 64
    .equ R_RIDERS, 128
    .equ R_SHIFT, 8

    .equ RS_IDLE, 0
    .equ RS_LOADING, 1
    .equ RS_RUNNING, 2
    .equ RS_UNLOADING, 3

    .equ G_STATE, 0
    .equ G_POS, 4
    .equ G_TARGET, 8
    .equ G_MONEY, 12
    .equ G_HAPPY, 16
    .equ G_NAU, 20
    .equ G_SHIFT, 5

    .equ GS_FREE, 0
    .equ GS_WALK, 1
    .equ GS_LEAVING, 2
    .equ GS_QUEUED, 3
    .equ GS_RIDING, 4

    .section .rodata
s_trace_flag:   .asciz "--trace"
s_t:            .asciz "t "
s_spawn:        .asciz "spawn"
s_leaving:      .asciz "leaving"
s_exit:         .asciz "exit"
s_join:         .asciz "join"
s_board:        .asciz "board"
s_unload:       .asciz "unload"
s_arrive:       .asciz "arrive"
s_idle:         .asciz "idle"
s_load:         .asciz "load"
s_depart:       .asciz "depart"
s_ride:         .asciz "ride "
s_open_exc:     .asciz " open excitement "
s_intensity:    .asciz " intensity "
s_nausea:       .asciz " nausea "
s_riders:       .asciz " riders "
s_income_mid:   .asciz " income "
s_closed:       .asciz " closed\n"
s_spawned:      .asciz "guests spawned "
s_exited:       .asciz " exited "
s_in_park:      .asciz " in_park "
s_income:       .asciz "income "
s_happiness:    .asciz "happiness "

    .bss
    .balign 64
inbuf:      .skip INCAP
outbuf:     .skip OUTCAP
segbuf:     .skip 512 * 8
scratch:    .skip 2 * MAXCELLS * 4
rides:      .skip 8 << R_SHIFT
guests:     .skip NSLOTS << G_SHIFT
mapc:       .skip MAXCELLS
grid:       .skip MAXCELLS
marks:      .skip MAXCELLS
ratings:    .skip 32
numbuf:     .skip 32
openlist:   .skip 32
prng_state: .skip 8
inlen:      .skip 4
inpos:      .skip 4
outlen:     .skip 4
g_w:        .skip 4
g_h:        .skip 4
g_nrides:   .skip 4
g_nopen:    .skip 4
g_ticks:    .skip 4
g_tick:     .skip 4
g_entrance: .skip 4
g_spawned:  .skip 4
g_exited:   .skip 4
g_trace:    .skip 4

    .text

    .type flush, @function
flush:
    push rbx
    push r12
    sub rsp, 8
    lea rbx, [rip + outbuf]
    mov r12d, dword ptr [rip + outlen]
.Lfl_loop:
    test r12, r12
    jz .Lfl_done
    mov edi, 1
    mov rsi, rbx
    mov rdx, r12
    mov eax, 1
    syscall
    test rax, rax
    jle .Lfl_done
    add rbx, rax
    sub r12, rax
    jmp .Lfl_loop
.Lfl_done:
    mov dword ptr [rip + outlen], 0
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size flush, .-flush

    .type out_mem, @function
out_mem:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12, rsi
.Lom_loop:
    test r12, r12
    jz .Lom_done
    mov eax, dword ptr [rip + outlen]
    cmp eax, OUTCAP
    jb .Lom_put
    call flush
    xor eax, eax
.Lom_put:
    movzx ecx, byte ptr [rbx]
    lea rdx, [rip + outbuf]
    mov byte ptr [rdx + rax], cl
    inc eax
    mov dword ptr [rip + outlen], eax
    inc rbx
    dec r12
    jmp .Lom_loop
.Lom_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size out_mem, .-out_mem

    .type out_byte, @function
out_byte:
    push rbx
    mov ebx, edi
    mov eax, dword ptr [rip + outlen]
    cmp eax, OUTCAP
    jb .Lob_put
    call flush
    xor eax, eax
.Lob_put:
    lea rdx, [rip + outbuf]
    mov byte ptr [rdx + rax], bl
    inc eax
    mov dword ptr [rip + outlen], eax
    pop rbx
    ret
    .size out_byte, .-out_byte

    .type out_cstr, @function
out_cstr:
    sub rsp, 8
    xor esi, esi
.Locs_len:
    cmp byte ptr [rdi + rsi], 0
    je .Locs_write
    inc rsi
    jmp .Locs_len
.Locs_write:
    call out_mem
    add rsp, 8
    ret
    .size out_cstr, .-out_cstr

    .type out_uint, @function
out_uint:
    sub rsp, 8
    lea r8, [rip + numbuf + 24]
    mov rsi, r8
    mov rax, rdi
    mov ecx, 10
.Lou_loop:
    xor edx, edx
    div rcx
    add dl, '0'
    dec rsi
    mov byte ptr [rsi], dl
    test rax, rax
    jnz .Lou_loop
    mov rdi, rsi
    mov rsi, r8
    sub rsi, rdi
    call out_mem
    add rsp, 8
    ret
    .size out_uint, .-out_uint

    .type emit, @function
emit:
    cmp dword ptr [rip + g_trace], 0
    jne .Lem_go
    ret
.Lem_go:
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    lea rdi, [rip + s_t]
    call out_cstr
    mov edi, dword ptr [rip + g_tick]
    call out_uint
    mov edi, ' '
    call out_byte
    mov rdi, rbx
    call out_cstr
    cmp r12d, -1
    je .Lem_nog
    mov edi, ' '
    call out_byte
    mov edi, r12d
    call out_uint
.Lem_nog:
    cmp r13d, -1
    je .Lem_nor
    mov edi, ' '
    call out_byte
    lea edi, [r13 + 'A']
    call out_byte
.Lem_nor:
    mov edi, 10
    call out_byte
    pop r13
    pop r12
    pop rbx
    ret
    .size emit, .-emit

    .type read_all, @function
read_all:
    push rbx
    xor ebx, ebx
.Lra_loop:
    mov edx, INCAP
    sub edx, ebx
    jz .Lra_done
    xor edi, edi
    lea rsi, [rip + inbuf]
    add rsi, rbx
    mov eax, 0
    syscall
    test rax, rax
    jle .Lra_done
    add rbx, rax
    jmp .Lra_loop
.Lra_done:
    mov dword ptr [rip + inlen], ebx
    pop rbx
    ret
    .size read_all, .-read_all

    .type skip_ws, @function
skip_ws:
    mov eax, dword ptr [rip + inpos]
    mov edx, dword ptr [rip + inlen]
    lea rcx, [rip + inbuf]
.Lsw_loop:
    cmp eax, edx
    jae .Lsw_done
    cmp byte ptr [rcx + rax], ' '
    ja .Lsw_done
    inc eax
    jmp .Lsw_loop
.Lsw_done:
    mov dword ptr [rip + inpos], eax
    ret
    .size skip_ws, .-skip_ws

    .type parse_int, @function
parse_int:
    sub rsp, 8
    call skip_ws
    mov ecx, eax
    mov edx, dword ptr [rip + inlen]
    lea r10, [rip + inbuf]
    xor r8d, r8d
    cmp ecx, edx
    jae .Lpi_digits
    cmp byte ptr [r10 + rcx], '-'
    jne .Lpi_digits
    mov r8d, 1
    inc ecx
.Lpi_digits:
    xor eax, eax
.Lpi_loop:
    cmp ecx, edx
    jae .Lpi_end
    movzx r9d, byte ptr [r10 + rcx]
    sub r9d, '0'
    cmp r9d, 9
    ja .Lpi_end
    imul rax, rax, 10
    add rax, r9
    inc ecx
    jmp .Lpi_loop
.Lpi_end:
    mov dword ptr [rip + inpos], ecx
    test r8d, r8d
    jz .Lpi_ret
    neg rax
.Lpi_ret:
    add rsp, 8
    ret
    .size parse_int, .-parse_int

    .type parse_map, @function
parse_map:
    push rbx
    push r12
    push r13
    push r14
    push r15
    call parse_int
    mov dword ptr [rip + g_w], eax
    call parse_int
    mov dword ptr [rip + g_h], eax
    xor r12d, r12d
    xor ebx, ebx
.Lpm_row:
    cmp ebx, dword ptr [rip + g_h]
    jae .Lpm_done
    call skip_ws
    lea r13, [rip + inbuf]
    add r13, rax
    xor r14d, r14d
.Lpm_col:
    cmp r14d, dword ptr [rip + g_w]
    jae .Lpm_col_done
    movzx eax, byte ptr [r13 + r14]
    lea ecx, [r12 + r14]
    mov edi, ecx
    mov esi, eax
    call store_cell
    inc r14d
    jmp .Lpm_col
.Lpm_col_done:
    mov eax, dword ptr [rip + g_w]
    add dword ptr [rip + inpos], eax
    add r12d, eax
    inc ebx
    jmp .Lpm_row
.Lpm_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size parse_map, .-parse_map

    .type store_cell, @function
store_cell:
    lea rdx, [rip + mapc]
    mov byte ptr [rdx + rdi], sil
    xor eax, eax
    cmp sil, '.'
    setne al
    lea rdx, [rip + grid]
    mov byte ptr [rdx + rdi], al
    cmp sil, '*'
    jne .Lsc_letter
    mov dword ptr [rip + g_entrance], edi
    ret
.Lsc_letter:
    sub esi, 'A'
    cmp esi, 7
    ja .Lsc_done
    shl esi, R_SHIFT
    lea rdx, [rip + rides]
    mov dword ptr [rdx + rsi + R_ENT], edi
.Lsc_done:
    ret
    .size store_cell, .-store_cell

    .type parse_rides, @function
parse_rides:
    push rbx
    push r12
    push r13
    push r14
    push r15
    call parse_int
    mov dword ptr [rip + g_nrides], eax
    xor ebx, ebx
    xor r15d, r15d
.Lpr_ride:
    cmp ebx, dword ptr [rip + g_nrides]
    jae .Lpr_done
    mov r12d, ebx
    shl r12d, R_SHIFT
    lea rax, [rip + rides]
    add r12, rax
    call parse_int
    mov dword ptr [r12 + R_CAP], eax
    call parse_int
    mov dword ptr [r12 + R_DUR], eax
    call parse_int
    mov dword ptr [r12 + R_PRICE], eax
    call parse_int
    mov r13d, eax
    lea r14, [rip + segbuf]
    mov edi, r13d
    mov rsi, r14
    call parse_segments
    mov rdi, r14
    mov esi, r13d
    lea rdx, [rip + ratings]
    call ride_rate
    lea rax, [rip + ratings]
    mov ecx, dword ptr [rax]
    mov dword ptr [r12 + R_EXC], ecx
    mov ecx, dword ptr [rax + 4]
    mov dword ptr [r12 + R_INT], ecx
    mov ecx, dword ptr [rax + 8]
    mov dword ptr [r12 + R_NAU], ecx
    mov ecx, dword ptr [rax + 28]
    and ecx, 1
    mov dword ptr [r12 + R_OPEN], ecx
    jz .Lpr_next
    lea rax, [rip + openlist]
    mov dword ptr [rax + r15*4], ebx
    inc r15d
.Lpr_next:
    inc ebx
    jmp .Lpr_ride
.Lpr_done:
    mov dword ptr [rip + g_nopen], r15d
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size parse_rides, .-parse_rides

    .type parse_segments, @function
parse_segments:
    push rbx
    push r12
    push r13
    mov r12d, edi
    mov rbx, rsi
.Lps_loop:
    test r12d, r12d
    jz .Lps_done
    call parse_int
    mov word ptr [rbx], ax
    call parse_int
    mov word ptr [rbx + 2], ax
    call parse_int
    mov byte ptr [rbx + 4], al
    call parse_int
    mov byte ptr [rbx + 5], al
    mov word ptr [rbx + 6], 0
    add rbx, 8
    dec r12d
    jmp .Lps_loop
.Lps_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size parse_segments, .-parse_segments

    .type choose_target, @function
choose_target:
    push rbx
    push r12
    sub rsp, 8
    mov r12d, edi
    mov ebx, edi
    shl ebx, G_SHIFT
    lea rax, [rip + guests]
    add rbx, rax
    cmp dword ptr [rip + g_nopen], 0
    je .Lct_leave
    cmp dword ptr [rbx + G_HAPPY], 40
    jb .Lct_leave
    cmp dword ptr [rbx + G_NAU], 160
    ja .Lct_leave
    lea rdi, [rip + prng_state]
    call prng_next
    mov ecx, dword ptr [rip + g_nopen]
    xor edx, edx
    div rcx
    lea rax, [rip + openlist]
    mov eax, dword ptr [rax + rdx*4]
    mov ecx, eax
    shl ecx, R_SHIFT
    lea rdx, [rip + rides]
    mov edx, dword ptr [rdx + rcx + R_PRICE]
    cmp dword ptr [rbx + G_MONEY], edx
    jb .Lct_leave
    mov dword ptr [rbx + G_TARGET], eax
    mov dword ptr [rbx + G_STATE], GS_WALK
    jmp .Lct_done
.Lct_leave:
    mov dword ptr [rbx + G_STATE], GS_LEAVING
    lea rdi, [rip + s_leaving]
    mov esi, r12d
    mov edx, -1
    call emit
.Lct_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size choose_target, .-choose_target

    .type ride_load, @function
ride_load:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12d, esi
.Lrl_loop:
    mov eax, dword ptr [rbx + R_NRID]
    cmp eax, dword ptr [rbx + R_CAP]
    jae .Lrl_depart
    mov ecx, dword ptr [rbx + R_QCNT]
    test ecx, ecx
    jz .Lrl_depart
    mov r13d, dword ptr [rbx + R_QUEUE]
    dec ecx
    mov dword ptr [rbx + R_QCNT], ecx
    xor edx, edx
.Lrl_shift:
    cmp edx, ecx
    jae .Lrl_board
    mov eax, dword ptr [rbx + rdx*4 + R_QUEUE + 4]
    mov dword ptr [rbx + rdx*4 + R_QUEUE], eax
    inc edx
    jmp .Lrl_shift
.Lrl_board:
    mov r14d, r13d
    shl r14d, G_SHIFT
    lea rax, [rip + guests]
    add r14, rax
    mov eax, dword ptr [rbx + R_PRICE]
    sub dword ptr [r14 + G_MONEY], eax
    add qword ptr [rbx + R_INCOME], rax
    inc qword ptr [rbx + R_TOTAL]
    mov ecx, dword ptr [rbx + R_NRID]
    mov dword ptr [rbx + rcx*4 + R_RIDERS], r13d
    inc ecx
    mov dword ptr [rbx + R_NRID], ecx
    mov dword ptr [r14 + G_STATE], GS_RIDING
    lea rdi, [rip + s_board]
    mov esi, r13d
    mov edx, r12d
    call emit
    jmp .Lrl_loop
.Lrl_depart:
    mov dword ptr [rbx + R_STATE], RS_RUNNING
    mov eax, dword ptr [rbx + R_DUR]
    mov dword ptr [rbx + R_TIMER], eax
    lea rdi, [rip + s_depart]
    mov esi, -1
    mov edx, r12d
    call emit
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size ride_load, .-ride_load

    .type ride_unload, @function
ride_unload:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12d, esi
    xor r15d, r15d
.Lru_loop:
    cmp r15d, dword ptr [rbx + R_NRID]
    jae .Lru_done
    mov r13d, dword ptr [rbx + r15*4 + R_RIDERS]
    lea rdi, [rip + s_unload]
    mov esi, r13d
    mov edx, r12d
    call emit
    mov r14d, r13d
    shl r14d, G_SHIFT
    lea rax, [rip + guests]
    add r14, rax
    mov eax, dword ptr [rbx + R_ENT]
    mov dword ptr [r14 + G_POS], eax
    mov eax, dword ptr [rbx + R_EXC]
    xor edx, edx
    mov ecx, 50
    div ecx
    add eax, dword ptr [r14 + G_HAPPY]
    mov ecx, 255
    cmp eax, ecx
    cmova eax, ecx
    mov dword ptr [r14 + G_HAPPY], eax
    mov eax, dword ptr [rbx + R_NAU]
    shr eax, 6
    add eax, dword ptr [r14 + G_NAU]
    cmp eax, ecx
    cmova eax, ecx
    mov dword ptr [r14 + G_NAU], eax
    mov edi, r13d
    call choose_target
    inc r15d
    jmp .Lru_loop
.Lru_done:
    mov dword ptr [rbx + R_NRID], 0
    mov dword ptr [rbx + R_STATE], RS_IDLE
    lea rdi, [rip + s_idle]
    mov esi, -1
    mov edx, r12d
    call emit
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size ride_unload, .-ride_unload

    .type ride_tick, @function
ride_tick:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    mov eax, dword ptr [rbx + R_STATE]
    cmp eax, RS_RUNNING
    je .Lrt_running
    cmp eax, RS_UNLOADING
    je .Lrt_unloading
    cmp eax, RS_IDLE
    je .Lrt_idle
    mov rdi, rbx
    mov esi, r12d
    call ride_load
    jmp .Lrt_done
.Lrt_running:
    dec dword ptr [rbx + R_TIMER]
    jnz .Lrt_done
    mov dword ptr [rbx + R_STATE], RS_UNLOADING
    lea rdi, [rip + s_arrive]
    mov esi, -1
    mov edx, r12d
    call emit
    jmp .Lrt_done
.Lrt_unloading:
    mov rdi, rbx
    mov esi, r12d
    call ride_unload
    jmp .Lrt_done
.Lrt_idle:
    cmp dword ptr [rbx + R_QCNT], 0
    je .Lrt_done
    mov dword ptr [rbx + R_STATE], RS_LOADING
    lea rdi, [rip + s_load]
    mov esi, -1
    mov edx, r12d
    call emit
.Lrt_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size ride_tick, .-ride_tick

    .type phase_rides, @function
phase_rides:
    push rbx
    push r12
    sub rsp, 8
    xor r12d, r12d
.Lphr_loop:
    cmp r12d, dword ptr [rip + g_nrides]
    jae .Lphr_done
    mov ebx, r12d
    shl ebx, R_SHIFT
    lea rax, [rip + rides]
    add rbx, rax
    cmp dword ptr [rbx + R_OPEN], 0
    je .Lphr_next
    mov rdi, rbx
    mov esi, r12d
    call ride_tick
.Lphr_next:
    inc r12d
    jmp .Lphr_loop
.Lphr_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size phase_rides, .-phase_rides

    .type route_step, @function
route_step:
    push rbx
    mov rbx, rdi
    mov r8d, esi
    lea rdi, [rip + grid]
    mov esi, dword ptr [rip + g_w]
    mov edx, dword ptr [rip + g_h]
    mov ecx, dword ptr [rbx + G_POS]
    lea r9, [rip + scratch]
    call path_next
    test eax, eax
    js .Lrs_done
    and eax, 7
    mov ecx, dword ptr [rbx + G_POS]
    mov edx, dword ptr [rip + g_w]
    cmp eax, 0
    je .Lrs_north
    cmp eax, 1
    je .Lrs_east
    cmp eax, 2
    je .Lrs_south
    dec ecx
    jmp .Lrs_store
.Lrs_north:
    sub ecx, edx
    jmp .Lrs_store
.Lrs_east:
    inc ecx
    jmp .Lrs_store
.Lrs_south:
    add ecx, edx
.Lrs_store:
    mov dword ptr [rbx + G_POS], ecx
    xor eax, eax
.Lrs_done:
    pop rbx
    ret
    .size route_step, .-route_step

    .type guest_walk, @function
guest_walk:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rdi
    mov r12d, esi
    mov r13d, dword ptr [rbx + G_TARGET]
    mov r14d, r13d
    shl r14d, R_SHIFT
    lea rax, [rip + rides]
    add r14, rax
    mov esi, dword ptr [r14 + R_ENT]
    cmp dword ptr [rbx + G_POS], esi
    jne .Lgw_route
    mov ecx, dword ptr [r14 + R_QCNT]
    cmp ecx, QMAX
    jae .Lgw_full
    mov dword ptr [r14 + rcx*4 + R_QUEUE], r12d
    inc ecx
    mov dword ptr [r14 + R_QCNT], ecx
    mov dword ptr [rbx + G_STATE], GS_QUEUED
    lea rdi, [rip + s_join]
    mov esi, r12d
    mov edx, r13d
    call emit
    jmp .Lgw_done
.Lgw_full:
    mov r15d, 5
    jmp .Lgw_unhappy
.Lgw_route:
    mov rdi, rbx
    call route_step
    test eax, eax
    jns .Lgw_done
    mov r15d, 10
.Lgw_unhappy:
    mov eax, dword ptr [rbx + G_HAPPY]
    xor ecx, ecx
    sub eax, r15d
    cmovb eax, ecx
    mov dword ptr [rbx + G_HAPPY], eax
    mov edi, r12d
    call choose_target
.Lgw_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size guest_walk, .-guest_walk

    .type guest_leave, @function
guest_leave:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    mov esi, dword ptr [rip + g_entrance]
    cmp dword ptr [rbx + G_POS], esi
    je .Lgl_exit
    mov rdi, rbx
    call route_step
    test eax, eax
    jns .Lgl_done
.Lgl_exit:
    mov dword ptr [rbx + G_STATE], GS_FREE
    inc dword ptr [rip + g_exited]
    lea rdi, [rip + s_exit]
    mov esi, r12d
    mov edx, -1
    call emit
.Lgl_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size guest_leave, .-guest_leave

    .type phase_guests, @function
phase_guests:
    push rbx
    push r12
    sub rsp, 8
    xor r12d, r12d
.Lpg_loop:
    cmp r12d, NSLOTS
    jae .Lpg_done
    mov ebx, r12d
    shl ebx, G_SHIFT
    lea rax, [rip + guests]
    add rbx, rax
    mov eax, dword ptr [rbx + G_STATE]
    cmp eax, GS_WALK
    je .Lpg_walk
    cmp eax, GS_LEAVING
    jne .Lpg_next
    mov rdi, rbx
    mov esi, r12d
    call guest_leave
    jmp .Lpg_next
.Lpg_walk:
    mov rdi, rbx
    mov esi, r12d
    call guest_walk
.Lpg_next:
    inc r12d
    jmp .Lpg_loop
.Lpg_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size phase_guests, .-phase_guests

    .type phase_spawn, @function
phase_spawn:
    push rbx
    push r12
    sub rsp, 8
    xor r12d, r12d
    lea rbx, [rip + guests]
.Lsp_find:
    cmp r12d, NSLOTS
    jae .Lsp_done
    cmp dword ptr [rbx + G_STATE], GS_FREE
    je .Lsp_found
    add rbx, 1 << G_SHIFT
    inc r12d
    jmp .Lsp_find
.Lsp_found:
    inc dword ptr [rip + g_spawned]
    lea rdi, [rip + s_spawn]
    mov esi, r12d
    mov edx, -1
    call emit
    mov eax, dword ptr [rip + g_entrance]
    mov dword ptr [rbx + G_POS], eax
    lea rdi, [rip + prng_state]
    call prng_next
    xor edx, edx
    mov ecx, 80
    div rcx
    add edx, 20
    mov dword ptr [rbx + G_MONEY], edx
    mov dword ptr [rbx + G_HAPPY], 160
    mov dword ptr [rbx + G_NAU], 0
    mov dword ptr [rbx + G_TARGET], 0
    mov dword ptr [rbx + G_STATE], GS_WALK
    mov edi, r12d
    call choose_target
.Lsp_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size phase_spawn, .-phase_spawn

    .type simulate, @function
simulate:
    push rbx
    xor ebx, ebx
.Lsim_loop:
    cmp ebx, dword ptr [rip + g_ticks]
    jae .Lsim_done
    mov dword ptr [rip + g_tick], ebx
    call phase_rides
    call phase_guests
    test ebx, 3
    jnz .Lsim_next
    call phase_spawn
.Lsim_next:
    inc ebx
    jmp .Lsim_loop
.Lsim_done:
    pop rbx
    ret
    .size simulate, .-simulate

    .type report_ride, @function
report_ride:
    push rbx
    push r12
    sub rsp, 8
    mov rbx, rdi
    mov r12d, esi
    lea rdi, [rip + s_ride]
    call out_cstr
    lea edi, [r12 + 'A']
    call out_byte
    cmp dword ptr [rbx + R_OPEN], 0
    jne .Lrr_open
    lea rdi, [rip + s_closed]
    call out_cstr
    jmp .Lrr_done
.Lrr_open:
    lea rdi, [rip + s_open_exc]
    call out_cstr
    mov edi, dword ptr [rbx + R_EXC]
    call out_uint
    lea rdi, [rip + s_intensity]
    call out_cstr
    mov edi, dword ptr [rbx + R_INT]
    call out_uint
    lea rdi, [rip + s_nausea]
    call out_cstr
    mov edi, dword ptr [rbx + R_NAU]
    call out_uint
    lea rdi, [rip + s_riders]
    call out_cstr
    mov rdi, qword ptr [rbx + R_TOTAL]
    call out_uint
    lea rdi, [rip + s_income_mid]
    call out_cstr
    mov rdi, qword ptr [rbx + R_INCOME]
    call out_uint
    mov edi, 10
    call out_byte
.Lrr_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size report_ride, .-report_ride

    .type report_map, @function
report_map:
    push rbx
    push r12
    push r13
    push r14
    push r15
    lea r13, [rip + mapc]
    lea r14, [rip + marks]
    xor ebx, ebx
.Lrm_row:
    cmp ebx, dword ptr [rip + g_h]
    jae .Lrm_done
    xor r12d, r12d
.Lrm_col:
    cmp r12d, dword ptr [rip + g_w]
    jae .Lrm_eol
    movzx edi, byte ptr [r13]
    cmp byte ptr [r14], 0
    je .Lrm_put
    cmp edi, '#'
    je .Lrm_mark
    cmp edi, '.'
    jne .Lrm_put
.Lrm_mark:
    mov edi, '@'
.Lrm_put:
    call out_byte
    inc r13
    inc r14
    inc r12d
    jmp .Lrm_col
.Lrm_eol:
    mov edi, 10
    call out_byte
    inc ebx
    jmp .Lrm_row
.Lrm_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size report_map, .-report_map

    .type report, @function
report:
    push rbx
    push r12
    push r13
    push r14
    push r15
    xor r12d, r12d
    xor r13d, r13d
.Lrp_rides:
    cmp r12d, dword ptr [rip + g_nrides]
    jae .Lrp_guests
    mov ebx, r12d
    shl ebx, R_SHIFT
    lea rax, [rip + rides]
    add rbx, rax
    add r13, qword ptr [rbx + R_INCOME]
    mov rdi, rbx
    mov esi, r12d
    call report_ride
    inc r12d
    jmp .Lrp_rides
.Lrp_guests:
    xor r14d, r14d
    xor r15d, r15d
    lea rbx, [rip + guests]
    lea rcx, [rip + marks]
    xor r12d, r12d
.Lrp_g:
    cmp r12d, NSLOTS
    jae .Lrp_print
    mov eax, dword ptr [rbx + G_STATE]
    test eax, eax
    jz .Lrp_gnext
    inc r14d
    add r15d, dword ptr [rbx + G_HAPPY]
    cmp eax, GS_WALK
    je .Lrp_mark
    cmp eax, GS_LEAVING
    jne .Lrp_gnext
.Lrp_mark:
    mov edx, dword ptr [rbx + G_POS]
    mov byte ptr [rcx + rdx], 1
.Lrp_gnext:
    add rbx, 1 << G_SHIFT
    inc r12d
    jmp .Lrp_g
.Lrp_print:
    lea rdi, [rip + s_spawned]
    call out_cstr
    mov edi, dword ptr [rip + g_spawned]
    call out_uint
    lea rdi, [rip + s_exited]
    call out_cstr
    mov edi, dword ptr [rip + g_exited]
    call out_uint
    lea rdi, [rip + s_in_park]
    call out_cstr
    mov edi, r14d
    call out_uint
    mov edi, 10
    call out_byte
    lea rdi, [rip + s_income]
    call out_cstr
    mov rdi, r13
    call out_uint
    mov edi, 10
    call out_byte
    lea rdi, [rip + s_happiness]
    call out_cstr
    mov edi, r15d
    call out_uint
    mov edi, 10
    call out_byte
    call report_map
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size report, .-report

    .type parse_args, @function
parse_args:
    cmp rdi, 2
    jb .Lpa_done
    mov rsi, qword ptr [rsi + 8]
    lea rdx, [rip + s_trace_flag]
.Lpa_cmp:
    movzx eax, byte ptr [rsi]
    cmp al, byte ptr [rdx]
    jne .Lpa_done
    test al, al
    jz .Lpa_match
    inc rsi
    inc rdx
    jmp .Lpa_cmp
.Lpa_match:
    mov dword ptr [rip + g_trace], 1
.Lpa_done:
    ret
    .size parse_args, .-parse_args

    .globl _start
    .type _start, @function
_start:
    mov rdi, qword ptr [rsp]
    lea rsi, [rsp + 8]
    and rsp, -16
    call parse_args
    call read_all
    call parse_map
    call parse_rides
    call parse_int
    mov dword ptr [rip + g_ticks], eax
    call parse_int
    mov qword ptr [rip + prng_state], rax
    call simulate
    call report
    call flush
    xor edi, edi
    mov eax, 231
    syscall
    .size _start, .-_start

    .section .note.GNU-stack,"",@progbits
