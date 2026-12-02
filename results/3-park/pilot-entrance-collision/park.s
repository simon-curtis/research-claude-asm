    .intel_syntax noprefix

    .equ IN_CAP, 262144
    .equ OUT_CAP, 65536
    .equ MAX_GUESTS, 64
    .equ QUEUE_CAP, 16
    .equ SEGS_PER_RIDE, 512

    .equ GUEST_SHIFT, 5
    .equ G_STATE, 0
    .equ G_POS, 4
    .equ G_TARGET, 8
    .equ G_MONEY, 12
    .equ G_HAPPY, 16
    .equ G_NAUSEA, 20

    .equ ST_FREE, 0
    .equ ST_WALK, 1
    .equ ST_LEAVING, 2
    .equ ST_QUEUED, 3
    .equ ST_RIDING, 4

    .equ RIDE_SHIFT, 8
    .equ R_STATE, 0
    .equ R_TIMER, 4
    .equ R_TOTAL, 8
    .equ R_INCOME, 12
    .equ R_QHEAD, 16
    .equ R_QLEN, 20
    .equ R_NRIDERS, 24
    .equ R_ENTR, 28
    .equ R_CAP, 32
    .equ R_DUR, 36
    .equ R_PRICE, 40
    .equ R_OPEN, 44
    .equ R_EXC, 48
    .equ R_INT, 52
    .equ R_NAU, 56
    .equ R_NSEG, 60
    .equ R_QUEUE, 64
    .equ R_RIDERS, 128

    .equ RS_IDLE, 0
    .equ RS_LOADING, 1
    .equ RS_RUNNING, 2
    .equ RS_UNLOADING, 3

    .section .rodata
str_trace_flag: .asciz "--trace"
str_t:          .asciz "t "
str_spawn:      .asciz "spawn"
str_leaving:    .asciz "leaving"
str_join:       .asciz "join"
str_board:      .asciz "board"
str_depart:     .asciz "depart"
str_arrive:     .asciz "arrive"
str_unload:     .asciz "unload"
str_idle:       .asciz "idle"
str_load:       .asciz "load"
str_exit:       .asciz "exit"
str_ride:       .asciz "ride "
str_open_exc:   .asciz " open excitement "
str_intensity:  .asciz " intensity "
str_nausea:     .asciz " nausea "
str_riders:     .asciz " riders "
str_income_f:   .asciz " income "
str_closed:     .asciz " closed\n"
str_spawned:    .asciz "guests spawned "
str_exited:     .asciz " exited "
str_in_park:    .asciz " in_park "
str_income:     .asciz "income "
str_happiness:  .asciz "happiness "

    .bss
    .balign 64
inbuf:      .skip IN_CAP + 16
outbuf:     .skip OUT_CAP
mapchars:   .skip 4096
grid:       .skip 4096
scratch:    .skip 2 * 4096 * 4
segs:       .skip 8 * SEGS_PER_RIDE * 8
ratings:    .skip 8 * 32
rides:      .skip 8 << RIDE_SHIFT
guests:     .skip MAX_GUESTS << GUEST_SHIFT
open_list:  .skip 8
    .balign 8
in_pos:     .skip 8
in_end:     .skip 8
out_len:    .skip 8
prng_state: .skip 8
n_open:     .skip 8
width:      .skip 8
height:     .skip 8
nrides:     .skip 8
nticks:     .skip 8
cur_tick:   .skip 8
park_entr:  .skip 8
spawned:    .skip 8
exited:     .skip 8
trace_on:   .skip 8

    .text

    .globl _start
    .type _start, @function
_start:
    cmp qword ptr [rsp], 2
    jb .Lstart_run
    mov rdi, [rsp + 16]
    call is_trace_flag
    mov [rip + trace_on], rax
.Lstart_run:
    call read_all
    call parse_input
    call locate_cells
    call rate_rides
    call simulate
    call report
    call flush
    xor edi, edi
    mov eax, 60
    syscall
    .size _start, .-_start

    .type is_trace_flag, @function
is_trace_flag:
    lea rsi, [rip + str_trace_flag]
