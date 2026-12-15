.MODEL SMALL ; cod si date separate
.STACK 100H ; stiva de 256 octeti

; Interfata seriala 8251
P8251_DATE  EQU 05D0H ; date
P8251_CTRL  EQU 05D2H ; comanda/stare

; Interfata paralela 8255
P8255_PA    EQU 0A50H ; date DB25
P8255_PB    EQU 0A52H ; busy
P8255_PC    EQU 0A54H ; tastatura
P8255_CTRL  EQU 0A56H ; comanda

; Registre 74LS374 
P_LED1      EQU 0C00H  ; LED1-LED8
P_LED2      EQU 0C02H  ; LED9-LED14
P_SEG       EQU 0C04H  ; segmente
P_RANG      EQU 0C06H  ; rang DS1-DS6

; Variabile (in SRAM)
.DATA
LED_STARE   DW ?    ; starea LED (0=aprins)

; Inceput de cod
.CODE

; Segmentele pentru cifrele 0 - F
TAB_SEG   DB 3FH,06H,5BH,4FH  ; 0 1 2 3
          DB 66H,6DH,7DH,07H  ; 4 5 6 7
          DB 7FH,6FH,77H,7CH  ; 8 9 A b
          DB 39H,5EH,79H,71H  ; C d E F

; Tastele, rand cu rand (3 x 4)
TAB_TASTE DB '123456789*0#'f

; Coloana activa pe 0 (PC7 ramane 1)
TAB_COL   DB 0E0H   ; coloana 0 (PC4)
          DB 0D0H   ; coloana 1 (PC5)
          DB 0B0H   ; coloana 2 (PC6)

        
; Program principal
START:
    MOV AX, @DATA    ; adresa datelor
    MOV DS, AX       ; initializare DS
    CALL INIT_8251   ; programare 8251
    CALL INIT_8255   ; programare 8255

    ; stingere LED-uri si afisaj
    MOV LED_STARE, 0FFFFH ; toate stinse
    MOV AL, 0FFH     ; 1 = LED stins
    MOV DX, P_LED1
    OUT DX, AL       ; LED1-LED8
    MOV DX, P_LED2
    OUT DX, AL       ; LED9-LED14
    MOV AL, 00H      ; niciun rang activ
    MOV DX, P_RANG
    OUT DX, AL

BUCLA:
    JMP BUCLA        ; asteptare

; Cerinta 1: Programare 8251 si 8255
; Programare circuit 8251 
; Asincron x16, 8 biti,
; Fara paritate, 1 bit de stop
; Intrari: niciuna
; Iesiri: niciuna
; Registre modificate: flaguri
INIT_8251 PROC
    PUSH AX            ; salvare AX
    PUSH DX            ; salvare DX
    MOV DX, P8251_CTRL ; port comanda

    ; aducere in stare cunoscuta
    MOV AL, 00H
    OUT DX, AL         ; primul 00
    JMP SHORT $+2      ; mica pauza
    OUT DX, AL         ; al doilea 00
    JMP SHORT $+2
    OUT DX, AL         ; al treilea 00
    JMP SHORT $+2

    MOV AL, 40H        ; reset intern
    OUT DX, AL
    JMP SHORT $+2
    MOV AL, 4EH        ; cuvant de mod
    OUT DX, AL
    JMP SHORT $+2
    MOV AL, 37H        ; comanda: TX, RX
    OUT DX, AL

    POP DX             ; refacere DX
    POP AX             ; refacere AX
    RET                ; revenire
INIT_8251 ENDP


; Programare circuit 8255
; Mod 0: PA iesire, PB intrare,
; PC4-7 iesire, PC0-3 intrare
; Intrari: niciuna 
; Iesiri: niciuna
; Registre modificate: flaguri
INIT_8255 PROC
    PUSH AX            ; salvare AX
    PUSH DX            ; salvare DX
    MOV DX, P8255_CTRL ; port comanda

    MOV AL, 83H        ; cuvant de comanda
    OUT DX, AL         ; setare directii

    MOV AL, 0FH        ; PC7 = 1
    OUT DX, AL         ; STROBE# inactiv

    POP DX             ; refacere DX
    POP AX             ; refacere AX
    RET                ; revenire
INIT_8255 ENDP

; Cerinta 2: Emisie/ receptie serial

