// agent.sv
class agent #(parameter WIDTH_P = 8);
  virtual interface axis_if #(WIDTH_P) vif;
  mailbox #(transaction #(WIDTH_P)) gen2drv;
  mailbox #(transaction #(WIDTH_P)) mon2scb;
  event drv_done;
  bit is_master;

  generator #(WIDTH_P) gen;
  driver #(WIDTH_P) drv;
  monitor #(WIDTH_P) mon;

  function new(
    virtual interface axis_if #(WIDTH_P) vif,
    mailbox #(transaction #(WIDTH_P)) mon2scb,
    bit is_master = 1'b0,
    int num_tr = 0
  );
    this.vif = vif;
    this.mon2scb = mon2scb;
    this.is_master = is_master;

    gen2drv = new(1);
    gen = new(gen2drv, drv_done, num_tr);
    drv = new(gen2drv, vif, drv_done, is_master);
    mon = new(vif, mon2scb);
  endfunction

  task run();
    fork
      mon.run();
      drv.run();
    join_none

    gen.run();
  endtask

endclass
