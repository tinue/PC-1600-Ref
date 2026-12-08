;==============================================================================
; PROGRAM:     MEMTEST
; VERSION:     1.4
; DATE:        2026-03-14
; AUTHOR:
;------------------------------------------------------------------------------
; PURPOSE:
;   Tests free RAM (the region between BASIC program end and the BASIC variable
;   area) using four alternating bit patterns: $55, $AA, $FF, $00.  Runs a
;   user-specified number of complete passes over the region.  Reports
;   "RAM test passed" on the LCD if every byte survives every pass, or
;   "RAM test failed" if a mismatch is detected.
;
; INSTALLATION:
;   Address range: $7C01 - $7D6F  (approx 367 bytes)
;
;   PC-1500A -- $7C01-$7FFF is a free area that BASIC never uses for programs
;   or variables.  No NEW command is required before loading; the code is safe
;   from BASIC interference and will not be overwritten.
;
;   PC-1500 (non-A) -- this area does not exist on the non-A model.  Always
;   enter NEW &31745 (decimal of $7C01) before loading so that BASIC reserves
;   the region and the test excludes the program image.
;
;   Assemble:
;     cuasm memtest.asm            (writes memtest.ce158.bin, the CE-158 file
;                                   with load address $7C01; no .entry: the
;                                   program is CALLed with N)
;     cuasm --raw memtest.asm      (writes memtest.bin, the plain bytes)
;
;   Transfer to PC-1500(A) -- on the computer:
;     sde put memtest.asm          (assembles and sends the CE-158 file;
;                                   or: sde put memtest.ce158.bin)
;   On the PC-1500(A), issue this first, then start the put command:
;     SETDEV U1,CI,CO
;     CLOADM
;
;   Survives NEW: Yes (PC-1500A -- lives in free area above $7BFF)
;
; INVOCATION:
;   CALL &7C01, N
;
; PARAMETERS:
;   Entry:  X = N = number of passes to run (numeric variable, 1..255)
;             Only the low byte of N is used; values 256+ are treated as
;             their low byte (e.g. 256 -> 0 -> rejected as zero passes).
;           A = not used
;   Return: X = 0  success -- all passes passed
;           X = 1  failure -- at least one byte failed
;           X = 2  N was zero -- no test was run; display unchanged
;           X = 3  aborted -- Break key was pressed during the test
;           C = 1  always (BASIC writes X back to N)
;   Modified BASIC variables: N (receives 0, 1, 2, or 3)
;
; DISPLAY:
;   Progress:    Pass: &XX, Bytes: &YYYY
;                  XX   = current pass number (hex, 01..FF)
;                  YYYY = number of bytes under test (hex, 0000..FFFF)
;   Success:     RAM test passed  (held 2 seconds before return)
;   Failure:     RAM test failed  (held 2 seconds before return)
;   Aborted:     no display change (Break pressed; last progress display remains)
;   Zero passes: no change
;
; MEMORY MAP:
;   $7C01 - $7CFF  Code
;   $7D00 - $7D6F  Read-only data + uninitialised variables (approx)
;
; KNOWN LIMITATIONS:
;   - Tests the region [BASPRG_END+1 .. VAR_START-1].  On PC-1500 (non-A)
;     enter NEW &31745 before loading so the program image is excluded.
;   - BASIC variables (if any) live near the top of RAM and will be
;     overwritten during the test -- acceptable since the caller re-reads N.
;   - Pass count is limited to 255 (only the low byte of N is used).
;   - Does not check for an empty test region (zero free bytes).
;   - 2-second hold uses VMJ ($AC); Break key may abort the delay early.
;
; EXAMPLE:
;   10 N=4
;   20 CALL &7C01,N
;   30 IF N=0 THEN PRINT "OK"
;   40 IF N=1 THEN PRINT "FAIL"
;   50 IF N=2 THEN PRINT "NO PASSES"
;   60 IF N=3 THEN PRINT "ABORTED"
;
; ROM VERSION:
;   Tested on A03/A04.
;==============================================================================