; Emisie caracter serial
; Intrari: AL = caracterul
; Iesiri: niciuna
; Registre modificate: flaguri
TX_SERIAL PROC
    PUSH AX            ; salvare AX
    PUSH DX            ; salvare DX
    MOV AH, AL         ; pastrare caracter
    MOV DX, P8251_CTRL ; port stare
TXS_ASTEPT:
    IN  AL, DX         ; citire stare
    TEST AL, 01H       ; TxRDY = 1 ?
    JZ  TXS_ASTEPT     ; nu: asteapta
    MOV AL, AH         ; caracterul
    MOV DX, P8251_DATE ; port date
    OUT DX, AL         ; emisie
    POP DX             ; refacere DX
    POP AX             ; refacere AX
    RET                ; revenire
TX_SERIAL ENDP

; Receptie caracter serial
; Intrari: niciuna
; Iesiri: AL = caracterul
;         CF = 1 la eroare
; Registre modificate: AL, flaguri
RX_SERIAL PROC
    PUSH BX            ; salvare BX
    PUSH DX            ; salvare DX
    MOV DX, P8251_CTRL ; port stare
RXS_ASTEPT:
    IN  AL, DX         ; citire stare
    TEST AL, 02H       ; RxRDY = 1 ?
    JZ  RXS_ASTEPT     ; nu: asteapta
    MOV BL, AL         ; pastrare stare
    MOV DX, P8251_DATE ; port date
    IN  AL, DX         ; citire caracter
    TEST BL, 38H       ; erori PE, OE, FE
    JZ  RXS_CORECT     ; fara erori

    MOV BL, AL         ; pastrare caracter
    MOV DX, P8251_CTRL ; port comanda
    MOV AL, 37H        ; stergere erori
    OUT DX, AL
    MOV AL, BL         ; refacere caracter
    STC                ; CF=1: eroare
    JMP SHORT RXS_GATA
RXS_CORECT:
    CLC                ; CF=0: corect
RXS_GATA:
    POP DX             ; refacere DX
    POP BX             ; refacere BX
    RET                ; revenire
RX_SERIAL ENDP


; Cerinta 3: Emisie caracter paralel
; Intrari: AL = caracterul
; Iesiri: CF = 0 trimis, CF = 1 timeout
; Registre modificate: flaguri
TX_PARALEL PROC
    PUSH AX            ; salvare AX
    PUSH CX            ; salvare CX
    PUSH DX            ; salvare DX
    MOV AH, AL         ; pastrare caracter
    MOV DX, P8255_PB   ; port B
    MOV CX, 0FFFFH     ; limita de asteptare
TXP_ASTEPT:
    IN  AL, DX         ; citire port B
    TEST AL, 01H       ; BUSY (PB0) = 1 ?
    JZ  TXP_LIBER      ; nu: se poate trimite
    LOOP TXP_ASTEPT    ; da: mai asteapta
    STC                ; CF=1: timeout
    JMP SHORT TXP_GATA

TXP_LIBER:
    MOV AL, AH         ; caracterul
    MOV DX, P8255_PA   ; port A
    OUT DX, AL         ; punere date
    MOV DX, P8255_CTRL ; port comanda
    MOV AL, 0EH        ; PC7 = 0
    OUT DX, AL         ; STROBE# activ
    JMP SHORT $+2      ; mica pauza
    MOV AL, 0FH        ; PC7 = 1
    OUT DX, AL         ; STROBE# inactiv
    CLC                ; CF=0: trimis

TXP_GATA:
    POP DX             ; refacere DX (nu schimba CF)
    POP CX             ; refacere CX
    POP AX             ; refacere AX
    RET                ; revenire
TX_PARALEL ENDP


; Cerinta 4: Scanare minitastatura
; Intrari: niciuna
; Iesiri: AL = codul ASCII al tastei
;         AL = 0 daca nu e apasata
; Registre modificate: AL, flaguri
SCAN_TASTE PROC
    PUSH BX            ; salvare BX
    PUSH CX            ; salvare CX
    PUSH DX            ; salvare DX
    PUSH SI            ; salvare SI
    MOV DX, P8255_PC   ; port C
    XOR SI, SI         ; coloana 0

SCN_COLOANA:
    MOV AL, CS:[TAB_COL+SI]
    OUT DX, AL         ; coloana pe 0
    IN  AL, DX         ; citire randuri
    AND AL, 0FH        ; doar PC0-PC3
    CMP AL, 0FH        ; toate pe 1 ?
    JE  SCN_URMATOR    ; da: nimic apasat

    MOV BL, AL         ; prima citire
    MOV CX, 5900       ; circa 20 ms
