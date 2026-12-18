# PC-1500 ROM Tokenizer Analysis

Summary: How the ROM tokenizes BASIC input at $F957.
Scope: PC-1500, PC-1500A
Sources: ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm
Status: ROM-verified

> Extracted from Part 1 of `SharpBasicShared/TokenizerAnalysis.md` (in the separate
> `SharpBasicShared` repository, left unchanged there). The remaining parts of that
> document compare Java tokenizer implementations across other projects and are not
> Sharp hardware/firmware research, so they were not copied here.

This section captures how the PC-1500 ROM tokenizes BASIC programs, reverse-engineered
from the annotated ROM listing [ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm@F957].

## Where to find it in the listing

Addresses are the same in A01, A03 and A04; every line of the listing carries its address, so search for `; F957`.

| Section | ROM address | Label |
|---|---|---|
| Keyword table pointers (26 entries, A–Z) | `$C020` | `B_TBL_C000_A_KW` … `B_TBL_C000_Z_KW` |
| Keyword table entries | `$C054` | `B_TBL_C000_CMD_LST` |
| Tokenizer routine | `$F957` | `TOK_INBUF` |
| Keyword search | `$F9C7` | `TOK_INBUF_14` |
| Next keyword table | `$FA58` | `DEC_OPN` |

The routine works in place: keywords become 2-byte tokens, spaces outside strings and insert codes (0x27) are dropped.

## Keyword table structure (`$C054`)

Each letter A–Z has a pointer to the second letter of its first keyword (0 = none). The entries follow each other: a control byte (b3–b0 = length of the name, b4 = this entry starts a new letter, which ends the list before it, b6–b5 = attributes of the keyword before it), the name as plain ASCII, the 2-byte token and the 2-byte address of the routine.

Example — all P-keywords, in table order (from `$C209`):

```
PRINT   → token $F097   (listed first)
PI      → token $F15D
PEEK#   → token $F16E
PEEK    → token $F16F
POKE#   → token $F1A0
POKE    → token $F1A1
POINT   → token $F168
PAUSE   → token $F1A2
"P    " → token $F1A3   (fallback: P + 4 spaces, see below)
```

**The ordering is deliberate**: longer keywords with a common prefix always appear before shorter ones (`PEEK#` before `PEEK`, `POKE#` before `POKE`). The `"P    "` entry (P + four trailing spaces) at the end of the P-list acts as a single-character fallback; the trailing spaces become transparent because spaces are skipped during matching (see below).

## Tokenizer algorithm (`$F957`–`$FA57`)

The routine is a **single-pass, character-by-character, first-match** scanner.

### Outer loop (`$F961`–`$F979`)

For each character in the input buffer:
- Skip `'` (0x27, the insert code)
- On CR (0x0D): end of line
- On `"` (0x22): toggle the *in-string* flag (`UH`) and store the character as it is

Inside a string a byte `>= 0xE0` (a token) ends the routine with C = 1, `UH` = 0x1C: error 28 (`$F9A1`–`$F9A9`).

### Outside strings (`$F9AB`–`$F9BE`)

- **Space (0x20)**: dropped (`$F9AD`). This is the global space removal.
- Other characters outside `[A–Z]` and below `0xE0`: copied to the output unchanged.
- Bytes `>= 0xE0`: already a 2-byte token; the second byte is read and both are copied through.

### Keyword matching: setup (`$F9C0`–`$F9DD`)

For an uppercase letter:
1. The output pointer is saved, the letter kept in `UH`, and `UL` = 0x60 selects the first table (`$C000`).
2. `(letter & 0x1F) × 2 + 0x1E` is the offset of the letter's pointer in the table (`A`: `$C020`); X is loaded with it. A
   pointer of 0 means no keyword with this letter in this table.

### Keyword matching: inner loop (`$F9DE`–`$F9FB`)

For each entry:

1. **Save the input position** (`psh y`, `$F9DE`).
2. **Read the next input character** (`lin y`, `$F9E0`), then:
   - **space (0x20)** or **0x27**: skip it and read on (`$F9E1`–`$F9E7`).
   - **period (0x2E)**: abbreviation, step 3a.
   - **anything else**: step 3b.
3. One of:
   - 3a. **Abbreviation** (`$F9ED`–`$F9F3`): X is moved on to the token (the first byte above 0xE0): **Match Found**. So any
     prefix of a keyword followed by `.` is accepted: `"FO."` = `FOR`, `"P."` = `PRINT` (first P keyword).
   - 3b. **Compare** (`$F9F5`–`$F9FB`): `cin` compares the input character with the table byte and advances X. Not equal:
     **next entry**. Equal and the next table byte is `>= 0xE0`: **Match Found**. Else back to step 2.

**Next entry** (`$FA30`–`$FA3E`): skip the rest of the name, the token and the address, read the next control byte and
restore Y. If its bit 4 is set, the letter's list is at its end.

**Next table** (`$FA40`–`$FA4F`): the search goes on in the keyword tables of the peripherals, `$B800` down to `$8000` in 2 KB
steps with PV = 0, then the same with PV = 1. If no table has the word, the letter is stored as a plain character
(`$FA51`–`$FA56`).

**Match Found** (`$F9FD`–`$FA0C`): the 2-byte token is loaded into `UH:UL` and written to the output.

### REM special case (`$FA0D`–`$FA1B`)

After a token is written: if it is `$F1AB` (`REM`), everything up to the next CR is copied unchanged.

## ROM tokenizer properties — summary table

| Property | ROM behaviour |
|---|---|
| Space removal | All spaces outside strings deleted globally (`$F9AD`) |
| Space skipping *within* keyword match | YES (`$F9E1`–`$F9E3`) |
| Single-quote skipping within match | YES (`$F9E5`–`$F9E7`, the insert code) |
| Matching strategy | **First match** in table order; system ROM first, then the peripherals |
| Keyword ordering | Longer keywords listed before shorter same-prefix ones |
| Abbreviation (`P.`) | Native via `.` terminator in inner loop |
| REM handling | Consumes rest of line after token is written |
| Already-tokenized bytes | Passed through transparently |
