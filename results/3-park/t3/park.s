    .intel_syntax noprefix

    .equ INCAP, 262160
    .equ OUTCAP, 65536
    .equ NGUEST, 64
    .equ QCAP, 16

    .equ G_FREE, 0
    .equ G_WALK, 1
    .equ G_LEAVING, 2
    .equ G_QUEUED, 3
    .equ G_RIDING, 4

    .equ R_IDLE, 0
    .equ R_LOADING, 1
    .equ R_RUNNING, 2
    .equ R_UNLOADING, 3

    .section .rodata
s_trace:     .asciz "--trace"
s_leaving:   .asciz "leaving"
s_spawn:     .asciz "spawn"
s_exit:      .asciz "exit"
s_join:      .asciz "join"
s_board:     .asciz "board"
s_unload:    .asciz "unload"
s_arrive:    .asciz "arrive"
s_idle:      .asciz "idle"
s_load:      .asciz "load"
s_depart:    .asciz "depart"
s_ride:      .asciz "ride "
s_open:      .asciz " open excitement "
s_intensity: .asciz " intensity "
s_nausea:    .asciz " nausea "
s_riders:    .asciz " riders "
s_income_f:  .asciz " income "
s_closed:    .asciz " closed\n"
s_spawned:   .asciz "guests spawned "
s_exited:    .asciz " exited "
s_inpark:    .asciz " in_park "
s_income:    .asciz "income "
s_happy:     .asciz "happiness "

    .bss
    .balign 64
inbuf:      .skip INCAP
outbuf:     .skip OUTCAP
mapc:       .skip 4096
walk:       .skip 4096
occ:        .skip 4096
scratch:    .skip 32768
segs:       .skip 4096
r_ratings:  .skip 256
inlen:      .skip 8
inpos:      .skip 8
outlen:     .skip 8
tick:       .skip 8
prng_state: .skip 8
spawned:    .skip 8
exited:     .skip 8
trace:      .skip 8
W:          .skip 4
H:          .skip 4
R:          .skip 4
T:          .skip 4
park_ent:   .skip 4
nopen:      .skip 4
open_list:  .skip 32
r_cap:      .skip 32
r_dur:      .skip 32
r_price:    .skip 32
r_ent:      .skip 32
r_state:    .skip 32
r_timer:    .skip 32
r_qcount:   .skip 32
r_nriders:  .skip 32
r_count:    .skip 32
r_open:     .skip 32
r_exc:      .skip 32
r_int:      .skip 32
r_nau:      .skip 32
r_income:   .skip 64
r_queue:    .skip 8*QCAP*4
r_riders:   .skip 8*32*4
g_state:    .skip NGUEST*4
g_pos:      .skip NGUEST*4
g_target:   .skip NGUEST*4
g_money:    .skip NGUEST*4
g_happy:    .skip NGUEST*4
g_naus:     .skip NGUEST*4

    .text

    .globl _start
    .type _start, @function
_start:
    mov rax, [rsp]
    cmp rax, 2
    jb .Lst_run
    mov rsi, [rsp + 16]
    xor ecx, ecx
.Lst_cmp:
    movzx eax, byte ptr [rsi + rcx]
    cmp al, byte ptr [s_trace + rcx]
    jne .Lst_run
    inc rcx
    test eax, eax
    jnz .Lst_cmp
    mov byte ptr [trace], 1
.Lst_run:
    call read_input
    call parse_input
    call setup
    call run
    call report
    call out_flush
    xor edi, edi
    mov eax, 231
    syscall
    .size _start, .-_start

    .type read_input, @function
read_input:
    mov rdx, INCAP
    sub rdx, [inlen]
    mov rsi, [inlen]
    add rsi, offset inbuf
    xor edi, edi
    mov eax, 0
    syscall
    test rax, rax
    jz .Lri_done
    js .Lri_err
    add [inlen], rax
    jmp read_input
.Lri_err:
    cmp rax, -4
    je read_input
.Lri_done:
    ret
    .size read_input, .-read_input

    .type out_flush, @function
out_flush:
    xor r8d, r8d
.Lfl_loop:
    mov rdx, [outlen]
    sub rdx, r8
    jbe .Lfl_done
    lea rsi, [outbuf + r8]
    mov edi, 1
    mov eax, 1
    syscall
    cmp rax, -4
    je .Lfl_loop
    test rax, rax
    jle .Lfl_fail
    add r8, rax
    jmp .Lfl_loop
