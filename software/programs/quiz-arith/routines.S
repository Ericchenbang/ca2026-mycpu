// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    bgeu    a0, a1, m_go     # keep the smaller operand in a1
    xor     a0, a0, a1
    xor     a1, a1, a0
    xor     a0, a0, a1
m_go:
    addi    t0, x0, 0
    beq     a1, x0, m_done
m_loop:
    andi    t1, a1, 1
    beq     t1, x0, m_skip
    add     t0, t0, a0
m_skip:
    slli    a0, a0, 1
    srli    a1, a1, 1
    bne     a1, x0, m_loop   # repeat while bits remain
m_done:
    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    addi    sp, sp, -16
    sw      ra, 4(sp)
    sw      s0, 0(sp)
    xor     s0, a0, a1       # bit 31 of s0 is the sign of the product
    srai    t0, a0, 31
    xor     a0, a0, t0
    sub     a0, a0, t0               # |a|
    srai    t0, a1, 31
    xor     a1, a1, t0
    sub     a1, a1, t0               # |b|
    jal     ra, quiz_mulu
    lui     t0, 4            # t0 = 0x4000, half of the result's unit
    add     a0, a0, t0
    srli    a0, a0, 15
    bge     s0, x0, q_pos
    sub     a0, x0, a0
q_pos:
    lw      s0, 0(sp)
    lw      ra, 4(sp)
    addi    sp, sp, 16
    jalr    x0, ra, 0
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    addi    t0, x0, 0       # quotient
    addi    t1, x0, 1       # quotient bit that goes with d
align:
    blt     a1, x0, step    # bit 31 of d is set: cannot shift further
    bgeu    a1, a0, step    # d >= n: no further shift needed
    slli    a1, a1, 1
    slli    t1, t1, 1
    jal     x0, align
step:
    bltu    a0, a1, skip    # n < d: this quotient bit stays 0
    sub     a0, a0, a1
    or      t0, t0, t1
skip:
    srli    a1, a1, 1
    srli    t1, t1, 1
    bne     t1, x0, step
    addi    a1, a0, 0
    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    addi    t0, x0, 0       # res
    lui     t1, 0x40000     # bit = 4^15
i_fit:
    bgeu    a0, t1, i_go    # skip the powers of 4 above x
    srli    t1, t1, 2
    jal     x0, i_fit
i_go:
    beq     t1, x0, i_done
    add     t2, t0, t1      # trial = res + bit
    srli    t0, t0, 1       # every pass halves the scale of res
    bltu    a0, t2, i_next  # x < trial (unsigned): bit not in root
    sub     a0, a0, t2
    add     t0, t0, t1
i_next:
    srli    t1, t1, 2
    jal     x0, i_go
i_done:
    addi    a1, a0, 0
    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    slt     t0, a0, a1           # 1 if a < b, else 0
    sub     t0, x0, t0           # 0 or -1: a mask
    xor     t1, a0, a1
    and     t1, t1, t0
    xor     a0, a1, t1
    jalr    x0, ra, 0
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    addi    a1, x0, 0            # count
    srli    t0, a0, 16           # the top 16 bits
    bne     t0, x0, c8
    slli    a0, a0, 16
    addi    a1, a1, 16
c8:
    srli    t0, a0, 24           # the top 8 bits
    bne     t0, x0, c4
    slli    a0, a0, 8
    addi    a1, a1, 8
c4:
    srli    t0, a0, 28
    bne     t0, x0, c2
    slli    a0, a0, 4
    addi    a1, a1, 4
c2:
    srli    t0, a0, 30
    bne     t0, x0, c1
    slli    a0, a0, 2
    addi    a1, a1, 2
c1:
    srli    t0, a0, 31
    bne     t0, x0, cdone
    addi    a1, a1, 1
cdone:
    addi    a0, a1, 0
    jalr    x0, ra, 0
    .size quiz_clz5, .-quiz_clz5
