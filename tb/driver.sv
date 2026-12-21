// driver.sv
class driver #(parameter WIDTH_P = 8);
  mailbox #(transaction #(WIDTH_P)) gen2drv;
  virtual interface axis_if #(WIDTH_P) vif;
  event drv_done;
  bit is_master;

  function new(
    mailbox #(transaction #(WIDTH_P)) gen2drv,
    virtual interface axis_if #(WIDTH_P) vif,
    event drv_done,
    bit is_master = 1'b0
  );
    this.gen2drv = gen2drv;
    this.vif = vif;
    this.drv_done = drv_done;
    this.is_master = is_master;
  endfunction

  task run();
    transaction #(WIDTH_P) tr;

    if (!is_master) begin
      vif.s_drv_cb.axis_tvalid <= 1'b0;
      vif.s_drv_cb.axis_tdata <= '0;
      wait (vif.arstn === 1'b1);
      @(vif.s_drv_cb);

      forever begin
        gen2drv.get(tr);
        repeat (tr.delay) begin
          @(vif.s_drv_cb);
        end
        vif.s_drv_cb.axis_tvalid <= 1'b1;
        vif.s_drv_cb.axis_tdata <= tr.data;
        do begin
          @(vif.s_drv_cb);
        end while (vif.s_drv_cb.axis_tready !== 1'b1);
        vif.s_drv_cb.axis_tvalid <= 1'b0;
        -> drv_done;
      end
    end else begin
      vif.m_drv_cb.axis_tready <= 1'b0;
      wait (vif.arstn === 1'b1);
      @(vif.m_drv_cb);

      forever begin
        gen2drv.get(tr);
        repeat (tr.delay) begin
          @(vif.m_drv_cb);
        end
        vif.m_drv_cb.axis_tready <= 1'b1;
        do begin
          @(vif.m_drv_cb);
        end while (vif.m_drv_cb.axis_tvalid !== 1'b1);
        vif.m_drv_cb.axis_tready <= 1'b0;
        -> drv_done;
      end
    end
  endtask

endclass