.Lfl_fail:
    mov edi, 1
    mov eax, 231
    syscall
.Lfl_done:
    mov qword ptr [outlen], 0
    ret
    .size out_flush, .-out_flush

    .type out_char, @function
out_char:
    mov rax, [outlen]
    cmp rax, OUTCAP
    jb .Lpc_store
    push rdi
    call out_flush
    pop rdi
    xor eax, eax
.Lpc_store:
    mov byte ptr [outbuf + rax], dil
    inc rax
    mov [outlen], rax
    ret
    .size out_char, .-out_char

    .type out_str, @function
out_str:
    push rbx
    mov rbx, rdi
.Lps_loop:
    movzx edi, byte ptr [rbx]
    test edi, edi
    jz .Lps_done
    call out_char
    inc rbx
    jmp .Lps_loop
.Lps_done:
    pop rbx
    ret
    .size out_str, .-out_str

    .type out_uint, @function
out_uint:
    sub rsp, 40
    mov rax, rdi
    lea rsi, [rsp + 31]
    mov byte ptr [rsi], 0
    mov ecx, 10
.Lpu_loop:
    xor edx, edx
    div rcx
    add dl, '0'
    dec rsi
    mov [rsi], dl
    test rax, rax
    jnz .Lpu_loop
    mov rdi, rsi
    call out_str
    add rsp, 40
    ret
    .size out_uint, .-out_uint

    .type event, @function
event:
    cmp byte ptr [trace], 0
    je .Lev_ret
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12, rsi
    mov r13, rdx
    mov edi, 't'
    call out_char
    mov edi, ' '
    call out_char
    mov rdi, [tick]
    call out_uint
    mov edi, ' '
    call out_char
    mov rdi, rbx
    call out_str
    test r12, r12
    js .Lev_noguest
    mov edi, ' '
    call out_char
    mov rdi, r12
    call out_uint
.Lev_noguest:
    test r13, r13
    js .Lev_noride
    mov edi, ' '
    call out_char
    lea edi, [r13 + 'A']
    call out_char
.Lev_noride:
    mov edi, 10
    call out_char
    pop r13
    pop r12
    pop rbx
.Lev_ret:
    ret
    .size event, .-event

    .type next_token, @function
next_token:
    mov rcx, [inpos]
.Lnt_skip:
    movzx eax, byte ptr [inbuf + rcx]
    test eax, eax
    jz .Lnt_start
    cmp eax, 32
    ja .Lnt_start
    inc rcx
    jmp .Lnt_skip
.Lnt_start:
    lea rax, [inbuf + rcx]
    mov rdx, rcx
.Lnt_scan:
    movzx r8d, byte ptr [inbuf + rcx]
    cmp r8d, 32
    jbe .Lnt_stop
    inc rcx
    jmp .Lnt_scan
.Lnt_stop:
    mov [inpos], rcx
    sub rcx, rdx
    mov rdx, rcx
    ret
    .size next_token, .-next_token

    .type next_int, @function
next_int:
    sub rsp, 8
    call next_token
    add rsp, 8
    xor ecx, ecx
    xor r8d, r8d
    test rdx, rdx
    jz .Lni_fin
    cmp byte ptr [rax], '-'
    jne .Lni_digit
    mov r8d, 1
    inc rax
    dec rdx
.Lni_digit:
    test rdx, rdx
    jz .Lni_fin
    movzx r9d, byte ptr [rax]
    sub r9d, '0'
    imul rcx, rcx, 10
    add rcx, r9
    inc rax
    dec rdx
    jmp .Lni_digit
.Lni_fin:
    mov rax, rcx
    test r8d, r8d
    jz .Lni_ret
    neg rax
.Lni_ret:
    ret
    .size next_int, .-next_int

    .type parse_input, @function
parse_input:
    push rbx
    push r12
    push r13
    push r14
    push r15
    call next_int
    mov [W], eax
    call next_int
    mov [H], eax
    xor r12d, r12d
.Lpi_row:
    cmp r12d, [H]
    jae .Lpi_rides
    call next_token
    mov ebx, r12d
    imul ebx, [W]
    xor ecx, ecx
.Lpi_col:
    cmp ecx, [W]
    jae .Lpi_rownext
    movzx r8d, byte ptr [rax + rcx]
    lea r9d, [rbx + rcx]
    mov byte ptr [mapc + r9], r8b
    xor r10d, r10d
    cmp r8d, '.'
    setne r10b
    mov byte ptr [walk + r9], r10b
    cmp r8d, '*'
    jne .Lpi_notpark
    mov [park_ent], r9d
