// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    slli    t0, a0, 10       # p * 1024
    slli    t1, a0, 7        # p * 128
    add     t0, t0, t1
    slli    t1, a0, 5        # p * 32
    add     t0, t0, t1
    slli    t1, a0, 3        # p * 8
    add     t0, t0, t1
    slli    t1, a0, 2        # p * 4
    add     t0, t0, t1
    add     a0, t0, a0       # p * 1197
    add     a0, a0, a1       # + o
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7        # i * 128
    slli    t1, a0, 1        # i * 2
    add     t0, t0, t1       # i * 130

    lui     t1, %hi(quiz_states)
    addi    t1, t1, %lo(quiz_states)
    add     a0, t0, t1
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    # Calculate destination address: quiz_states + dst * 130
    slli    t0, a0, 7
    slli    t1, a0, 1
    add     t0, t0, t1
    lui     t1, %hi(quiz_states)
    addi    t1, t1, %lo(quiz_states)
    add     t0, t0, t1       # t0 = destination address

    # Calculate source address: quiz_states + src * 130
    slli    t2, a1, 7
    slli    t3, a1, 1
    add     t2, t2, t3
    add     t2, t2, t1       # t2 = source address

    # Copy 32 words = 128 bytes
    li      t3, 32
1:
    lw      t4, 0(t2)
    sw      t4, 0(t0)
    addi    t0, t0, 4
    addi    t2, t2, 4
    addi    t3, t3, -1
    bnez    t3, 1b

    # Copy the remaining 2 bytes
    lh      t4, 0(t2)
    sh      t4, 0(t0)

    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    # t0 = |b|
    # t1 = sign of b: 0 means positive, 1 means negative
    # t2 = accumulated result
    # t3 = current shifted multiplicand
    mv      t0, a1
    li      t1, 0
    bgez    t0, 1f
    sub     t0, x0, t0
    li      t1, 1
1:
    li      t2, 0
    mv      t3, a0

2:
    beqz    t0, 3f
    andi    t4, t0, 1
    beqz    t4, 4f
    add     t2, t2, t3
4:
    slli    t3, t3, 1
    srli    t0, t0, 1
    jal     x0, 2b

3:
    beqz    t1, 5f
    sub     t2, x0, t2
5:
    mv      a0, t2
    ret
    .size quiz_mul16, .-quiz_mul16

    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    # Save ra and callee-saved registers
    addi    sp, sp, -32
    sw      ra, 28(sp)
    sw      s0, 24(sp)
    sw      s1, 20(sp)
    sw      s2, 16(sp)
    sw      s3, 12(sp)
    sw      s4, 8(sp)
    sw      s5, 4(sp)
    sw      s6, 0(sp)

    mv      s0, a0              # s0 = u
    mv      s2, a1              # s2 = address of W[0]

    # Initial output sum = B2 << 12
    lh      s1, 48(s2)
    slli    s1, s1, 12

    addi    s3, s2, 16          # end of W array
    addi    s5, s2, 50          # address of TAB[0]

    li      s4, 32767           # maximum table coordinate

n_lp:
    # --------------------------------------------------------
    # z = ((W[j] * u) >> 12) + B[j]
    # --------------------------------------------------------
    lh      a0, 0(s2)           # W[j]
    mv      a1, s0              # u
    jal     ra, quiz_mul16

    srai    a0, a0, 12
    lh      t0, 16(s2)          # B[j]
    add     a0, a0, t0          # z

    # --------------------------------------------------------
    # Clamp z + 16384 to [0, 32767]
    # --------------------------------------------------------
    lui     t0, 4               # 16384
    add     t1, a0, t0

    # t1 = max(t1, 0)
    slt     t2, t1, x0
    addi    t2, t2, -1
    and     t1, t1, t2

    # t1 = min(t1, 32767)
    sub     t2, t1, s4
    srai    t3, t2, 31
    and     t2, t2, t3
    add     t1, t2, s4

    # --------------------------------------------------------
    # Linear interpolation:
    #
    # i = t1 >> 10
    # f = t1 & 1023
    #
    # activation =
    # TAB[i] + ((TAB[i+1] - TAB[i]) * f >> 10)
    # --------------------------------------------------------
    srli    t2, t1, 10          # i
    slli    t2, t2, 1           # i * 2 bytes
    add     t2, t2, s5          # address of TAB[i]

    lh      s6, 0(t2)           # TAB[i]
    lh      t3, 2(t2)           # TAB[i+1]

    sub     a0, t3, s6          # TAB[i+1] - TAB[i]
    andi    a1, t1, 1023        # f

    jal     ra, quiz_mul16
    srai    a0, a0, 10

    add     a1, s6, a0          # activation

    # --------------------------------------------------------
    # sum += V[j] * activation
    # --------------------------------------------------------
    lh      a0, 32(s2)          # V[j]
    jal     ra, quiz_mul16

    add     s1, s1, a0

    # Next hidden unit
    addi    s2, s2, 2
    bne     s2, s3, n_lp

    # Output conversion from Q8.24 to Q4.12
    srai    a0, s1, 12

    # Restore registers
    lw      ra, 28(sp)
    lw      s0, 24(sp)
    lw      s1, 20(sp)
    lw      s2, 16(sp)
    lw      s3, 12(sp)
    lw      s4, 8(sp)
    lw      s5, 4(sp)
    lw      s6, 0(sp)
    addi    sp, sp, 32
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    beqz    a0, 2f

    # Allocate this call's stack frame
    addi    sp, sp, -16
    sw      ra, 12(sp)
    sw      a0, 8(sp)        # save n
    sw      a1, 4(sp)        # save x

    # Recursive call: dfs(n - 1, x)
    addi    a0, a0, -1
    jal     ra, quiz_dfs

    # Add x ^ n to the recursive result
    lw      t0, 8(sp)        # original n
    lw      t1, 4(sp)        # original x
    xor     t1, t1, t0
    add     a0, a0, t1

    # Restore this call's stack frame
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret

2:
    # Base case: dfs(0, x) = x
    mv      a0, a1
    ret
    .size quiz_dfs, .-quiz_dfs
