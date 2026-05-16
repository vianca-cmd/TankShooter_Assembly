include emu8086.inc
org 100h                ; COM program starting address

call initializeData     ; Initialize random tank positions
call getName            ; Get player name
call prepare            ; Set video mode 13h (320x200 graphics)
call drawmap            ; Draw the ground line
call drawTanks          ; Draw all tanks
call drawActivation     ; Draw activation squares
call mouseListener      ; Handle mouse clicks and game logic
call congrats           ; Display win message
ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Initializes tank positions, activation areas, and bounding boxes
initializeData proc
pop ax                  ; Save return address
push ax
mov bx, cs
add ax, bx
mov bl, 15
div bl                  ; Generate random value mod 15
mov al, ah
and ah, 0
add ax, 15
mov si, ax              ; SI = random Y offset

pop bx
pop ax
push ax
push bx
add ax, bx
mov bx, ss
add ax, bx
mov bl, 60
div bl                  ; Generate random value mod 60
mov al, ah
and ah, 0
add ax, 15
mov di, ax              ; DI = random X offset

cmp di, 20
jbe diClamped
mov di, 20              ; Clamp X offset to max 20
diClamped:

cmp si, 160
jb siOK
mov si, 30              ; Clamp Y offset to max 30
siOK:

mov bx, 0
initloop:
    mov cx, di
    cmp cx, 295
    jb xFit
    mov cx, 10
    mov di, cx
xFit:
    mov cx, si
    cmp cx, 165
    jb yFit
    mov cx, 20
    mov si, cx
yFit:
    mov points[bx], di   ; Store X coordinate
    add bx, 2
    mov points[bx], si   ; Store Y coordinate
    add bx, 2
    add di, tankXRandom  ; Add random spacing for next tank
    add si, tankYRandom
    mov cx, di
    cmp cx, 295
    jb noWrapX
    mov di, 10           ; Wrap X if beyond screen width
noWrapX:
    cmp bx, 40           ; 20 points = 10 tanks (each has X,Y)
    jz initActive
    jmp initloop

initActive:
mov bx, 0
activeLoop:
    mov cx, points[bx]
    add cx, 4
    mov active[bx], cx   ; Activation X = tank X + 4
    add bx, 2
    mov cx, points[bx]
    sub cx, 10
    cmp cx, 5
    jge actOK
    mov cx, 5
actOK:
    mov active[bx], cx   ; Activation Y = tank Y - 10 (minimum 5)
    add bx, 2
    cmp bx, 40
    jz initBound
    jmp activeLoop

initBound:
mov bx, 0
boundLoop:
    mov cx, points[bx]
    add cx, tankWidth
    mov bound[bx], cx    ; Right boundary = X + width
    add bx, 2
    mov cx, points[bx]
    add cx, tankHeight
    mov bound[bx], cx    ; Bottom boundary = Y + height
    add bx, 2
    cmp bx, 40
    jz initDone
    jmp boundLoop

initDone:
ret
initializeData endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Get player name via DOS input
getName proc
    mov dx, offset infoMSG
    mov ah, 9
    int 21h              ; Display game info

    mov dx, offset entername
    mov ah, 9
    int 21h              ; Display "Enter your name: "

    mov dx, offset buffer
    mov ah, 0ah
    int 21h              ; Read string input
ret
getName endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Set graphics mode 320x200, 256 colors
prepare proc
mov ah, 0
mov al, 13h
int 10h
ret
prepare endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Draw horizontal line (ground) at Y=180
drawMap proc
mov al, 100              ; Color value
mov cx, 0
mov dx, 180
mov ah, 0ch              ; Write pixel
outerLop:
inc cx
int 10h
cmp cx, mapWidth
jne outerLop
ret
drawmap endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Draw all tanks (rectangles with guns)
drawtanks proc
mov bx, 0
mov al, 75               ; Tank color

startdrawing:
cmp bx, 40               ; Processed all 10 tanks?
jz enTanks

mov cx, points[bx]       ; X coordinate
add bx, 2
mov dx, points[bx]       ; Y coordinate
add bx, 2
mov si, cx
add si, tankWidth        ; Right edge
mov di, dx
add di, tankHeight       ; Bottom edge

tankLop:
inc cx
int 10h                  ; Draw pixel
cmp cx, si
jne tankLop

mov cx, si
sub cx, tankWidth        ; Reset X to left edge
inc dx
cmp dx, di
jne tankLop              ; Next row

sub bx, 2
mov dx, points[bx]       ; Get Y again
sub bx, 2
mov cx, points[bx]       ; Get X again
add bx, 4                ; Move to next tank

