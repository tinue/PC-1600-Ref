# PC-1600 ROM defects

Summary: Defects in the PC-1600 ROM that a BASIC user can run into, with the cause in the ROM: two confirmed in Calc-U, four that Sharp's bulletins describe.
Scope: PC-1600, both ROM revisions (NEW `PEEK #(0,&7FFF)` = 5, OLD = 130)
Sources: ROM:PC-1600-ROM/disasm/new/PC1600-P1-B3B.asm, ROM:PC-1600-ROM/disasm/new/PC1600-P2-B6.asm, ROM:PC-1600-ROM/disasm/new/PC1600-P1-B0.asm, SOFT-INFO, EMU:sources/evidence/rom-defects
Status: ROM-verified

Each entry gives the cause in the ROM, what the user sees and a way to avoid it. Sections 1 and 2 were found in the
disassembly and tested; sections 3 to 6 are the defects that Sharp's own Software-Info bulletins describe, traced to their
cause in the ROM but not tested. The tests are
the presets in [`../sources/evidence/rom-defects/`](../sources/evidence/rom-defects/), which run
`rom-defects.bas` on a PC-1600 with a CE-1601M RAM disk in slot 2. For the OLD revision, set `model: PC-1600:old`.
Calc-U runs the original ROM, so a result there is the ROM's behaviour. Only the `2*3` row of section 1
has been checked on a real machine (a PC-1600 with a CE-1600F, 2026-12-18: 6).

## 1. INPUT# evaluates a numeric field as an expression

**Cause.** INPUT# (bank 3b, 68EBH) reads each field as text into F400H. For a numeric variable it ends the text with CR
and hands it to the expression evaluator `EXPRESS` (6955H), in the context of the running program. Only a failed
evaluation gives 0 (695CH). The type test after it (6961H, `cp 0D3H` / `jr c`) keeps every result below D3H, and that
includes the string type D0H. [ROM:PC-1600-ROM/disasm/new/PC1600-P1-B3B.asm@6955]
[ROM:PC-1600-ROM/disasm/old/PC1600-P1-B3B.asm@6846]

**What the user sees.** A file written with `PRINT#1,"2*3":PRINT#1,"B$":PRINT#1,"HELLO"`, read back with
`INPUT#1,A,C,D` while `B$="XY"` and `HE=7`:

| Field | Read into | Result |
|---|---|---|
| `2*3` | `A` | 6: the text is computed |
| `HELLO` | `D` | 7: the value of the variable `HE` |
| `B$` | `C` | the string goes into the numeric variable: `PRINT C` shows `/Y`, `PRINT C+1` gives ERROR 17 |

So a text field read into a numeric variable can silently give the value of some variable, or leave a numeric
variable that every later calculation refuses. The manual only says that the order and type of the variables must
match the file. [EMU:input.pc1600]

**To avoid it.** Read a field whose content is not certain into a string variable and convert it with `VAL`.

## 2. PRINT# USING: an error leaves the USING state wrong

**Cause.** PRINT# (bank 3b, 6777H) saves the USING state (USINGFF, F896H..F898H) and clears it before each item, so a
`USING` in PRINT# applies only to its own item. Its normal end (681AH) and its error exits (6834H..683FH) restore the
saved state, but an error in the format (67D3H) or in the expression (67DDH) returns with `ret c` directly, past the
restore. [ROM:PC-1600-ROM/disasm/new/PC1600-P1-B3B.asm@67DD] [ROM:PC-1600-ROM/disasm/old/PC1600-P1-B3B.asm@66B8]

**What the user sees.** Only with `ON ERROR GOTO`, because without it the program stops. Two forms:

| Program | Expected | Observed |
|---|---|---|
| `PRINT#1,USING "##.##";1/0`, handler `PRINT ERN;ERL` | `38 130` | ERROR 36 IN (handler line): the item's `##.##` is still on, and 130 does not fit it [EMU:print-using-leak.pc1600] |
| `USING "###.#"`, then `PRINT#1,1/0`, handler `PRINT 3.14159` | `3.1` | `3.14159`: the program's own USING is gone [EMU:print-using-lost.pc1600] |

The wrong state also outlives the program: after the first form, `PRINT 3.14159` in direct mode still shows `3.14`.

**To avoid it.** Start the error handler with a `USING` statement that sets the format it wants (`USING` alone for
none).