;------------------------------------------------------------------------------
; System addresses
;------------------------------------------------------------------------------
CURSOR_PTR = 0x7875          ; 1 byte: current LCD column position (0..$9C)
BASPRG_ENDH = 0x7867         ; 16-bit pointer to end of BASIC program (big-endian)
BASPRG_ENDL = 0x7868
VAR_STARTH = 0x7899          ; 16-bit pointer to start of variable area (big-endian)
VAR_STARTL = 0x789A

;------------------------------------------------------------------------------
; Data area addresses  (defined as labels at end of file; no fixed EQU)
;------------------------------------------------------------------------------

;------------------------------------------------------------------------------
; Entry point
;
; Entry:  Xreg = pass count (BASIC marshals the numeric variable into Xreg)
;------------------------------------------------------------------------------
    .cpu    lh5801
    .machine pc1500
    .org    0x7C01

MEMTEST:
    ;------------------------------------------------------------------
    ; 1. Reject zero passes
    ;------------------------------------------------------------------
    ; Only the low byte of the pass count is used (1..255).
    ; Reject if XL == 0 (handles N=0 and N=256, 512, etc.).
    ldi     a, 0x00
    cpa     xl          ; flags = $00 - XL
    bzr     COUNT_OK    ; XL != 0 -> count is nonzero, proceed
    ; Count is zero -- mark as "not run" and return.
    ldi     xh, 0x00
    ldi     xl, 0x02
    sec                 ; carry set -> BASIC writes X register back to variable
    rtn

COUNT_OK:
    ;------------------------------------------------------------------
    ; 2. Save pass count to memory (low byte only, 1..255)
    ;------------------------------------------------------------------
    lda     xl
    sta     (PASS_CNTL)

    ;------------------------------------------------------------------
    ; 3. Compute test range
    ;
    ;   TST_START = BASPRG_END + 1
    ;   TST_END   = VAR_START - 1
    ;
    ; BASPRG_END is a 16-bit big-endian pointer in system RAM.
    ;------------------------------------------------------------------

    ; --- TST_START = BASPRG_END + 1 ---
    lda     (BASPRG_ENDH)
    sta     xh
    lda     (BASPRG_ENDL)
    sta     xl
    inc     x               ; X = BASPRG_END + 1  (16-bit, no flags)
    lda     xh
    sta     (TST_STARTH)
    lda     xl
    sta     (TST_STARTL)

    ; --- TST_END = Start of variable area - 1 ---
    lda     (VAR_STARTH)
    sta     xh
    lda     (VAR_STARTL)
    sta     xl
    dec     x
    lda     xh
    sta     (TST_ENDH)
    lda     xl
    sta     (TST_ENDL)

    ;------------------------------------------------------------------
    ; 3b. Compute BYTE_CNT = TST_END - TST_START + 1  (byte count)
    ;------------------------------------------------------------------
    sec
    lda     (TST_ENDL)
    sbc     (TST_STARTL)    ; A = TST_ENDL - TST_STARTL (C carries)
    sta     xl
    lda     (TST_ENDH)
    sbc     (TST_STARTH)    ; A = TST_ENDH - TST_STARTH - NOT(C)
    sta     xh
    inc     x               ; +1: inclusive range
    lda     xh
    sta     (BYTE_CNTH)
    lda     xl
    sta     (BYTE_CNTL)

    ;------------------------------------------------------------------
    ; 3c. Initialise pass counter
    ;------------------------------------------------------------------
    ldi     a,0x00
    sta     (PASS_NUML)

    ;------------------------------------------------------------------
    ; 4. Pass loop  (8-bit PASS_CNT, decremented after each full pass)
    ;------------------------------------------------------------------
PASS_LOOP:
    ;------------------------------------------------------------------
    ; 4a. Increment PASS_NUM and show progress
    ;------------------------------------------------------------------
    lda     (PASS_NUML)
    inc     a
    sta     (PASS_NUML)
    sjp     SHOW_PROGRESS

    ;------------------------------------------------------------------
    ; 5. Pattern loop -- 4 patterns from PAT_TABLE
    ;    Y  = pointer walking through PAT_TABLE
    ;    UL = LOP counter (4 -> 1)
    ;    PSH/POP wraps the inner write/verify phases so Y and UL survive.
    ;------------------------------------------------------------------
    ldi     yh, (PAT_TABLE)>>8
    ldi     yl, (PAT_TABLE)&0xFF
    ldi     ul, 3

