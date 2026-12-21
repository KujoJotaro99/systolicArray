// checker.sv
module systolic_checker #(
  parameter WIDTH_P = 8,
  parameter ROWS_P = 3,
  parameter COLS_P = 3,
  parameter ACC_WIDTH_P = (2 * WIDTH_P) + ((ROWS_P > 1) ? $clog2(ROWS_P) : 0)
) (
  input logic [0:0] clk_i,
  input logic [0:0] rstn_i,
  input logic [0:0] weight_load_i,
  input logic [(ROWS_P*WIDTH_P)-1:0] s_axis_tdata_i,
  input logic [0:0] s_axis_tvalid_i,
  input logic [0:0] s_axis_tready_o,
  input logic [(COLS_P*ACC_WIDTH_P)-1:0] m_axis_tdata_o,
  input logic [0:0] m_axis_tvalid_o,
  input logic [0:0] m_axis_tready_i
);

  // sim step
  timeunit 1ns;
  timeprecision 1ps;

  localparam LATENCY_P = ROWS_P + COLS_P - 1;

  logic [0:0] s_hs;
  logic [0:0] m_hs;
  int in_flight_cnt;

  assign s_hs = s_axis_tvalid_i && s_axis_tready_o;
  assign m_hs = m_axis_tvalid_o && m_axis_tready_i;

  always_ff @(posedge clk_i) begin
    if (!rstn_i) begin
      in_flight_cnt <= 0;
    end else begin
      case ({s_hs, m_hs})
        2'b10: in_flight_cnt <= in_flight_cnt + 1;
        2'b01: in_flight_cnt <= in_flight_cnt - 1;
        default: in_flight_cnt <= in_flight_cnt;
      endcase
    end
  end

  // pipeline bounds
  property p_no_overflow;
    @(posedge clk_i) disable iff (!rstn_i)
    in_flight_cnt <= LATENCY_P;
  endproperty
  a_no_overflow: assert property (p_no_overflow)
    else $error("[CHK] In-flight count %0d exceeds LATENCY_P=%0d", in_flight_cnt, LATENCY_P);

  property p_empty_not_valid;
    @(posedge clk_i) disable iff (!rstn_i)
    (in_flight_cnt == 0) |-> !m_axis_tvalid_o;
  endproperty
  a_empty_not_valid: assert property (p_empty_not_valid)
    else $error("[CHK] m_axis_tvalid_o high with no in-flight data");

  // weight load blocks input acceptance
  property p_wload_not_ready;
    @(posedge clk_i) disable iff (!rstn_i)
    weight_load_i |-> !s_axis_tready_o;
  endproperty
  a_wload_not_ready: assert property (p_wload_not_ready)
    else $error("[CHK] s_axis_tready_o high during weight_load_i");

  // axis stability
  property p_m_stable;
    @(posedge clk_i) disable iff (!rstn_i)
    (m_axis_tvalid_o && !m_axis_tready_i) |=> (m_axis_tvalid_o && $stable(m_axis_tdata_o));
  endproperty
  a_m_stable: assert property (p_m_stable)
    else $error("[CHK] m_axis_tvalid_o/tdata changed while stalled");

  property p_s_stable;
    @(posedge clk_i) disable iff (!rstn_i)
    (s_axis_tvalid_i && !s_axis_tready_o) |=> (s_axis_tvalid_i && $stable(s_axis_tdata_i));
  endproperty
  a_s_stable: assert property (p_s_stable)
    else $error("[CHK] s_axis_tvalid_i/tdata changed while stalled");

  // unknown check
  property p_no_x;
    @(posedge clk_i) disable iff (!rstn_i)
    !$isunknown({weight_load_i, s_axis_tvalid_i, s_axis_tready_o, m_axis_tvalid_o, m_axis_tready_i});
  endproperty
  a_no_x: assert property (p_no_x)
    else $error("[CHK] Unknown value on control signals");

  // coverage
  covergroup cg_systolic @(posedge clk_i);
    option.per_instance = 1;

    cp_in_flight: coverpoint in_flight_cnt iff (rstn_i) {
      bins empty = {0};
      bins mid = {[1:LATENCY_P-1]};
      bins full = {LATENCY_P};
    }

    cp_s_hs: coverpoint s_hs iff (rstn_i);
    cp_m_hs: coverpoint m_hs iff (rstn_i);
    cx_rw: cross cp_s_hs, cp_m_hs;

    cp_s_stall: coverpoint (s_axis_tvalid_i && !s_axis_tready_o) iff (rstn_i) {
      bins stalled = {1'b1};
    }

    cp_m_stall: coverpoint (m_axis_tvalid_o && !m_axis_tready_i) iff (rstn_i) {
      bins stalled = {1'b1};
    }

    cp_wload: coverpoint weight_load_i iff (rstn_i) {
      bins loaded = {1'b1};
    }
  endgroup

  cg_systolic cg_inst = new();

  final begin
    $display("[CHK] Functional coverage: %0.2f%%", cg_inst.get_inst_coverage());
  end

endmodule
