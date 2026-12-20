; ===========================================================
; MASTERMIND - 8086 Assembly (TASM / DOSBox) -- soft colors + frame (+ Misplaced, no Enter, hint text, colored exit)
; ===========================================================
.model small
.stack 100h
jumps

.data
    MAXLEN    equ 9
    BG        equ 67h
    CYAN      equ 6Bh
    YEL       equ 6Eh
    WHT       equ 6Fh
    GRN       equ 6Ah
    RED       equ 6Ch
    DIM       equ 63h
    FRM       equ 6Eh
    codeLen   dw 4
    secret    db MAXLEN dup(0)
    guess     db MAXLEN dup(0)
    correct   db 0
    misplaced db 0
    tries     db 0
    maxTries  db 8
    backMenu  db 0       ; 1 = user pressed ESC to return to the main menu
    hints     db 0
    hinted    db MAXLEN dup(0)
    lastok    db MAXLEN dup(0)
    usedS     db MAXLEN dup(0)
    usedG     db MAXLEN dup(0)

    bTop      db 0C9h,40 dup(0CDh),0BBh,'$'
    bBot      db 0C8h,40 dup(0CDh),0BCh,'$'
    bDeco     db 0BAh,'       ',4,'  ',3,'  ',6,'  ',5,'  ',4,'  ',5,'  ',6,'  ',3,'  ',4,'        ',0BAh,'$'
    bTitle    db 0BAh,'          M A S T E R M I N D           ',0BAh,'$'
    bSub      db 0BAh,'        C O D E   B R E A K E R         ',0BAh,'$'
    bBlank    db 0BAh,'                                        ',0BAh,'$'
    tTitle    db 'M A S T E R M I N D','$'
    hdrTxt    db 4,' M A S T E R M I N D ',4,'$'
    hdrLine   db 78 dup(0CDh),'$'
    sepLine   db '    ',40 dup(0C4h),'$'
    mOpt1     db '  Play vs Computer','$'
    mOpt2     db '  Two Players','$'
    mOpt3     db '  Exit','$'
    mK1       db '[1]','$'
    mK2       db '[2]','$'
    mK3       db '[3]','$'
    mChoose   db 'Choose > ','$'
    mFoot     db 'Crack the secret code','$'
    msgTries  db 'Number Of Tries [1:9]: ','$'
    msgLen    db 'Code Length [1:9] : ','$'
    msgPress  db 'Press any key for each digit of the code: ','$'
    msgEnter  db 'Player 1: enter the secret code.','$'
    msgEnt2   db 'Digits 0-9, Backspace edits, Enter confirms: ','$'
    msgP2     db 4,' Guess the code! Digits 0-9, Backspace edits.','$'
    msgTry    db 'Try ','$'
    msgHTry   db 'Try ','$'
    msgSp3    db '   ','$'
    msgOf     db '  Press H for a hint  > ','$'
    msgOf2    db '  > ','$'
    msgHint1  db 'HINT: digit #','$'
    msgHint2  db ' is ','$'
    msgNoHint db 'No More Hints!','$'
    msgBad    db 'Digits 1 to 9 only.','$'
    msgCor    db 'Correct: ','$'
    msgMis    db 'Misplaced: ','$'
    msgWin    db 4,' ',4,' ',4,'   YOU WIN!   ',4,' ',4,' ',4,'$'
    msgLose   db 6,' ',6,' ',6,'   GAME OVER   ',6,' ',6,' ',6,'$'
    msgSecret db 'The secret code was: ','$'
    msgAgain  db 'Play Again ? (Y/N) > ','$'
    msgBye    db 'GoodBye!','$'
    msgEsc    db 'Press ESC to return to the main menu','$'
    msgBlank  db 72 dup(' '),'$'
    hist      db 81 dup(0)
    histC     db 9 dup(0)
    histM     db 9 dup(0)
    palTbl    db 06h,40,31,24, 07h,60,56,50, 0Bh,36,54,50, 0Eh,62,52,26
              db 0Fh,63,62,58, 0Ah,34,52,30, 0Ch,62,34,30, 03h,46,40,32, 0FFh

