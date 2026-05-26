module sccomp (
    input clk,
    input rstn,
    input Int
);

  wire [31:0] instr;
  wire [31:0] PC;
  wire        MemWrite;
  wire [31:0] dm_addr, dm_din, dm_dout;
  wire [2:0] dm_ctrl;  // 数据存储器访问类型

  wire rst = ~rstn;

  // 所有 CPU 实现统一使用 top.v 中的 SCPU 端口规范。
  SCPU U_SCPU (
      .clk      (clk),
      .reset    (rst),
      .MIO_ready(1'b1),
      .inst_in  (instr),
      .Data_in  (dm_dout),
      .mem_w    (MemWrite),
      .PC_out   (PC),
      .Addr_out (dm_addr),
      .Data_out (dm_din),
      .dm_ctrl  (dm_ctrl),
      .CPU_MIO  (  /* unused */),
      .INT      (Int)
  );

  // 数据存储器。
  dm U_DM (
      .clk    (clk),       // input:  cpu clock
      .DMWr   (MemWrite),  // input:  ram write
      .addr   (dm_addr),   // input:  ram address
      .din    (dm_din),    // input:  data to ram
      .dout   (dm_dout),   // output: data from ram
      .dm_ctrl(dm_ctrl)    // input:  ram control signal
  );

  // 指令存储器，仿真时从 COE 文件加载。
  im U_IM (
      .addr(PC[11:2]),  // input:  rom address
      .dout(instr)     // output: instruction
  );

endmodule

