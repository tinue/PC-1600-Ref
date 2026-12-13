# ROM Hardware Tests

Summary: Short tests with the expected result, predicted from the ROM listings and still to be run on real machines.
Scope: PC-1500, PC-1500A, CE-150, CE-158, PC-1600, CE-1600P
Sources: ROM:PC-1500-ROM/disasm/, ROM:PC-1600-ROM/disasm/, EMU (as marked)
Status: draft

Predictions read off the ROM listings. **None has been run on a real machine yet.** Where Calc-U agrees, the code was read
correctly, and a real machine only checks the emulator. `?` marks an uncertain prediction.

Column *Calc-U*: result of Calc-U-1600 on 2026-12-12 (headless, PC-1500, ROM A04); `-` = not tried.

## PC-1500 alone

| Input | Prediction | Calc-U | Where (A04) |
|---|---|---|---|
| `PRINT USING "#.##";.5` | ERROR 36; after `POKE &7A1E,32` in a program before it: .50 | yes | EB40, EBFE |
| `9E99*9E28`, `9E99/1E-29` | 0 instead of ERROR 37 (`9E99*9E29`, `9E99/1E-30`: ERROR 37) | yes | F01A, F084 |
| PRO mode: `65280` ENTER | shown as a calculation; `65540` gives ERROR 30 | yes | CF2E |
| `NEW` in RUN mode | ERROR 26 | yes | C80A |
| `A=5`, then `NEW` in PRO mode, `A` | 0 | yes | C85C |
| DEF key without a label for it | ERROR 11 | yes | C595 |
| `10 GOTO 30:REM` | ERROR 1 | yes | C5AB |
| `10 IF -1 PRINT "T"` | T | yes | C5BF |
| `POINT 156` | ERROR 19. Real machine: shows that the undefined opcode 98 does nothing | yes | EECD, EF19 |
| `BEEP 0`, `BEEP .5` | silent; repeats until BREAK | yes (end of both; sound not recorded) | E608 |
| RESERVE mode, reserve text shown, SHIFT + level key | RSV_CHNG works on key number 1 instead of the key shown ? | - | CB84 |

## With a CE-150

| Input | Prediction | Calc-U | Where (CE-150) |
|---|---|---|---|
| Lines 10, 20, 30: `LLIST 15` / `LLIST 35` / `LLIST 10,25` | line 20 / ERROR 11 / 10, 20 and 30 | yes | B7A4 |
| `LPRINT USING "##############";1E11` | 10000000000, one zero short | yes | B6A9 |
| `LPRINT USING "############";1E10` | ERROR 36, and 7A8E-7B8D overwritten with 30H | yes (the overwriting not checked) | B6A9 |
| `LPRINT USING ".##";0.5` | 0.5 | yes | B5C8 |
| `LINE` with 7 points / 8 points | drawn / ERROR 74 | yes | B26C |
| `10 CHAIN-2 "A"` | ERROR 0 | yes | BB6E |
| `10 PRINT #-2,1`, `10 INPUT #-2,A` | crash, never ERROR 35 | `PRINT`: the program hangs; typed in, both give ERROR 1 | B00D |
| `10 CHAIN "A","L":PRINT` | no ERROR 1; with a line number instead of "L" it comes | - | BB93 |
| `CSIZE 0`, then `LF 1` | accepted; feeds about 51 mm | accepted; the feed not tried | B180 |
| After ERROR 70 at the lower end | `PEEK &79E0`, `&79E1` (or `&79E2`, `&79E3`) = 246, 255 | - | A4C3 |
| TEXT, CSIZE 1, paper at its foremost position, `LF -51`, `LPRINT " "` | ERROR 71 although the pen only moves to the right | - | A36E |
| BREAK in the pause of a tape command | in one of 16 phases ERROR 44 instead of the BREAK | - | BB19 |

## With a CE-158

| Input | Prediction | Calc-U | Where |
|---|---|---|---|
| `SETDEV PO`, `LPRINT USING "##";1234` / `"##.##"` | ERROR 30 / ERROR 33 instead of 36 | yes | LOW 9436 |
| `SETDEV CO`, `PRINT #"A"B` | ends without an error, nothing sent | yes | LOW 94F5 |
| `SETDEV CO`, `PRINT #"A"SIN` | ERROR 241 | yes | LOW 94F5 |
| `SETDEV CO`, `PRINT #5` | sends a number 0; the header without a name ends in old bytes | yes | LOW 9542, 9DF1 |
| `CONSOLE 80,2`, `TRANSMIT BREAK,0` | ERROR 19 | yes | LOW 8365 |
| `SPACE$(32)` / `SPACE$(33)` | 32 spaces / ERROR 25 | yes | LOW 83D8 |
| `LPRINT USING "&&&&";""` | no spaces at all | - | LOW 9443 |
| `CLOADa` of a file whose lines end with CR LF | ERROR 67 | - | LOW 92DA |
| `INPUT A,B$` from the line, text `1,TO DO` | ERROR 28 ? | - | LOW 974C |
| CLOAD M of a header with autorun 0000 | jumps to 0000; only FFFF is "none" | - | LOW 9272 |
| TERMINAL at 300 baud, nothing received, key that stops the display | reacts after 1.3 s instead of 0.13 s (table of the waiting times missed by a wrong low byte) | - | HIGH 86E6, 9B9F |
| TERMINAL, menu: TRACE Y, EXT. PRINTER N; receive `{` | garbage instead of `{` | - | HIGH 9ADF, 9B2C |
| The same setting, receive BS | prints `\` on the parallel printer; without a printer it waits for a key ? | - | HIGH 9568 |
| TERMINAL with CE-150, its battery low, F3 (TRACE) or print key | prints on, no battery message | - | HIGH 9CC8 |
| PC-1500A, reserve text of more than 63 characters on F1, shown in SETUP | overwrites `&7C01` ff. (`PEEK` before and after) | - | HIGH 8C41 |

## A01 / A03 against A04

The list of differences: `PC-1500-ROM/disasm/PC-1500-A0x-Revision-Differences.md`. Reproduced in Calc-U: `RADIAN`, `SIN (PI/18)` = 0 on A01 and A03,
1.736481777E-01 on A04. Still to try: `INPUT #"F";AB` with AB not yet existing, from a CE-150 tape: ERROR 43 on A01 / A03.

