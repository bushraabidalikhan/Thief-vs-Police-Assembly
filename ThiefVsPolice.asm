; THIEF vs POLICE - 2 Player Tag Game (MASM + Irvine32)   P1: WASD   P2: Arrows   ESC: exit
INCLUDE Irvine32.inc
GetAsyncKeyState PROTO, vKey:DWORD      ; if an "already defined" error appears, delete this line
W = 30
H = 12
OX = 2
OY = 3
GAME_MS = 120000
PrintAt MACRO x, y, txt, clr            ; set cursor, set color, print string
    mov dl, x
    mov dh, y
    call Gotoxy
    mov eax, clr
    call SetTextColor
    mov edx, OFFSET txt
    call WriteString
ENDM
.data
gameMap BYTE 30 dup("#"),0              ; map: each row is 30 chars + 0 (# = wall, $ = loot)
 BYTE "#    #    ","      #   ","   #     #",0
 BYTE "#  ##   $ ","  ###     ","     ##  #",0
 BYTE "#         ","       #  ","  ##     #",0
 BYTE "#  ###    ","    $     ","     ### #",0
 BYTE "#      #  ","  ##      ","   #     #",0
 BYTE "#  ##     ","      ##  ","  $      #",0
 BYTE "#      ## ","   #      ","  ###    #",0
 BYTE "# $       ","  ###  #  ","         #",0
 BYTE "#    ###  ","          ","   #  $  #",0
 BYTE "#         ","    #     ","      #  #",0
 BYTE 30 dup("#"),0
pX DWORD 1,28                           ; [0] = Player 1, [1] = Player 2
pY DWORD 1,10
role DWORD 1,0                          ; 1 = Police, 0 = Thief
score DWORD 0,0
lastMv DWORD 0,0                        ; time of last move (ms)
dxT SDWORD 0,-1,0,1                     ; up, left, down, right
dyT SDWORD -1,0,1,0
keyT DWORD 57h,41h,53h,44h, 26h,25h,28h,27h   ; W A S D | Up Left Down Right
nowMs DWORD 0
startMs DWORD 0
cur DWORD 0
dirty DWORD 1                           ; 1 = screen needs to be redrawn
tInfo BYTE "P1 BLUE: WASD  P2 RED: Arrows | P=Police T=Thief | Catch +25 roles swap | $ +5 | Press any key",0
tP1 BYTE " P1 BLUE: ",0
tP2 BYTE " P2 RED: ",0
tTime BYTE " Time: ",0
tSp BYTE "   ",0
tCatch BYTE "  THIEF CAUGHT!  ROLES SWAPPED!  ",0
tW1 BYTE "  GAME OVER - P1 BLUE WINS!",0
tW2 BYTE "  GAME OVER - P2 RED WINS!",0
tDraw BYTE "  GAME OVER - DRAW!",0
.code
DrawMap PROC USES eax edx esi           ; print the whole map row by row
    mov eax, lightCyan + (black SHL 4)
    call SetTextColor
    mov esi, OFFSET gameMap
    mov dh, OY
DM1: mov dl, OX
    call Gotoxy
    push edx
    mov edx, esi
    call WriteString
    pop edx
    add esi, W+1
    inc dh
    cmp dh, OY+H
    jb DM1
    ret
DrawMap ENDP
DrawPlayer PROC USES eax edx esi        ; esi = player index
    mov dl, BYTE PTR pX[esi*4]
    add dl, OX
    mov dh, BYTE PTR pY[esi*4]
    add dh, OY
    call Gotoxy
    mov eax, white + (blue SHL 4)       ; P1 blue
    cmp esi, 0
    je DP1
    mov eax, white + (red SHL 4)        ; P2 red
DP1: call SetTextColor
    mov al, 'T'
    cmp role[esi*4], 1
    jne DP2
    mov al, 'P'
DP2: call WriteChar
    ret
DrawPlayer ENDP
HandleP PROC USES eax ebx ecx edx esi edi   ; cur = which player to handle
    mov esi, cur
    mov ebx, 70                         ; thief speed (ms per step)
    cmp role[esi*4], 1
    jne HP1
    mov ebx, 85                         ; police is a bit slower
HP1: mov eax, nowMs
    sub eax, lastMv[esi*4]
    cmp eax, ebx
    jb HP9
    mov edi, 0                          ; check the 4 directions
HP2: mov eax, esi
    shl eax, 2
    add eax, edi
    INVOKE GetAsyncKeyState, keyT[eax*4]
    test ax, 8000h                      ; is the key pressed?
    jnz HP3
    inc edi
    cmp edi, 4
    jb HP2
    jmp HP9
HP3: mov ecx, pX[esi*4]
    add ecx, dxT[edi*4]                 ; ecx = new x
    mov ebx, pY[esi*4]
    add ebx, dyT[edi*4]                 ; ebx = new y
    imul eax, ebx, W+1
    add eax, ecx                        ; index = y*(W+1) + x
    cmp gameMap[eax], '#'
    je HP9
    mov pX[esi*4], ecx
    mov pY[esi*4], ebx
    mov ecx, nowMs
    mov lastMv[esi*4], ecx
    mov dirty, 1
    cmp gameMap[eax], '$'
    jne HP9
    cmp role[esi*4], 0                  ; only the thief picks up loot
    jne HP9
    mov gameMap[eax], ' '
    add score[esi*4], 5
    mov ebx, (H-1)*(W+1)+(W-1)          ; loot reappears on the opposite side
    sub ebx, eax
    cmp gameMap[ebx], ' '
    jne HP9
    mov gameMap[ebx], '$'
HP9: ret
HandleP ENDP
CheckCatch PROC USES eax ebx esi        ; distance <= 1 means caught
    mov eax, pX
    sub eax, pX+4
    jns CC1
    neg eax
CC1: mov ebx, pY
    sub ebx, pY+4
    jns CC2
    neg ebx
CC2: add eax, ebx
    cmp eax, 1
    ja CC9
    mov esi, 1                          ; esi = police (the catcher)
    cmp role, 1
    jne CC3
    mov esi, 0
CC3: add score[esi*4], 25
    PrintAt 2, OY+H, tCatch, yellow + (black SHL 4)
    mov eax, 1200
    call Delay
    xor role, 1                         ; ROLES SWAP
    xor role+4, 1
    mov pX, 1                           ; both players go back to their corners
    mov pY, 1
    mov pX+4, 28
    mov pY+4, 10
    mov dirty, 1
CC9: ret
CheckCatch ENDP
ShowScore PROC USES eax ecx edx         ; scoreboard + time on top
    PrintAt 2, 0, tP1, white + (blue SHL 4)
    mov eax, score
    call WriteDec
    PrintAt 18, 0, tP2, white + (red SHL 4)
    mov eax, score+4
    call WriteDec
    PrintAt 34, 0, tTime, white + (black SHL 4)
    mov eax, GAME_MS
    sub eax, nowMs
    add eax, startMs
    xor edx, edx
    mov ecx, 1000
    div ecx                             ; ms -> seconds
    call WriteDec
    mov edx, OFFSET tSp
    call WriteString
    ret
ShowScore ENDP
Play PROC USES eax esi
    call GetMseconds
    mov startMs, eax
    mov lastMv, eax
    mov lastMv+4, eax
PL1: call GetMseconds                   ; ---- main game loop ----
    mov nowMs, eax
    sub eax, startMs
    cmp eax, GAME_MS
    jae PL9
    INVOKE GetAsyncKeyState, 1Bh        ; ESC
    test ax, 8000h
    jnz PL9
    mov cur, 0
    call HandleP
    mov cur, 1
    call HandleP
    call CheckCatch
    cmp dirty, 0
    je PL2
    call DrawMap
    mov esi, 0
    call DrawPlayer
    mov esi, 1
    call DrawPlayer
    mov dirty, 0
PL2: call ShowScore
    mov eax, 15
    call Delay
    jmp PL1
PL9: ret
Play ENDP
main PROC
    call Clrscr
    PrintAt 2, 1, tInfo, lightGreen + (black SHL 4)
    call ReadChar
    call Play
    mov esi, OFFSET tDraw               ; choose the winner message
    mov eax, score
    cmp eax, score+4
    jna M1
    mov esi, OFFSET tW1
M1: jnb M2
    mov esi, OFFSET tW2
M2: mov dl, 2
    mov dh, OY+H+1
    call Gotoxy
    mov eax, yellow + (black SHL 4)
    call SetTextColor
    mov edx, esi
    call WriteString
    call ReadChar
    exit
main ENDP
END main
