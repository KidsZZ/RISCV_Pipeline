.globl testac2 
.section .text
testac2:
    lui sp, 0x1 # 设置栈顶指针
    addi x0, x0, 0 # 中断测试主程序
    lui   x4,0xF0000
    addi x4, x4, 0x004 # 计数器端口f0000004
    lui x3, 0xf8000 # 计数初值
    sw    x3,0(x4)
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    ecall
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    jal 0x20
    addi x0, x0, 0 # ecall入口地址
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi x0, x0, 0 
    addi	sp,sp,-12
    sw	x4,4(sp)
    sw	x3,8(sp)
    lui   x4,0xe0000
    lui   x3,0x1
    sw    x3,0(x4)
    lw    x3,8(sp)
    lw    x4,4(sp)
    addi	sp,sp,12
    sret
    addi x0, x0, 0 # 非法指令入口地址
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0 
    addi	sp,sp,-12
    sw	x4,4(sp)
    sw	x3,8(sp)
    lui   x4,0xe0000
    lui   x3,0x2
    sw    x3,0(x4)
    lw    x3,8(sp)
    lw    x4,4(sp)
    addi	sp,sp,12
    sret
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0 # 外部中断入口地址(时钟)
    addi	sp,sp,-12
    sw	x4,4(sp)
    sw	x3,8(sp)
    lui   x4,0xe0000
    lui   x3,0x3
    sw    x3,0(x4)
    lui   x4,0xF0000
    addi x4, x4, 0x004 # 计数器端口f0000004
    lui x3, 0xf8000 # 计数初值
    sw    x3,0(x4)
    lw    x3,8(sp)
    lw    x4,4(sp)
    addi	sp,sp,12
    sret




