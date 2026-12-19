// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.
// Every routine below returns zeros, so every check fails until you replace it.

    .data
quarter:
    .word 1024
coef:
    .word 51421, 20922, 2269 # A = 51421?

    .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    srli    t0, a0, 16
    andi    t0, t0, 1
    lui     t1, 8
    addi    t1, t1, -1
    add     t1, t1, t0
    add     a0, a0, t1
    srli    a0, a0, 16
    jalr    x0, ra, 0
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    t0, a0, 11        # the half-turn bit moves to bit 0
    andi    a1, t0, 1         # a1 = 1 in the second half turn
    andi    a0, a0, 2047      # a0 = position within the half turn
    lui     t2, %hi(quarter)
    addi    t2, t2, %lo(quarter)
    lw      t1, 0(t2)         # t1 = Q, a quarter turn
    bge     t1, a0, f_ret     # at most a quarter turn needs no mirror
    add     t2, t1, t1        # t2 = a half turn
    sub     a0, t2, a0        # mirror: a half turn minus the position
f_ret:
    jalr    x0, ra, 0
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    addi    t0, x0, 0
mq_loop:
    beq     a1, x0, mq_done
    andi    t1, a1, 1
    beq     t1, x0, mq_skip
    add     t0, t0, a0
mq_skip:
    slli    a0, a0, 1
    srli    a1, a1, 1
    jal     x0, mq_loop
mq_done:
    srli    a0, t0, 15
    jalr    x0, ra, 0
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    addi    sp, sp, -16
    sw      ra, 12(sp)
    sw      s0, 8(sp)
    sw      s1, 4(sp)
    sw      s2, 0(sp)
    slli    s0, a0, 5              # s0 = u, the angle x / Q in Q15
    addi    a0, s0, 0
    addi    a1, s0, 0
    jal     ra, quiz_mulq15
    addi    s1, a0, 0              # s1 = u2
    lui     s2, %hi(coef)
    addi    s2, s2, %lo(coef)
    lw      a1, 8(s2)              # C
    addi    a0, s1, 0
    jal     ra, quiz_mulq15
    lw      t0, 4(s2)              # B
    sub     a1, t0, a0             # B minus the product
    addi    a0, s1, 0
    jal     ra, quiz_mulq15
    lw      t0, 0(s2)              # A
    sub     a1, t0, a0             # A minus the product
    addi    a0, s0, 0              # the last product of Horner's rule
    jal     ra, quiz_mulq15
    lw      s2, 0(sp)
    lw      s1, 4(sp)
    lw      s0, 8(sp)
    lw      ra, 12(sp)
    addi    sp, sp, 16
    jalr    x0, ra, 0
    .size quiz_sinq, .-quiz_sinq