PAT_LOOP:
    lin     y               ; A = current pattern, Y++
    sta     (PAT_NOW)       ; save pattern for inner loops
    psh     y               ; save pattern-table pointer
    psh     u               ; save UL loop counter

    ;------------------------------------------------------------------
    ; 5a. Write phase: fill [TST_START .. TST_END] with PAT_NOW
    ;------------------------------------------------------------------
    lda     (TST_STARTH)
    sta     xh
    lda     (TST_STARTL)
    sta     xl

WRITE_LOOP:
    lda     (PAT_NOW)
    sta     (x)
    ; Check X == TST_END  (end of region, last byte just written)
    lda     xh
    cpa     (TST_ENDH)      ; Z=1 if XH matches
    bzr     WRITE_INC       ; Z=0: XH differs, not done
    lda     xl
    cpa     (TST_ENDL)      ; Z=1 if XL also matches
    bzr     WRITE_INC       ; Z=0: same high byte but different low byte
    bch     WRITE_DONE      ; X == TST_END: finished writing
WRITE_INC:
    inc     x
    bch     WRITE_LOOP
WRITE_DONE:
    ;------------------------------------------------------------------
    ; 5b. Verify phase: read back [TST_START .. TST_END], compare PAT_NOW
    ;------------------------------------------------------------------
    lda     (TST_STARTH)
    sta     xh
    lda     (TST_STARTL)
    sta     xl

VERIFY_LOOP:
    lda     (x)             ; read byte under test
    cpa     (PAT_NOW)       ; C=1 if (X)>=pattern; Z=1 if equal
    bzr     VERIFY_FAIL     ; Z=0: mismatch -> fail
    ; Check X == TST_END
    lda     xh
    cpa     (TST_ENDH)
    bzr     VERIFY_INC
    lda     xl
    cpa     (TST_ENDL)
    bzr     VERIFY_INC
    bch     VERIFY_DONE
VERIFY_INC:
    inc     x
    bch     VERIFY_LOOP
VERIFY_DONE:
    ;------------------------------------------------------------------
    ; 5c. Check for Break key (once per pattern = 4x per pass)
    ;------------------------------------------------------------------
    vmj     0xA6            ; Z=0 if Break/ON key pressed (guide may be inverted)
    bzr     PAT_BREAK       ; Z=0 -> pressed -> exit cleanly

    ;------------------------------------------------------------------
    ; 5d. Pattern sub-loop control
    ;------------------------------------------------------------------
    pop     u               ; restore UL
    pop     y               ; restore Y (points to next pattern)
    lop     ul, PAT_LOOP    ; UL--; branch back if UL > 0

    ;------------------------------------------------------------------
    ; 6. Decrement 8-bit PASS_CNT; loop if not zero
    ;------------------------------------------------------------------
    sec                     ; C=1: no borrow bias for SBI
    lda     (PASS_CNTL)
    sbi     a,0x01          ; A = PASS_CNTL - 1
    sta     (PASS_CNTL)
    bzr     PASS_LOOP       ; not zero -> another pass
    bch     MT_SUCCESS      ; zero -> all passes done -> success

    ;------------------------------------------------------------------
    ; 7. BREAK: balance stack from PAT_LOOP, return X=3 (no message)
    ;------------------------------------------------------------------
PAT_BREAK:
    pop     u               ; discard PSH U from PAT_LOOP (balances stack)
    pop     y               ; discard PSH Y from PAT_LOOP

MT_BREAK:
    ldi     xh,0x00
    ldi     xl,0x03         ; 3 = aborted by Break key
    sec
    rtn

    ;------------------------------------------------------------------
    ; 9. SUCCESS: display "RAM test passed", hold 2 s, return X=0
    ;------------------------------------------------------------------