## Defects from Sharp's Software-Info bulletins

All four are in both revisions; the code differs only by relocation. The NEW ROM fixed none of them, although bulletin
1600-010E already describes how to tell the two apart. Addresses are NEW / OLD. [S:SOFT-INFO]

## 3. ON ADIN GOSUB ignores its thresholds (1600-015G)

**Cause.** The timer IOCS 24H `SWA1A` (bank 6, A93BH / A986H), which sends the thresholds to the sub-CPU, returns with CY
when F12CH b0 (analog port mode) is clear. Two things combine:

- `SWAB` (22H, A8A4H / A8EFH) writes its alarm condition to F12CH b2-b3 with `and 0C0H`, which also clears b0, b1, b4
  and b5. `SINIT` (A7BEH / A809H) sets b0 but ends with `SWAB`, so b0 is 0 after every power-on.
- `ONADIN` (bank 3b, 4A50H / 4A54H) calls 24H (thresholds) first and 1EH (port mode, sets b0) second.

[ROM:PC-1600-ROM/disasm/new/PC1600-P2-B6.asm@A93B] [ROM:PC-1600-ROM/disasm/new/PC1600-P2-B6.asm@A8A4]
[ROM:PC-1600-ROM/disasm/new/PC1600-P1-B3B.asm@4A50]

**What the user sees.** The first `ON ADIN (100,200) GOSUB` after power-on arms the interrupt with the old thresholds. By the
code a second one would work, because b0 is set by then.

**To avoid it.** `POKE &F12C,PEEK &F12C OR 1` before it (Sharp's advice). `KEYSTAT 0` should do the same, since it selects
the analog port mode through IOCS 1EH (bank 0, 6667H / 67D6H).

## 4. LLIST on a CE-150 drops the jump targets (1600-014G)

**Cause.** `TOKENIZE` (bank 0, 7D4CH / 7E2BH) stores a line number after GOTO, GOSUB, THEN, RESTORE ... as `1FH hi lo 00H`
unless BMODE (F1BCH) b6, MODE 1, is set; then it keeps the digits, as the PC-1500 does. In MODE 1 the CE-150's own ROM
executes `LLIST`, and it knows only the PC-1500 form. [ROM:PC-1600-ROM/disasm/new/PC1600-P1-B0.asm@7D4C]

**What the user sees.** A line entered in MODE 0 prints as `20 GOTO`, without the target.

**To avoid it.** In MODE 1, recall each line with a jump and press ENTER, then `LLIST`. The line is then stored with digits.

## 5. LINE is not drawn for some Y values (1600-012)

**Cause.** `LINECLIP` (bank 6, 8D00H / 8D07H) rejects a line when both ends are off the same side. For X it tests the sign
in the high bytes; for Y it reads the **low** bytes of GY1 and GY2 (F090H and F094H instead of F091H and F095H).
[ROM:PC-1600-ROM/disasm/new/PC1600-P2-B6.asm@8D25]

**What the user sees.** A line disappears when both Y values have a low byte of 80H-FFH, even if it crosses the screen:
`LINE (-66,-99)-(166,200)` (9DH and C8H). `LINE (0,0)-(100,200)` is drawn, because only one end is affected.

**To avoid it.** Keep Y in -126..125 (Sharp's advice), or make sure that one end has a low byte below 80H.

## 6. TAB with LPRINT on COM1: (1600-011)

**Cause.** Output redirected to a COM port uses a separate LPRINT in bank 3b (`LPRINTB3B`, 58F2H / 58F7H). `LPTABUSING`
(5995H / 599AH) sets FE67H b1 ("TAB given") and the number of spaces, and `LPITEM` (59E1H / 59E6H) adds the spaces before
every item while the bit is set. Only the newline at the end of the line clears it. The CE-1600P's own LPRINT resets its
flags after every item. [ROM:PC-1600-ROM/disasm/new/PC1600-P1-B3B.asm@59B3]

**What the user sees.** After `SETDEV "COM1:",PO`, `LPRINT TAB I;I;"ANFANG"` puts the TAB spaces before `I` and again before
`"ANFANG"`.

**To avoid it.** Sharp's advice is `PZONE "COM1:",0`, although the manual allows only 8 and more. The ROM accepts 0, but
why it helps is open, and so is the bulletin's limit to units "with serial end number 8": `../Open-Questions.md`.
