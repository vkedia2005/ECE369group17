#  Fall 2026
#  Team Members:    Vasu Kedia, Noah Kramer, Luke Mccullough
#  % Effort    :    Vasu Kedia 33.3%, Noah Kramer 33.3%, Luke Mccullough 33.3%
#
# ECE369A, Lab 8 (competition) - Optimized vbsme.s
#
# Single test: Lab 7 test 5 (32x32 frame, 4x4 window).
#   Expected result: $v0 (row) = 5, $v1 (col) = 16, minimum SAD ($t7) = 0
#
# Data layout (data memory starts at address 0):
#   asize5  : word 0    (byte 0)
#   frame5  : word 4    (byte 16)
#   window5 : word 1028 (byte 4112)
#
# OPTIMIZATIONS IMPLEMENTED (Luke - Software):
#   1. Early exit after each window row (if running sum >= $t7, jump to notBetter).
#   2. Window pixels hoisted into registers once per vbsme call (Rows 0-2 in regs, Row 3 cached).
#   3. No 'mul' anywhere: row offset = r << 7 (32 cols * 4 bytes). Change to r << 8 for the
#      64x64 competition frame (64 cols * 4 bytes = 256). Lets 'mul' be removed from the ALU.
#   4. Full 4x4 loop unrolling (eliminates all inner loop counters and branch overhead).
#   5. Load scheduling: all 4 frame pixels of a row are loaded back-to-back before subtraction.
#   6. Preserves $t7 (best SAD), $v0/$v1 (best row/col), $sp = 32764 at exit, and 'exit: j exit'.

########################################################################################################################
### data
########################################################################################################################
.data
asize5: .word    32, 32, 4, 4    #i, j, k, l
frame5: .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
         .word    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
window5:   .word    10, 10, 10, 10,
            .word    10, 10, 10, 10,
            .word    10, 10, 10, 10,
            .word    10, 10, 10, 10

########################################################################################################################
### main
########################################################################################################################
.text
main:       addi    $sp, $zero, 32764       # $sp = last word of the 8192-word data memory (Requirement 6)
            addi    $sp, $sp, -4            # make space on stack
            sw      $ra, 0($sp)             # save return address
            addi    $a0, $zero, 0           # $a0 = &asize5
            addi    $a1, $zero, 16          # $a1 = &frame5
            addi    $a2, $zero, 4112        # $a2 = &window5
            jal     vbsme                   # result in $v0 (row), $v1 (col), SAD in $t7
            lw      $ra, 0($sp)             # restore return address
            addi    $sp, $sp, 4             # restore stack pointer
exit:       j       exit                    # infinite loop: end of program

#####################################################################
### vbsme
#####################################################################
# Register Map:
#   $v0, $v1 : best row, best col
#   $t7      : best SAD
#   $a1      : frame base address
#   $s1      : row stride in bytes (j * 4)
#   $s4, $s5 : current candidate (r, c)
#   $t5      : packed (bottom << 16) | top
#   $s6      : packed (right  << 16) | left
#   Window registers (hoisted once):
#     Row 0: $a0, $a3, $t8, $t9
#     Row 1: $s0, $s2, $s3, $s7
#     Row 2: $t6, $gp, $fp, $a2
#     Row 3: 0($sp), 4($sp), 8($sp), 12($sp)  (and saved $ra at 16($sp))
vbsme:      addi    $sp, $sp, -20           # allocate 5 words on stack
            sw      $ra, 16($sp)            # save main's return address

            addi    $v0, $zero, 0           # best row = 0
            addi    $v1, $zero, 0           # best col = 0

            # Read dimensions dynamically from asize (works for 32x32 and 64x64)
            lw      $t0, 0($a0)             # i = frame rows
            lw      $s1, 4($a0)             # j = frame cols
            lw      $t1, 8($a0)             # k = window rows
            lw      $t2, 12($a0)            # l = window cols

            sub     $t3, $t0, $t1           # bottom = i - k
            sub     $t4, $s1, $t2           # right  = j - l
            sll     $s1, $s1, 2             # $s1 = row stride in bytes (j * 4)

            sll     $t5, $t3, 16            # $t5 = (bottom << 16) | (top = 0)
            sll     $s6, $t4, 16            # $s6 = (right  << 16) | (left = 0)

            addi    $t7, $zero, -1          # $t7 = 0xFFFFFFFF
            srl     $t7, $t7, 1             # $t7 = 0x7FFFFFFF (largest positive int)

            # Hoist window values once per vbsme call
            lw      $a0, 0($a2)             # w[0][0]
            lw      $a3, 4($a2)             # w[0][1]
            lw      $t8, 8($a2)             # w[0][2]
            lw      $t9, 12($a2)            # w[0][3]

            lw      $s0, 16($a2)            # w[1][0]
            lw      $s2, 20($a2)            # w[1][1]
            lw      $s3, 24($a2)            # w[1][2]
            lw      $s7, 28($a2)            # w[1][3]

            lw      $t6, 32($a2)            # w[2][0]
            lw      $gp, 36($a2)            # w[2][1]
            lw      $fp, 40($a2)            # w[2][2]

            lw      $t0, 48($a2)            # w[3][0]
            lw      $t1, 52($a2)            # w[3][1]
            lw      $t2, 56($a2)            # w[3][2]
            lw      $t3, 60($a2)            # w[3][3]
            sw      $t0, 0($sp)             # cache w[3][0]
            sw      $t1, 4($sp)             # cache w[3][1]
            sw      $t2, 8($sp)             # cache w[3][2]
            sw      $t3, 12($sp)            # cache w[3][3]
            lw      $a2, 44($a2)            # w[2][3] (loaded last since $a2 held window ptr)