.code

main proc
    mov ax, @data
    mov ds, ax
    mov ax, 3
    int 10h
    call InitPalette

menu_loop:
    call ShowMenu
    cmp al, '1'
    je mode1
    cmp al, '2'
    je mode2
    cmp al, '3'
    je quit
    jmp menu_loop

mode1:
    mov backMenu, 0
    call ShowHeader
    call ReadLength
    cmp backMenu, 1
    je menu_loop
    call ReadTries
    cmp backMenu, 1
    je menu_loop
    call GenerateSecret
    cmp backMenu, 1
    je menu_loop
    jmp play

mode2:
    mov backMenu, 0
    call ShowHeader
    call ReadLength
    cmp backMenu, 1
    je menu_loop
    call ReadTries
    cmp backMenu, 1
    je menu_loop
    call EnterSecret
    cmp backMenu, 1
    je menu_loop

play:
    mov tries, 0
    call ResetHints
game:
    call GameScreen
    call ReadGuess
    cmp backMenu, 1
    je menu_loop
    inc tries
    call CountCorrect
    call CountMisplaced
    call UpdateLastOk
    call StoreHist
    call CheckEnd
    cmp al, 1
    je do_win
    cmp al, 2
    je do_lose
    jmp game

do_win:
    call GameScreen
    mov dh, 17
    mov dl, 4
    call SetCursor
    lea dx, msgWin
    mov bl, GRN
    call PrintC
    mov dh, 20
    jmp again

do_lose:
    call GameScreen
    mov dh, 17
    mov dl, 4
    call SetCursor
    lea dx, msgLose
    mov bl, RED
    call PrintC
    mov dh, 18
    mov dl, 4
    call SetCursor
    lea dx, msgSecret
    mov bl, CYAN
    call PrintC
    call PrintSecret
    mov dh, 20

again:
    mov dl, 4
    call SetCursor
    lea dx, msgAgain
    mov bl, CYAN
    call PrintC
    mov ah, 7
    int 21h
    cmp al, 27
    je restart
    cmp al, 'y'
    je restart
    cmp al, 'Y'
    je restart
    jmp quit
restart:
    jmp menu_loop

quit:
    call ClearScreen
    call DrawFrame
    mov dh, 11
    mov dl, 30
    call SetCursor
    lea dx, msgBye
    mov bl, YEL
    call PrintC
    ; Hide the blinking text cursor before exiting.
    mov ah, 01h
    mov ch, 20h
    mov cl, 00h
    int 10h
    mov ax, 4C00h
    int 21h
main endp

SetCursor proc
    mov ah, 2
    mov bh, 0
    int 10h
    ret
SetCursor endp

; Write AL x CX times, color BL, at row DH col DL (cursor not advanced)
PutAt proc
    push ax
    call SetCursor
    pop ax
    mov ah, 9
    mov bh, 0
    int 10h
    ret
PutAt endp

; Write char DL with color BL at the cursor and advance
PutC proc
    push ax
    push bx
    push cx
    mov al, dl
    mov ah, 9
    mov bh, 0
    mov cx, 1
    int 10h
    mov ah, 2
    int 21h
    pop cx
    pop bx
    pop ax
    ret
PutC endp

; Print $-terminated string at DX with color BL
PrintC proc
    push ax
    push bx
    push cx
    push dx
    push si
    mov si, dx
pc_loop:
    mov al, [si]
    cmp al, '$'
    je pc_done
    mov dl, al
    call PutC
    inc si
    jmp pc_loop
pc_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
PrintC endp

; Softer palette: lighter tan background, calm colors
InitPalette proc
    push ax
    push bx
    push cx
    push dx
    push si
    lea si, palTbl
ip_loop:
    mov al, [si]
    cmp al, 0FFh
    je ip_done
    mov bl, al
    mov bh, al
    mov ax, 1000h
    int 10h
    mov bl, [si]
    xor bh, bh
    mov dh, [si+1]
    mov ch, [si+2]
    mov cl, [si+3]
    mov ax, 1010h
    int 10h
    add si, 4
    jmp ip_loop