.Ltf_loop:
    movzx eax, byte ptr [rdi]
    cmp al, [rsi]
    jne .Ltf_no
    test eax, eax
    jz .Ltf_yes
    inc rdi
    inc rsi
    jmp .Ltf_loop
.Ltf_yes:
    mov eax, 1
    ret
.Ltf_no:
    xor eax, eax
    ret
    .size is_trace_flag, .-is_trace_flag

    .type read_all, @function
read_all:
    push rbx
    xor ebx, ebx
.Lra_loop:
    mov edx, IN_CAP + 1
    sub edx, ebx
    lea rsi, [rip + inbuf]
    add rsi, rbx
    xor edi, edi
    mov eax, 0
    syscall
    test rax, rax
    jle .Lra_done
    add rbx, rax
    jmp .Lra_loop
.Lra_done:
    lea rax, [rip + inbuf]
    mov [rip + in_pos], rax
    add rax, rbx
    mov [rip + in_end], rax
    pop rbx
    ret
    .size read_all, .-read_all

    .type skip_ws, @function
skip_ws:
    mov rax, [rip + in_pos]
    mov rdx, [rip + in_end]
.Lsw_loop:
    cmp rax, rdx
    jae .Lsw_done
    cmp byte ptr [rax], ' '
    ja .Lsw_done
    inc rax
    jmp .Lsw_loop
.Lsw_done:
    mov [rip + in_pos], rax
    ret
    .size skip_ws, .-skip_ws

    .type parse_int, @function
parse_int:
    sub rsp, 8
    call skip_ws
    add rsp, 8
    mov rsi, rax
    xor eax, eax
    xor ecx, ecx
    cmp byte ptr [rsi], '-'
    jne .Lpi_digits
    mov ecx, 1
    inc rsi
.Lpi_digits:
    movzx edx, byte ptr [rsi]
    sub edx, '0'
    cmp edx, 9
    ja .Lpi_end
    imul rax, rax, 10
    add rax, rdx
    inc rsi
    jmp .Lpi_digits
.Lpi_end:
    mov [rip + in_pos], rsi
    test ecx, ecx
    jz .Lpi_ret
    neg rax
.Lpi_ret:
    ret
    .size parse_int, .-parse_int

    .type next_token, @function
next_token:
    sub rsp, 8
    call skip_ws
    add rsp, 8
    mov rdx, rax
.Lnt_loop:
    cmp byte ptr [rdx], ' '
    jbe .Lnt_end
    inc rdx
    jmp .Lnt_loop
.Lnt_end:
    mov [rip + in_pos], rdx
    ret
    .size next_token, .-next_token

    .type parse_input, @function
parse_input:
    push rbx
    call parse_int
    mov [rip + width], rax
    call parse_int
    mov [rip + height], rax
    xor ebx, ebx
.Lpin_rows:
    cmp rbx, [rip + height]
    jae .Lpin_rides_start
    mov edi, ebx
    call parse_row
    inc ebx
    jmp .Lpin_rows
.Lpin_rides_start:
    call parse_int
    mov [rip + nrides], rax
    xor ebx, ebx
.Lpin_rides:
    cmp rbx, [rip + nrides]
    jae .Lpin_tail
    mov edi, ebx
    call parse_ride
    inc ebx
    jmp .Lpin_rides
.Lpin_tail:
    call parse_int
    mov [rip + nticks], rax
    call parse_int
    mov [rip + prng_state], rax
    pop rbx
    ret
    .size parse_input, .-parse_input

    .type parse_row, @function
parse_row:
    push rbx
    mov ebx, edi
    call next_token
    mov ecx, [rip + width]
    mov edx, ebx
    imul edx, ecx
    lea rsi, [rip + mapchars]
    add rsi, rdx
    lea rdi, [rip + grid]
    add rdi, rdx
    xor r8d, r8d
.Lprow_loop:
    cmp r8d, ecx
    jae .Lprow_done
    movzx r9d, byte ptr [rax + r8]
    mov [rsi + r8], r9b
    xor r10d, r10d
    cmp r9d, '.'
    setne r10b
    mov [rdi + r8], r10b
    inc r8d
    jmp .Lprow_loop