layer:      andi    $t0, $t5, 0xFFFF        # top
            srl     $t1, $t5, 16            # bottom
            slt     $t3, $t1, $t0           # bottom < top ?
            bne     $t3, $zero, doneAll     #   yes -> every position visited

            andi    $t2, $s6, 0xFFFF        # left
            srl     $t4, $s6, 16            # right
            slt     $t3, $t4, $t2           # right < left ?
            bne     $t3, $zero, doneAll     #   yes -> every position visited

            add     $s4, $t0, $zero         # r = top
            add     $s5, $t2, $zero         # c = left

goRight:    jal     checkPos
            addi    $s5, $s5, 1             # c++
            srl     $t4, $s6, 16            # right
            slt     $t3, $t4, $s5           # right < c ?
            beq     $t3, $zero, goRight     #   no -> keep going right
            add     $s5, $t4, $zero         # c = right
            andi    $t0, $t5, 0xFFFF        # top
            addi    $s4, $t0, 1             # r = top + 1

goDown:     srl     $t1, $t5, 16            # bottom
            slt     $t3, $t1, $s4           # bottom < r ?
            bne     $t3, $zero, doneDown    #   yes -> leg finished
            jal     checkPos
            addi    $s4, $s4, 1             # r++
            j       goDown

doneDown:   andi    $t0, $t5, 0xFFFF        # top
            srl     $t1, $t5, 16            # bottom
            slt     $t3, $t0, $t1           # top < bottom ?
            beq     $t3, $zero, doneLeft    #   no -> layer is one row tall
            add     $s4, $t1, $zero         # r = bottom
            srl     $t4, $s6, 16            # right
            addi    $s5, $t4, -1            # c = right - 1

goLeft:     andi    $t2, $s6, 0xFFFF        # left
            slt     $t3, $s5, $t2           # c < left ?
            bne     $t3, $zero, doneLeft    #   yes -> leg finished
            jal     checkPos
            addi    $s5, $s5, -1            # c--
            j       goLeft

doneLeft:   andi    $t2, $s6, 0xFFFF        # left
            srl     $t4, $s6, 16            # right
            slt     $t3, $t2, $t4           # left < right ?
            beq     $t3, $zero, shrink      #   no -> layer is one col wide
            add     $s5, $t2, $zero         # c = left
            srl     $t1, $t5, 16            # bottom
            addi    $s4, $t1, -1            # r = bottom - 1

goUp:       andi    $t0, $t5, 0xFFFF        # top
            slt     $t3, $t0, $s4           # top < r ?
            beq     $t3, $zero, shrink      #   no -> reached the top
            jal     checkPos
            addi    $s4, $s4, -1            # r--
            j       goUp

