    .intel_syntax noprefix

    .equ INSZ, 262160
    .equ OUTSZ, 65536
    .equ NGUEST, 64
    .equ QCAP, 16
    .equ HDRSZ, 15
    .equ FBSZ, 768000
    .equ V_TICK, 16
    .equ V_RSTATE, 24
    .equ V_GUESTS, 32
    .equ V_MAP, 288
    .equ VIEWSZ, 4384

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
s_trace_flag:   .asciz "--trace"
s_frames_flag:  .asciz "--frames"
ppm_hdr:        .ascii "P6\n640 400\n255\n"
s_t:            .asciz "t "
s_arrive:       .asciz "arrive"
s_unload:       .asciz "unload"
s_idle:         .asciz "idle"
s_load:         .asciz "load"
s_board:        .asciz "board"
s_depart:       .asciz "depart"
s_join:         .asciz "join"
s_exit:         .asciz "exit"
s_spawn:        .asciz "spawn"
s_leaving:      .asciz "leaving"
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

    .section .bss
    .balign 64
inbuf:      .skip INSZ
    .balign 64
outbuf:     .skip OUTSZ
scratch:    .skip 32768
mapc:       .skip 4096
grid:       .skip 4096
mark:       .skip 4096
segs:       .skip 4096
rate:       .skip 256
qbuf:       .skip 128
riders:     .skip 256
income:     .skip 64
rcount:     .skip 64
cap:        .skip 32
dur:        .skip 32
price:      .skip 32
ent:        .skip 32
rstate:     .skip 32
timer:      .skip 32
qhead:      .skip 32
qlen:       .skip 32
nriders:    .skip 32
openlist:   .skip 8
gstate:     .skip 64
gpos:       .skip 256
gtarget:    .skip 256
gmoney:     .skip 256
ghappy:     .skip 256
gnaus:      .skip 256
prng_state: .skip 8
outlen:     .skip 8
inpos:      .skip 8
spawned:    .skip 8
exited:     .skip 8
W:          .skip 4
H:          .skip 4
N:          .skip 4
R:          .skip 4
T:          .skip 4
pentr:      .skip 4
tick:       .skip 4
nopen:      .skip 4
trace:      .skip 4
frame_k:    .skip 4
    .balign 64
view:       .skip VIEWSZ
    .balign 64
fb:         .skip FBSZ

    .text

    .globl _start
    .type _start, @function
_start:
    mov rdi, qword ptr [rsp]
    lea rsi, [rsp + 8]
    and rsp, -16
    call parse_args
    call read_all
    call parse_input
    call setup
    call simulate
    cmp dword ptr [rip + frame_k], 0
    jne .Lst_exit
    call report
    call flush
.Lst_exit:
    xor edi, edi
    mov eax, 231
    syscall
    .size _start, .-_start

    .type parse_args, @function
parse_args:
    push rbx
    push r12
    sub rsp, 8
    cmp rdi, 2
    jb .Lpa_done
    mov rbx, rsi
    mov r12, rdi
    mov rdi, qword ptr [rbx + 8]
    lea rsi, [rip + s_trace_flag]
    call str_eq
    test eax, eax
    jz .Lpa_not_trace
    mov dword ptr [rip + trace], 1
    jmp .Lpa_done
.Lpa_not_trace:
    cmp r12, 3
    jb .Lpa_done
    mov rdi, qword ptr [rbx + 8]
    lea rsi, [rip + s_frames_flag]
    call str_eq
    test eax, eax
    jz .Lpa_done
    mov rdi, qword ptr [rbx + 16]
    call parse_uint
    mov dword ptr [rip + frame_k], eax
.Lpa_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size parse_args, .-parse_args

    .type str_eq, @function
str_eq:
    movzx eax, byte ptr [rdi]
    cmp al, byte ptr [rsi]
    jne .Lse_no
    test eax, eax
    jz .Lse_yes
    inc rdi
    inc rsi
    jmp str_eq
