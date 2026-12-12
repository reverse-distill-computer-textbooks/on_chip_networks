`timescale 1ns/1ps
// End-to-end scoreboard: a send becomes readable after two rising edges
// (counting its acceptance edge); a popped slot is spendable only after
// the return register is consumed. No DUT pointers or counters are used.
module link_trial #(parameter integer CAP = 3)(output logic finished = 0);
  localparam integer STEPS = 6;
  logic clk = 0;
  always #5 clk = ~clk;
  logic rst_n = 0;
  logic tx_valid = 0, rx_ready = 0, tx_ready, rx_valid;
  logic [7:0] tx_data = 0, rx_data;
  credit_link #(.WIDTH(8), .DEPTH(CAP)) dut (.*);

  integer sent, received, credited, cycle;
  integer sample_cycle [0:63], pop_cycle [0:63];
  logic [7:0] sample_data [0:63];
  integer seq;
  logic pending;

  task automatic reset_trial;
    @(negedge clk);
    rst_n = 0;
    tx_valid = 0;
    rx_ready = 0;
    @(posedge clk);
    #1;
    rst_n = 1;
    sent = 0;
    received = 0;
    credited = 0;
    cycle = 0;
    pending = 0;
  endtask

  task automatic step(input logic offer, input logic consume);
    logic can_send, can_pop;
    @(negedge clk);
    // Once asserted, the source holds valid/data until handshake.
    tx_valid = pending || offer;
    tx_data = 8'(19 + sent * 37);
    rx_ready = consume;
    #1;
    while (credited < received && pop_cycle[credited] + 2 <= cycle)
      credited = credited + 1;
    can_send = (sent - credited < CAP);
    can_pop = 0;
    if (received < sent)
      can_pop = sample_cycle[received] + 2 <= cycle;
    if (tx_ready !== can_send || rx_valid !== can_pop)
      $fatal(1, "CAP=%0d trace=%0d cycle=%0d ready/valid mismatch",
             CAP, seq, cycle);
    if (can_pop && rx_data !== sample_data[received])
      $fatal(1, "CAP=%0d trace=%0d cycle=%0d FIFO order/data mismatch",
             CAP, seq, cycle);

    if (tx_valid && can_send) begin
      sample_cycle[sent] = cycle;
      sample_data[sent] = tx_data;
      sent = sent + 1;
    end
    if (rx_ready && can_pop) begin
      pop_cycle[received] = cycle;
      received = received + 1;
    end
    pending = tx_valid && !can_send;
    @(posedge clk);
    #1;
    cycle = cycle + 1;
  endtask

  initial begin
    for (seq = 0; seq < 1 << (2 * STEPS); seq = seq + 1) begin
      reset_trial();
      for (integer i = 0; i < STEPS; i = i + 1)
        step(seq[2*i], seq[2*i+1]);
      for (integer j = 0; j < 2*CAP+8; j = j + 1)
        step(0, 1);
      if (pending || sent != received || sent != credited)
        $fatal(1, "CAP=%0d trace=%0d did not drain", CAP, seq);
    end

    reset_trial();
    repeat (8) step(1, 0);
    if (sent != CAP || received != 0 || !pending)
      $fatal(1, "CAP=%0d did not stop at capacity", CAP);
    repeat (2*CAP+8) step(0, 1);
    if (pending || sent != CAP+1 || received != sent || credited != sent)
      $fatal(1, "CAP=%0d lost a flit or failed to return a credit", CAP);
    $display("CAP=%0d: %0d six-cycle offer/ready traces and fill/drain passed",
             CAP, 1 << (2 * STEPS));
    finished = 1;
  end
endmodule

module tb_credit_link;
  wire a, b, c;
  link_trial #(.CAP(1)) t1(a);
  link_trial #(.CAP(2)) t2(b);
  link_trial #(.CAP(3)) t3(c);
  initial begin
    wait (a && b && c);
    $finish;
  end
endmodule