ip_done:
    mov ax, 1001h
    mov bh, 6
    int 10h
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
InitPalette endp

ClearScreen proc
    push ax
    push bx
    push cx
    push dx
    mov ax, 0600h
    mov bh, BG
    xor cx, cx
    mov dx, 184Fh
    int 10h
    mov dh, 0
    mov dl, 0
    call SetCursor
    pop dx
    pop cx
    pop bx
    pop ax
    ret
ClearScreen endp

; Double-line frame around the whole screen
DrawFrame proc
    push ax
    push bx
    push cx
    push dx
    mov bl, FRM
    mov cx, 1
    mov dh, 0
    mov dl, 0
    mov al, 0C9h
    call PutAt
    mov dl, 1
    mov al, 0CDh
    mov cx, 78
    call PutAt
    mov dl, 79
    mov al, 0BBh
    mov cx, 1
    call PutAt
    mov dh, 24
    mov dl, 0
    mov al, 0C8h
    call PutAt
    mov dl, 1
    mov al, 0CDh
    mov cx, 78
    call PutAt
    mov dl, 79
    mov al, 0BCh
    mov cx, 1
    call PutAt
    mov dh, 1
df_loop:
    mov cx, 1
    mov dl, 0
    mov al, 0BAh
    call PutAt
    mov dl, 79
    mov al, 0BAh
    call PutAt
    inc dh
    cmp dh, 24
    jb df_loop
    pop dx
    pop cx
    pop bx
    pop ax
    ret
DrawFrame endp

; Erase row DH (cols 4..75), cursor to col 4
ClearLine proc
    push ax
    push bx
    push dx
    mov dl, 4
    call SetCursor
    lea dx, msgBlank
    mov bl, BG
    call PrintC
    pop dx
    mov dl, 4
    call SetCursor
    pop bx
    pop ax
    ret
ClearLine endp

ShowHeader proc
    call ClearScreen
    call DrawFrame
    mov dh, 1
    mov dl, 28
    call SetCursor
    lea dx, hdrTxt
    mov bl, YEL
    call PrintC
    mov dh, 2
    mov dl, 1
    call SetCursor
    lea dx, hdrLine
    mov bl, CYAN
    call PrintC
    mov dh, 22
    mov dl, 22
    call SetCursor
    lea dx, msgEsc
    mov bl, DIM
    call PrintC
    ret
ShowHeader endp

GameScreen proc
    call ShowHeader
    mov dh, 4
    mov dl, 4
    call SetCursor
    lea dx, msgP2
    mov bl, GRN
    call PrintC
    call DrawHistory
    ret
GameScreen endp

DrawHistory proc
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    xor di, di
dh_row:
    mov al, tries
    xor ah, ah
    cmp di, ax
    jae dh_done
    mov ax, di
    add al, 7
    mov dh, al
    mov dl, 6
    call SetCursor
    lea dx, msgHTry
    mov bl, CYAN
    call PrintC
    mov ax, di
    add al, '1'
    mov dl, al
    mov bl, YEL
    call PutC
    lea dx, msgSp3
    mov bl, BG
    call PrintC
    mov ax, di
    mov cl, 9
    mul cl
    mov si, ax
    mov cx, codeLen
dh_dig:
    mov al, hist[si]
    add al, '0'
    mov dl, al
    mov bl, WHT
    call PutC
    mov dl, ' '
    call PutC
    inc si
    loop dh_dig
    mov ax, di
    add al, 7
    mov dh, al
    mov dl, 36
    call SetCursor
    lea dx, msgCor
    mov bl, GRN
    call PrintC
    mov al, histC[di]
    add al, '0'
    mov dl, al
    mov bl, YEL
    call PutC
    mov ax, di
    add al, 7
    mov dh, al
    mov dl, 48
    call SetCursor
    lea dx, msgMis
    mov bl, RED
    call PrintC
    mov al, histM[di]
    add al, '0'
    mov dl, al
    mov bl, YEL
    call PutC
    inc di
    jmp dh_row