.Lprow_done:
    pop rbx
    ret
    .size parse_row, .-parse_row

    .type parse_ride, @function
parse_ride:
    push rbx
    push r12
    push r13
    mov ebx, edi
    shl rbx, RIDE_SHIFT
    lea rax, [rip + rides]
    add rbx, rax
    mov r12d, edi
    shl r12, 12
    lea rax, [rip + segs]
    add r12, rax
    call parse_int
    mov [rbx + R_CAP], eax
    call parse_int
    mov [rbx + R_DUR], eax
    call parse_int
    mov [rbx + R_PRICE], eax
    call parse_int
    mov [rbx + R_NSEG], eax
    xor r13d, r13d
.Lpride_loop:
    cmp r13d, [rbx + R_NSEG]
    jae .Lpride_done
    lea rdi, [r12 + r13 * 8]
    call parse_segment
    inc r13d
    jmp .Lpride_loop
.Lpride_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size parse_ride, .-parse_ride

    .type parse_segment, @function
parse_segment:
    push rbx
    mov rbx, rdi
    call parse_int
    mov [rbx], ax
    call parse_int
    mov [rbx + 2], ax
    call parse_int
    mov [rbx + 4], al
    call parse_int
    mov [rbx + 5], al
    mov word ptr [rbx + 6], 0
    pop rbx
    ret
    .size parse_segment, .-parse_segment

    .type locate_cells, @function
locate_cells:
    mov ecx, [rip + width]
    imul ecx, [rip + height]
    mov r8d, [rip + nrides]
    add r8d, 'A'
    lea rsi, [rip + mapchars]
    lea rdi, [rip + rides]
    xor edx, edx
.Llc_loop:
    cmp edx, ecx
    jae .Llc_done
    movzx eax, byte ptr [rsi + rdx]
    cmp eax, 'E'
    jne .Llc_ride
    mov [rip + park_entr], rdx
    jmp .Llc_next
.Llc_ride:
    cmp eax, 'A'
    jb .Llc_next
    cmp eax, r8d
    jae .Llc_next
    sub eax, 'A'
    shl eax, RIDE_SHIFT
    mov [rdi + rax + R_ENTR], edx
.Llc_next:
    inc edx
    jmp .Llc_loop
.Llc_done:
    ret
    .size locate_cells, .-locate_cells

    .type rate_rides, @function
rate_rides:
    push rbx
    xor ebx, ebx
.Lrr_loop:
    cmp rbx, [rip + nrides]
    jae .Lrr_done
    mov edi, ebx
    call rate_ride
    inc ebx
    jmp .Lrr_loop
.Lrr_done:
    pop rbx
    ret
    .size rate_rides, .-rate_rides

    .type rate_ride, @function
rate_ride:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12d, edi
    shl r12, RIDE_SHIFT
    lea rax, [rip + rides]
    add r12, rax
    mov r13d, edi
    shl r13, 5
    lea rax, [rip + ratings]
    add r13, rax
    mov edi, ebx
    shl rdi, 12
    lea rax, [rip + segs]
    add rdi, rax
    mov esi, [r12 + R_NSEG]
    mov rdx, r13
    call ride_rate
    mov eax, [r13]
    mov [r12 + R_EXC], eax
    mov eax, [r13 + 4]
    mov [r12 + R_INT], eax
    mov eax, [r13 + 8]
    mov [r12 + R_NAU], eax
    test dword ptr [r13 + 28], 1
    jz .Lrate_done
    mov dword ptr [r12 + R_OPEN], 1
    mov rax, [rip + n_open]
    lea rcx, [rip + open_list]
    mov [rcx + rax], bl
    inc rax
    mov [rip + n_open], rax
.Lrate_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size rate_ride, .-rate_ride

    .type simulate, @function
simulate:
    push rbx
    xor ebx, ebx
.Lsim_loop:
    cmp rbx, [rip + nticks]
    jae .Lsim_done
    mov rdi, rbx
    call run_tick
    inc rbx
    jmp .Lsim_loop
