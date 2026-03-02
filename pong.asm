bits 16
org 0x100

start:
  mov ax, 0x13
  int 0x10

  mov ax, 0x0300
  mov dx, 0x0000
  int 0x16

  mov ax, 0x9000
  mov es, ax

  push bp
  mov bp, sp
  sub sp, 14
  mov word [bp-2], 85
  mov word [bp-4], 85

  mov word [bp-6], 158
  mov word [bp-8], 98
  mov word [bp-10], 1
  mov word [bp-12], 1

  mov word [bp-14], 0

main_loop:
  call clear_buffer
  call draw_to_buffer
  call copy_buffer_to_screen
  
  mov ax, [bp-14]
  inc ax
  mov [bp-14], ax

  cmp ax, 2
  jl skip_ball
  mov word [bp-14], 0
  call ball_movement

skip_ball:
  call check_input
  jmp main_loop

clear_buffer:
  push ax
  push cx
  push di
  mov ax, 0x9000
  mov es, ax
  xor di, di
  mov cx, 32000
  xor ax, ax
  rep stosw
  pop di
  pop cx
  pop ax
  ret

draw_to_buffer:
  push ax
  push cx
  push di
  push si
  mov ax, 0x9000
  mov es, ax

  mov di, [bp-2]
  imul di, 320
  add di, 20
  mov al, 0x0F

  mov bx, 30
.draw_row:
  mov dx, 5
.draw_col:
  mov [es:di], al
  inc di
  dec dx
  jnz .draw_col
  add di, 320-5
  dec bx
  jnz .draw_row

  mov di, [bp-4]
  imul di, 320
  add di, 295
  mov al, 0x0F

  mov bx, 30
.draw_row_1:
  mov dx, 5
.draw_col_1:
  mov [es:di], al
  inc di
  dec dx
  jnz .draw_col_1
  add di, 320-5
  dec bx
  jnz .draw_row_1

  mov di, [bp-8]
  imul di, 320
  add di, [bp-6]
  mov al, 0x0F

  mov bx, 5
.draw_row_2:
  mov dx, 5
.draw_col_2:
  mov [es:di], al
  inc di
  dec dx
  jnz .draw_col_2
  add di, 320-5
  dec bx
  jnz .draw_row_2

  mov di, 0
  imul di, 320
  add di, 158
  mov al, 0x0F

  mov bx, 200
.draw_row_3:
  mov dx, 5
.draw_col_3:
  mov [es:di], al
  inc di
  dec dx
  jnz .draw_col_3
  add di, 320-5
  dec bx
  jnz .draw_row_3

  pop si
  pop di
  pop cx
  pop ax
  ret

copy_buffer_to_screen:
  push ds
  push es
  push si
  push di
  push cx

  ; Wait for vertical retrace (VBlank)
  mov dx, 0x3DA
.vsync_end:
  in  al, dx
  test al, 0x08
  jnz .vsync_end
.vsync_start:
  in  al, dx
  test al, 0x08
  jz  .vsync_start

  mov ax, 0xA000
  mov es, ax
  mov ax, 0x9000
  mov ds, ax
  xor si, si
  xor di, di
  mov cx, 32000
  rep movsw

  pop cx
  pop di
  pop si
  pop es
  pop ds
  ret

beep_play:
  push bx
  push ax
  mov al, 0xB6
  out 0x43, al

  mov ax, 1193
  mov bx, ax
  mov al, bl
  out 0x42, al
  mov al, bh
  out 0x42, al

  in al, 0x61
  or al, 3
  out 0x61, al

  mov cx, 0xFFFFFF
.delay:
  loop .delay

  in al, 0x61
  and al, 0xFC
  out 0x61, al

  pop bx
  pop ax
  ret

ball_movement:
  push ax

  call ball_move_check
  
  mov ax, word [bp-6]
  add ax, word [bp-10]
  mov word [bp-6], ax
  mov ax, word [bp-8]
  add ax, word [bp-12]
  mov word [bp-8], ax
  pop ax
  ret

ball_move_check:
  cmp word [bp-8], 0
  je ball_y_revert
  cmp word [bp-8], 195
  je ball_y_revert

  call ball_paddle_check
  call ball_paddle_check_1
  call reset_ball_check
  ret

ball_paddle_check:
  push cx
  cmp word [bp-6], 25
  jne ball_no_effect
  
  mov cx, word [bp-2]
  sub cx, 4
  cmp word [bp-8], cx
  jl ball_no_effect
  
  add cx, 38
  cmp word [bp-8], cx
  jg ball_no_effect
  pop cx
  
  jmp ball_x_revert
  ret

ball_paddle_check_1:
  push cx
  cmp word [bp-6], 290
  jne ball_no_effect
  
  mov cx, word [bp-4]
  sub cx, 4
  cmp word [bp-8], cx
  jl ball_no_effect
  
  add cx, 38
  cmp word [bp-8], cx
  jg ball_no_effect
  pop cx
  
  jmp ball_x_revert
  ret

ball_x_revert:
  call beep_play
  neg word [bp-10]
  ret

ball_y_revert:
  neg word [bp-12]
  ret

ball_no_effect:
  pop cx
  ret

reset_ball_check:
  cmp word [bp-6], 0
  je reset_ball
  cmp word [bp-6], 315
  je reset_ball
  ret

reset_ball:
  mov word [bp-6], 158
  mov word [bp-8], 98
  ret

check_input:

    ; Check if key is available
    in al, 0x60       ; read scan code

    in al, 0x60
    cmp al, 0x48       ; Up arrow
    je .move_up_1
    cmp al, 0x50       ; Down arrow
    je .move_down_1

    ; W / S keys
    cmp al, 0x11       ; W
    je .move_up
    cmp al, 0x1F       ; S
    je .move_down
    jmp .no_key

.move_up:
    cmp word [bp-2], 0
    jle .no_key
    sub word [bp-2], 2
    jmp .no_key

.move_down:
    cmp word [bp-2], 170
    jge .no_key
    add word [bp-2], 2
    jmp .no_key

.move_up_1:
    cmp word [bp-4], 0
    jle .no_key
    sub word [bp-4], 2
    jmp .no_key

.move_down_1:
    cmp word [bp-4], 170
    jge .no_key
    add word [bp-4], 2
    jmp .no_key

.no_key:
    ret

exit:
  add sp, 14
  mov sp, bp
  pop bp

  ; Disable speaker + gate to PIT channel 2
  in  al, 0x61
  and al, 0xFC
  out 0x61, al

  ; Fully disable PIT channel 2
  mov al, 0xB0
  out 0x43, al
  mov al, 0
  out 0x42, al
  out 0x42, al

  mov ax, 0x03
  int 0x10
  mov ah, 0x4C
  int 0x21