.Lse_yes:
    mov eax, 1
    ret
.Lse_no:
    xor eax, eax
    ret
    .size str_eq, .-str_eq

    .type parse_uint, @function
parse_uint:
    xor eax, eax
.Lpu_loop:
    movzx edx, byte ptr [rdi]
    sub edx, '0'
    cmp edx, 9
    ja .Lpu_done
    imul eax, eax, 10
    add eax, edx
    inc rdi
    jmp .Lpu_loop
.Lpu_done:
    ret
    .size parse_uint, .-parse_uint

    .type read_all, @function
read_all:
    xor r8d, r8d
.Lra_loop:
    mov edx, INSZ - 1
    sub rdx, r8
    jbe .Lra_done
    lea rsi, [rip + inbuf]
    add rsi, r8
    xor edi, edi
    mov eax, 0
    syscall
    test rax, rax
    jle .Lra_done
    add r8, rax
    jmp .Lra_loop
.Lra_done:
    lea rax, [rip + inbuf]
    mov qword ptr [rip + inpos], rax
    ret
    .size read_all, .-read_all

    .type read_int, @function
read_int:
    mov rsi, qword ptr [rip + inpos]
.Lri_skip:
    movzx eax, byte ptr [rsi]
    test eax, eax
    jz .Lri_empty
    cmp eax, ' '
    ja .Lri_token
    inc rsi
    jmp .Lri_skip
.Lri_empty:
    mov qword ptr [rip + inpos], rsi
    xor eax, eax
    ret
.Lri_token:
    xor ecx, ecx
    cmp eax, '-'
    jne .Lri_digits
    mov ecx, 1
    inc rsi
.Lri_digits:
    xor eax, eax
.Lri_digit:
    movzx edx, byte ptr [rsi]
    sub edx, '0'
    cmp edx, 9
    ja .Lri_end
    imul rax, rax, 10
    add rax, rdx
    inc rsi
    jmp .Lri_digit
.Lri_end:
    test ecx, ecx
    jz .Lri_store
    neg rax
.Lri_store:
    mov qword ptr [rip + inpos], rsi
    ret
    .size read_int, .-read_int

    .type read_row, @function
read_row:
    mov rsi, qword ptr [rip + inpos]
.Lrr_skip:
    movzx eax, byte ptr [rsi]
    test eax, eax
    jz .Lrr_copy
    cmp eax, ' '
    ja .Lrr_copy
    inc rsi
    jmp .Lrr_skip
.Lrr_copy:
    mov ecx, dword ptr [rip + W]
.Lrr_loop:
    test ecx, ecx
    jz .Lrr_done
    mov al, byte ptr [rsi]
    mov byte ptr [rdi], al
    inc rsi
    inc rdi
    dec ecx
    jmp .Lrr_loop
.Lrr_done:
    mov qword ptr [rip + inpos], rsi
    ret
    .size read_row, .-read_row

    .type parse_input, @function
parse_input:
    push rbx
    push r12
    push r13
    push r14
    push r15
    call read_int
    mov dword ptr [rip + W], eax
    call read_int
    mov dword ptr [rip + H], eax
    imul eax, dword ptr [rip + W]
    mov dword ptr [rip + N], eax
    xor ebx, ebx
.Lpi_rows:
    cmp ebx, dword ptr [rip + H]
    jae .Lpi_rows_done
    mov eax, ebx
    imul eax, dword ptr [rip + W]
    lea rdi, [rip + mapc]
    add rdi, rax
    call read_row
    inc ebx
    jmp .Lpi_rows
.Lpi_rows_done:
    call read_int
    mov dword ptr [rip + R], eax
    lea r14, [rip + segs]
    xor ebx, ebx
.Lpi_rides:
    cmp ebx, dword ptr [rip + R]
    jae .Lpi_rides_done
    call read_int
    mov dword ptr [cap + rbx*4], eax
    call read_int
    mov dword ptr [dur + rbx*4], eax
    call read_int
    mov dword ptr [price + rbx*4], eax
    call read_int
    mov r12d, eax
    xor r13d, r13d