.Lsim_done:
    pop rbx
    ret
    .size simulate, .-simulate

    .type run_tick, @function
run_tick:
    push rbx
    mov [rip + cur_tick], rdi
    xor ebx, ebx
.Ltick_rides:
    cmp rbx, [rip + nrides]
    jae .Ltick_guests_start
    mov edi, ebx
    call ride_step
    inc ebx
    jmp .Ltick_rides
.Ltick_guests_start:
    xor ebx, ebx
.Ltick_guests:
    cmp ebx, MAX_GUESTS
    jae .Ltick_spawn
    mov edi, ebx
    call guest_step
    inc ebx
    jmp .Ltick_guests
.Ltick_spawn:
    test qword ptr [rip + cur_tick], 3
    jnz .Ltick_done
    call spawn_guest
.Ltick_done:
    pop rbx
    ret
    .size run_tick, .-run_tick

    .type ride_step, @function
ride_step:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12d, edi
    shl r12, RIDE_SHIFT
    lea rax, [rip + rides]
    add r12, rax
    mov eax, [r12 + R_STATE]
    cmp eax, RS_RUNNING
    je .Lrs_running
    cmp eax, RS_UNLOADING
    je .Lrs_unloading
    cmp eax, RS_LOADING
    je .Lrs_loading
    cmp dword ptr [r12 + R_QLEN], 0
    je .Lrs_done
    mov dword ptr [r12 + R_STATE], RS_LOADING
    lea rdi, [rip + str_load]
    jmp .Lrs_event
.Lrs_running:
    dec dword ptr [r12 + R_TIMER]
    jnz .Lrs_done
    mov dword ptr [r12 + R_STATE], RS_UNLOADING
    lea rdi, [rip + str_arrive]
    jmp .Lrs_event
.Lrs_unloading:
    xor r13d, r13d
.Lrs_unload_loop:
    cmp r13d, [r12 + R_NRIDERS]
    jae .Lrs_unload_end
    mov edi, ebx
    mov esi, [r12 + R_RIDERS + r13 * 4]
    call unload_guest
    inc r13d
    jmp .Lrs_unload_loop
.Lrs_unload_end:
    mov dword ptr [r12 + R_NRIDERS], 0
    mov dword ptr [r12 + R_STATE], RS_IDLE
    lea rdi, [rip + str_idle]
    jmp .Lrs_event
.Lrs_loading:
    mov eax, [r12 + R_NRIDERS]
    cmp eax, [r12 + R_CAP]
    jae .Lrs_depart
    cmp dword ptr [r12 + R_QLEN], 0
    je .Lrs_depart
    mov edi, ebx
    call board_next
    jmp .Lrs_loading
.Lrs_depart:
    mov dword ptr [r12 + R_STATE], RS_RUNNING
    mov eax, [r12 + R_DUR]
    mov [r12 + R_TIMER], eax
    lea rdi, [rip + str_depart]
.Lrs_event:
    mov esi, -1
    mov edx, ebx
    call event
.Lrs_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size ride_step, .-ride_step

    .type unload_guest, @function
unload_guest:
    push rbx
    push r12
    push r13
    mov r13d, edi
    mov ebx, esi
    lea rdi, [rip + str_unload]
    mov edx, r13d
    call event
    mov r12d, r13d
    shl r12, RIDE_SHIFT
    lea rax, [rip + rides]
    add r12, rax
    mov ecx, ebx
    shl rcx, GUEST_SHIFT
    lea rax, [rip + guests]
    add rcx, rax
    mov eax, [r12 + R_ENTR]
    mov [rcx + G_POS], eax
    mov eax, [r12 + R_EXC]
    xor edx, edx
    mov esi, 50
    div esi
    add eax, [rcx + G_HAPPY]
    mov edx, 255
    cmp eax, edx
    cmova eax, edx
    mov [rcx + G_HAPPY], eax
    mov eax, [r12 + R_NAU]
    shr eax, 6
    add eax, [rcx + G_NAUSEA]
    cmp eax, edx
    cmova eax, edx
    mov [rcx + G_NAUSEA], eax
    mov edi, ebx
    call choose_target
    pop r13
    pop r12
    pop rbx
    ret
    .size unload_guest, .-unload_guest

    .type board_next, @function