MT_SUCCESS:
    vej     0xF2            ; clear LCD
    ldi     a,0x00
    sta     (CURSOR_PTR)    ; cursor to column 0
    ldi     uh,(MSG_OK)>>8
    ldi     ul,(MSG_OK)&0xFF
    ldi     a,15
    vmj     0x92            ; display "RAM test passed" (15 chars) at cursor
    sjp     DELAY_2S
    ldi     xh,0x00
    ldi     xl,0x00
    sec                     ; C=1: BASIC writes X back to variable
    rtn

    ;------------------------------------------------------------------
    ; VERIFY_FAIL: save the failing address, fall into MT_FAIL (10)
    ;------------------------------------------------------------------
VERIFY_FAIL:
    pop     u               ; discard PSH U from PAT_LOOP (balances stack)
    pop     y               ; discard PSH Y from PAT_LOOP
    lda     xh
    sta     (FAIL_ADDRH)
    lda     xl
    sta     (FAIL_ADDRL)
    ; fall through to MT_FAIL

    ;------------------------------------------------------------------
    ; 10. FAIL: display "RAM test failed", hold 2 s, return X=1
    ;------------------------------------------------------------------
MT_FAIL:
    vej     0xF2            ; clear LCD
    ldi     a,0x00
    sta     (CURSOR_PTR)    ; cursor to column 0
    ldi     uh,(MSG_FAIL)>>8
    ldi     ul,(MSG_FAIL)&0xFF
    ldi     a,15
    vmj     0x92            ; display "RAM test failed" (15 chars) at cursor
    sjp     DELAY_2S
    ldi     xh,0x00
    ldi     xl,0x01
    sec
    rtn

    ;------------------------------------------------------------------
    ; 9. ZERO PASSES: return X=2, no display change
    ;------------------------------------------------------------------
MT_ZERO_PASSES:
    ldi     xh,0x00
    ldi     xl,0x02
    sec
    rtn

;==============================================================================
; BYTE_TO_HEX
;
; Converts byte in A to two ASCII hex characters, stored at [X] and [X+1].
; On return X has been advanced by 2.
;
; Entry:  A = byte to convert
;         X = destination address
; Exit:   [X]   = high nibble ASCII ('0'..'9' / 'A'..'F')
;         [X+1] = low  nibble ASCII
;         X advanced by 2
; Modified: A, X, Y (Y saved and restored internally)
;==============================================================================
BYTE_TO_HEX:
    psh     a               ; save full byte
    ; High nibble: shift right 4 (SHR fills bit7 with 0, shifts into C)
    shr
    shr
    shr
    shr                    ; A = bits 7-4 of original (high nibble)
    sjp     NIB_TO_ASCII
    sin     x               ; (X) = ASCII char, X++
    ; Low nibble
    pop     a
    ani     a,0x0F          ; A = bits 3-0 (low nibble); C unchanged but unused
    sjp     NIB_TO_ASCII
    sin     x               ; (X) = ASCII char, X++
    rtn

;==============================================================================
; NIB_TO_ASCII
;
; Converts a nibble (0-15) in A to its ASCII hex character via lookup table.
;
; Entry:  A = nibble (0-15)
; Exit:   A = ASCII character ('0'..'9' or 'A'..'F')
; Modified: A, Y (Y saved and restored)
;==============================================================================
NIB_TO_ASCII:
    psh     y
    ldi     yh,(NIB_TABLE)>>8
    ldi     yl,(NIB_TABLE)&0xFF
    adr     y               ; Y = NIB_TABLE + A  (ADR ignores input carry)
    lda     (y)             ; A = NIB_TABLE[nibble]
    pop     y
    rtn

