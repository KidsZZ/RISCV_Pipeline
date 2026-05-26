// 指令存储器：仿真时直接从 asmcoe/out 下的 COE 文件加载指令。
module im (
    input  [11:2] addr,
    output [31:0] dout
);

  reg [31:0] ROM[1023:0];

  integer init_index;
  string coe_file;

  initial begin
    // 先填充 nop，避免 COE 比 ROM 小时读到 X 干扰波形判断。
    for (init_index = 0; init_index < 1024; init_index = init_index + 1) begin
      ROM[init_index] = 32'h00000013;
    end

    if (!$value$plusargs("COE=%s", coe_file)) begin
      $display("错误: 未传入 +COE=xxx.coe，请通过根目录 Makefile 的 COE 变量指定");
      $finish;
    end

    load_coe(coe_file);
  end

  function is_hex_char;
    input integer ch;
    begin
      is_hex_char = (ch >= "0" && ch <= "9") ||
                    (ch >= "a" && ch <= "f") ||
                    (ch >= "A" && ch <= "F");
    end
  endfunction

  function [3:0] hex_value;
    input integer ch;
    begin
      if (ch >= "0" && ch <= "9") begin
        hex_value = ch - "0";
      end else if (ch >= "a" && ch <= "f") begin
        hex_value = ch - "a" + 4'd10;
      end else begin
        hex_value = ch - "A" + 4'd10;
      end
    end
  endfunction

  task automatic load_coe;
    input string path;
    integer fd;
    integer ch;
    integer word_count;
    integer token_len;
    reg [31:0] token_word;
    begin
      fd = $fopen(path, "r");
      if (fd == 0) begin
        $display("错误: 无法打开 COE 文件: %s", path);
        $finish;
      end

      word_count = 0;
      token_len = 0;
      token_word = 32'b0;

      while (!$feof(fd)) begin
        ch = $fgetc(fd);
        if (is_hex_char(ch)) begin
          token_word = (token_word << 4) | hex_value(ch);
          token_len = token_len + 1;
        end else begin
          if (token_len == 8 && word_count < 1024) begin
            ROM[word_count] = token_word;
            word_count = word_count + 1;
          end
          token_len = 0;
          token_word = 32'b0;
        end
      end

      if (token_len == 8 && word_count < 1024) begin
        ROM[word_count] = token_word;
        word_count = word_count + 1;
      end

      $fclose(fd);
      $display("IM: 从 %s 加载 %0d 条指令", path, word_count);
    end
  endtask

  assign dout = ROM[addr];  // word aligned
endmodule
