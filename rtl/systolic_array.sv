// systolic_array
module systolic_array #(
  parameter WIDTH_P = 8,
  parameter ROWS_P = 3,
  parameter COLS_P = 3,
  parameter ACC_WIDTH_P = (2 * WIDTH_P) + ((ROWS_P > 1) ? $clog2(ROWS_P) : 0)
) (
  // meta interface
  input logic [0:0] clk_i,
  input logic [0:0] rstn_i,

  // weight load
  input logic [0:0] weight_load_i,
  input logic [(ROWS_P*COLS_P*WIDTH_P)-1:0] weight_data_i,

  // input stream
  input logic [(ROWS_P*WIDTH_P)-1:0] s_axis_tdata_i,
  input logic [0:0] s_axis_tvalid_i,
  output logic [0:0] s_axis_tready_o,

  // output stream
  output logic [(COLS_P*ACC_WIDTH_P)-1:0] m_axis_tdata_o,
  output logic [0:0] m_axis_tvalid_o,
  input logic [0:0] m_axis_tready_i
);

  timeunit 1ns;
  timeprecision 1ps;

  localparam LATENCY_P = ROWS_P + COLS_P - 1;

  logic [0:0] advance_l;
  logic [0:0] s_hs_l;
  logic [LATENCY_P-1:0] valid_pipe_q;

  logic signed [WIDTH_P-1:0] a_grid_l [0:ROWS_P-1][0:COLS_P];
  logic signed [ACC_WIDTH_P-1:0] psum_grid_l [0:ROWS_P][0:COLS_P-1];

  assign m_axis_tvalid_o = valid_pipe_q[LATENCY_P-1];
  assign advance_l = !m_axis_tvalid_o || m_axis_tready_i;
  assign s_axis_tready_o = advance_l && !weight_load_i;
  assign s_hs_l = s_axis_tvalid_i && s_axis_tready_o;

  // input skew registers
  genvar r, c;
  generate
    for (r = 0; r < ROWS_P; r++) begin : gen_row_skew
      if (r == 0) begin : gen_no_skew
        assign a_grid_l[0][0] = s_axis_tdata_i[0 +: WIDTH_P];
      end else begin : gen_skew
        logic signed [WIDTH_P-1:0] skew_q [0:r-1];

        always_ff @(posedge clk_i) begin
          if (!rstn_i) begin
            for (int s = 0; s < r; s++) begin
              skew_q[s] <= '0;
            end
          end else if (advance_l) begin
            skew_q[0] <= s_axis_tdata_i[(r*WIDTH_P) +: WIDTH_P];
            for (int s = 1; s < r; s++) begin
              skew_q[s] <= skew_q[s-1];
            end
          end
        end

        assign a_grid_l[r][0] = skew_q[r-1];
      end
    end

    // top partial sum boundary
    for (c = 0; c < COLS_P; c++) begin : gen_top_psum
      assign psum_grid_l[0][c] = '0;
    end

    // pe grid
    for (r = 0; r < ROWS_P; r++) begin : gen_pe_row
      for (c = 0; c < COLS_P; c++) begin : gen_pe_col
        localparam W_IDX_P = ((r * COLS_P) + c) * WIDTH_P;

        pe #(
          .WIDTH_P(WIDTH_P),
          .ACC_WIDTH_P(ACC_WIDTH_P)
        ) pe_inst (
          .clk_i(clk_i),
          .rstn_i(rstn_i),
          .en_i(advance_l),
          .weight_load_i(weight_load_i),
          .weight_i(weight_data_i[W_IDX_P +: WIDTH_P]),
          .a_i(a_grid_l[r][c]),
          .psum_i(psum_grid_l[r][c]),
          .a_o(a_grid_l[r][c+1]),
          .psum_o(psum_grid_l[r+1][c])
        );
      end
    end

    // output deskew registers
    for (c = 0; c < COLS_P; c++) begin : gen_col_deskew
      localparam DESKEW_P = COLS_P - 1 - c;

      if (DESKEW_P == 0) begin : gen_no_deskew
        assign m_axis_tdata_o[(c*ACC_WIDTH_P) +: ACC_WIDTH_P] = psum_grid_l[ROWS_P][c];
      end else begin : gen_deskew
        logic signed [ACC_WIDTH_P-1:0] deskew_q [0:DESKEW_P-1];

        always_ff @(posedge clk_i) begin
          if (!rstn_i) begin
            for (int d = 0; d < DESKEW_P; d++) begin
              deskew_q[d] <= '0;
            end
          end else if (advance_l) begin
            deskew_q[0] <= psum_grid_l[ROWS_P][c];
            for (int d = 1; d < DESKEW_P; d++) begin
              deskew_q[d] <= deskew_q[d-1];
            end
          end
        end

        assign m_axis_tdata_o[(c*ACC_WIDTH_P) +: ACC_WIDTH_P] = deskew_q[DESKEW_P-1];
      end
    end
  endgenerate

  // valid pipeline
  always_ff @(posedge clk_i) begin
    if (!rstn_i) begin
      valid_pipe_q <= '0;
    end else if (advance_l) begin
      valid_pipe_q[0] <= s_hs_l;
      for (int i = 1; i < LATENCY_P; i++) begin
        valid_pipe_q[i] <= valid_pipe_q[i-1];
      end
    end
  end

endmodule