.Lpi_seg:
    cmp r13d, r12d
    jae .Lpi_seg_done
    call read_int
    mov word ptr [r14 + r13*8], ax
    call read_int
    mov word ptr [r14 + r13*8 + 2], ax
    call read_int
    mov byte ptr [r14 + r13*8 + 4], al
    call read_int
    mov byte ptr [r14 + r13*8 + 5], al
    mov word ptr [r14 + r13*8 + 6], 0
    inc r13d
    jmp .Lpi_seg
.Lpi_seg_done:
    mov rdi, r14
    mov esi, r12d
    mov rdx, rbx
    shl rdx, 5
    lea rax, [rip + rate]
    add rdx, rax
    call ride_rate
    inc ebx
    jmp .Lpi_rides
.Lpi_rides_done:
    call read_int
    mov dword ptr [rip + T], eax
    call read_int
    mov qword ptr [rip + prng_state], rax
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
    mov r8d, dword ptr [rip + N]
    mov r9d, dword ptr [rip + R]
.Lsu_cells:
    cmp ecx, r8d
    jae .Lsu_cells_done
    movzx eax, byte ptr [mapc + rcx]
    xor edx, edx
    cmp eax, '.'
    setne dl
    mov byte ptr [grid + rcx], dl
    cmp eax, '*'
    jne .Lsu_not_entrance
    mov dword ptr [rip + pentr], ecx
.Lsu_not_entrance:
    sub eax, 'A'
    cmp eax, r9d
    jae .Lsu_next_cell
    mov dword ptr [ent + rax*4], ecx
.Lsu_next_cell:
    inc ecx
    jmp .Lsu_cells
.Lsu_cells_done:
    xor ecx, ecx
    xor edx, edx
.Lsu_open:
    cmp ecx, r9d
    jae .Lsu_open_done
    mov rax, rcx
    shl rax, 5
    test byte ptr [rate + rax + 28], 1
    jz .Lsu_next_ride
    mov byte ptr [openlist + rdx], cl
    inc edx
.Lsu_next_ride:
    inc ecx
    jmp .Lsu_open
.Lsu_open_done:
    mov dword ptr [rip + nopen], edx
    cmp dword ptr [rip + frame_k], 0
    je .Lsu_done
    sub rsp, 8
    call view_init
    add rsp, 8
.Lsu_done:
    ret
    .size setup, .-setup

    .type view_init, @function
view_init:
    lea rdi, [rip + view]
    mov eax, dword ptr [rip + W]
    mov ecx, dword ptr [rip + H]
    mov dword ptr [rdi], eax
    mov dword ptr [rdi + 4], ecx
    add eax, ecx
    lea edx, [rax*8 - 640]
    sar edx, 1
    mov dword ptr [rdi + 8], edx
    lea edx, [rax*4 - 376]
    sar edx, 1
    mov dword ptr [rdi + 12], edx
    mov eax, dword ptr [rip + R]
    mov dword ptr [rdi + 20], eax
    mov ecx, dword ptr [rip + N]
    xor edx, edx
.Lvi_map:
    cmp edx, ecx
    jae .Lvi_done
    movzx eax, byte ptr [mapc + rdx]
    mov byte ptr [rdi + V_MAP + rdx], al
    inc edx
    jmp .Lvi_map
.Lvi_done:
    ret
    .size view_init, .-view_init

    .type emit_frame, @function
emit_frame:
    sub rsp, 8
    lea r8, [rip + view]
    mov dword ptr [r8 + V_TICK], edi
    xor ecx, ecx
.Lef_rides:
    cmp ecx, dword ptr [rip + R]
    jae .Lef_guests_start
    mov rdx, rcx
    shl rdx, 5
    mov eax, 4
    test byte ptr [rate + rdx + 28], 1
    jz .Lef_ride_store
    mov eax, dword ptr [rstate + rcx*4]