board_next:
    push rbx
    push r12
    sub rsp, 8
    mov edx, edi
    mov r12d, edi
    shl r12, RIDE_SHIFT
    lea rax, [rip + rides]
    add r12, rax
    mov eax, [r12 + R_QHEAD]
    mov esi, [r12 + R_QUEUE + rax * 4]
    inc eax
    and eax, QUEUE_CAP - 1
    mov [r12 + R_QHEAD], eax
    dec dword ptr [r12 + R_QLEN]
    mov ebx, esi
    shl rbx, GUEST_SHIFT
    lea rax, [rip + guests]
    add rbx, rax
    mov ecx, [r12 + R_PRICE]
    sub [rbx + G_MONEY], ecx
    add [r12 + R_INCOME], ecx
    inc dword ptr [r12 + R_TOTAL]
    mov eax, [r12 + R_NRIDERS]
    mov [r12 + R_RIDERS + rax * 4], esi
    inc eax
    mov [r12 + R_NRIDERS], eax
    mov dword ptr [rbx + G_STATE], ST_RIDING
    lea rdi, [rip + str_board]
    call event
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size board_next, .-board_next

    .type choose_target, @function
choose_target:
    push rbx
    push r12
    sub rsp, 8
    mov ebx, edi
    mov r12d, edi
    shl r12, GUEST_SHIFT
    lea rax, [rip + guests]
    add r12, rax
    cmp qword ptr [rip + n_open], 0
    je .Lct_leave
    cmp dword ptr [r12 + G_HAPPY], 40
    jb .Lct_leave
    cmp dword ptr [r12 + G_NAUSEA], 160
    ja .Lct_leave
    lea rdi, [rip + prng_state]
    call prng_next
    xor edx, edx
    div qword ptr [rip + n_open]
    lea rax, [rip + open_list]
    movzx ecx, byte ptr [rax + rdx]
    mov eax, ecx
    shl eax, RIDE_SHIFT
    lea rdx, [rip + rides]
    mov eax, [rdx + rax + R_PRICE]
    cmp [r12 + G_MONEY], eax
    jb .Lct_leave
    mov [r12 + G_TARGET], ecx
    mov dword ptr [r12 + G_STATE], ST_WALK
    jmp .Lct_done
.Lct_leave:
    mov dword ptr [r12 + G_STATE], ST_LEAVING
    lea rdi, [rip + str_leaving]
    mov esi, ebx
    mov edx, -1
    call event
.Lct_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size choose_target, .-choose_target

    .type guest_step, @function
guest_step:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12d, edi
    shl r12, GUEST_SHIFT
    lea rax, [rip + guests]
    add r12, rax
    mov eax, [r12 + G_STATE]
    cmp eax, ST_WALK
    je .Lgs_walk
    cmp eax, ST_LEAVING
    je .Lgs_leaving
    jmp .Lgs_done
.Lgs_walk:
    mov r13d, [r12 + G_TARGET]
    mov eax, r13d
    shl eax, RIDE_SHIFT
    lea rcx, [rip + rides]
    mov esi, [rcx + rax + R_ENTR]
    cmp [r12 + G_POS], esi
    je .Lgs_at_ride
    mov edi, ebx
    call step_toward
    test eax, eax
    jns .Lgs_done
    mov edi, ebx
    mov esi, 10
    call penalize
    jmp .Lgs_done
.Lgs_at_ride:
    mov edi, ebx
    mov esi, r13d
    call join_queue
    jmp .Lgs_done
.Lgs_leaving:
    mov esi, [rip + park_entr]
    cmp [r12 + G_POS], esi
    je .Lgs_exit
    mov edi, ebx
    call step_toward
    test eax, eax
    jns .Lgs_done
.Lgs_exit:
    mov edi, ebx
    call free_guest