dh_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
DrawHistory endp

StoreHist proc
    push ax
    push bx
    push cx
    push si
    push di
    xor bh, bh
    mov bl, tries
    dec bl
    mov al, correct
    mov histC[bx], al
    mov al, misplaced
    mov histM[bx], al
    mov ax, bx
    mov cl, 9
    mul cl
    mov di, ax
    xor si, si
sh_l:
    mov al, guess[si]
    mov bx, di
    add bx, si
    mov hist[bx], al
    inc si
    cmp si, codeLen
    jb sh_l
    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret
StoreHist endp

ShowMenu proc
    call ClearScreen
    call DrawFrame
    mov dh, 2
    mov dl, 19
    call SetCursor
    lea dx, bTop
    mov bl, CYAN
    call PrintC
    mov dh, 3
    mov dl, 19
    call SetCursor
    lea dx, bDeco
    mov bl, CYAN
    call PrintC
    mov dh, 4
    mov dl, 19
    call SetCursor
    lea dx, bTitle
    mov bl, CYAN
    call PrintC
    mov dh, 4
    mov dl, 30
    call SetCursor
    lea dx, tTitle
    mov bl, YEL
    call PrintC
    mov dh, 5
    mov dl, 19
    call SetCursor
    lea dx, bSub
    mov bl, CYAN
    call PrintC
    mov dh, 6
    mov dl, 19
    call SetCursor
    lea dx, bDeco
    mov bl, CYAN
    call PrintC
    mov dh, 7
    mov dl, 19
    call SetCursor
    lea dx, bBot
    mov bl, CYAN
    call PrintC

    mov dh, 10
    mov dl, 29
    call SetCursor
    lea dx, mK1
    mov bl, YEL
    call PrintC
    lea dx, mOpt1
    mov bl, WHT
    call PrintC
    mov dh, 12
    mov dl, 29
    call SetCursor
    lea dx, mK2
    mov bl, YEL
    call PrintC
    lea dx, mOpt2
    mov bl, WHT
    call PrintC
    mov dh, 14
    mov dl, 29
    call SetCursor
    lea dx, mK3
    mov bl, YEL
    call PrintC
    lea dx, mOpt3
    mov bl, WHT
    call PrintC
    mov dh, 17
    mov dl, 29
    call SetCursor
    lea dx, mChoose
    mov bl, CYAN
    call PrintC
    mov dh, 21
    mov dl, 29
    call SetCursor
    lea dx, mFoot
    mov bl, DIM
    call PrintC
    mov dh, 17
    mov dl, 38
    call SetCursor
    mov ah, 7
    int 21h
    push ax
    mov dl, al
    mov bl, WHT
    call PutC
    pop ax
    ret
ShowMenu endp

ReadLength proc
rl_again:
    mov dh, 5
    mov dl, 4
    call SetCursor
    lea dx, msgLen
    mov bl, CYAN
    call PrintC
    mov ah, 7
    int 21h
    cmp al, 27
    je rl_escape
    cmp al, '1'
    jb rl_bad
    cmp al, '9'
    ja rl_bad
    mov dl, al
    mov bl, WHT
    call PutC
    sub al, '0'
    xor ah, ah
    mov codeLen, ax
    mov dh, 6
    call ClearLine
    ret
rl_bad:
    mov dh, 6
    call ClearLine
    lea dx, msgBad
    mov bl, RED
    call PrintC
    jmp rl_again
rl_escape:
    mov backMenu, 1
    ret
ReadLength endp

ReadTries proc
rt_again:
    mov dh, 8
    mov dl, 4
    call SetCursor
    lea dx, msgTries
    mov bl, CYAN
    call PrintC
    mov ah, 7
    int 21h
    cmp al, 27
    je rt_escape
    cmp al, '1'
    jb rt_bad
    cmp al, '9'
    ja rt_bad
    mov dl, al
    mov bl, WHT
    call PutC
    sub al, '0'
    mov maxTries, al
    mov dh, 9
    call ClearLine
    ret