.Lpi_notpark:
    lea r10d, [r8 - 'A']
    cmp r10d, 8
    jae .Lpi_notride
    mov [r_ent + r10*4], r9d
.Lpi_notride:
    inc ecx
    jmp .Lpi_col
.Lpi_rownext:
    inc r12d
    jmp .Lpi_row
.Lpi_rides:
    call next_int
    mov [R], eax
    xor r12d, r12d
.Lpi_ride:
    cmp r12d, [R]
    jae .Lpi_tail
    call next_int
    mov [r_cap + r12*4], eax
    call next_int
    mov [r_dur + r12*4], eax
    call next_int
    mov [r_price + r12*4], eax
    call next_int
    mov r13d, eax
    xor r14d, r14d
.Lpi_seg:
    cmp r14d, r13d
    jae .Lpi_rate
    call next_int
    mov word ptr [segs + r14*8], ax
    call next_int
    mov word ptr [segs + r14*8 + 2], ax
    call next_int
    mov byte ptr [segs + r14*8 + 4], al
    call next_int
    mov byte ptr [segs + r14*8 + 5], al
    mov word ptr [segs + r14*8 + 6], 0
    inc r14d
    jmp .Lpi_seg
.Lpi_rate:
    mov edi, offset segs
    mov esi, r13d
    mov edx, r12d
    shl edx, 5
    add edx, offset r_ratings
    call ride_rate
    inc r12d
    jmp .Lpi_ride
.Lpi_tail:
    call next_int
    mov [T], eax
    call next_int
    mov [prng_state], rax
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size parse_input, .-parse_input

    .type setup, @function
setup:
    xor ecx, ecx
    xor edx, edx
.Lsu_loop:
    cmp ecx, [R]
    jae .Lsu_done
    mov eax, ecx
    shl eax, 5
    mov r8d, [r_ratings + rax]
    mov [r_exc + rcx*4], r8d
    mov r8d, [r_ratings + rax + 4]
    mov [r_int + rcx*4], r8d
    mov r8d, [r_ratings + rax + 8]
    mov [r_nau + rcx*4], r8d
    mov r8d, [r_ratings + rax + 28]
    and r8d, 1
    mov [r_open + rcx*4], r8d
    jz .Lsu_next
    mov [open_list + rdx*4], ecx
    inc edx
.Lsu_next:
    inc ecx
    jmp .Lsu_loop
.Lsu_done:
    mov [nopen], edx
    ret
    .size setup, .-setup

    .type choose_target, @function
choose_target:
    push rbx
    mov ebx, edi
    cmp dword ptr [nopen], 0
    je .Lct_leave
    cmp dword ptr [g_happy + rbx*4], 40
    jb .Lct_leave
    cmp dword ptr [g_naus + rbx*4], 160
    ja .Lct_leave
    mov edi, offset prng_state
    call prng_next
    mov ecx, [nopen]
    xor edx, edx
    div rcx
    mov eax, [open_list + rdx*4]
    mov ecx, [r_price + rax*4]
    cmp [g_money + rbx*4], ecx
    jl .Lct_leave
    mov [g_target + rbx*4], eax
    mov dword ptr [g_state + rbx*4], G_WALK
    pop rbx
    ret
.Lct_leave:
    mov dword ptr [g_state + rbx*4], G_LEAVING
    mov edi, offset s_leaving
    mov esi, ebx
    mov rdx, -1
    call event
    pop rbx
    ret
    .size choose_target, .-choose_target

    .type ride_event, @function
ride_event:
    mov edx, esi
    mov rsi, -1
    sub rsp, 8
    call event
    add rsp, 8
    ret
    .size ride_event, .-ride_event

    .type ride_unload, @function
ride_unload:
    push rbx
    push r12
    push r13
    mov ebx, edi
    xor r12d, r12d
.Lru_loop:
    cmp r12d, [r_nriders + rbx*4]
    jae .Lru_done
    mov eax, ebx
    shl eax, 5
    add eax, r12d
    mov r13d, [r_riders + rax*4]
    mov edi, offset s_unload
    mov esi, r13d
    mov edx, ebx
    call event
    mov eax, [r_ent + rbx*4]
    mov [g_pos + r13*4], eax
    mov eax, [r_exc + rbx*4]
    xor edx, edx
    mov ecx, 50
    div rcx
    mov ecx, [g_happy + r13*4]
    add rax, rcx
    mov ecx, 255
    cmp rax, rcx
    cmova rax, rcx
    mov [g_happy + r13*4], eax
    mov eax, [r_nau + rbx*4]
    shr eax, 6
    mov ecx, [g_naus + r13*4]
    add rax, rcx
    mov ecx, 255
    cmp rax, rcx
    cmova rax, rcx
    mov [g_naus + r13*4], eax
    mov edi, r13d
    call choose_target
    inc r12d
    jmp .Lru_loop
