// scoreboard.sv
class scoreboard #(
  parameter WIDTH_P = 8,
  parameter ROWS_P = 3,
  parameter COLS_P = 3,
  parameter ACC_WIDTH_P = (2 * WIDTH_P) + ((ROWS_P > 1) ? $clog2(ROWS_P) : 0)
);
  localparam S_WIDTH_P = ROWS_P * WIDTH_P;
  localparam M_WIDTH_P = COLS_P * ACC_WIDTH_P;

  mailbox #(transaction #(S_WIDTH_P)) s_mon2scb;
  mailbox #(transaction #(M_WIDTH_P)) m_mon2scb;

  logic signed [WIDTH_P-1:0] weights [ROWS_P][COLS_P];
  logic [M_WIDTH_P-1:0] exp_q[$];

  int pass_count;
  int fail_count;
  int wr_count;
  int rd_count;

  function new(
    mailbox #(transaction #(S_WIDTH_P)) s_mon2scb,
    mailbox #(transaction #(M_WIDTH_P)) m_mon2scb
  );
    this.s_mon2scb = s_mon2scb;
    this.m_mon2scb = m_mon2scb;
    pass_count = 0;
    fail_count = 0;
    wr_count = 0;
    rd_count = 0;
    for (int r = 0; r < ROWS_P; r++) begin
      for (int c = 0; c < COLS_P; c++) begin
        weights[r][c] = '0;
      end
    end
  endfunction

  function void set_weights(logic signed [WIDTH_P-1:0] w [ROWS_P][COLS_P]);
    for (int r = 0; r < ROWS_P; r++) begin
      for (int c = 0; c < COLS_P; c++) begin
        weights[r][c] = w[r][c];
      end
    end
  endfunction

  task run();
    fork
      run_s();
      run_m();
    join_none
  endtask

  task run_s();
    transaction #(S_WIDTH_P) tr;
    logic signed [WIDTH_P-1:0] a_vec [ROWS_P];
    logic signed [ACC_WIDTH_P-1:0] acc;
    logic [M_WIDTH_P-1:0] exp_packed;

    forever begin
      s_mon2scb.get(tr);
      for (int r = 0; r < ROWS_P; r++) begin
        a_vec[r] = tr.data[(r*WIDTH_P) +: WIDTH_P];
      end

      for (int c = 0; c < COLS_P; c++) begin
        acc = '0;
        for (int r = 0; r < ROWS_P; r++) begin
          acc = acc + (a_vec[r] * weights[r][c]);
        end
        exp_packed[(c*ACC_WIDTH_P) +: ACC_WIDTH_P] = acc;
      end

      exp_q.push_back(exp_packed);
      wr_count++;
    end
  endtask

  task run_m();
    transaction #(M_WIDTH_P) tr;
    logic [M_WIDTH_P-1:0] exp_data;

    forever begin
      m_mon2scb.get(tr);
      rd_count++;
      if (exp_q.size() == 0) begin
        $error("[SCB] Unexpected output @ %0t: got=0x%0h", $time, tr.data);
        fail_count++;
      end else begin
        exp_data = exp_q.pop_front();
        if (tr.data !== exp_data) begin
          $error("[SCB] Mismatch @ %0t: exp=0x%0h got=0x%0h", $time, exp_data, tr.data);
          fail_count++;
        end else begin
          pass_count++;
        end
      end
    end
  endtask

  function void report();
    $display("[SCB] Inputs: %0d, Outputs: %0d, Pass: %0d, Fail: %0d, Remaining: %0d",
      wr_count, rd_count, pass_count, fail_count, exp_q.size());
    if ((fail_count == 0) && (exp_q.size() == 0) && (wr_count == rd_count)) begin
      $display("[SCB] TEST PASSED");
    end else begin
      $error("[SCB] TEST FAILED");
    end
  endfunction

endclass
