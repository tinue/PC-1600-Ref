# CE-158 Firmware

Summary: Structure of the two CE-158 ROM banks, bank switching, keyword tables, error codes, ROM bugs.
Scope: PC-1500, PC-1500A
Sources: ROM:PC-1500-ROM/disasm/ce158/CE-158-LOW.asm, ROM:PC-1500-ROM/disasm/ce158/CE-158-HIGH.asm, MAN-CE158
Status: ROM-verified

The software side of the CE-158; the hardware is in
[PC-1500-CE-158-Interface.md](PC-1500-CE-158-Interface.md). "Manual" is the US instruction manual. LOW and
HIGH are the two ROM banks.

## Structure

- **Two 8 KB banks at 8000H–9FFFH**, PV = 1, PU selects the bank. The banks are byte-identical
  in 8000–82EB, except 8013–8015 (interrupt entry: RTN in LOW, `JMP 79FA` in HIGH) and one byte
  each at 8161 and 8167, and in 8800–888D: both BASIC keyword tables, the table entry stubs
  (INIT / INPUT# / PRINT#) and the keyword handlers' `REC` slide (82D1–82EB). These addresses
  carry the same names in both banks.
- **Keyword dispatch.** Every keyword handler address points into the `REC` slide; the slide
  falls through to `MAIN_ENTRY` (82EC), and XL, the low byte of the handler address, is the
  command code.
- **Bank switch.** LOW's `MAIN_ENTRY` writes `SPU / JMP HB_JMP_FRM_LB` to 7A28H (ARW) and jumps
  there. HIGH (`HB_JMP_FRM_LB`, 82F0) looks the command up in `CMD_VECTOR_TBL` (8331). A
  HIGH-bank handler (8363–8372: TRANSMIT, SETCOM, SETDEV, DEV$, COM$, TERMINAL, DTE, the 8800
  table's INIT) is jumped to directly. For a LOW-bank handler (8331–8362), HIGH writes
  `RPU / JMP LB_RTN_FRM_HB` to 7A28H and returns through it with the address in X; LOW's
  `LB_RTN_FRM_HB` (8305) jumps there. The disassembly names the LOW-bank half of the table
  with LOW's names (`LB_` prefix, data type `xptrs`).
- **Computed jumps.**
  - HIGH `JUMP_TABLE_CODE` (86F0) / `JUMP_TABLE` (86F6): after the call follow a count n and n forward
    offsets (inline spec `J`). The target returns behind the table.
  - HIGH `TERM_CHAR_CLASS` (9A9E): after the call follow 8 forward offsets, indexed by A = 0..7. It does
    not return.
  - `TERM_PRINT_CHAR` (9C0A) adds a second level: X = entry + 21H / 29H / 31H indexes the offset table at
    9C36–9C4D. Its targets include 9C7E and 9C82, so 9C7E–9C91 is code, and 9B0C is called from 9C82.
- **Code copied to RAM** (shown as bytes in the listing, disassembled at the RAM address):
  - LOW 9061–906A → 7A00;
  - HIGH 8688–86A1 and 86A2–86E5 → 7A50: two alternatives for RAMCODE_COPY (9976), selected by the length / address
    pairs at 8684; only the first is ever used;
  - HIGH 8A20–8A29 → 7A26: reads A297H in the CE-150 ROM with PV reset;
  - HIGH 9E52–9E65 → 7AF1: copies from the CE-150 ROM.
- **BASIC table headers** (8000, 8800): the bytes at +1DH (`C4 AF FF`) are the table's TRACE
  vector, C4AFH = the system ROM's `TRCROUTINE`, followed by FFH, as `TRACE_VEC` (C01D) in the
  system ROM and B01D in the CE-150 (the whole header: [PC-1500-Keyword-Module-Header.md](../Firmware/PC-1500-Keyword-Module-Header.md)).
  They are not code.

## Keyword tables

| Table | Number | Name | Keywords |
|---|---|---|---|
| 8000 | 08 | `COM` | BREAK, CLOAD, CSAVE, COM$, CONSOLE, DEV$, DTE, ERN, ERL, FEED, INPUT, INSTAT, LPRINT, LLIST, MERGE, OUTSTAT, PRINT, PROTOCOL, RINKEY$, SETCOM, SETDEV, SPACE$, TERMINAL, TRANSMIT, TAB, ZONE |
| 8800 | 09 | `LPRT` | CONSOLE, FEED, LPRINT, LLIST, TAB |

Every command of the manual's reference is present. Three keywords are not in it:

- `BREAK` points to the system ROM's ERR1. It is only a parameter keyword (`TRANSMIT BREAK,n`,
  manual section 28).
- `TAB` points to 880D: `LDI UH,1BH / VEJ (E0)`, ERROR 27. This matches the manual's SETDEV
  note 2 (TAB gives ERROR 27 while SETDEV assignments are active). 880D is also table 8800's
  INPUT# vector.
- `PROTOCOL ON|OFF` (LOW 8317): **both** branches execute `ANI (ZONE_REG),7FH`, so ON has no
  effect of its own, and nothing in either bank tests b7 of ZONE_REG. The keyword is not in the
  manual's command reference: an unfinished feature.

## Error codes

CE-158 routines return an error number in UH with the carry set; the caller raises it.

| Code | Manual (section 17) | Where |
|---|---|---|
| 27 | (TAB with SETDEV assignments, SETDEV note 2) | 880D (both banks), LOW 93C3 |
| 50 | CE-150 power off / battery low | 8258 (both banks) |
| 51 | improper SETCOM / SETDEV parameter; < 570 bytes free for TERMINAL / DTE | HIGH 87D6, 89BC, 8CF9 |
| 52 | received data error (parity, overrun) | never raised: neither bank loads 34H as an error code; LOW 9B68 only compares UH with it |
| 53 | TAB beyond the CONSOLE line length | LOW 9875 |
| 58 | received data not appropriate | 82AD (both banks) |
| 61 | unmatched header (CLOAD, CLOADr, MERGE, INPUT#) | LOW 9D90 |
| 65 | INPUT: more data than variables | LOW 97CE |
| 66 | (not in the manual) wrong kind or size of the data, INPUT # | LOW 95C2, 9C28 |
| 67 | line too long (CLOADa/MERGEa 159 characters + CR / 80, INPUT 80), or no line number at its start | LOW 9319, 973F |
| 69 | parallel port | 827D (both banks; UH = 45H) |

## Dead code

- LOW 9B00–9E70, the codes 55–63 in UH: status codes of a block protocol with ENQ / ACK that runs only with b7 of
  the mode byte 7BA1 set. Nothing in either bank sets that bit, so 56, 57, 59, 60, 63 and 66 from there never reach
  the user; 64 is not raised at all.

## ROM bugs

Each is described at its address in the listing; tests and Calc-U results in [ROM-Hardware-Tests.md](../Firmware/ROM-Hardware-Tests.md).

| Where | What |
|---|---|
| HIGH 9B9F | waiting time after XOFF taken from 8696 (code) instead of the table at 86E6: 1.3 s instead of 0.13 s at 300 baud |
| HIGH 9232 | a reserve text that does not fit into the send queue sends one 00 |
| HIGH 9568, 9ADF | TRACE without EXT. PRINTER (possible in the menu only): BS and `{` `|` `}` DEL go wrong |
| HIGH 9500, 9584, 9530 | BS on a character not displayed yet erases another one; pointers wrong after the ring has run over |
| HIGH 8C41 | " ?(Y/N)" behind a long reserve text passes the end of the input buffer (PC-1500A: 7C01–7C03) |
| HIGH 9CC8 | low CE-150 battery not noticed while the terminal prints: the branch after the test is two NOPs, and PB6 is an output then, so the CE-150's own test sees "good" |
| HIGH 9C97, 9C9D | KATAFLAGS / KATACHAR not restored when no printer is there |
| HIGH 88F2, 8BAC, 8BB5, 995E | wrong masks and addresses without effect on a real CE-158 |
| LOW 9436 | LPRINT USING: ERROR 30 + decimals instead of 36 |
| LOW 94F5 | PRINT #: text behind the name gives no ERROR 1, a token ERROR 240 / 241 |
| LOW 911E | CLOADr with the reserve memory in a protected module goes on as a program load |

## Open questions

- What bytes at A297 of a CE-150 other than ours (HIGH 8A4E) mean: the ROM knows an earlier CE-150 ROM with other
  addresses, of which there is no dump.
- The chip of UART type 01 (SETDEV_REG b7 / b6). 11 is the CDP1854 of the real CE-158; by their tables 00 is a 6850
  and 10 an 8251.