.Lef_ride_store:
    mov byte ptr [r8 + V_RSTATE + rcx], al
    inc ecx
    jmp .Lef_rides
.Lef_guests_start:
    xor ecx, ecx
.Lef_guests:
    cmp ecx, NGUEST
    jae .Lef_render
    mov eax, dword ptr [gpos + rcx*4]
    mov word ptr [r8 + V_GUESTS + rcx*4], ax
    movzx eax, byte ptr [gstate + rcx]
    mov byte ptr [r8 + V_GUESTS + rcx*4 + 2], al
    inc ecx
    jmp .Lef_guests
.Lef_render:
    mov rdi, r8
    lea rsi, [rip + fb]
    call render_frame
    lea rdi, [rip + ppm_hdr]
    mov esi, HDRSZ
    call write_all
    lea rdi, [rip + fb]
    mov esi, FBSZ
    call write_all
    add rsp, 8
    ret
    .size emit_frame, .-emit_frame

    .type simulate, @function
simulate:
    push rbx
    push r12
    sub rsp, 8
    xor r12d, r12d
.Lsm_tick:
    cmp r12d, dword ptr [rip + T]
    jae .Lsm_done
    mov dword ptr [rip + tick], r12d
    xor ebx, ebx
.Lsm_rides:
    cmp ebx, dword ptr [rip + R]
    jae .Lsm_rides_done
    mov edi, ebx
    call ride_step
    inc ebx
    jmp .Lsm_rides
.Lsm_rides_done:
    xor ebx, ebx
.Lsm_guests:
    cmp ebx, NGUEST
    jae .Lsm_guests_done
    mov edi, ebx
    call guest_step
    inc ebx
    jmp .Lsm_guests
.Lsm_guests_done:
    test r12d, 3
    jnz .Lsm_frame
    call spawn
.Lsm_frame:
    mov ecx, dword ptr [rip + frame_k]
    test ecx, ecx
    jz .Lsm_next
    mov eax, r12d
    xor edx, edx
    div ecx
    test edx, edx
    jnz .Lsm_next
    mov edi, r12d
    call emit_frame
.Lsm_next:
    inc r12d
    jmp .Lsm_tick
.Lsm_done:
    add rsp, 8
    pop r12
    pop rbx
    ret
    .size simulate, .-simulate

    .type choose, @function
choose:
    push rbx
    mov ebx, edi
    mov ecx, dword ptr [rip + nopen]
    test ecx, ecx
    jz .Lch_leave
    cmp dword ptr [ghappy + rbx*4], 40
    jb .Lch_leave
    cmp dword ptr [gnaus + rbx*4], 160
    ja .Lch_leave
    lea rdi, [rip + prng_state]
    call prng_next
    mov ecx, dword ptr [rip + nopen]
    xor edx, edx
    div rcx
    movzx eax, byte ptr [openlist + rdx]
    mov ecx, dword ptr [price + rax*4]
    cmp dword ptr [gmoney + rbx*4], ecx
    jb .Lch_leave
    mov dword ptr [gtarget + rbx*4], eax
    mov byte ptr [gstate + rbx], G_WALK
    pop rbx
    ret
.Lch_leave:
    mov byte ptr [gstate + rbx], G_LEAVING
    lea rdi, [rip + s_leaving]
    mov esi, ebx
    mov edx, -1
    call event
    pop rbx
    ret
    .size choose, .-choose

    .type ride_step, @function
ride_step:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov eax, dword ptr [rstate + rbx*4]
    cmp eax, R_RUNNING
    je .Lrs_running
    cmp eax, R_UNLOADING
    je .Lrs_unloading
    cmp eax, R_IDLE
    je .Lrs_idle
    cmp eax, R_LOADING
    je .Lrs_loading
    jmp .Lrs_done