.Lgs_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size guest_step, .-guest_step

    .type join_queue, @function
join_queue:
    mov eax, esi
    shl eax, RIDE_SHIFT
    lea rcx, [rip + rides]
    add rcx, rax
    mov eax, [rcx + R_QLEN]
    cmp eax, QUEUE_CAP
    jae .Ljq_full
    mov edx, [rcx + R_QHEAD]
    add edx, eax
    and edx, QUEUE_CAP - 1
    mov [rcx + R_QUEUE + rdx * 4], edi
    inc eax
    mov [rcx + R_QLEN], eax
    mov eax, edi
    shl eax, GUEST_SHIFT
    lea rcx, [rip + guests]
    mov dword ptr [rcx + rax + G_STATE], ST_QUEUED
    mov edx, esi
    mov esi, edi
    lea rdi, [rip + str_join]
    jmp event
.Ljq_full:
    mov esi, 5
    jmp penalize
    .size join_queue, .-join_queue

    .type penalize, @function
penalize:
    mov eax, edi
    shl eax, GUEST_SHIFT
    lea rcx, [rip + guests]
    add rcx, rax
    mov eax, [rcx + G_HAPPY]
    xor edx, edx
    sub eax, esi
    cmovb eax, edx
    mov [rcx + G_HAPPY], eax
    jmp choose_target
    .size penalize, .-penalize

    .type free_guest, @function
free_guest:
    mov eax, edi
    shl eax, GUEST_SHIFT
    lea rcx, [rip + guests]
    mov dword ptr [rcx + rax + G_STATE], ST_FREE
    inc qword ptr [rip + exited]
    mov esi, edi
    lea rdi, [rip + str_exit]
    mov edx, -1
    jmp event
    .size free_guest, .-free_guest

    .type step_toward, @function
step_toward:
    push rbx
    mov ebx, edi
    shl rbx, GUEST_SHIFT
    lea rax, [rip + guests]
    add rbx, rax
    mov r8d, esi
    lea rdi, [rip + grid]
    mov esi, [rip + width]
    mov edx, [rip + height]
    mov ecx, [rbx + G_POS]
    lea r9, [rip + scratch]
    call path_next
    test eax, eax
    js .Lst_fail
    and eax, 7
    mov ecx, [rbx + G_POS]
    mov edx, [rip + width]
    cmp eax, 1
    je .Lst_east
    cmp eax, 2
    je .Lst_south
    cmp eax, 3
    je .Lst_west
    sub ecx, edx
    jmp .Lst_store
.Lst_east:
    inc ecx
    jmp .Lst_store
.Lst_south:
    add ecx, edx
    jmp .Lst_store
.Lst_west:
    dec ecx
.Lst_store:
    mov [rbx + G_POS], ecx
    xor eax, eax
    pop rbx
    ret
.Lst_fail:
    mov eax, -1
    pop rbx
    ret
    .size step_toward, .-step_toward

    .type spawn_guest, @function
spawn_guest:
    push rbx
    push r12
    sub rsp, 8
    xor ebx, ebx
    lea r12, [rip + guests]
.Lsp_find:
    cmp ebx, MAX_GUESTS
    jae .Lsp_done
    cmp dword ptr [r12 + G_STATE], ST_FREE
    je .Lsp_found
    inc ebx
    add r12, 1 << GUEST_SHIFT
    jmp .Lsp_find
.Lsp_found:
    inc qword ptr [rip + spawned]
    lea rdi, [rip + str_spawn]
    mov esi, ebx
    mov edx, -1
    call event
    mov eax, [rip + park_entr]
    mov [r12 + G_POS], eax
    lea rdi, [rip + prng_state]
    call prng_next
    xor edx, edx
    mov ecx, 80
    div rcx
    add edx, 20
    mov [r12 + G_MONEY], edx
    mov dword ptr [r12 + G_HAPPY], 160
    mov dword ptr [r12 + G_NAUSEA], 0
    mov dword ptr [r12 + G_TARGET], 0
    mov dword ptr [r12 + G_STATE], ST_WALK
    mov edi, ebx
    call choose_target