## PC-1600: OLD against NEW ROM

Bugs of the OLD ROMs that the NEW ones fixed, so the two should behave differently. Not tried in Calc-U.

Revision check: `PRINT PEEK #(0,&7FFF)` gives 130 on the OLD calculator ROM and 5 on the NEW
one. With a CE-1600P attached, `PRINT PEEK #(5,&7FFE)` gives 4 (OLD) or 5 (NEW).

Start with 1 and 2. They need nothing but the calculator and give a clear yes or no.

### 1. A 2-D array whose first dimension is 255

```basic
10 DIM B(255,2)
20 B(3,0)=1: B(3,2)=2
30 PRINT B(3,0), B(3,2)
```

- **OLD:** probably `2  2`.
- **NEW:** `1  2`.

Why: the element address is about index2 × (bound1+1) × size + index1 × size. The OLD
ARRAYIND (P0-B0) computes bound1+1 with `INC B` in 8 bits, so 255+1 wraps to 0 and the second
index drops out: all `B(i,j)` with the same `i` share one element. The NEW revision uses a
16-bit multiplication (MULB1). A first bound below 255 behaves correctly on both. String
arrays (`DIM B$(255,2)`) should alias the same way.

### 2. The LCD glyph D7H

```basic
PRINT CHR$(&D7)
```

In the PC-1600 character set (not PC-1500 mode):

- **OLD:** only the double vertical line `║`.
- **NEW:** `╫`, with the horizontal stroke through it.

The glyph lives in the bank-6 font (CGHIGH).

### 3. The broken stub for removed vectors (LH5803, machine code)

In PC-1500 mode, call one of the vectors 5AH (clock mode), 9AH (USING) or 9CH (AR-X
display), for example with a two-byte routine `VMJ ($9A)` followed by `RTN`.

- **OLD:** the stub at E092H starts with the byte 4AH, which decodes as `LDI XL,A5H` and
  swallows the first byte of LHDISPATCH. The CPU runs on out of step. Expect a hang or
  garbage.
- **NEW:** the byte is 04H (`LDA XL`). It falls cleanly into LHDISPATCH, which hands control
  back to the Z-80.

Do this with nothing unsaved in memory; a reset may be needed.

### 4. The user interrupt hook off-by-one (Z-80, machine code)

Install a user interrupt hook, for example the 1/64 s hook at F0BCH. Point it to a routine
that stores BC in RAM, and run a loop in the main code that keeps a known value in BC.

- **OLD:** B3 CALLUHOOK calls 001AH, one byte before JPHLA, so it first executes the JP
  operand's high byte 0BH as `DEC BC`. The hook sees BC one lower than the interrupted code
  had.
- **NEW:** calls JPHLA (001BH), so BC arrives unchanged.

This is subtle, but the effect is deterministic and easy to observe.

### 5. OLD CE-1600P with cassette: a failed OPEN blocks the next one

```basic
OPEN "CAS:TEST" FOR INPUT AS #1
```

Press BREAK while it searches the tape, then run the same OPEN again.

- **OLD CE-1600P:** OPEN sets the "file open" flag (F1B0H b0) before the header is found. The
  second OPEN should fail with error 99H ("already open") until you CLOSE.
- **NEW CE-1600P:** the flag (b6) is set only after the header was read, so it searches again.

This needs the OLD CE-1600P; the calculator ROM revision does not matter here. The exact
error reported through BASIC is an inference from the driver code.

### 6. PC-1500 mode (MODE 1) with a program in slot S1 or S2

Put a program in a RAM module slot (S1:/S2:), switch to MODE 1, and try CSAVE or LLIST.

- **OLD:** the LH5803's X_CHKTOK checks the wrong slot's descriptor (S2 for S1 and the other
  way round), without masking bit 7, and with the opposite sense of the flag bit. The
  command should be refused where the NEW revision allows it, or allowed where the NEW one
  refuses it.
- In the same setup, the OLD LH5803 runs PEEK and the Z-80's command tokens without mapping
  the program bank. So PEEK of program-area addresses may read a different bank than on the
  NEW revision.

This needs the most setup and is the least certain scenario.

### Bonus (not a bug): the OLD CE-1600P plotter font

```basic
LPRINT CHR$(&82);CHR$(&F7);CHR$(&F8)
```

On the OLD CE-1600P, é, ≈ and ° are drawn with the old strokes. Put the output next to the
NEW version's to see the redrawn letter bodies.