SCN_PAUZA:
    LOOP SCN_PAUZA     ; anti-vibratii
    IN  AL, DX         ; a doua citire
    AND AL, 0FH
    CMP AL, BL         ; aceeasi tasta ?
    JNE SCN_URMATOR    ; nu: ignora

    XOR BX, BX         ; rand 0
SCN_RAND:
    SHR AL, 1          ; bit in CF
    JNC SCN_GASIT      ; 0 = rand apasat
    INC BL             ; rand urmator
    JMP SCN_RAND

SCN_GASIT:
    MOV AL, BL         ; AL = rand
    ADD BL, AL         ; BL = rand*2
    ADD BL, AL         ; BL = rand*3
    ADD BX, SI         ; + coloana
    MOV AL, CS:[TAB_TASTE+BX]
    JMP SHORT SCN_GATA

SCN_URMATOR:
    INC SI             ; coloana urmatoare
    CMP SI, 3          ; mai sunt ?
    JB  SCN_COLOANA    ; da: continua
    XOR AL, AL         ; nicio tasta

SCN_GATA:
    POP SI             ; refacere SI
    POP DX             ; refacere DX
    POP CX             ; refacere CX
    POP BX             ; refacere BX
    RET                ; revenire
SCAN_TASTE ENDP


; Cerinta 5: Aprindere/stingere led
; Intrari: BL = numar LED (1-14)
;          BH = 1 aprinde, 0 stinge
; Iesiri: niciuna
; Registre modificate: flaguri
SET_LED PROC
    PUSH AX            ; salvare AX
    PUSH CX            ; salvare CX
    PUSH DX            ; salvare DX
    CMP BL, 1          ; numar < 1 ?
    JB  LED_GATA       ; da: iesire
    CMP BL, 14         ; numar > 14 ?
    JA  LED_GATA       ; da: iesire

    MOV CL, BL
    DEC CL             ; pozitia 0-13
    MOV AX, 1
    SHL AX, CL         ; masca LED-ului

    CMP BH, 0          ; stingere ?
    JE  LED_STINGE
    NOT AX             ; masca inversata
    AND LED_STARE, AX  ; bit 0 = aprins
    JMP SHORT LED_SCRIE
LED_STINGE:
    OR  LED_STARE, AX  ; bit 1 = stins

LED_SCRIE:
    MOV AX, LED_STARE  ; starea noua
    MOV DX, P_LED1
    OUT DX, AL         ; LED1-LED8
    MOV AL, AH
    MOV DX, P_LED2
    OUT DX, AL         ; LED9-LED14

LED_GATA:
    POP DX             ; refacere DX
    POP CX             ; refacere CX
    POP AX             ; refacere AX
    RET                ; revenire
SET_LED ENDP


; Cerinta 6: Caracter hexa pe un rang cu segmente
; Intrari: AL = valoarea (0-0FH)
;          BL = rangul (1-6)
; Iesiri: niciuna
; Registre modificate: flaguri
AFIS_HEXA PROC
    PUSH AX            ; salvare AX
    PUSH BX            ; salvare BX
    PUSH CX            ; salvare CX
    PUSH DX            ; salvare DX
    CMP BL, 1          ; rang < 1 ?
    JB  AFH_GATA       ; da: iesire
    CMP BL, 6          ; rang > 6 ?
    JA  AFH_GATA       ; da: iesire

    MOV CL, BL
    DEC CL             ; pozitia 0-5
    MOV CH, 1
    SHL CH, CL         ; masca rangului

    AND AL, 0FH        ; doar 0-F
    MOV BL, AL
    XOR BH, BH         ; BX = valoarea
    MOV AH, CS:[TAB_SEG+BX] ; segmente

    MOV DX, P_RANG
    MOV AL, 00H
    OUT DX, AL         ; stinge rangurile
    MOV DX, P_SEG
    MOV AL, AH
    OUT DX, AL         ; segmentele
    MOV DX, P_RANG
    MOV AL, CH
    OUT DX, AL         ; activare rang

AFH_GATA:
    POP DX             ; refacere DX
    POP CX             ; refacere CX
    POP BX             ; refacere BX
    POP AX             ; refacere AX
    RET                ; revenire
AFIS_HEXA ENDP

END START              ; sfarsit program