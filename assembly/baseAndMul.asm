# ============================================================
# Local keyboard/VGA test program (Extended 12 Cases with MUL/DIV)
# Base address: 0x4000
# Memory layout:
#   Base + 0x0 : case number n (0 到 11)
#   Base + 0x4 : operand A
#   Base + 0x8 : operand B
#   Base + 0xC : result
# ============================================================

init:
      lui   x3, 4              # x3/gp = 0x4000 (数据内存基准地址)
      la    x4, done           # x4/tp = done 标签地址，runner会读取x4

wait_loop:
      lw    x5, 0(x3)          # x5 = case number
      addi  x28, x0, -1        # x28 = 0xFFFFFFFF
      beq   x5, x28, wait_loop # wait
      
      lw    x6, 4(x3)          # x6 = operand A
      lw    x7, 8(x3)          # x7 = operand B

      # ---- case 分支判定 (0 到 11) ----
      beq   x5, x0, case0      # 0: AND
      addi  x29, x0, 1
      beq   x5, x29, case1     # 1: SLL
      addi  x29, x0, 2
      beq   x5, x29, case2     # 2: SRA
      addi  x29, x0, 3
      beq   x5, x29, case3     # 3: LUI + ADD
      addi  x29, x0, 4
      beq   x5, x29, case4     # 4: JAL + AUIPC
      addi  x29, x0, 5
      beq   x5, x29, case5     # 5: JAL + JALR
      addi  x29, x0, 6
      beq   x5, x29, case6     # 6: Fibonacci
      addi  x29, x0, 7
      beq   x5, x29, case7     # 7: Count 1s
      addi  x29, x0, 8
      beq   x5, x29, case8     # 8: Float16 Type
      addi  x29, x0, 9
      beq   x5, x29, case9     # 9: Float16 Quantize To Q3.4
      addi  x29, x0, 10
      beq   x5, x29, case10    # 10: MUL (新加：乘法)
      addi  x29, x0, 11
      beq   x5, x29, case11    # 11: DIV (新加：除法)

      # 未知 case 默认返回 0
      addi  x10, x0, 0         
      j     done

# ============================================================
# 用例 0 到 9 保持不变
# ============================================================
case0:
      and   x10, x6, x7
      j     done

case1:
      sll   x10, x6, x7
      j     done

case2:
      sra   x10, x6, x7
      j     done

case3:
      lui   x12, 0x12345
      add   x10, x12, x6
      j     done

case4:
      jal   x1, jal_target4
jal_target4:
      auipc x12, 0x12345
      sub   x10, x12, x1
      add   x10, x10, x6
      j     done

case5:
      # -------- 核心跳转：把下一条指令 (j done) 的地址存入 x1，并跳到 jal_target5 --------
      jal   x1, jal_target5    
      j     done               # 3. jalr 正确返回后，会跳到这里，进而走向统一出口

jal_target5:
      # -------- 模拟表格中的：add s3, t1, t2 --------
      # 此时 x6 = operand A, x7 = operand B
      add   x10, x6, x7        # 1. 计算 A + B，结果存入 x10

      # -------- 函数返回：利用 x1 寄存器直接弹回 --------
      # 此时 x1 内部的值就是指令 "j done" 的物理 PC 地址
      jalr  x0, 0(x1)          # 2. 跳转回 x1 对应的地址，且不保存返回地址到 x0

case6:
      mv    x12, x6
      beq   x12, x0, fib_0
      addi  x13, x0, 1
      beq   x12, x13, fib_1
      addi  x14, x0, 0
      addi  x15, x0, 1
fib_loop:
      add   x10, x14, x15
      mv    x14, x15
      mv    x15, x10
      addi  x12, x12, -1
      addi  x29, x0, 1
      bne   x12, x29, fib_loop
      j     done
fib_0:
      addi  x10, x0, 0
      j     done
fib_1:
      addi  x10, x0, 1
      j     done

case7:
      andi  x12, x6, 0xFF
      addi  x10, x0, 0
count_loop:
      beq   x12, x0, done
      andi  x13, x12, 1
      add   x10, x10, x13
      srli  x12, x12, 1
      j     count_loop

case8:
      srli  x12, x6, 10
      andi  x12, x12, 0x1F
      andi  x13, x6, 0x3FF
      addi  x14, x0, 0x1F
      beq   x12, x14, exp_max
      beq   x12, x0, exp_zero
      addi  x10, x0, 3
      j     done
exp_max:
      beq   x13, x0, is_inf
      addi  x10, x0, 2
      j     done
is_inf:
      addi  x10, x0, 1
      j     done
exp_zero:
      beq   x13, x0, is_zero
      addi  x10, x0, 4
      j     done
is_zero:
      addi  x10, x0, 0
      j     done

case9:
      srli  x12, x6, 15
      srli  x13, x6, 10
      andi  x13, x13, 0x1F
      andi  x14, x6, 0x3FF
      addi  x15, x13, -15      
      beq   x13, x0, q_zero
      ori   x14, x14, 0x400
      addi  x16, x15, -6      
      blt   x16, x0, shift_right
      sll   x17, x14, x16      
      j     apply_sign
shift_right:
      sub   x16, x0, x16       
      srl   x17, x14, x16      
apply_sign:
      andi  x17, x17, 0x7F     
      beq   x12, x0, q_done    
      not   x17, x17
      addi  x17, x17, 1
      andi  x17, x17, 0xFF     
q_done:
      mv    x10, x17           
      j     done
q_zero:
      addi  x10, x0, 0
      j     done

# ============================================================
# 新加：用例 10: MUL 乘法 (低 32 位结果)
# ============================================================
case10:
      mul   x10, x6, x7        # 执行乘法，x10 = x6 * x7
      j     done               # 此时 CPU 内部会自动触发 Stall 挂起

# ============================================================
# 新加：用例 11: DIV 除法 (有符号商)
# ============================================================
case11:
      div   x10, x6, x7        # 执行除法，x10 = x6 / x7
      j     done               # 同样地，CPU 会完美暂停并等待 32 周期

# ============================================================
# 统一写回出口
# ============================================================
done:
      sw    x10, 0xC(x3)       # 将最终结果 x10 写入 DMem[0x400C]
      sw    x28, 0(x3)         # 将 DMem[0x4000] 还原为 0xFFFFFFFF (握手信号)
      j     wait_loop          # 回到主循环等待下一次运行