.Lrs_running:
    dec dword ptr [timer + rbx*4]
    jnz .Lrs_done
    mov dword ptr [rstate + rbx*4], R_UNLOADING
    lea rdi, [rip + s_arrive]
    mov esi, -1
    mov edx, ebx
    call event
    jmp .Lrs_done

.Lrs_unloading:
    xor r12d, r12d
.Lrs_unload_loop:
    cmp r12d, dword ptr [nriders + rbx*4]
    jae .Lrs_unload_done
    mov rax, rbx
    shl rax, 5
    add rax, r12
    movzx r13d, byte ptr [riders + rax]
    lea rdi, [rip + s_unload]
    mov esi, r13d
    mov edx, ebx
    call event
    mov eax, dword ptr [ent + rbx*4]
    mov dword ptr [gpos + r13*4], eax
    mov rcx, rbx
    shl rcx, 5
    mov eax, dword ptr [rate + rcx]
    xor edx, edx
    mov r8d, 50
    div r8d
    add eax, dword ptr [ghappy + r13*4]
    mov edx, 255
    cmp eax, edx
    cmova eax, edx
    mov dword ptr [ghappy + r13*4], eax
    mov eax, dword ptr [rate + rcx + 8]
    shr eax, 6
    add eax, dword ptr [gnaus + r13*4]
    cmp eax, edx
    cmova eax, edx
    mov dword ptr [gnaus + r13*4], eax
    mov edi, r13d
    call choose
    inc r12d
    jmp .Lrs_unload_loop
.Lrs_unload_done:
    mov dword ptr [nriders + rbx*4], 0
    mov dword ptr [rstate + rbx*4], R_IDLE
    lea rdi, [rip + s_idle]
    mov esi, -1
    mov edx, ebx
    call event
    jmp .Lrs_done

.Lrs_idle:
    cmp dword ptr [qlen + rbx*4], 0
    je .Lrs_done
    mov dword ptr [rstate + rbx*4], R_LOADING
    lea rdi, [rip + s_load]
    mov esi, -1
    mov edx, ebx
    call event
    jmp .Lrs_done

.Lrs_loading:
    mov eax, dword ptr [nriders + rbx*4]
    cmp eax, dword ptr [cap + rbx*4]
    jae .Lrs_board_done
    cmp dword ptr [qlen + rbx*4], 0
    je .Lrs_board_done
    mov ecx, dword ptr [qhead + rbx*4]
    mov rdx, rbx
    shl rdx, 4
    add rdx, rcx
    movzx r13d, byte ptr [qbuf + rdx]
    inc ecx
    and ecx, QCAP - 1
    mov dword ptr [qhead + rbx*4], ecx
    dec dword ptr [qlen + rbx*4]
    mov ecx, dword ptr [price + rbx*4]
    sub dword ptr [gmoney + r13*4], ecx
    add qword ptr [income + rbx*8], rcx
    inc qword ptr [rcount + rbx*8]
    mov rdx, rbx
    shl rdx, 5
    add rdx, rax
    mov byte ptr [riders + rdx], r13b
    inc dword ptr [nriders + rbx*4]
    mov byte ptr [gstate + r13], G_RIDING
    lea rdi, [rip + s_board]
    mov esi, r13d
    mov edx, ebx
    call event
    jmp .Lrs_loading
.Lrs_board_done:
    mov dword ptr [rstate + rbx*4], R_RUNNING
    mov eax, dword ptr [dur + rbx*4]
    mov dword ptr [timer + rbx*4], eax
    lea rdi, [rip + s_depart]
    mov esi, -1
    mov edx, ebx
    call event

.Lrs_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size ride_step, .-ride_step

    .type move_guest, @function
move_guest:
    mov edi, edi
    and esi, 7
    mov eax, dword ptr [gpos + rdi*4]
    cmp esi, 0
    je .Lmg_north
    cmp esi, 1
    je .Lmg_east
    cmp esi, 2
    je .Lmg_south
    dec eax
    jmp .Lmg_store
