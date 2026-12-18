# PC-1500 ROM Reference

Summary: Guide to the structure of the PC-1500 ROM disassembly.
Scope: PC-1500, PC-1500A
Sources: ROM:PC-1500-ROM/disasm/a04/PC-1500-A04.asm
Status: draft

Quick reference guide to the PC-1500 ROM disassembly structure.

## Where the listing is

[PC-1500-ROM](https://github.com/tinue/PC-1500-ROM), `disasm/a01/PC-1500-A01.asm`, `disasm/a03/PC-1500-A03.asm` and
`disasm/a04/PC-1500-A04.asm`: one commented listing per ROM revision, in cuasm syntax, with its debug info (`.dbg.json`)
beside it. What differs between them is in `disasm/PC-1500-A0x-Revision-Differences.md`. The same folder has the CE-150 and the
CE-158.

This page names ROM addresses, not line numbers: every instruction carries its address in the comment (`; C400`), and every
routine starts with a header `; $C400 - …`. The addresses are the same in A01, A03 and A04.

## Key ROM Sections

### Keyword table (`$C054`–`$C34E`)

All keywords of the system ROM with their tokens; `$C020` holds one pointer per first letter.

**Entry:** control byte (b3–b0 = length of the name, b4 = first entry of a letter, b6–b5 = attributes of the keyword before
it), name in ASCII, token (2 bytes), address of the routine (2 bytes).

### Command Categories

**Commands:**
- Control flow: FOR, NEXT, IF, GOTO, GOSUB, RETURN
- I/O: PRINT, INPUT, BEEP, CLS, CURSOR
- Program: NEW, LIST, RUN, CLEAR, CONT
- Data: DIM, DATA, READ, RESTORE

**Functions:**
- Math: ABS, SIN, COS, TAN, ATN, SQR, EXP, LOG, LN
- String: LEFT$, RIGHT$, MID$, CHR$, STR$, LEN, VAL, ASC
- System: MEM, PEEK, POKE, STATUS, TIME

### Operator table (`$C3AB`)

17 entries of 5 bytes (`FVAL_TBLE`); it defines operator precedence for expression evaluation.

**Precedence Levels (highest to lowest):**
1. `^` (power) - Level $84
2. `*` `/` (multiply/divide) - Level $82
3. `+` `-` (add/subtract) - Level $81
4. `=` `<` `>` (comparison) - Level $80

`AND` and `OR` (level $70) are not in the table.

**Entry:** character, priority, states in which it is allowed, value for the handler, handler address − `$D755`.

### BASIC Interpreter Entry Point (`$C400`)

`BASIC_INT`: runs on from the end of a statement; the statement loop is at `$C401`.

### System Messages (`$C34F`)

- `$C34F`: "NEW0? :CHECK"
- `$C35C`: "BREAK"
- `$C362`: "IN"
- `$C365`: "ERROR"

## Token Value Mapping

### Commands ($F080-$F1FF)

| Token | Command | Implementation Address |
|-------|---------|------------------------|
| $F180 | AREAD   | $C684 |
| $F181 | ARUN    | $C684 |
| $F182 | BEEP    | $E5C1 |
| $F183 | CONT    | $C8C7 |
| $F084 | CURSOR  | $E846 |
| $F187 | CLEAR   | $C85F |
| $F088 | CLS     | $E865 |
| $F18B | DIM     | $C988 |
| $F18E | END     | $C50D |
| $F1A5 | FOR     | $C711 |
| $F192 | GOTO    | $C515 |
| $F194 | GOSUB   | $C64E |
| $F091 | INPUT   | $C8FA |
| $F196 | IF      | $C5B4 |
| $F090 | LIST    | $C96E |
| $F198 | LET     | $C458 |
| $F19A | NEXT    | $C705 |
| $F19B | NEW     | $C80A |
| $F19C | ON      | $C5E0 |
| $F097 | PRINT   | $E4EB |
| $F1A6 | READ    | $C7B8 |
| $F1AB | REM     | $C676 |
| $F1A7 | RESTORE | $C7A2 |
| $F199 | RETURN  | $C6AC |
| $F1A4 | RUN     | $C8B4 |
| $F1AC | STOP    | $C4B6 |
| $F1AE | THEN    | $CD89 |
| $F1B1 | TO      | $CD89 |
| $F1AD | STEP    | $CD89 |

### Functions ($F150-$F17F)

| Token | Function | Implementation Address |
|-------|----------|------------------------|
| $F170 | ABS      | $F597 |
| $F174 | ACS      | $F492 |
| $F173 | ASN      | $F49A |
| $F160 | ASC      | $D9DD |
| $F175 | ATN      | $F496 |
| $F163 | CHR$     | $D9B1 |
| $F17E | COS      | $F391 |
| $F165 | DEG      | $F531 |
| $F178 | EXP      | $F1CB |
| $F171 | INT      | $F5BE |
| $F17A | LEFT$    | $D9F3 |
| $F164 | LEN      | $D9DD |
| $F176 | LN       | $F161 |
| $F177 | LOG      | $F165 |
| $F17B | MID$     | $D9F3 |
| $F15D | PI       | $F5B5 |
| $F172 | RIGHT$   | $D9F3 |
| $F17C | RND      | $F5DD |
| $F179 | SGN      | $F59D |
| $F17D | SIN      | $F3A2 |
| $F16B | SQR      | $F0E9 |
| $F161 | STR$     | $D9CE |
| $F17F | TAN      | $F39E |
| $F162 | VAL      | $D9D7 |

### Logical Operators

A function address below `$8000` means address + `$8000`, called with the number left in AR-X.

| Token | Operator | Implementation Address |
|-------|----------|------------------------|
| $F150 | AND      | $CD89 |
| $F151 | OR       | $CD89 |
| $F16D | NOT      | $D99E (stored as $599E) |

## Important Memory Addresses

From the ROM comments:

- **$C001-$C01C**: Small OS functions (save a pointer, set the current variable)
- **$C020-$C053**: Token table pointers for built-in commands
- **$C054-$C34E**: Keyword table for built-in commands
- **$C34F**: System messages
- **$C36B**: DEF key table
- **$C38B**: Address table of the editor for the control keys
- **$C3AB**: Operator table for formula evaluation
- **$C400**: BASIC interpreter entry point

## Variable Naming Convention

Based on ROM analysis:
- **Simple variables**: A-Z (single letter)
- **Array variables**: A0-Z9 (letter + digit)
- **String variables**: Suffix with `$` (e.g., A$, B0$)

## Data Types

1. **Numeric**: 10-digit BCD floating-point (8 bytes in ROM)
2. **String**: Variable length up to 80 characters

## Special Characters

- **0x0D**: NEWLINE token
- **$**: String variable suffix
- **#**: Used in PEEK# and POKE# commands
- **&**: Hexadecimal prefix
- **^**: Power operator

## Using This Reference

When implementing commands:
1. Find the command in the token table (`$C054`)
2. Note its token value ($F0XX)
3. Find the implementation address
4. Study the ROM code at that address for behavior

For expression evaluation:
1. Use precedence table at `$C3AB`
2. Implement Shunting Yard algorithm
3. Match operator precedence levels

## Notes

- All ROM addresses are for the PC-1500 ROM versions A01, A03, and A04
- Token values are consistent across all versions
- Some commands share implementation addresses (e.g., THEN, TO, STEP all use $CD89)
- The keyword table is walked entry by entry: the length in the control byte leads to the next one