shrink:     addi    $t5, $t5, 1             # top++
            addi    $t0, $zero, -1          # $t0 = 0xFFFFFFFF (-1)
            sll     $t0, $t0, 16            # $t0 = 0xFFFF0000 (-1 in upper 16 bits)
            add     $t5, $t5, $t0           # bottom--
            addi    $s6, $s6, 1             # left++
            add     $s6, $s6, $t0           # right--
            j       layer

doneAll:    lw      $ra, 16($sp)            # restore main's return address
            addi    $sp, $sp, 20            # restore $sp back to 32760 (main restores to 32764)
            jr      $ra

#####################################################################
### checkPos (Unrolled 4x4, Load-Scheduled, Row-Stride, Early Exit)
#####################################################################
# Computes SAD at (r, c) = ($s4, $s5).
# Uses $t4 as the frame row pointer (starts at &frame[r][c], advances by +$s1 per row).
# Uses $t0-$t3 for scheduled loads & pixel differences; accumulates running sum into a temp
# Wait: we need 5 temps ($t0-$t3 for 4 loads + 1 for running sum + 1 for frame ptr = 6 regs).
# Notice $ra is NOT overwritten inside checkPos, and $sp+0..12 is unused until Row 3, OR we
# compute sum across $t0-$t3 cleanly after loading all 4 pixels!
# Even better: load all 4 pixels into $t0, $t1, $t2, $t3, compute |diff| in-place in $t0..$t3,
# and sum them into $t0! That requires ZERO extra registers!
checkPos:   sll     $t4, $s4, 7             # r * row_stride: 32 cols*4 = 128 = 2^7  (USE 8 FOR 64x64 COMPETITION)
            sll     $t0, $s5, 2             # c * 4 (bytes)
            add     $t4, $t4, $t0           # byte offset of (r, c)
            add     $t4, $t4, $a1           # $t4 = &frame[r][c]

            # ---------------- ROW 0 ----------------
            # Load all 4 pixels back-to-back first so no load result is used immediately
            lw      $t0, 0($t4)             # f[0][0]
            lw      $t1, 4($t4)             # f[0][1]
            lw      $t2, 8($t4)             # f[0][2]
            lw      $t3, 12($t4)            # f[0][3]

            # NOTE FOR NOAH'S CUSTOM INSTRUCTION:
            # Once absdiff is ready, each 3-line sub/bgez/sub block below becomes 1 line:
            #   absdiff $t0, $t0, $a0
            sub     $t0, $t0, $a0            # d0 = f[0][0] - w[0][0]
            sub     $t1, $t1, $a3            # d1 = f[0][1] - w[0][1]
            sub     $t2, $t2, $t8            # d2 = f[0][2] - w[0][2]
            sub     $t3, $t3, $t9            # d3 = f[0][3] - w[0][3]
            # (all 4 subtracts first, so no bgez waits on the sub right before it)
            bgez    $t0, r0_n1
            sub     $t0, $zero, $t0
r0_n1:      bgez    $t1, r0_n2
            sub     $t1, $zero, $t1
r0_n2:      bgez    $t2, r0_n3
            sub     $t2, $zero, $t2
r0_n3:      bgez    $t3, r0_n4
            sub     $t3, $zero, $t3
r0_n4:      add     $t0, $t0, $t1           # row0_sum = d0 + d1
            add     $t2, $t2, $t3           # d2 + d3
            add     $t0, $t0, $t2           # $t0 = running sum after Row 0

            # Early Exit Check 1: if sum >= best ($t7), abort immediately
            slt     $t1, $t0, $t7           # running sum < best ?
            beq     $t1, $zero, notBetter

            # ---------------- ROW 1 ----------------
            add     $t4, $t4, $s1           # advance frame pointer by +row_stride
            sw      $t0, -4($sp)            # save running sum across 4-register load burst
            lw      $t0, 0($t4)             # f[1][0]
            lw      $t1, 4($t4)             # f[1][1]
            lw      $t2, 8($t4)             # f[1][2]
            lw      $t3, 12($t4)            # f[1][3]

            sub     $t0, $t0, $s0            # d0 = f[1][0] - w[1][0]
            sub     $t1, $t1, $s2            # d1 = f[1][1] - w[1][1]
            sub     $t2, $t2, $s3            # d2 = f[1][2] - w[1][2]
            sub     $t3, $t3, $s7            # d3 = f[1][3] - w[1][3]
            # (all 4 subtracts first, so no bgez waits on the sub right before it)
            bgez    $t0, r1_n1
            sub     $t0, $zero, $t0
