// monitor.sv
class monitor #(parameter WIDTH_P = 8);
  virtual interface axis_if #(WIDTH_P) vif;
  mailbox #(transaction #(WIDTH_P)) mon2scb;

  function new(
    virtual interface axis_if #(WIDTH_P) vif,
    mailbox #(transaction #(WIDTH_P)) mon2scb
  );
    this.vif = vif;
    this.mon2scb = mon2scb;
  endfunction

  task run();
    transaction #(WIDTH_P) tr;

    forever begin
      @(vif.mon_cb);

      if (vif.mon_cb.arstn !== 1'b1) begin
        continue;
      end

      if ((vif.mon_cb.axis_tvalid === 1'b1) && (vif.mon_cb.axis_tready === 1'b1)) begin
        tr = new();
        tr.data = vif.mon_cb.axis_tdata;
        mon2scb.put(tr);
      end
    end
  endtask

endclass
