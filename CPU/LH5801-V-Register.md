# LH5801 V Register (undocumented)

Summary: What the undocumented V-register opcodes do, measured on a PC-1500A and a PC-1600.
Scope: LH5801, LH5803
Sources: test programs run on real machines (PC-1500A, PC-1600), 2026-10-02; SM-1500 section 2-3; ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm
Status: cited

The opcodes whose register field would name a fourth register pair "V" (VH, VL) are not in Sharp's instruction set
([LH5801-Instruction-Set.md](LH5801-Instruction-Set.md)). Sections 1 and 2 are measurements, section 3 is a model that fits
all of them.

## 1. What the opcodes do

- **V reads as (high byte, 00).** VL is always 00; VH depends on the instructions before (section 2).
- **V cannot be written.** `STA VL`, `LDI VL,n` and `LDI VH,n` have no effect. The two `LDI` forms are **two bytes** long.
- **`(V)` and `#(V)` address VH:00.** `LDA (V)` with VH = 01 read the byte at 0100H (checked with `PEEK &100`).
- **Arithmetic computes normally with these values**, and only the write back to V is lost:

| Operation | A | Flags |
|---|---|---|
| `SBC VL`, A = 10H, C = 1 | 10H | C, H set |
| `SBC VL`, A = 10H, C = 0 | 0FH | C set |
| `INC VL`, `DEC VL` | - | as for 00 + 1 and 00 - 1 (Z = 0, C = 0) |

The same program gave the same results on the PC-1600's LH5803 (MODE 1).

## 2. What VH holds

Each test set VH to 7AH with `LDA (7A55)`, made one access and read VH and VL. PC-1500A.

| Access | VH |
|---|---|
| `LDA (7A55)` | 7A |
| `STA (0380)` | 03 |
| `LDA (0050)` | 00 |
| `LDA #(1234)` (ME1) | 12 |
| `LDA (X)`, `STA (Y)`, `LIN X` | 7A, unchanged |
| `LDI A,n` | 7A, unchanged |
| `PSH A` | 7A, unchanged |
| inside a subroutine called with `SJP 0390`, and after its `RTN` | 03, 03 |
| after `JMP 0398` | 03 |
| `LDI S,2B55` | 2B |
| `VMJ (54)`, `VEJ (DC)` | FF: the page of the vector table, not of the target |
| `VZR (54)`, taken | FF |
| `VZS (54)`, skipped | 7A, unchanged |

VL was 00 in every case.

## 3. Model (interpretation)

V shows an internal 16-bit operand or address register as (high byte, 00). It is loaded with the 16-bit operand of an
absolute load or store, the target of `JMP` / `SJP`, the immediate of `LDI S,nn`, and the vector address FFxxH of a taken
vector call. Indexed and stack accesses, `RTN`, immediate bytes and opcode fetches leave it alone. It may be the "W
register" that the Service Manual lists among the internal MPU registers (section 2-3) and that no other source mentions
(unverified).

## 4. Use in the ROM

The system ROM executes one V opcode: `STR$` starts with `DEC VL` (72H, D9CEH in A04), which only sets flags that the next
instruction overwrites. The byte 30H at C80AH (`NEW`) looks like one but is a mode mask and is never executed.
[ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm@D9CE]
