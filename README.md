````markdown
# Microsistem cu microprocesorul 8086

Proiect la Proiectarea cu Microprocesoare, Universitatea Politehnica Timișoara, Facultatea de Automatică și Calculatoare, grupa C 3.2, 2026-2027.

**Autor:** Vlonga Nicoleta-Dorina

## Despre proiect

Proiectul descrie un microsistem construit în jurul procesorului Intel 8086, de la schema electrică până la rutinele în asamblare care lucrează cu perifericele.

## Hardware

Unitatea centrală este un 8086-2 în mod minim, cu ceasul de 5 MHz generat de un 8284A. Adresele sunt memorate în trei latch-uri 74LS373, iar datele trec prin două buffere 74LS245.

Memoria este formată din 128 KB de EPROM (două circuite 27C512, `E0000H-FFFFFH`) și 64 KB de SRAM (două circuite 62256, `00000H-0FFFFH`).

Comunicația serială RS-232 folosește un 8251A și un MAX232N. Un 8255A controlează portul paralel DB25 și minitastatura 3×4. Adresele de bază sunt `05D0H` pentru 8251A și `0A50H` pentru 8255A, iar din comutatoarele S1 și S2 se pot muta la `07D0H`, respectiv `0B50H`.

Pentru ieșire există 14 LED-uri, șase afișaje cu 7 segmente și un LCD 2×16, comandate prin registre 74LS374 aflate între porturile `0C00H` și `0C0AH`.

### Porturi I/O

```
Periferic          Adrese           Alternativă
--------------------------------------------------
8251A (serial)     05D0H, 05D2H     07D0H, 07D2H
8255A (paralel)    0A50H - 0A56H    0B50H - 0B56H
LED-uri            0C00H, 0C02H     -
Segmente           0C04H            -
Rang afișaj        0C06H            -
LCD date           0C08H            -
LCD control        0C0AH            -
```


## Software

La pornire, programul inițializează 8251A (8 biți, fără paritate, 1 bit de stop, aproximativ 9600 baud) și 8255A (mod 0), stinge LED-urile și afișajul, apoi așteaptă într-o buclă.

Restul funcționalității este împărțită în subrutine: emisie și recepție serială (`TX_SERIAL`, `RX_SERIAL`), emisie paralelă cu timeout (`TX_PARALEL`), scanarea tastaturii cu anti-vibrații (`SCAN_TASTE`), comanda unui LED (`SET_LED`) și afișarea unei cifre hexa pe un rang (`AFIS_HEXA`).

````markdown
### Rutine

```
Rutină         Funcție                   Intrări             Ieșiri
--------------------------------------------------------------------------------
INIT_8251      inițializare USART        -                   -
INIT_8255      configurare PPI (mod 0)   -                   -
TX_SERIAL      emisie serială            AL = caracter       -
RX_SERIAL      recepție serială          -                   AL, CF=1 la eroare
TX_PARALEL     emisie paralelă           AL = caracter       CF=1 la timeout
SCAN_TASTE     scanare tastatură         -                   AL = ASCII sau 0
SET_LED        comandă LED               BL = nr., BH = 1/0  -
AFIS_HEXA      afișare hexa              AL = cifra,         -
                                         BL = rang
```


## Fișiere și asamblare

Codul se află în `PM.ASM`, schema în `Schema.pdf`, iar documentația completă în `dosar_electronic.pdf`. Codul se poate asambla cu TASM:

```
tasm PM.ASM
```

## Limitări

Lipsește codul de pornire din EPROM (saltul de la `FFFF0H` și inițializarea stivei), iar pentru LCD nu există încă o rutină. 
```markdown
Proiectul este unul teoretic (schemă și cod): nu a fost realizat fizic și nu este pregătit pentru încărcare pe o plăcuță.
```
````