add cx, 5                ; Gun X center
add dx, 10               ; Gun Y start
add di, gunHeight        ; Gun tip

gunlop:
inc dx
int 10h                  ; Draw gun pixels
cmp dx, di
jne gunlop

jmp startdrawing

enTanks:
ret
drawtanks endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Draw activation squares (click targets above each tank)
drawActivation proc
mov bx, 0
mov al, 150              ; Activation square color

activedraw:
cmp bx, 40
jz enActive

mov cx, active[bx]       ; X coordinate
add bx, 2
mov dx, active[bx]       ; Y coordinate
add bx, 2
mov si, cx
add si, activeWidth      ; Right edge
mov di, dx
add di, activeHeight     ; Bottom edge

activelop:
inc cx
int 10h
cmp cx, si
jne activelop

mov cx, si
sub cx, activeWidth
inc dx
cmp dx, di
jne activelop

jmp activedraw

enActive:
ret
drawActivation endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Erase tank, gun, and activation square
destroyTank proc
    push bx

    mov al, 12           ; Erase color
    mov ah, 0Ch
    mov cx, points[bx]
    mov dx, points[bx+2]
    mov si, cx
    add si, tankWidth
    mov di, dx
    add di, tankHeight

dTankOuter:
    mov cx, points[bx]
dTankInner:
    int 10h              ; Clear tank body
    inc cx
    cmp cx, si
    jne dTankInner
    inc dx
    cmp dx, di
    jne dTankOuter

    mov al, 88
    mov ah, 0Ch
    mov cx, points[bx]
    add cx, 5
    mov dx, points[bx+2]
    add dx, tankHeight
    mov di, dx
    add di, gunHeight
dGun:
    inc dx
    int 10h              ; Clear gun
    cmp dx, di
    jne dGun

    mov al, 14           ; Draw explosion effect
    mov ah, 0Ch
    mov cx, points[bx]
    sub cx, 2
    mov dx, points[bx+2]
    int 10h
    mov cx, points[bx]
    add cx, 12
    mov dx, points[bx+2]
    int 10h
    mov cx, points[bx]
    add cx, 5
    mov dx, points[bx+2]
    sub dx, 2
    int 10h
    mov cx, points[bx]
    sub cx, 1
    mov dx, points[bx+2]
    add dx, 11
    int 10h
    mov cx, points[bx]
    add cx, 11
    mov dx, points[bx+2]
    add dx, 11
    int 10h

    pop bx

    mov al, 250
    mov ah, 0Ch
    mov cx, active[bx]   ; Clear activation square
    mov dx, active[bx+2]
    mov si, cx
    add si, activeWidth
    mov di, dx
    add di, activeHeight

dActOuter:
    mov cx, active[bx]
dActInner:
    int 10h
    inc cx
    cmp cx, si
    jne dActInner
    inc dx
    cmp dx, di
    jne dActOuter

    ret
destroyTank endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


; Individual tank destruction handlers (each checks if tank exists)
diactivate1 proc
    cmp tank1, 0
    jz d1end
    mov tank1, 0
    inc counter         ; Increment destroyed tank counter
    mov bx, 0           ; Tank index 0 (first tank)
    call destroyTank
d1end:
    ret
diactivate1 endp

diactivate2 proc
    cmp tank2, 0
    jz d2end
    mov tank2, 0
    inc counter
    mov bx, 4
    call destroyTank
d2end:
    ret
diactivate2 endp

diactivate3 proc
    cmp tank3, 0
    jz d3end
    mov tank3, 0
    inc counter
    mov bx, 8
    call destroyTank
d3end:
    ret
diactivate3 endp

diactivate4 proc
    cmp tank4, 0
    jz d4end
    mov tank4, 0
    inc counter
    mov bx, 12
    call destroyTank
d4end:
    ret
diactivate4 endp

diactivate5 proc
    cmp tank5, 0
    jz d5end
    mov tank5, 0
    inc counter
    mov bx, 16
    call destroyTank
d5end:
    ret
diactivate5 endp

diactivate6 proc
    cmp tank6, 0
    jz d6end
    mov tank6, 0
    inc counter
    mov bx, 20
    call destroyTank
d6end:
    ret
diactivate6 endp

diactivate7 proc
    cmp tank7, 0
    jz d7end
    mov tank7, 0
    inc counter
    mov bx, 24
    call destroyTank
d7end:
    ret
diactivate7 endp

diactivate8 proc
    cmp tank8, 0
    jz d8end
    mov tank8, 0
    inc counter
    mov bx, 28
    call destroyTank
d8end:
    ret
diactivate8 endp

