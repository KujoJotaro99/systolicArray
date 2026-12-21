// transaction.sv
class transaction #(parameter WIDTH_P = 8);
  static int count = 0;

  int id;
  rand int delay;

  rand logic [WIDTH_P-1:0] data;

  constraint c_delay {
    delay dist {
      0 := 60,
      [1:3] := 30,
      [4:10] := 10
    };
  }

  function void post_randomize();
    id = count++;
  endfunction

  virtual function void display(string prefix = "");
    $display("[TXN] Time: %t, Id: %d, Delay: %d, Data: %h", $time, id, delay, data);
  endfunction

  virtual function transaction #(WIDTH_P) copy();
    copy = new();
    copy.id = id;
    copy.delay = delay;
    copy.data = data;
    return copy;
  endfunction

endclass
