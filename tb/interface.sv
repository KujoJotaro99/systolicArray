// interface.sv
interface axis_if #(
  parameter WIDTH_P = 8
) (
  input logic [0:0] aclk,
  input logic [0:0] arstn
);

  // sim step
  timeunit 1ns;
  timeprecision 1ps;

  wire [WIDTH_P-1:0] axis_tdata;
  wire [0:0] axis_tvalid;
  wire [0:0] axis_tready;

  clocking s_drv_cb @(posedge aclk);
    default input #1step output #0;
    output axis_tdata;
    output axis_tvalid;
    input axis_tready;
  endclocking

  clocking m_drv_cb @(posedge aclk);
    default input #1step output #0;
    input axis_tdata;
    input axis_tvalid;
    output axis_tready;
  endclocking

  clocking mon_cb @(posedge aclk);
    default input #1step;
    input arstn;
    input axis_tdata;
    input axis_tvalid;
    input axis_tready;
  endclocking

endinterface

interface weight_if #(
  parameter WIDTH_P = 8,
  parameter ROWS_P = 3,
  parameter COLS_P = 3
) (
  input logic [0:0] aclk,
  input logic [0:0] arstn
);

  // sim step
  timeunit 1ns;
  timeprecision 1ps;

  logic [0:0] weight_load;
  logic [(ROWS_P*COLS_P*WIDTH_P)-1:0] weight_data;

  clocking drv_cb @(posedge aclk);
    default input #1step output #0;
    output weight_load;
    output weight_data;
  endclocking

endinterface