rt_bad:
    mov dh, 9
    call ClearLine
    lea dx, msgBad
    mov bl, RED
    call PrintC
    jmp rt_again
rt_escape:
    mov backMenu, 1
    ret
ReadTries endp

; Mode 1: counter cycles 0..9 until a key is pressed, for each position
GenerateSecret proc
    push bx
    push dx
    push si
    mov dh, 11
    mov dl, 4
    call SetCursor
    lea dx, msgPress
    mov bl, CYAN
    call PrintC
    xor si, si
    xor bl, bl
gs_next:
gs_spin:
    inc bl
    cmp bl, 10
    jne gs_nowrap
    mov bl, 0
gs_nowrap:
    mov ah, 1
    int 16h
    jz gs_spin
    mov ah, 0
    int 16h
    cmp al, 27
    je gs_escape
    mov secret[si], bl
    push bx
    mov dl, '*'
    mov bl, YEL
    call PutC
    pop bx
    inc si
    cmp si, codeLen
    jb gs_next
    jmp gs_done
gs_escape:
    mov backMenu, 1
gs_done:
    pop si
    pop dx
    pop bx
    ret
GenerateSecret endp

; Mode 2: secret digits, Backspace edits, Enter confirms
EnterSecret proc
    push ax
    push bx
    push dx
    push si
    mov dh, 11
    mov dl, 4
    call SetCursor
    lea dx, msgEnter
    mov bl, CYAN
    call PrintC
    mov dh, 12
    mov dl, 4
    call SetCursor
    lea dx, msgEnt2
    mov bl, CYAN
    call PrintC
    xor si, si
es_loop:
    mov ah, 7
    int 21h
    cmp al, 27
    je es_escape
    cmp al, 13
    je es_enter
    cmp al, 8
    je es_back
    cmp al, '0'
    jb es_loop
    cmp al, '9'
    ja es_loop
    cmp si, codeLen
    jae es_loop
    sub al, '0'
    mov secret[si], al
    mov dl, '*'
    mov bl, YEL
    call PutC
    inc si
    jmp es_loop
es_back:
    cmp si, 0
    je es_loop
    dec si
    mov dl, 8
    mov ah, 2
    int 21h
    mov dl, ' '
    int 21h
    mov dl, 8
    int 21h
    jmp es_loop
es_enter:
    cmp si, codeLen
    jne es_loop
    pop si
    pop dx
    pop bx
    pop ax
    ret
es_escape:
    mov backMenu, 1
    pop si
    pop dx
    pop bx
    pop ax
    ret
EnterSecret endp

; Editable guess on row 17. H asks for a hint (shown on row 19).
ReadGuess proc
    push ax
    push bx
    push dx
    push si
rg_start:
    mov dh, 17
    call ClearLine
    lea dx, msgTry
    mov bl, CYAN
    call PrintC
    mov dl, tries
    add dl, '1'
    mov bl, YEL
    call PutC
    mov dl, '/'
    mov bl, CYAN
    call PutC
    mov dl, maxTries
    add dl, '0'
    mov bl, YEL
    call PutC
    cmp codeLen, 4
    ja rg_hintmsg
    lea dx, msgOf2              ; code of 4 digits or less: no hint text
    jmp rg_pmsg
rg_hintmsg:
    lea dx, msgOf
rg_pmsg:
    mov bl, CYAN
    call PrintC
    xor si, si
rg_loop:
    mov ah, 7
    int 21h
    cmp al, 27
    je rg_escape
    cmp al, 'h'
    je rg_hint
    cmp al, 'H'
    je rg_hint
    cmp al, 13
    je rg_enter
    cmp al, 8
    je rg_back
    cmp al, '0'
    jb rg_loop
    cmp al, '9'
    ja rg_loop
    cmp si, codeLen
    jae rg_loop
    sub al, '0'
    mov guess[si], al
    add al, '0'
    mov dl, al
    mov bl, WHT
    call PutC
    inc si
    cmp si, codeLen
    jb rg_loop
    jmp rg_enter
