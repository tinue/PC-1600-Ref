# PC-1500 CE-157 Kana Module

Summary: What the CE-157 kana module holds, where its ROM answers, and how the system ROM and the CE-150 use its kana.
Scope: PC-1500, PC-1500A and their Japanese versions (PC-1500, PC-1500D, PC-1501); ROM A04 and CE-150 addresses
Sources: ROM:PC-1500-ROM/modules/CE-157.card.yaml, ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm, ROM:PC-1500-ROM/disasm/ce150/CE-150.asm, https://en.wikipedia.org/wiki/Sharp_PC-1500, https://calculator-museum.nl/calculators/sharp-pc1501-body.html, http://www.duensser.com/pc_pc1500zusa_de.htm
Status: draft

A module for the 40-pin slot with 4 KB of RAM and a 4 KB ROM. The ROM image was dumped by PockEmul
(https://pockemul.com) and is used with permission; it is not verified against a real module; no schematic is known.

## Addresses

| Part | Where | Basis |
|---|---|---|
| ROM, 4 KB | 8000H-8FFFH, PV = 0 | read from the code: its calls belong at 8000H, and it reports its font with PV = 0 (below) |
| RAM, 4 KB | S1 + S2, as the CE-151: 4800H-57FFH (PC-1500A: 5800H-67FFH) | inferred |

The CE-158's ROM is at 8000H-9FFFH with PV = 1, so the two do not collide. Unknown: whether the ROM is mirrored above 8FFFH.

## ROM layout

| Address | Content |
|---|---|
| 8000H | header of a peripheral ROM (`../Firmware/PC-1500-Keyword-Module-Header.md`): 55H, table number 03, name `SKB`; its keyword index is empty |
| 8054H | power-on code, from the header's +0AH: KATAFLAGS (785DH) := 00, KATACHAR (785EH) := 82H |
| 80F8H | data in the form of pen strokes; use not traced |
| 8180H | kana keyboard table |
| 8200H | display font from code 80H on, 5 bytes per character |
| 8400H | CE-150 strokes: a pointer (8402H) to the pointer table, one word per code from 80H, high byte first; then the strokes |
| 8790H | code of the device `SKB` |
| 8F00H | table, use not traced |

## How the kana are reached

| User | Routine | Reads |
|---|---|---|
| Display | `CHAR_2_ADDR_4` (EE5AH) | KATACHAR:00 + 5 x (code - 80H), PV = KATAFLAGS b7, if KATAFLAGS b6-b0 = 0; else the main font with code - 80H |
| Keyboard | `KEY_DECODE_1` (E37BH) | page KATACHAR - 1, same PV |
| CE-150 | `CHR_STROKES_6` (AB64H) | the word at KATACHAR:00 + 0200H, if KATAFLAGS = 0 |

RESET sets KATAFLAGS to FFH: no second set.

## The kana key

The key is SML on the export models. `KEY_DECODE_15` (E3F6H) reads port B b3 of the LH5811 (ME1 F00FH): 1 = the key
toggles SML, 0 = it toggles kana, if KATAFLAGS is 00 or 80H. So a CE-157 in an export PC-1500 shows and prints kana, but
they cannot be typed.

## Open items

- `SKB`: its code writes and reads back 55H at ME1 8008H, reports an error if that fails, then scans a keyboard through
  ports at ME1 800CH-800FH. No such chip is known to be in the module; the CE-153 Software Board is a likely partner, not
  confirmed.
- Battery: Wikipedia and calculator-museum.nl give the RAM a battery (Wikipedia: a CR2032), duensser.com says it loses its
  content when taken out.
