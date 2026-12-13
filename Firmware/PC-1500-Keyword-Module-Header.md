# PC-1500 Keyword Module Header

Summary: What the system ROM reads from the header of a peripheral ROM's keyword table (55H pages): entry points, interrupt, TRACE vector.
Scope: PC-1500, PC-1500A (ROM A04 addresses)
Sources: ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm, ROM:PC-1500-ROM/disasm/ce150/CE-150.asm, ROM:PC-1500-ROM/disasm/ce158/CE-158-LOW.asm
Status: ROM-verified

A peripheral ROM with BASIC keywords starts each table on an 800H page with this header. Offsets are from the page
start. The columns B000 and B800 show the CE-150's two tables as an example.

| Offset | Use | Read by | B000 (MGP) | B800 (CMT) |
|---|---|---|---|---|
| +00 | 55H marker | all searches | | |
| +01 | table number | `TOK_TABL_SRCH_7` (E4CE) | 02 | 01 |
| +02 | name, 8 bytes | | `MGP` | `CMT` |
| +0A | power-on code | `RESET_19` (E10B) | `JMP INIT_150` (A54B) | `JMP` B817: `REMOTEOFF`, … |
| +0D | INPUT# for this table number | `BCMD_PRINT` (E50F, `STX P`) | not code | `ERROR 27` |
| +10 | PRINT# for this table number | `BCMD_PRINT` (E507) | not code | `BCH` to +0D |
| +13 | interrupt | `ISR_HANDLER` (E1B5), only pages B000, A000, 9000, 8000 | `JMP ISR_150` (A68A) | inside the instruction at B812 (x800 pages are not polled) |
| +1D | TRACE vector (word) + FFH | `TRACE` (VMJ (3E), FB9D, via `PV_BANK_2` with XL = 1DH): TRACE output and the printout of calculations typed at the prompt | `TRACE_150` (B3DC) | `TRCROUTINE` (C4AF) |
| +20 | index A–Z | `TOK_INBUF_14` (F9C7) | | |
| +54 | keywords | | | |

- The CE-158's tables (8000H, 8800H) carry the same `C4 AF FF` at +1D: the system ROM's
  `TRCROUTINE`, i.e. no printout of their own.
- MERGE is the only keyword with attributes 00 (typed only). Its handler starts with the mode
  mask 60H (B994), so MERGE may be typed in RUN or PRO mode. This works like NEW at C80A in
  the system ROM.
