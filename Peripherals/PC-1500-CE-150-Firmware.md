# CE-150 Firmware

Summary: Structure of the CE-150 ROM, error codes, port use, pen exchange keys, suspected ROM bugs.
Scope: PC-1500, PC-1500A (later of the two known CE-150 ROM versions)
Sources: ROM:PC-1500-ROM/disasm/ce150/CE-150.asm
Status: ROM-verified

The software side of the CE-150; the wiring is in [PC-1500-CE-150-Hardware.md](PC-1500-CE-150-Hardware.md). Tests of the
suspected bugs: [ROM-Hardware-Tests.md](../Firmware/ROM-Hardware-Tests.md).

## Structure

- **A000H–A28AH: plotter character strokes.** `CHR_VEC_TBL` (A021H–A07EH) holds one byte per
  character 21H–7EH, the low byte of its stroke data. The high byte is A0H for 21H–3AH, A1H for
  3BH–65H and A2H for 66H–7EH (`CHR_STROKES`, AB38). The stroke data lies on both sides of the
  table. Katakana (80H and up) are read from the system ROM's font through `KATACHAR` (785E).
  On the PC-1600 that font is at C900H. One byte is
  one stroke (kind, direction, length); the header at A000H describes the format with an example.
- **A28BH–AFF9H: the plotter driver.** It contains motors and pen, steps with range checks,
  character drawing, LLIST line output and number formatting.
- **B000H: keyword table 02 "MGP"** (plotter), with COLOR, CSIZE, GRAPH, GLCURSOR, LCURSOR, LF,
  LINE, LLIST, LPRINT, RLINE, ROTATE, SORGN, TAB, TEST and TEXT. The handlers follow, up to
  B7FF.
- **B800H: keyword table 01 "CMT"** (cassette), with CHAIN, CLOAD, CSAVE, MERGE and RMT. Then
  come the system ROM's vector slots A4H–B8H (B888–B8A2, one `JMP` each), `PCJUMP01` (B8A3),
  the keyword handlers and the tape routines, up to BFFC.

The table header: [PC-1500-Keyword-Module-Header.md](../Firmware/PC-1500-Keyword-Module-Header.md).

## Error codes raised

| UH | Error | Where | Manual |
|---|---|---|---|
| 46H | 70 | `CHK_RANGE` (A4B8) | pen beyond −2048..2047 |
| 47H | 71 | `STEP_TEXT`, LF | paper backed up more than 10.24 cm in TEXT mode |
| 49H | 73 | `GRAPH_ONLY` / `TEXT_READY` | wrong printer mode |
| 4AH | 74 | RLINE (B26C) | 7th segment in LINE / RLINE (a superfluous comma gives ERROR 1) |
| 4CH | 76 | `LPRINT_VAL` | number doesn't fit on one line (TEXT mode) |
| 4EH | 78 | `PRT_READY` | printer disabled (pen change, low battery) |
| 4FH | 79 | `PEN_NEXT` | color signal didn't come |
| 50H | 80 | `BATT_CHK` | low battery |
| 13H, 01H, 24H, 0BH, 28H, 2AH–2CH, 1BH | 19, 1, 36, 11, 40, 42–44, 27 | argument range, syntax, USING, line not found, cassette, INPUT#/PRINT# | system errors |

## Hardware use

- **LH5810 in ME1 at B000H–B00FH.**
  - Port A (B00E): REMOTE relays (`REMOTE_PULSE`). Bit 5 is an input: the PRINT switch
    (P = 1). `TRACE_150` prints only when it is set.
  - Port B (B00F): pen solenoid (bits 0–1), color signal (bit 2) and battery (bit 6).
  - Port C (B008): motor phases, X in bits 0–3 and Y in bits 4–7 (`MTR_PHASE` 79EE mirrors it).
  - Mask register (B00A): bit 5 reads as the PAPER FEED touch key (`FEED_KEY`); pressing it
    raises the CE-150's interrupt.
  - The REMOTE switch is not read by the ROM: it only connects or disconnects the REM 0 relay
    contact (Service Manual), so `REMOTEON` drives the relay regardless of it (as the TRM says).
- **The PC-1500's own LH5811 (F006–F00F)** for the cassette:
  - F006 is the output (`CMT_OUT`);
  - F00F bit 2 is the input (`LOAD_NIBBLE`);
  - F00F bit 4 selects the header sync bytes in `HEADERCREATE`.

## Keys and switches

The CE-150's PAPER FEED touch key interrupts the PC-1500 (`ISR_150`). The handler then reads
the PC-1500's own keyboard (`KEY_TWICE`, through the system ROM's `KEY_2_ASCII` and its table
at FE80H). The codes are 30H = [0] and 18H = [CL] (strobe 6, input 2). This is the pen exchange procedure of the CE-150 Service Manual:

- PAPER FEED + [0] starts the pen exchange mode. The holder moves to the left end, turns to the
  next pen and moves to the right end. `PRNT_DISABLE` (79F1) becomes 0FH, so plotter commands
  give ERROR 78 ("pens are being changed").
- PAPER FEED alone, in that mode, turns to the next pen. Outside the mode it feeds the paper
  while held.
- PAPER FEED + [CL] ends the mode.

`PRNT_DISABLE` therefore has two states: 0FH means pen exchange, and a high nibble set means
low battery (`BATT_CHK` stores FFH). Both give ERROR 78, matching the manual's two causes.

The PRINT switch is port A bit 5 (`TRACE_150`). The REMOTE switch is not visible to the
software.

## Not referenced

| Bytes | Content |
|---|---|
| A9B7–A9B8, AC8F–AC91, B0EA | 38H = NOP, after a RTN / JMP / the keyword table |
| AE9F–AEAD | valid code (`UNUSED_CHR_WIDTH`: UH = 12 or 6 by CSIZE, then `MUL8`) |
| AFFA–AFFF, B016–B01C, B885–B887, BFFD–BFFF | filler |
| B00D–B012 | the MGP table's INPUT# / PRINT# slots, not code |
| B3D1–B3D3 | `SJP SAVE_Y_7B7F` after a `BCH`: not reached |
| BF68–BF7F | dead code: an older copy of the code at AFDA (sign) and BF80 |

## Suspected ROM bugs (read from the code, not tested on a machine)

| Address | Effect |
|---|---|
| A4C3 `CHK_RANGE` | below the limit the coordinate becomes F6FFH instead of F800H: ERROR 70 at every further step until it is set anew |
| A36E `CLIP_Y` | with the paper counter at exactly 1FFH a step in x only counts as outside the paper |
| A92B, AC7A | wrong register byte, without visible effect |
| B00D, B010 | INPUT #-2 / PRINT #-2: the table has no entry code, the system ROM jumps there anyway |
| B6A9 `NUM_TEMPLATE` | LPRINT USING with more than 10 integer digits: one zero too few; with exponent 10 it overwrites 7A8E-7B8D |
| BB19 | BREAK in the pause of PRINT # can show as ERROR 44 |
| BB6E | `CHAIN -2` gives ERROR 0 |
| BB93 | CHAIN with a label: the end of the line is not checked |

## Open

- What port B bit 4 (BBE3) is wired to: it selects the sync bytes 10H-17H or 18H-1FH.
- Whether PA0 = 1 blocks the read amplifier (BF1A).
- The purpose of 79D3 = 55H (BC23): no ROM writes it.