.Lmg_north:
    sub eax, dword ptr [rip + W]
    jmp .Lmg_store
.Lmg_east:
    inc eax
    jmp .Lmg_store
.Lmg_south:
    add eax, dword ptr [rip + W]
.Lmg_store:
    mov dword ptr [gpos + rdi*4], eax
    ret
    .size move_guest, .-move_guest

    .type route, @function
route:
    mov ecx, edi
    mov r8d, esi
    lea rdi, [rip + grid]
    mov esi, dword ptr [rip + W]
    mov edx, dword ptr [rip + H]
    lea r9, [rip + scratch]
    sub rsp, 8
    call path_next
    add rsp, 8
    ret
    .size route, .-route

    .type guest_step, @function
guest_step:
    push rbx
    push r12
    push r13
    mov ebx, edi
    movzx eax, byte ptr [gstate + rbx]
    cmp eax, G_WALK
    je .Lgs_walk
    cmp eax, G_LEAVING
    je .Lgs_leaving
    jmp .Lgs_done

.Lgs_walk:
    mov r12d, dword ptr [gtarget + rbx*4]
    mov r13d, dword ptr [ent + r12*4]
    cmp dword ptr [gpos + rbx*4], r13d
    jne .Lgs_walk_move
    mov eax, dword ptr [qlen + r12*4]
    cmp eax, QCAP
    jae .Lgs_queue_full
    mov ecx, dword ptr [qhead + r12*4]
    add ecx, eax
    and ecx, QCAP - 1
    mov rdx, r12
    shl rdx, 4
    add rdx, rcx
    mov byte ptr [qbuf + rdx], bl
    inc dword ptr [qlen + r12*4]
    mov byte ptr [gstate + rbx], G_QUEUED
    lea rdi, [rip + s_join]
    mov esi, ebx
    mov edx, r12d
    call event
    jmp .Lgs_done
.Lgs_queue_full:
    mov eax, dword ptr [ghappy + rbx*4]
    xor ecx, ecx
    sub eax, 5
    cmovb eax, ecx
    mov dword ptr [ghappy + rbx*4], eax
    mov edi, ebx
    call choose
    jmp .Lgs_done
.Lgs_walk_move:
    mov edi, dword ptr [gpos + rbx*4]
    mov esi, r13d
    call route
    test eax, eax
    js .Lgs_lost
    mov edi, ebx
    mov esi, eax
    call move_guest
    jmp .Lgs_done
.Lgs_lost:
    mov eax, dword ptr [ghappy + rbx*4]
    xor ecx, ecx
    sub eax, 10
    cmovb eax, ecx
    mov dword ptr [ghappy + rbx*4], eax
    mov edi, ebx
    call choose
    jmp .Lgs_done

.Lgs_leaving:
    mov r13d, dword ptr [rip + pentr]
    cmp dword ptr [gpos + rbx*4], r13d
    je .Lgs_exit
    mov edi, dword ptr [gpos + rbx*4]
    mov esi, r13d
    call route
    test eax, eax
    js .Lgs_exit
    mov edi, ebx
    mov esi, eax
    call move_guest
    jmp .Lgs_done
.Lgs_exit:
    mov byte ptr [gstate + rbx], G_FREE
    inc qword ptr [rip + exited]
    lea rdi, [rip + s_exit]
    mov esi, ebx
    mov edx, -1
    call event

.Lgs_done:
    pop r13
    pop r12
    pop rbx
    ret
    .size guest_step, .-guest_step

    .type spawn, @function
spawn:
    push rbx
    xor ebx, ebx
.Lsp_find:
    cmp ebx, NGUEST
    jae .Lsp_done
    cmp byte ptr [gstate + rbx], G_FREE
    je .Lsp_found
    inc ebx
    jmp .Lsp_find
