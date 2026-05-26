SECTIONS {
    . = 0x0;          /* 课程 CPU 从 0x0 取第一条指令 */
    .text : { *(.text) }
}