.Lsp_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size spawn_guest, .-spawn_guest

    .type event, @function
event:
    cmp qword ptr [rip + trace_on], 0
    je .Lev_ret
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    lea rdi, [rip + str_t]
    call put_str
    mov rdi, [rip + cur_tick]
    call put_uint
    mov edi, ' '
    call put_char
    mov rdi, rbx
    call put_str
    test r12d, r12d
    js .Lev_ride
    mov edi, ' '
    call put_char
    mov edi, r12d
    call put_uint
.Lev_ride:
    test r13d, r13d
    js .Lev_newline
    mov edi, ' '
    call put_char
    lea edi, [r13 + 'A']
    call put_char
.Lev_newline:
    mov edi, 10
    call put_char
    pop r13
    pop r12
    pop rbx
.Lev_ret:
    ret
    .size event, .-event

    .type report, @function
report:
    push rbx
    push r12
    push r13
    xor ebx, ebx
.Lrep_rides:
    cmp rbx, [rip + nrides]
    jae .Lrep_guests
    mov edi, ebx
    call report_ride
    inc ebx
    jmp .Lrep_rides
.Lrep_guests:
    xor ebx, ebx
    xor r12d, r12d
    xor r13d, r13d
    lea rcx, [rip + guests]
.Lrep_count:
    cmp ebx, MAX_GUESTS
    jae .Lrep_print
    mov eax, ebx
    shl eax, GUEST_SHIFT
    cmp dword ptr [rcx + rax + G_STATE], ST_FREE
    je .Lrep_count_next
    inc r12
    mov eax, [rcx + rax + G_HAPPY]
    add r13, rax
.Lrep_count_next:
    inc ebx
    jmp .Lrep_count
.Lrep_print:
    lea rdi, [rip + str_spawned]
    call put_str
    mov rdi, [rip + spawned]
    call put_uint
    lea rdi, [rip + str_exited]
    call put_str
    mov rdi, [rip + exited]
    call put_uint
    lea rdi, [rip + str_in_park]
    call put_str
    mov rdi, r12
    call put_uint
    mov edi, 10
    call put_char
    lea rdi, [rip + str_income]
    call put_str
    call total_income
    mov rdi, rax
    call put_uint
    mov edi, 10
    call put_char
    lea rdi, [rip + str_happiness]
    call put_str
    mov rdi, r13
    call put_uint
    mov edi, 10
    call put_char
    call report_map
    pop r13
    pop r12
    pop rbx
    ret
    .size report, .-report

    .type total_income, @function
total_income:
    xor eax, eax
    xor ecx, ecx
    lea rsi, [rip + rides]
.Lti_loop:
    cmp rcx, [rip + nrides]
    jae .Lti_done
    mov edx, ecx
    shl edx, RIDE_SHIFT
    mov edx, [rsi + rdx + R_INCOME]
    add rax, rdx
    inc ecx
    jmp .Lti_loop
.Lti_done:
    ret
    .size total_income, .-total_income

    .type report_ride, @function
report_ride:
    push rbx
    push r12
    sub rsp, 8
    mov ebx, edi
    mov r12d, edi
    shl r12, RIDE_SHIFT
    lea rax, [rip + rides]
    add r12, rax
    lea rdi, [rip + str_ride]
    call put_str
    lea edi, [rbx + 'A']
    call put_char
    cmp dword ptr [r12 + R_OPEN], 0
    je .Lrride_closed
    lea rdi, [rip + str_open_exc]
    call put_str
    mov edi, [r12 + R_EXC]
    call put_uint
    lea rdi, [rip + str_intensity]
    call put_str
    mov edi, [r12 + R_INT]
    call put_uint
    lea rdi, [rip + str_nausea]
    call put_str
    mov edi, [r12 + R_NAU]
    call put_uint
    lea rdi, [rip + str_riders]
    call put_str
    mov edi, [r12 + R_TOTAL]
    call put_uint
    lea rdi, [rip + str_income_f]
    call put_str
    mov edi, [r12 + R_INCOME]
    call put_uint
    mov edi, 10
    call put_char
    jmp .Lrride_done
