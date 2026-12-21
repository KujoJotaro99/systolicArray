// tb
`include "interface.sv"
`include "pkg.sv"
`include "checker.sv"

module tb_top;

  // sim step
  timeunit 1ns;
  timeprecision 1ps;

  import pkg::*;

  localparam WIDTH_P = 8;
  localparam ROWS_P = 3;
  localparam COLS_P = 3;
  localparam ACC_WIDTH_P = (2 * WIDTH_P) + ((ROWS_P > 1) ? $clog2(ROWS_P) : 0);
  localparam S_WIDTH_P = ROWS_P * WIDTH_P;
  localparam M_WIDTH_P = COLS_P * ACC_WIDTH_P;

  logic [0:0] aclk;
  logic [0:0] arstn;

  axis_if #(
    .WIDTH_P(S_WIDTH_P)
  ) s_if_inst (
    .aclk(aclk),
    .arstn(arstn)
  );

  axis_if #(
    .WIDTH_P(M_WIDTH_P)
  ) m_if_inst (
    .aclk(aclk),
    .arstn(arstn)
  );

  weight_if #(
    .WIDTH_P(WIDTH_P),
    .ROWS_P(ROWS_P),
    .COLS_P(COLS_P)
  ) w_if_inst (
    .aclk(aclk),
    .arstn(arstn)
  );

  systolic_array #(
    .WIDTH_P(WIDTH_P),
    .ROWS_P(ROWS_P),
    .COLS_P(COLS_P),
    .ACC_WIDTH_P(ACC_WIDTH_P)
  ) dut_inst (
    .clk_i(aclk),
    .rstn_i(arstn),
    .weight_load_i(w_if_inst.weight_load),
    .weight_data_i(w_if_inst.weight_data),
    .s_axis_tdata_i(s_if_inst.axis_tdata),
    .s_axis_tvalid_i(s_if_inst.axis_tvalid),
    .s_axis_tready_o(s_if_inst.axis_tready),
    .m_axis_tdata_o(m_if_inst.axis_tdata),
    .m_axis_tvalid_o(m_if_inst.axis_tvalid),
    .m_axis_tready_i(m_if_inst.axis_tready)
  );

  bind dut_inst systolic_checker #(
    .WIDTH_P(WIDTH_P),
    .ROWS_P(ROWS_P),
    .COLS_P(COLS_P),
    .ACC_WIDTH_P(ACC_WIDTH_P)
  ) chk_inst (.*);

  initial begin
    aclk = 1'b0;
  end

  always #5 aclk = ~aclk;

  initial begin
    arstn = 1'b0;
    repeat (5) @(posedge aclk);
    arstn = 1'b1;
  end

  initial begin
    test #(WIDTH_P, ROWS_P, COLS_P, ACC_WIDTH_P) t;
    t = new(s_if_inst, m_if_inst, w_if_inst);
    t.run();
    $finish;
  end

endmodule