.Lru_done:
    mov dword ptr [r_nriders + rbx*4], 0
    mov dword ptr [r_state + rbx*4], R_IDLE
    mov edi, offset s_idle
    mov esi, ebx
    call ride_event
    pop r13
    pop r12
    pop rbx
    ret
    .size ride_unload, .-ride_unload

    .type queue_pop, @function
queue_pop:
    mov eax, edi
    shl eax, 4
    lea rdx, [r_queue + rax*4]
    mov eax, [rdx]
    mov ecx, 1
.Lqp_loop:
    cmp ecx, [r_qcount + rdi*4]
    jae .Lqp_done
    mov r8d, [rdx + rcx*4]
    mov [rdx + rcx*4 - 4], r8d
    inc ecx
    jmp .Lqp_loop
.Lqp_done:
    dec dword ptr [r_qcount + rdi*4]
    ret
    .size queue_pop, .-queue_pop

    .type ride_load, @function
ride_load:
    push rbx
    push r12
    push r13
    mov ebx, edi
.Lrl_loop:
    mov eax, [r_nriders + rbx*4]
    cmp eax, [r_cap + rbx*4]
    jae .Lrl_done
    cmp dword ptr [r_qcount + rbx*4], 0
    je .Lrl_done
    mov edi, ebx
    call queue_pop
    mov r13d, eax
    mov ecx, [r_price + rbx*4]
    sub [g_money + r13*4], ecx
    add [r_income + rbx*8], rcx
    inc dword ptr [r_count + rbx*4]
    mov eax, ebx
    shl eax, 5
    add eax, [r_nriders + rbx*4]
    mov [r_riders + rax*4], r13d
    inc dword ptr [r_nriders + rbx*4]
    mov dword ptr [g_state + r13*4], G_RIDING
    mov edi, offset s_board
    mov esi, r13d
    mov edx, ebx
    call event
    jmp .Lrl_loop
.Lrl_done:
    mov dword ptr [r_state + rbx*4], R_RUNNING
    mov eax, [r_dur + rbx*4]
    mov [r_timer + rbx*4], eax
    mov edi, offset s_depart
    mov esi, ebx
    call ride_event
    pop r13
    pop r12
    pop rbx
    ret
    .size ride_load, .-ride_load

    .type ride_phase, @function
ride_phase:
    push rbx
    xor ebx, ebx
.Lrp_loop:
    cmp ebx, [R]
    jae .Lrp_done
    cmp dword ptr [r_open + rbx*4], 0
    je .Lrp_next
    mov eax, [r_state + rbx*4]
    cmp eax, R_RUNNING
    je .Lrp_running
    cmp eax, R_UNLOADING
    je .Lrp_unloading
    cmp eax, R_LOADING
    je .Lrp_loading
    cmp dword ptr [r_qcount + rbx*4], 0
    je .Lrp_next
    mov dword ptr [r_state + rbx*4], R_LOADING
    mov edi, offset s_load
    mov esi, ebx
    call ride_event
    jmp .Lrp_next
.Lrp_running:
    dec dword ptr [r_timer + rbx*4]
    jnz .Lrp_next
    mov dword ptr [r_state + rbx*4], R_UNLOADING
    mov edi, offset s_arrive
    mov esi, ebx
    call ride_event
    jmp .Lrp_next
.Lrp_unloading:
    mov edi, ebx
    call ride_unload
    jmp .Lrp_next
.Lrp_loading:
    mov edi, ebx
    call ride_load
.Lrp_next:
    inc ebx
    jmp .Lrp_loop
.Lrp_done:
    pop rbx
    ret
    .size ride_phase, .-ride_phase

    .type route, @function
route:
    mov r8d, esi
    mov ecx, [g_pos + rdi*4]
    mov edi, offset walk
    mov esi, [W]
    mov edx, [H]
    mov r9d, offset scratch
    sub rsp, 8
    call path_next
    add rsp, 8
    ret
    .size route, .-route

    .type step_guest, @function