.Lrride_closed:
    lea rdi, [rip + str_closed]
    call put_str
.Lrride_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size report_ride, .-report_ride

    .type report_map, @function
report_map:
    push rbx
    push r12
    sub rsp, 8
    call mark_walkers
    xor ebx, ebx
.Lrm_rows:
    cmp rbx, [rip + height]
    jae .Lrm_done
    xor r12d, r12d
.Lrm_cols:
    cmp r12, [rip + width]
    jae .Lrm_eol
    mov eax, ebx
    imul eax, [rip + width]
    add eax, r12d
    lea rcx, [rip + mapchars]
    movzx edi, byte ptr [rcx + rax]
    call put_char
    inc r12d
    jmp .Lrm_cols
.Lrm_eol:
    mov edi, 10
    call put_char
    inc ebx
    jmp .Lrm_rows
.Lrm_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size report_map, .-report_map

    .type mark_walkers, @function
mark_walkers:
    lea rsi, [rip + guests]
    lea rdi, [rip + mapchars]
    xor ecx, ecx
.Lmw_loop:
    cmp ecx, MAX_GUESTS
    jae .Lmw_done
    mov eax, ecx
    shl eax, GUEST_SHIFT
    mov edx, [rsi + rax + G_STATE]
    cmp edx, ST_WALK
    je .Lmw_check
    cmp edx, ST_LEAVING
    jne .Lmw_next
.Lmw_check:
    mov eax, [rsi + rax + G_POS]
    movzx edx, byte ptr [rdi + rax]
    cmp edx, '#'
    je .Lmw_mark
    cmp edx, '.'
    jne .Lmw_next
.Lmw_mark:
    mov byte ptr [rdi + rax], '@'
.Lmw_next:
    inc ecx
    jmp .Lmw_loop
.Lmw_done:
    ret
    .size mark_walkers, .-mark_walkers

    .type put_str, @function
put_str:
    push rbx
    mov rbx, rdi
.Lps_loop:
    movzx edi, byte ptr [rbx]
    test edi, edi
    jz .Lps_done
    call put_char
    inc rbx
    jmp .Lps_loop
.Lps_done:
    pop rbx
    ret
    .size put_str, .-put_str

    .type put_uint, @function
put_uint:
    push rbx
    sub rsp, 32
    mov rax, rdi
    lea rbx, [rsp + 32]
    mov ecx, 10
.Lpu_div:
    xor edx, edx
    div rcx
    add edx, '0'
    dec rbx
    mov [rbx], dl
    test rax, rax
    jnz .Lpu_div
.Lpu_out:
    movzx edi, byte ptr [rbx]
    call put_char
    inc rbx
    lea rax, [rsp + 32]
    cmp rbx, rax
    jb .Lpu_out
    add rsp, 32
    pop rbx
    ret
    .size put_uint, .-put_uint

    .type put_char, @function
put_char:
    mov rax, [rip + out_len]
    cmp rax, OUT_CAP
    jb .Lpc_store
    push rdi
    call flush
    pop rdi
    xor eax, eax
.Lpc_store:
    lea rdx, [rip + outbuf]
    mov [rdx + rax], dil
    inc rax
    mov [rip + out_len], rax
    ret
    .size put_char, .-put_char

    .type flush, @function
flush:
    push rbx
    push r12
    sub rsp, 8
    xor ebx, ebx
    mov r12, [rip + out_len]
.Lfl_loop:
    cmp rbx, r12
    jae .Lfl_done
    lea rsi, [rip + outbuf]
    add rsi, rbx
    mov rdx, r12
    sub rdx, rbx
    mov edi, 1
    mov eax, 1
    syscall
    test rax, rax
    jle .Lfl_fail
    add rbx, rax
    jmp .Lfl_loop
.Lfl_fail:
    mov edi, 1
    mov eax, 231
    syscall
.Lfl_done:
    mov qword ptr [rip + out_len], 0
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size flush, .-flush

    .section .note.GNU-stack,"",@progbits
