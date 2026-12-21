// environment.sv
class environment #(
  parameter WIDTH_P = 8,
  parameter ROWS_P = 3,
  parameter COLS_P = 3,
  parameter ACC_WIDTH_P = (2 * WIDTH_P) + ((ROWS_P > 1) ? $clog2(ROWS_P) : 0)
);
  localparam S_WIDTH_P = ROWS_P * WIDTH_P;
  localparam M_WIDTH_P = COLS_P * ACC_WIDTH_P;

  virtual interface axis_if #(S_WIDTH_P) s_vif;
  virtual interface axis_if #(M_WIDTH_P) m_vif;

  mailbox #(transaction #(S_WIDTH_P)) s_mon2scb;
  mailbox #(transaction #(M_WIDTH_P)) m_mon2scb;

  agent #(S_WIDTH_P) s_agent;
  agent #(M_WIDTH_P) m_agent;
  scoreboard #(WIDTH_P, ROWS_P, COLS_P, ACC_WIDTH_P) scb;

  function new(
    virtual interface axis_if #(S_WIDTH_P) s_vif,
    virtual interface axis_if #(M_WIDTH_P) m_vif
  );
    this.s_vif = s_vif;
    this.m_vif = m_vif;

    s_mon2scb = new();
    m_mon2scb = new();

    s_agent = new(s_vif, s_mon2scb, 1'b0, 0);
    m_agent = new(m_vif, m_mon2scb, 1'b1, 0);
    scb = new(s_mon2scb, m_mon2scb);
  endfunction

endclass