.Lsp_found:
    mov byte ptr [gstate + rbx], G_WALK
    mov eax, dword ptr [rip + pentr]
    mov dword ptr [gpos + rbx*4], eax
    inc qword ptr [rip + spawned]
    lea rdi, [rip + s_spawn]
    mov esi, ebx
    mov edx, -1
    call event
    lea rdi, [rip + prng_state]
    call prng_next
    xor edx, edx
    mov ecx, 80
    div rcx
    add edx, 20
    mov dword ptr [gmoney + rbx*4], edx
    mov dword ptr [ghappy + rbx*4], 160
    mov dword ptr [gnaus + rbx*4], 0
    mov edi, ebx
    call choose
.Lsp_done:
    pop rbx
    ret
    .size spawn, .-spawn

    .type event, @function
event:
    cmp dword ptr [rip + trace], 0
    je .Lev_ret
    push rbx
    push r12
    push r13
    mov rbx, rdi
    mov r12d, esi
    mov r13d, edx
    lea rdi, [rip + s_t]
    call out_str
    mov edi, dword ptr [rip + tick]
    call out_u64
    mov edi, ' '
    call out_byte
    mov rdi, rbx
    call out_str
    test r12d, r12d
    js .Lev_no_guest
    mov edi, ' '
    call out_byte
    mov edi, r12d
    call out_u64
.Lev_no_guest:
    test r13d, r13d
    js .Lev_no_ride
    mov edi, ' '
    call out_byte
    lea edi, [r13 + 'A']
    call out_byte
.Lev_no_ride:
    mov edi, 10
    call out_byte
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
    push r14
    push r15
    xor ebx, ebx
.Lrp_rides:
    cmp ebx, dword ptr [rip + R]
    jae .Lrp_rides_done
    lea rdi, [rip + s_ride]
    call out_str
    lea edi, [rbx + 'A']
    call out_byte
    mov r12, rbx
    shl r12, 5
    lea rax, [rip + rate]
    add r12, rax
    test byte ptr [r12 + 28], 1
    jz .Lrp_closed
    lea rdi, [rip + s_open_exc]
    call out_str
    mov edi, dword ptr [r12]
    call out_u64
    lea rdi, [rip + s_intensity]
    call out_str
    mov edi, dword ptr [r12 + 4]
    call out_u64
    lea rdi, [rip + s_nausea]
    call out_str
    mov edi, dword ptr [r12 + 8]
    call out_u64
    lea rdi, [rip + s_riders]
    call out_str
    mov rdi, qword ptr [rcount + rbx*8]
    call out_u64
    lea rdi, [rip + s_income_mid]
    call out_str
    mov rdi, qword ptr [income + rbx*8]
    call out_u64
    mov edi, 10
    call out_byte
    jmp .Lrp_next_ride
.Lrp_closed:
    lea rdi, [rip + s_closed]
    call out_str
.Lrp_next_ride:
    inc ebx
    jmp .Lrp_rides
.Lrp_rides_done:
    xor r12d, r12d
    xor r13d, r13d
    xor ebx, ebx
.Lrp_guests:
    cmp ebx, NGUEST
    jae .Lrp_guests_done
    movzx eax, byte ptr [gstate + rbx]
    test eax, eax
    jz .Lrp_next_guest
    inc r12
    mov ecx, dword ptr [ghappy + rbx*4]
    add r13, rcx
    cmp eax, G_WALK
    je .Lrp_mark
    cmp eax, G_LEAVING
    jne .Lrp_next_guest
.Lrp_mark:
    mov ecx, dword ptr [gpos + rbx*4]
    mov byte ptr [mark + rcx], 1
.Lrp_next_guest:
    inc ebx
    jmp .Lrp_guests
.Lrp_guests_done:
    xor r14d, r14d
    xor ebx, ebx
.Lrp_income:
    cmp ebx, dword ptr [rip + R]
    jae .Lrp_income_done
    add r14, qword ptr [income + rbx*8]
    inc ebx
    jmp .Lrp_income