diactivate9 proc
    cmp tank9, 0
    jz d9end
    mov tank9, 0
    inc counter
    mov bx, 32
    call destroyTank
d9end:
    ret
diactivate9 endp

diactivate10 proc
    cmp tank10, 0
    jz d10end
    mov tank10, 0
    inc counter
    mov bx, 36
    call destroyTank
d10end:
    ret
diactivate10 endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main game loop - handles mouse input and collision detection
mouseListener proc
    mov ax, 1
    int 33h              ; Show mouse cursor

mainLoop:
    cmp counter, 10      ; All tanks destroyed?
    jz endMouse

    cmp shoots, maxBullets  ; Out of bullets?
    jge gameOver

    mov ax, 3
    int 33h              ; Get mouse status
    cmp bx, 1            ; Left button pressed?
    jne mainLoop

    push cx
    push dx

waitRelease:
    mov ax, 3
    int 33h
    cmp bx, 1
    je waitRelease       ; Wait for button release

    pop dx
    pop cx

    inc shoots           ; Increment bullet counter
    shr cx, 1            ; Mouse X coordinate (pixel to screen)
    call drawDot         ; Draw bullet impact

    ; Check hit on Tank 1
    mov bx, 0
    mov si, points[bx]
    cmp cx, si
    jb chk2
    mov di, bound[bx]
    cmp cx, di
    ja chk2
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk2
    mov di, bound[bx]
    cmp dx, di
    ja chk2
    call diactivate1
    jmp mainLoop

chk2:
    mov bx, 4
    mov si, points[bx]
    cmp cx, si
    jb chk3
    mov di, bound[bx]
    cmp cx, di
    ja chk3
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk3
    mov di, bound[bx]
    cmp dx, di
    ja chk3
    call diactivate2
    jmp mainLoop

chk3:
    mov bx, 8
    mov si, points[bx]
    cmp cx, si
    jb chk4
    mov di, bound[bx]
    cmp cx, di
    ja chk4
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk4
    mov di, bound[bx]
    cmp dx, di
    ja chk4
    call diactivate3
    jmp mainLoop

chk4:
    mov bx, 12
    mov si, points[bx]
    cmp cx, si
    jb chk5
    mov di, bound[bx]
    cmp cx, di
    ja chk5
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk5
    mov di, bound[bx]
    cmp dx, di
    ja chk5
    call diactivate4
    jmp mainLoop

chk5:
    mov bx, 16
    mov si, points[bx]
    cmp cx, si
    jb chk6
    mov di, bound[bx]
    cmp cx, di
    ja chk6
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk6
    mov di, bound[bx]
    cmp dx, di
    ja chk6
    call diactivate5
    jmp mainLoop

chk6:
    mov bx, 20
    mov si, points[bx]
    cmp cx, si
    jb chk7
    mov di, bound[bx]
    cmp cx, di
    ja chk7
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk7
    mov di, bound[bx]
    cmp dx, di
    ja chk7
    call diactivate6
    jmp mainLoop

chk7:
    mov bx, 24
    mov si, points[bx]
    cmp cx, si
    jb chk8
    mov di, bound[bx]
    cmp cx, di
    ja chk8
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk8
    mov di, bound[bx]
    cmp dx, di
    ja chk8
    call diactivate7
    jmp mainLoop

chk8:
    mov bx, 28
    mov si, points[bx]
    cmp cx, si
    jb chk9
    mov di, bound[bx]
    cmp cx, di
    ja chk9
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk9
    mov di, bound[bx]
    cmp dx, di
    ja chk9
    call diactivate8
    jmp mainLoop

chk9:
    mov bx, 32
    mov si, points[bx]
    cmp cx, si
    jb chk10
    mov di, bound[bx]
    cmp cx, di
    ja chk10
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb chk10
    mov di, bound[bx]
    cmp dx, di
    ja chk10
    call diactivate9
    jmp mainLoop

chk10:
    mov bx, 36
    mov si, points[bx]
    cmp cx, si
    jb mainLoop
    mov di, bound[bx]
    cmp cx, di
    ja mainLoop
    add bx, 2
    mov si, points[bx]
    cmp dx, si
    jb mainLoop
    mov di, bound[bx]
    cmp dx, di
    ja mainLoop
    call diactivate10
    jmp mainLoop

endMouse:
    ret

gameOver:
    mov ah, 0
    mov al, 03h
    int 10h              ; Back to text mode

    mov dx, offset gameOverMSG
    mov ah, 9
    int 21h

    xor bx, bx
    mov bl, buffer[1]
    mov buffer[bx+2], '$'
    mov dx, offset buffer+2
    mov ah, 9
    int 21h

    mov dx, offset gameOverMSG2
    mov ah, 9
    int 21h

    mov ax, counter
    call print_num        ; Print destroyed tank count

    mov dx, offset gameOverMSG3
    mov ah, 9
    int 21h

    mov dx, offset playAgainMSG
    mov ah, 9
    int 21h

