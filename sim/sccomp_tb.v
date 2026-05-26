
// testbench for simulation
module sccomp_tb ();

  reg clk, rstn, Int;

`ifndef STOP_INSTR
  localparam stop_instr = 200;
`else
  localparam stop_instr = `STOP_INSTR;
`endif

  // 实例化待测 SoC 顶层。
  sccomp U_SCCOMP (
      .clk (clk),
      .rstn(rstn),
      .Int(Int)
  );

  integer foutput;
  integer counter = 0;
  integer i;
  string vcd_file;
  string results_file;

  initial begin
    // 添加 VCD 波形记录，路径由 Makefile 通过 plusarg 传入。
    if (!$value$plusargs("VCD=%s", vcd_file)) begin
      vcd_file = "dump.vcd";
    end
    if (!$value$plusargs("RESULTS=%s", results_file)) begin
      results_file = "results.txt";
    end

    $dumpfile(vcd_file);
    $dumpvars(0, sccomp_tb);

    foutput = $fopen(results_file, "w");
    clk = 1;
    rstn = 1;
    Int = 0;
    #5;
    rstn = 0;
    #20;
    rstn = 1;
    // #100;
    // Int = 1;
    // #100;
    // Int = 0;
  end

  always begin
    #(50) clk = ~clk;

    if (clk == 1'b1) begin

      if (counter == stop_instr) begin
        counter = counter + 1;
        $fdisplay(foutput, "----------------------------------------");
        $fdisplay(foutput, "PC        : %08h", U_SCCOMP.PC);
        $fdisplay(foutput, "STOP_NUM  : %08h", (U_SCCOMP.PC) / 4);
        $fdisplay(foutput, "INSTR     : %08h", U_SCCOMP.instr);
        $fdisplay(foutput, "----------------------------------------");
        $fdisplay(foutput, "DATA MEMORY (dmem first 16 words):");
        for (i = 0; i < 16; i = i + 4) begin
          $fdisplay(foutput, " [%02h]: %08h  [%02h]: %08h  [%02h]: %08h  [%02h]: %08h", i * 4,
                    U_SCCOMP.U_DM.dmem[i], (i + 1) * 4, U_SCCOMP.U_DM.dmem[i+1], (i + 2) * 4,
                    U_SCCOMP.U_DM.dmem[i+2], (i + 3) * 4, U_SCCOMP.U_DM.dmem[i+3]);
        end
        $fdisplay(foutput, "----------------------------------------\n");
        $fclose(foutput);
        $finish;
      end else begin
        counter = counter + 1;
      end
    end
  end  //end always

endmodule