;==============================================================================
; SHOW_PROGRESS
;
; Clears the LCD and displays the current pass status:
;   "Pass: &XX, Bytes: &YYYY"  (23 chars)
;   XX   = current pass number (PASS_NUML, 2 hex chars)
;   YYYY = number of bytes under test (BYTE_CNTH:BYTE_CNTL, 4 hex chars)
;
; Builds the entire 24-char string in DISP_BUF first, then calls VMJ $92 once.
;
; Modified: A, X, Y, U  (no stack imbalance on return)
;==============================================================================
SHOW_PROGRESS:
    vej     0xF2            ; clear LCD
    ldi     a,0x00
    sta     (CURSOR_PTR)    ; cursor to column 0

    ; X = write pointer into DISP_BUF
    ldi     xh,(DISP_BUF)>>8
    ldi     xl,(DISP_BUF)&0xFF

    ; --- Copy "Pass: &" (7 bytes) into DISP_BUF ---
    ldi     yh,(MSG_PASS)>>8
    ldi     yl,(MSG_PASS)&0xFF
    ldi     ul,6
SPRG_CP1:
    lin     y
    sin     x
    lop     ul,SPRG_CP1

    ; --- Pass number: 2 hex chars from PASS_NUML ---
    lda     (PASS_NUML)
    sjp     BYTE_TO_HEX     ; writes 2 hex chars at [X], X += 2

    ; --- Copy ", Bytes: &" (10 bytes) into DISP_BUF ---
    ldi     yh,(MSG_BYTES)>>8
    ldi     yl,(MSG_BYTES)&0xFF
    ldi     ul,9
SPRG_CP2:
    lin     y
    sin     x
    lop     ul,SPRG_CP2

    ; --- Byte count: 4 hex chars (high byte then low byte) ---
    lda     (BYTE_CNTH)
    sjp     BYTE_TO_HEX     ; writes high 2 hex chars, X += 2
    lda     (BYTE_CNTL)
    sjp     BYTE_TO_HEX     ; writes low  2 hex chars, X += 2

    ; --- Display "Pass: &XX, Bytes: &YYYY" = 23 chars ---
    ldi     uh,(DISP_BUF)>>8
    ldi     ul,(DISP_BUF)&0xFF
    ldi     a,23
    vmj     0x92

    rtn

;==============================================================================
; DELAY_2S
;
; Waits approximately 2 seconds using the ROM delay routine.
; VMJ ($AC): delay = U * 15.625 ms.  128 * 15.625 ms = 2000 ms.
; Break key may abort the delay early.
;
; Modified: U, A
;==============================================================================
DELAY_2S:
    ldi     uh,0x00
    ldi     ul,0x80         ; 128 * 15.625 ms = 2000 ms
    vmj     0xAC
    rtn

;==============================================================================
; Read-only data  (placed contiguously after code -- no .org gaps)
;==============================================================================
PAT_TABLE:
    .db     0x55, 0xAA, 0xFF, 0x00 ; four test patterns

MSG_OK:
    .db     "RAM test passed" ; 15 bytes, no terminator (length passed explicitly)

MSG_FAIL:
    .db     "RAM test failed" ; 15 bytes

MSG_PASS:
    .db     "Pass: &"       ; 7 bytes

MSG_BYTES:
    .db     ", Bytes: &"    ; 10 bytes

NIB_TABLE:
    .db     "0123456789ABCDEF"

;==============================================================================
; Uninitialised variables  (placeholder .BYTE 0; values written at runtime)
;==============================================================================
PAT_NOW: .db     0x00               ; current pattern being applied
PASS_CNTL: .db     0x00             ; remaining pass count (1..255)
TST_STARTH: .db     0x00            ; test region start address, high byte
TST_STARTL: .db     0x00            ; test region start address, low byte
TST_ENDH: .db     0x00              ; test region end address, high byte
TST_ENDL: .db     0x00              ; test region end address, low byte
FAIL_ADDRH: .db     0x00            ; first failing address, high byte
FAIL_ADDRL: .db     0x00            ; first failing address, low byte
BYTE_CNTH: .db     0x00             ; byte count of test region, high
BYTE_CNTL: .db     0x00             ; byte count of test region, low
PASS_NUML: .db     0x00             ; current pass number (1..255)
DISP_BUF: .db     0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 ; SHOW_PROGRESS: display build buffer
           .db     0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 ; (24 bytes: "Pass: &XX, Bytes: &YYYY" = 23)
           .db     0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
