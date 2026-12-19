// SPDX-License-Identifier: MIT
// quiz-enc: write the instruction builders of Problem A of the quiz here, in RV32I
// assembly. The contracts are in quiz-enc.h; the checks in main.c say what each
// routine must return, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); the arguments are in a0, a1, ... and the word comes back in a0; s0 to
// s11 and sp must come back as they were; a routine may call another one of this file.
// Every routine below returns zero, so every check fails until you replace it.

    .text

    .globl quiz_mk_i
    .type quiz_mk_i, @function
quiz_mk_i:                      # a0 = opcode, a1 = funct3, a2 = rd, a3 = rs1, a4 = imm (12 bits)
    # opcode -> [6:0]
    slli    t0, a0, 25
    srli    t0, t0, 25

    # funct3 -> [14:12]
    slli    t1, a1, 29
    srli    t1, t1, 29
    slli    t1, t1, 12
    or      t0, t0, t1

    # rd -> [11:7]
    slli    t1, a2, 27
    srli    t1, t1, 27
    slli    t1, t1, 7
    or      t0, t0, t1

    # rs1 -> [19:15]
    slli    t1, a3, 27
    srli    t1, t1, 27
    slli    t1, t1, 15
    or      t0, t0, t1

    # imm[11:0] -> [31:20]
    slli    t1, a4, 20
    or      t0, t0, t1

    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_mk_i, .-quiz_mk_i

    .globl quiz_mk_s
    .type quiz_mk_s, @function
quiz_mk_s:                      # a0 = funct3, a1 = rs1, a2 = rs2, a3 = imm (-2048 to 2047)
    # opcode = 0x23
    addi    t0, x0, 35

    # funct3 -> [14:12]
    slli    t1, a0, 29
    srli    t1, t1, 29
    slli    t1, t1, 12
    or      t0, t0, t1

    # rs1 -> [19:15]
    slli    t1, a1, 27
    srli    t1, t1, 27
    slli    t1, t1, 15
    or      t0, t0, t1

    # rs2 -> [24:20]
    slli    t1, a2, 27
    srli    t1, t1, 27
    slli    t1, t1, 20
    or      t0, t0, t1

    # imm[4:0] -> [11:7]
    slli    t1, a3, 27
    srli    t1, t1, 27
    slli    t1, t1, 7
    or      t0, t0, t1

    # imm[11:5] -> [31:25]
    srli    t1, a3, 5
    slli    t1, t1, 25
    or      t0, t0, t1

    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_mk_s, .-quiz_mk_s

    .globl quiz_mk_b
    .type quiz_mk_b, @function
quiz_mk_b:                      # a0 = funct3, a1 = rs1, a2 = rs2, a3 = off (even, -4096 to 4094)
    slli    t0, a0, 12          # funct3 to bits 14 to 12
    slli    t1, a1, 15          # rs1 to bits 19 to 15
    or      t0, t0, t1
    slli    t1, a2, 20          # rs2 to bits 24 to 20
    or      t0, t0, t1
    ori     t0, t0, 99          # opcode of the branch group
    slli    t1, a3, 19          # bit 12 of the offset lands at bit 31
    lui     t2, 0x80000         # mask for that field
    and     t1, t1, t2
    or      t0, t0, t1
    slli    t1, a3, 20  # offset bits 10 to 5 land at bits 30 to 25
    lui     t2, 0x7E000         # mask for that field
    and     t1, t1, t2
    or      t0, t0, t1
    andi    t1, a3, 30          # mask for bits 4 to 1 of the offset
    slli    t1, t1, 7           # they land at bits 11 to 8
    or      t0, t0, t1
    srli    t1, a3, 4           # bit 11 of the offset lands at bit 7
    andi    t1, t1, 128
    or      t0, t0, t1
    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_mk_b, .-quiz_mk_b

    .globl quiz_mk_j
    .type quiz_mk_j, @function
quiz_mk_j:                      # a0 = rd, a1 = off (even, -1048576 to 1048574)
    # opcode = 0x6F
    addi    t0, x0, 111

    # rd -> [11:7]
    slli    t1, a0, 27
    srli    t1, t1, 27
    slli    t1, t1, 7
    or      t0, t0, t1

    # off[20] -> bit 31
    srli    t1, a1, 20
    andi    t1, t1, 1
    slli    t1, t1, 31
    or      t0, t0, t1

    # off[10:1] -> bits [30:21]
    srli    t1, a1, 1
    slli    t1, t1, 22
    srli    t1, t1, 1
    or      t0, t0, t1

    # off[11] -> bit 20
    srli    t1, a1, 11
    andi    t1, t1, 1
    slli    t1, t1, 20
    or      t0, t0, t1

    # off[19:12] -> bits [19:12]
    srli    t1, a1, 12
    andi    t1, t1, 255
    slli    t1, t1, 12
    or      t0, t0, t1

    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_mk_j, .-quiz_mk_j

    .globl quiz_mk_u
    .type quiz_mk_u, @function
quiz_mk_u:                      # a0 = opcode (lui 0x37, auipc 0x17), a1 = rd, a2 = imm20
    # opcode -> [6:0]
    slli    t0, a0, 25
    srli    t0, t0, 25

    # rd -> [11:7]
    slli    t1, a1, 27
    srli    t1, t1, 27
    slli    t1, t1, 7
    or      t0, t0, t1

    # imm20 -> [31:12]
    slli    t1, a2, 12
    or      t0, t0, t1

    addi    a0, t0, 0
    jalr    x0, ra, 0
    .size quiz_mk_u, .-quiz_mk_u