rg_back:
    cmp si, 0
    je rg_loop
    dec si
    mov dl, 8
    mov ah, 2
    int 21h
    mov dl, ' '
    int 21h
    mov dl, 8
    int 21h
    jmp rg_loop
rg_enter:
    cmp si, codeLen
    jne rg_loop
    pop si
    pop dx
    pop bx
    pop ax
    ret
rg_hint:
    cmp codeLen, 4
    jbe rg_loop                 ; no hints for short codes: ignore H
    call GiveHint
    jmp rg_start
rg_escape:
    mov backMenu, 1
    pop si
    pop dx
    pop bx
    pop ax
    ret
ReadGuess endp

CountCorrect proc
    push ax
    push si
    mov correct, 0
    xor si, si
cc_loop:
    mov usedS[si], 0
    mov usedG[si], 0
    mov al, guess[si]
    cmp al, secret[si]
    jne cc_next
    inc correct
    mov usedS[si], 1
    mov usedG[si], 1
cc_next:
    inc si
    cmp si, codeLen
    jb cc_loop
    pop si
    pop ax
    ret
CountCorrect endp

CountMisplaced proc
    push ax
    push si
    push di
    mov misplaced, 0
    xor si, si
cm_outer:
    cmp usedG[si], 1
    je cm_next_g
    mov al, guess[si]
    xor di, di
cm_inner:
    cmp usedS[di], 1
    je cm_next_s
    cmp al, secret[di]
    jne cm_next_s
    inc misplaced
    mov usedS[di], 1
    jmp cm_next_g
cm_next_s:
    inc di
    cmp di, codeLen
    jb cm_inner
cm_next_g:
    inc si
    cmp si, codeLen
    jb cm_outer
    pop di
    pop si
    pop ax
    ret
CountMisplaced endp

CheckEnd proc
    mov al, correct
    xor ah, ah
    cmp ax, codeLen
    je ce_win
    mov al, maxTries
    cmp tries, al
    jae ce_lose
    mov al, 0
    ret
ce_win:
    mov al, 1
    ret
ce_lose:
    mov al, 2
    ret
CheckEnd endp

PrintSecret proc
    push ax
    push bx
    push dx
    push si
    xor si, si
ps_loop:
    mov dl, secret[si]
    add dl, '0'
    mov bl, YEL
    call PutC
    mov dl, ' '
    call PutC
    inc si
    cmp si, codeLen
    jb ps_loop
    pop si
    pop dx
    pop bx
    pop ax
    ret
PrintSecret endp

ResetHints proc
    push si
    mov hints, 0
    xor si, si
rh_loop:
    mov hinted[si], 0
    mov lastok[si], 0
    inc si
    cmp si, codeLen
    jb rh_loop
    pop si
    ret
ResetHints endp

UpdateLastOk proc
    push ax
    push si
    xor si, si
ul_loop:
    mov lastok[si], 0
    mov al, guess[si]
    cmp al, secret[si]
    jne ul_next
    mov lastok[si], 1
ul_next:
    inc si
    cmp si, codeLen
    jb ul_loop
    pop si
    pop ax
    ret
UpdateLastOk endp

GiveHint proc
    push ax
    push bx
    push dx
    push si
    mov dh, 19
    call ClearLine
    cmp hints, 2
    jae gh_none
    xor si, si
gh_find:
    cmp si, codeLen
    jae gh_none
    cmp lastok[si], 1
    je gh_next
    cmp hinted[si], 1
    je gh_next
    jmp gh_show
gh_next:
    inc si
    jmp gh_find
gh_none:
    lea dx, msgNoHint
    mov bl, RED
    call PrintC
    jmp gh_end
gh_show:
    mov hinted[si], 1
    lea dx, msgHint1
    mov bl, YEL
    call PrintC
    mov ax, si
    add al, '1'
    mov dl, al
    mov bl, WHT
    call PutC
    lea dx, msgHint2
    mov bl, YEL
    call PrintC
    mov dl, secret[si]
    add dl, '0'
    mov bl, WHT
    call PutC
    inc hints
gh_end:
    pop si
    pop dx
    pop bx
    pop ax
    ret
GiveHint endp

end main