step_guest:
    mov ecx, [g_pos + rdi*4]
    and esi, 7
    cmp esi, 1
    je .Lsg_east
    cmp esi, 2
    je .Lsg_south
    cmp esi, 3
    je .Lsg_west
    sub ecx, [W]
    jmp .Lsg_store
.Lsg_east:
    inc ecx
    jmp .Lsg_store
.Lsg_south:
    add ecx, [W]
    jmp .Lsg_store
.Lsg_west:
    dec ecx
.Lsg_store:
    mov [g_pos + rdi*4], ecx
    ret
    .size step_guest, .-step_guest

    .type lose_happiness, @function
lose_happiness:
    mov eax, [g_happy + rdi*4]
    sub eax, esi
    jae .Llh_store
    xor eax, eax
.Llh_store:
    mov [g_happy + rdi*4], eax
    sub rsp, 8
    call choose_target
    add rsp, 8
    ret
    .size lose_happiness, .-lose_happiness

    .type guest_walk, @function
guest_walk:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12d, [g_target + rbx*4]
    mov r13d, [r_ent + r12*4]
    cmp [g_pos + rbx*4], r13d
    jne .Lgw_path
    cmp dword ptr [r_qcount + r12*4], QCAP
    jae .Lgw_full
    mov eax, r12d
    shl eax, 4
    add eax, [r_qcount + r12*4]
    mov [r_queue + rax*4], ebx
    inc dword ptr [r_qcount + r12*4]
    mov dword ptr [g_state + rbx*4], G_QUEUED
    mov edi, offset s_join
    mov esi, ebx
    mov edx, r12d
    call event
    jmp .Lgw_done
.Lgw_full:
    mov edi, ebx
    mov esi, 5
    call lose_happiness
    jmp .Lgw_done
.Lgw_path:
    mov edi, ebx
    mov esi, r13d
    call route
    test eax, eax
    js .Lgw_lost
    mov edi, ebx
    mov esi, eax
    call step_guest
    jmp .Lgw_done
.Lgw_lost:
    mov edi, ebx
    mov esi, 10
    call lose_happiness
.Lgw_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size guest_walk, .-guest_walk

    .type guest_leave, @function
guest_leave:
    push rbx
    mov ebx, edi
    mov esi, [park_ent]
    cmp [g_pos + rbx*4], esi
    je .Lgl_exit
    call route
    test eax, eax
    js .Lgl_exit
    mov edi, ebx
    mov esi, eax
    call step_guest
    pop rbx
    ret
.Lgl_exit:
    mov dword ptr [g_state + rbx*4], G_FREE
    inc qword ptr [exited]
    mov edi, offset s_exit
    mov esi, ebx
    mov rdx, -1
    call event
    pop rbx
    ret
    .size guest_leave, .-guest_leave

    .type guest_phase, @function
guest_phase:
    push rbx
    xor ebx, ebx
.Lgp_loop:
    mov eax, [g_state + rbx*4]
    cmp eax, G_WALK
    je .Lgp_walk
    cmp eax, G_LEAVING
    jne .Lgp_next
    mov edi, ebx
    call guest_leave
    jmp .Lgp_next
.Lgp_walk:
    mov edi, ebx
    call guest_walk
.Lgp_next:
    inc ebx
    cmp ebx, NGUEST
    jb .Lgp_loop
    pop rbx
    ret
    .size guest_phase, .-guest_phase

    .type spawn, @function
spawn:
    push rbx
    xor ebx, ebx
.Lsp_find:
    cmp dword ptr [g_state + rbx*4], G_FREE
    je .Lsp_found
    inc ebx
    cmp ebx, NGUEST
    jb .Lsp_find
    pop rbx
    ret
.Lsp_found:
    inc qword ptr [spawned]
    mov edi, offset s_spawn
    mov esi, ebx
    mov rdx, -1
    call event
    mov eax, [park_ent]
    mov [g_pos + rbx*4], eax
    mov edi, offset prng_state
    call prng_next
    xor edx, edx
    mov ecx, 80
    div rcx
    add edx, 20
    mov [g_money + rbx*4], edx
    mov dword ptr [g_happy + rbx*4], 160
    mov dword ptr [g_naus + rbx*4], 0
    mov edi, ebx
    call choose_target
    pop rbx
    ret
    .size spawn, .-spawn

    .type run, @function
run:
    push rbx
    xor ebx, ebx
.Lrn_loop:
    cmp ebx, [T]
    jae .Lrn_done
    mov [tick], rbx
    call ride_phase
    call guest_phase
    test ebx, 3
    jnz .Lrn_next
    call spawn
