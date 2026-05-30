.section .text
.globl _start

# Batch TestCase Verify memory map:
#   Base+0  = case id, later overwritten with 0xFFFFFFFF done flag
#   Base+4  = operand A
#   Base+8  = operand B
#   Base+C  = result
# This project uses Base = 0x00004000 in local_diff_runner.sv.
_start:
    jal  x4, setup_done
setup_done:
    addi x4, x4, done - setup_done

    lui  x3, 0x4
    lw   x5, 0(x3)
    lw   x6, 4(x3)
    lw   x7, 8(x3)

    addi x8, x0, 0
    beq  x5, x8, case0
    addi x8, x0, 1
    beq  x5, x8, case1
    addi x8, x0, 2
    beq  x5, x8, case2
    addi x8, x0, 3
    beq  x5, x8, case3

unknown_case:
    addi x9, x0, 0
    jal  x0, write_result

case0:
    add  x9, x6, x7
    sub  x9, x9, x7
    add  x9, x9, x6
    jal  x0, write_result

case1:
    sw   x6, 16(x3)
    lw   x10, 16(x3)
    add  x11, x10, x7
    add  x9, x11, x0
    jal  x0, write_result

case2:
    sub  x10, x6, x7
    beq  x10, x0, case2_equal
    addi x9, x0, 0x22
    jal  x0, write_result
case2_equal:
    addi x9, x0, 0x11
    jal  x0, write_result

case3:
    addi x9, x0, 0
    addi x10, x0, 1
    blt  x6, x10, write_result
case3_loop:
    add  x9, x9, x10
    addi x10, x10, 1
    bge  x6, x10, case3_loop
    jal  x0, write_result

write_result:
    sw   x9, 12(x3)
done:
    addi x11, x0, -1
    sw   x11, 0(x3)
halt:
    jal  x0, halt
