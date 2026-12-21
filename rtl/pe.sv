// processing element
module pe #(
  parameter WIDTH_P = 8,
  parameter ACC_WIDTH_P = 18
) (
  // meta interface
  input logic [0:0] clk_i,
  input logic [0:0] rstn_i,

  // control
  input logic [0:0] en_i,
  input logic [0:0] weight_load_i,
  input logic signed [WIDTH_P-1:0] weight_i,

  // data stream
  input logic signed [WIDTH_P-1:0] a_i,
  input logic signed [ACC_WIDTH_P-1:0] psum_i,
  output logic signed [WIDTH_P-1:0] a_o,
  output logic signed [ACC_WIDTH_P-1:0] psum_o
);

  timeunit 1ns;
  timeprecision 1ps;

  logic signed [WIDTH_P-1:0] weight_q;
  logic signed [WIDTH_P-1:0] a_q;
  logic signed [ACC_WIDTH_P-1:0] psum_q;
  logic signed [(2*WIDTH_P)-1:0] prod_l;
  logic signed [ACC_WIDTH_P-1:0] sum_l;

  assign a_o = a_q;
  assign psum_o = psum_q;

  // multiply-accumulate
  always_comb begin
    prod_l = a_i * weight_q;
    sum_l = psum_i + ACC_WIDTH_P'(prod_l);
  end

  // load weight
  always_ff @(posedge clk_i) begin
    if (!rstn_i) begin
      weight_q <= '0;
    end else if (weight_load_i) begin
      weight_q <= weight_i;
    end
  end

  // forward activation and partial sum
  always_ff @(posedge clk_i) begin
    if (!rstn_i) begin
      a_q <= '0;
      psum_q <= '0;
    end else if (en_i) begin
      a_q <= a_i;
      psum_q <= sum_l;
    end
  end

endmodule