.Lrn_next:
    inc ebx
    jmp .Lrn_loop
.Lrn_done:
    pop rbx
    ret
    .size run, .-run

    .type report_ride, @function
report_ride:
    push rbx
    mov ebx, edi
    mov edi, offset s_ride
    call out_str
    lea edi, [rbx + 'A']
    call out_char
    cmp dword ptr [r_open + rbx*4], 0
    jne .Lrr_open
    mov edi, offset s_closed
    call out_str
    pop rbx
    ret
.Lrr_open:
    mov edi, offset s_open
    call out_str
    mov edi, [r_exc + rbx*4]
    call out_uint
    mov edi, offset s_intensity
    call out_str
    mov edi, [r_int + rbx*4]
    call out_uint
    mov edi, offset s_nausea
    call out_str
    mov edi, [r_nau + rbx*4]
    call out_uint
    mov edi, offset s_riders
    call out_str
    mov edi, [r_count + rbx*4]
    call out_uint
    mov edi, offset s_income_f
    call out_str
    mov rdi, [r_income + rbx*8]
    call out_uint
    mov edi, 10
    call out_char
    pop rbx
    ret
    .size report_ride, .-report_ride

    .type report_map, @function
report_map:
    push rbx
    push r12
    push r13
    xor ecx, ecx
.Lrm_clear:
    mov byte ptr [occ + rcx], 0
    inc ecx
    cmp ecx, 4096
    jb .Lrm_clear
    xor ecx, ecx
.Lrm_mark:
    mov eax, [g_state + rcx*4]
    cmp eax, G_WALK
    je .Lrm_set
    cmp eax, G_LEAVING
    jne .Lrm_marknext
.Lrm_set:
    mov eax, [g_pos + rcx*4]
    mov byte ptr [occ + rax], 1
.Lrm_marknext:
    inc ecx
    cmp ecx, NGUEST
    jb .Lrm_mark
    xor r12d, r12d
.Lrm_row:
    cmp r12d, [H]
    jae .Lrm_done
    mov ebx, r12d
    imul ebx, [W]
    xor r13d, r13d
.Lrm_col:
    cmp r13d, [W]
    jae .Lrm_rowend
    lea eax, [rbx + r13]
    movzx edi, byte ptr [mapc + rax]
    cmp byte ptr [occ + rax], 0
    je .Lrm_put
    cmp edi, '#'
    je .Lrm_at
    cmp edi, '.'
    jne .Lrm_put
.Lrm_at:
    mov edi, '@'
.Lrm_put:
    call out_char
    inc r13d
    jmp .Lrm_col
.Lrm_rowend:
    mov edi, 10
    call out_char
    inc r12d
    jmp .Lrm_row
.Lrm_done:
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
    xor ebx, ebx
.Lrp2_rides:
    cmp ebx, [R]
    jae .Lrp2_guests
    mov edi, ebx
    call report_ride
    inc ebx
    jmp .Lrp2_rides
.Lrp2_guests:
    xor ecx, ecx
    xor r12d, r12d
    xor r13d, r13d
.Lrp2_count:
    cmp dword ptr [g_state + rcx*4], G_FREE
    je .Lrp2_cnext
    inc r12
    mov eax, [g_happy + rcx*4]
    add r13, rax
.Lrp2_cnext:
    inc ecx
    cmp ecx, NGUEST
    jb .Lrp2_count
    mov edi, offset s_spawned
    call out_str
    mov rdi, [spawned]
    call out_uint
    mov edi, offset s_exited
    call out_str
    mov rdi, [exited]
    call out_uint
    mov edi, offset s_inpark
    call out_str
    mov rdi, r12
    call out_uint
    mov edi, 10
    call out_char
    xor ecx, ecx
    xor ebx, ebx
.Lrp2_sum:
    cmp ecx, [R]
    jae .Lrp2_sumdone
    add rbx, [r_income + rcx*8]
    inc ecx
    jmp .Lrp2_sum
.Lrp2_sumdone:
    mov edi, offset s_income
    call out_str
    mov rdi, rbx
    call out_uint
    mov edi, 10
    call out_char
    mov edi, offset s_happy
    call out_str
    mov rdi, r13
    call out_uint
    mov edi, 10
    call out_char
    call report_map
    pop r13
    pop r12
    pop rbx
    ret
    .size report, .-report

    .section .note.GNU-stack,"",@progbits
