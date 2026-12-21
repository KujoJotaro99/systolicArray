// test.sv
class test #(
  parameter WIDTH_P = 8,
  parameter ROWS_P = 3,
  parameter COLS_P = 3,
  parameter ACC_WIDTH_P = (2 * WIDTH_P) + ((ROWS_P > 1) ? $clog2(ROWS_P) : 0)
);
  localparam S_WIDTH_P = ROWS_P * WIDTH_P;
  localparam M_WIDTH_P = COLS_P * ACC_WIDTH_P;
  localparam LATENCY_P = ROWS_P + COLS_P - 1;

  environment #(WIDTH_P, ROWS_P, COLS_P, ACC_WIDTH_P) env;
  virtual interface weight_if #(WIDTH_P, ROWS_P, COLS_P) w_vif;
  int total_tr;

  function new(
    virtual interface axis_if #(S_WIDTH_P) s_vif,
    virtual interface axis_if #(M_WIDTH_P) m_vif,
    virtual interface weight_if #(WIDTH_P, ROWS_P, COLS_P) w_vif
  );
    env = new(s_vif, m_vif);
    this.w_vif = w_vif;
    total_tr = 0;
  endfunction

  task start_env();
    w_vif.drv_cb.weight_load <= 1'b0;
    w_vif.drv_cb.weight_data <= '0;

    env.scb.run();
    fork
      env.s_agent.mon.run();
      env.s_agent.drv.run();
      env.m_agent.mon.run();
      env.m_agent.drv.run();
    join_none

    wait (w_vif.arstn === 1'b1);
    @(w_vif.drv_cb);
  endtask

  task load_weights(logic signed [WIDTH_P-1:0] w [ROWS_P][COLS_P]);
    logic [(ROWS_P*COLS_P*WIDTH_P)-1:0] packed_w;

    wait (env.scb.rd_count == total_tr);
    @(w_vif.drv_cb);

    for (int r = 0; r < ROWS_P; r++) begin
      for (int c = 0; c < COLS_P; c++) begin
        packed_w[(((r*COLS_P)+c)*WIDTH_P) +: WIDTH_P] = w[r][c];
      end
    end

    w_vif.drv_cb.weight_data <= packed_w;
    w_vif.drv_cb.weight_load <= 1'b1;
    @(w_vif.drv_cb);
    w_vif.drv_cb.weight_load <= 1'b0;
    @(w_vif.drv_cb);

    env.scb.set_weights(w);
  endtask

  task send_s(logic [S_WIDTH_P-1:0] data, int delay = 0);
    transaction #(S_WIDTH_P) tr;
    tr = new();
    tr.data = data;
    tr.delay = delay;
    env.s_agent.gen2drv.put(tr);
    @(env.s_agent.drv_done);
  endtask

  task send_m(int delay = 0);
    transaction #(M_WIDTH_P) tr;
    tr = new();
    tr.delay = delay;
    env.m_agent.gen2drv.put(tr);
    @(env.m_agent.drv_done);
  endtask

  // directed: fill pipeline to LATENCY_P then drain
  task test_fill_drain();
    logic signed [WIDTH_P-1:0] w [ROWS_P][COLS_P];
    for (int r = 0; r < ROWS_P; r++) begin
      for (int c = 0; c < COLS_P; c++) begin
        w[r][c] = (r == c) ? 1 : 0;
      end
    end
    load_weights(w);

    for (int i = 0; i < LATENCY_P; i++) begin
      send_s($urandom(), 0);
    end
    for (int i = 0; i < LATENCY_P; i++) begin
      send_m(0);
    end
    total_tr += LATENCY_P;
  endtask

  // directed: sobel-like signed weights, back-to-back
  task test_signed_weights(int n = 32);
    logic signed [WIDTH_P-1:0] w [ROWS_P][COLS_P];
    for (int r = 0; r < ROWS_P; r++) begin
      for (int c = 0; c < COLS_P; c++) begin
        if (c == 0) begin
          w[r][c] = (r == 1) ? -2 : -1;
        end else if (c == 1) begin
          w[r][c] = 0;
        end else begin
          w[r][c] = (r == 1) ? 2 : 1;
        end
      end
    end
    load_weights(w);

    fork
      for (int i = 0; i < n; i++) begin
        send_s($urandom(), 0);
      end
      for (int i = 0; i < n; i++) begin
        send_m(0);
      end
    join
    total_tr += n;
  endtask

  // directed: slow consumer to force backpressure
  task test_slow_consumer(int n = 32);
    fork
      for (int i = 0; i < n; i++) begin
        send_s($urandom(), 0);
      end
      for (int i = 0; i < n; i++) begin
        send_m(4);
      end
    join
    total_tr += n;
  endtask

  // random: random signed weights and random handshake delays
  task test_random(int n = 100);
    logic signed [WIDTH_P-1:0] w [ROWS_P][COLS_P];
    for (int r = 0; r < ROWS_P; r++) begin
      for (int c = 0; c < COLS_P; c++) begin
        w[r][c] = $urandom();
      end
    end
    load_weights(w);

    env.s_agent.gen.num_tr = n;
    env.m_agent.gen.num_tr = n;
    fork
      env.s_agent.gen.run();
      env.m_agent.gen.run();
    join
    total_tr += n;
  endtask

  task run();
    start_env();

    test_fill_drain();
    test_signed_weights(32);
    test_slow_consumer(32);
    test_random(100);

    wait (env.scb.rd_count == total_tr);
    env.scb.report();
  endtask

endclass