readKey:
    mov ah, 0
    int 16h               ; Read keyboard
    cmp al, 'Y'
    je doRestart
    cmp al, 'y'
    je doRestart
    cmp al, 'N'
    je doExit
    cmp al, 'n'
    je doExit
    jmp readKey

doExit:
    ret

doRestart:
    ; Reset game variables
    mov counter, 0
    mov shoots, 0
    mov tank1,  1
    mov tank2,  1
    mov tank3,  1
    mov tank4,  1
    mov tank5,  1
    mov tank6,  1
    mov tank7,  1
    mov tank8,  1
    mov tank9,  1
    mov tank10, 1

    call initializeData
    call prepare
    call drawmap
    call drawTanks
    call drawActivation
    call mouseListener

    cmp counter, 10
    jz restartWin
    jmp gameOver

restartWin:
    call congrats
    ret

mouseListener endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Draw bullet impact (3x3 cross pattern)
drawDot proc
    pusha
    mov si, cx
    mov di, dx
    dec si
    dec di
    mov al, 12            ; Red color
    mov ah, 0Ch

    ; Top row
    mov cx, si
    mov dx, di
    int 10h
    inc cx
    int 10h
    inc cx
    int 10h

    ; Middle row
    mov cx, si
    inc dx
    int 10h
    inc cx
    int 10h
    inc cx
    int 10h

    ; Bottom row
    mov cx, si
    inc dx
    int 10h
    inc cx
    int 10h
    inc cx
    int 10h

    popa
    ret
drawDot endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Victory screen - display congratulatory message and score
congrats proc
    mov ah, 0
    mov al, 03h
    int 10h              ; Text mode

    mov dx, offset congratsMSG
    mov ah, 9
    int 21h

    xor bx, bx
    mov bl, buffer[1]
    mov buffer[bx+2], '$'
    mov dx, offset buffer+2
    int 21h              ; Display player name

    mov dx, offset scoreMSG
    mov ah, 9
    int 21h

    mov ax, shoots
    call print_num       ; Display bullets used

    mov dx, offset scoreMSGHelp
    mov ah, 9
    int 21h

    mov ah, 0
    int 16h              ; Wait for key press
    ret
congrats endp
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


; == DATA ============================================================
points  dw 20 dup(0)    ; Tank positions (X,Y pairs)
bound   dw 20 dup(0)    ; Tank boundaries (right,bottom)
active  dw 20 dup(0)    ; Activation squares (X,Y pairs)

counter dw 0            ; Number of destroyed tanks
shoots  dw 0            ; Number of bullets fired

scoreMSG      db 13, 10, " You shot $"
scoreMSGHelp  db " bullet(s) to destroy all tanks!", 13, 10, "$"
congratsMSG   db 13, 10, " CONGRATULATIONS $"

infoMSG db 13, 10
              db " ================================", 13, 10
              db "  TANK SHOOTER", 13, 10
              db " ================================", 13, 10
              db "  Bullet Limit : 11", 13, 10
              db "  Target       : 10 Tanks", 13, 10
              db " ================================", 13, 10
              db "$"
entername     db "  Enter your name: $"
buffer        db nameLength, ?, nameLength dup(' ')  ; DOS input buffer

gameOverMSG   db 13, 10, " GAME OVER! $"
gameOverMSG2  db "!", 13, 10, " You destroyed $"
gameOverMSG3  db "/10 tanks.", 13, 10, "$"
playAgainMSG  db " Play again? (Y/N): $"

tank1  db 1    ; Tank existence flags (1=alive, 0=destroyed)
tank2  db 1
tank3  db 1
tank4  db 1
tank5  db 1
tank6  db 1
tank7  db 1
tank8  db 1
tank9  db 1
tank10 db 1

; Constants
mapWidth    equ 315     ; Screen width boundary
mapHeight   equ 200     ; Screen height
tankWidth   equ 10      ; Tank width in pixels
tankHeight  equ 10      ; Tank height in pixels
gunHeight   equ 5       ; Gun barrel length
activeWidth equ 3       ; Activation square width
activeHeight equ 3      ; Activation square height
nameLength  equ 15      ; Maximum name length
tankXRandom equ 28      ; Random X spacing between tanks
tankYRandom equ 8       ; Random Y spacing between tanks
maxBullets  equ 11      ; Maximum allowed bullets 


define_print_num
define_print_num_uns