.Lrp_income_done:
    lea rdi, [rip + s_spawned]
    call out_str
    mov rdi, qword ptr [rip + spawned]
    call out_u64
    lea rdi, [rip + s_exited]
    call out_str
    mov rdi, qword ptr [rip + exited]
    call out_u64
    lea rdi, [rip + s_in_park]
    call out_str
    mov rdi, r12
    call out_u64
    mov edi, 10
    call out_byte
    lea rdi, [rip + s_income]
    call out_str
    mov rdi, r14
    call out_u64
    mov edi, 10
    call out_byte
    lea rdi, [rip + s_happiness]
    call out_str
    mov rdi, r13
    call out_u64
    mov edi, 10
    call out_byte
    xor ebx, ebx
    xor r12d, r12d
.Lrp_rows:
    cmp r12d, dword ptr [rip + H]
    jae .Lrp_done
    xor r13d, r13d
.Lrp_cols:
    cmp r13d, dword ptr [rip + W]
    jae .Lrp_row_end
    movzx edi, byte ptr [mapc + rbx]
    cmp byte ptr [mark + rbx], 0
    je .Lrp_put
    cmp edi, '#'
    je .Lrp_at
    cmp edi, '.'
    jne .Lrp_put
.Lrp_at:
    mov edi, '@'
.Lrp_put:
    call out_byte
    inc ebx
    inc r13d
    jmp .Lrp_cols
.Lrp_row_end:
    mov edi, 10
    call out_byte
    inc r12d
    jmp .Lrp_rows
.Lrp_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
    .size report, .-report

    .type out_str, @function
out_str:
    push rbx
    mov rbx, rdi
.Los_loop:
    movzx edi, byte ptr [rbx]
    test edi, edi
    jz .Los_done
    call out_byte
    inc rbx
    jmp .Los_loop
.Los_done:
    pop rbx
    ret
    .size out_str, .-out_str

    .type out_u64, @function
out_u64:
    push rbx
    push r12
    sub rsp, 24
    mov rax, rdi
    lea rbx, [rsp + 24]
    mov ecx, 10
.Lou_digit:
    xor edx, edx
    div rcx
    add dl, '0'
    dec rbx
    mov byte ptr [rbx], dl
    test rax, rax
    jnz .Lou_digit
    lea r12, [rsp + 24]
.Lou_emit:
    cmp rbx, r12
    jae .Lou_done
    movzx edi, byte ptr [rbx]
    call out_byte
    inc rbx
    jmp .Lou_emit
.Lou_done:
    add rsp, 24
    pop r12
    pop rbx
    ret
    .size out_u64, .-out_u64

    .type out_byte, @function
out_byte:
    mov rax, qword ptr [rip + outlen]
    cmp rax, OUTSZ
    jb .Lob_store
    push rdi
    call flush
    pop rdi
    xor eax, eax
.Lob_store:
    lea rcx, [rip + outbuf]
    mov byte ptr [rcx + rax], dil
    inc rax
    mov qword ptr [rip + outlen], rax
    ret
    .size out_byte, .-out_byte

    .type flush, @function
flush:
    sub rsp, 8
    lea rdi, [rip + outbuf]
    mov rsi, qword ptr [rip + outlen]
    call write_all
    mov qword ptr [rip + outlen], 0
    add rsp, 8
    ret
    .size flush, .-flush

    .type write_all, @function
write_all:
    mov rdx, rsi
    mov rsi, rdi
.Lwa_loop:
    test rdx, rdx
    jz .Lwa_done
    mov edi, 1
    mov eax, 1
    syscall
    test rax, rax
    jle .Lwa_fail
    add rsi, rax
    sub rdx, rax
    jmp .Lwa_loop
.Lwa_done:
    ret
.Lwa_fail:
    mov edi, 1
    mov eax, 231
    syscall
    ret
    .size write_all, .-write_all

    .section .note.GNU-stack,"",@progbits