r1_n1:      bgez    $t1, r1_n2
            sub     $t1, $zero, $t1
r1_n2:      bgez    $t2, r1_n3
            sub     $t2, $zero, $t2
r1_n3:      bgez    $t3, r1_n4
            sub     $t3, $zero, $t3
r1_n4:      add     $t0, $t0, $t1
            add     $t2, $t2, $t3
            lw      $t1, -4($sp)            # reload previous running sum
            add     $t0, $t0, $t2
            add     $t0, $t0, $t1           # $t0 = running sum after Row 1

            # Early Exit Check 2
            slt     $t1, $t0, $t7
            beq     $t1, $zero, notBetter

            # ---------------- ROW 2 ----------------
            add     $t4, $t4, $s1           # advance frame pointer by +row_stride
            sw      $t0, -4($sp)            # save running sum
            lw      $t0, 0($t4)             # f[2][0]
            lw      $t1, 4($t4)             # f[2][1]
            lw      $t2, 8($t4)             # f[2][2]
            lw      $t3, 12($t4)            # f[2][3]

            sub     $t0, $t0, $t6            # d0 = f[2][0] - w[2][0]
            sub     $t1, $t1, $gp            # d1 = f[2][1] - w[2][1]
            sub     $t2, $t2, $fp            # d2 = f[2][2] - w[2][2]
            sub     $t3, $t3, $a2            # d3 = f[2][3] - w[2][3]
            # (all 4 subtracts first, so no bgez waits on the sub right before it)
            bgez    $t0, r2_n1
            sub     $t0, $zero, $t0
r2_n1:      bgez    $t1, r2_n2
            sub     $t1, $zero, $t1
r2_n2:      bgez    $t2, r2_n3
            sub     $t2, $zero, $t2
r2_n3:      bgez    $t3, r2_n4
            sub     $t3, $zero, $t3
r2_n4:      add     $t0, $t0, $t1
            add     $t2, $t2, $t3
            lw      $t1, -4($sp)            # reload previous running sum
            add     $t0, $t0, $t2
            add     $t0, $t0, $t1           # $t0 = running sum after Row 2

            # Early Exit Check 3
            slt     $t1, $t0, $t7
            beq     $t1, $zero, notBetter

            # ---------------- ROW 3 ----------------
            add     $t4, $t4, $s1           # advance frame pointer by +row_stride
            sw      $t0, -4($sp)            # save running sum
            lw      $t0, 0($t4)             # f[3][0]
            lw      $t1, 4($t4)             # f[3][1]
            lw      $t2, 8($t4)             # f[3][2]
            lw      $t3, 12($t4)            # f[3][3]

            lw      $t4, 0($sp)             # w[3][0]
            sub     $t0, $t0, $t4
            bgez    $t0, r3_p0
            sub     $t0, $zero, $t0
r3_p0:      lw      $t4, 4($sp)             # w[3][1]
            sub     $t1, $t1, $t4
            bgez    $t1, r3_p1
            sub     $t1, $zero, $t1
r3_p1:      lw      $t4, 8($sp)             # w[3][2]
            sub     $t2, $t2, $t4
            bgez    $t2, r3_p2
            sub     $t2, $zero, $t2
r3_p2:      lw      $t4, 12($sp)            # w[3][3]
            sub     $t3, $t3, $t4
            bgez    $t3, r3_p3
            sub     $t3, $zero, $t3
r3_p3:      add     $t0, $t0, $t1
            add     $t2, $t2, $t3
            lw      $t1, -4($sp)            # reload previous running sum
            add     $t0, $t0, $t2
            add     $t0, $t0, $t1           # $t0 = final 16-pixel SAD

            # Final check: sum < best ($t7) ?
            slt     $t1, $t0, $t7
            beq     $t1, $zero, notBetter
            add     $t7, $t0, $zero         # best SAD = sum
            add     $v0, $s4, $zero         # best row = r
            add     $v1, $s5, $zero         # best col = c

notBetter:  jr      $ra
