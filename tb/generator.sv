// generator.sv
class generator #(parameter WIDTH_P = 8);
  mailbox #(transaction #(WIDTH_P)) gen2drv;
  event drv_done;
  int num_tr;

  function new(mailbox #(transaction #(WIDTH_P)) gen2drv, event drv_done, int num_tr = 0);
    this.gen2drv = gen2drv;
    this.drv_done = drv_done;
    this.num_tr = num_tr;
  endfunction

  task run();
    transaction #(WIDTH_P) tr;
    tr = new();
    repeat (num_tr) begin
      if (!tr.randomize()) begin
        $fatal(1, "[GEN] Randomization failed");
      end
      gen2drv.put(tr.copy());
      @(drv_done);
    end
  endtask

endclass
