// One sender and one receiver, sharing a clock and synchronous active-low reset.
// A send reserves a receiver slot immediately. It enters the FIFO on the next
// edge. A pop frees the slot, but the transmitter sees that credit one edge later.
module credit_link #(
  parameter integer WIDTH = 8,
  parameter integer DEPTH = 3  // WIDTH and DEPTH must both be >= 1
) (
  input  logic             clk,
  input  logic             rst_n,
  input  logic             tx_valid,
  input  logic [WIDTH-1:0] tx_data,
  output logic             tx_ready,
  output logic             rx_valid,
  output logic [WIDTH-1:0] rx_data,
  input  logic             rx_ready
);
  localparam integer PW = (DEPTH > 1) ? $clog2(DEPTH) : 1;
  localparam integer CW = $clog2(DEPTH + 1);
  localparam logic [PW-1:0] LAST = PW'(DEPTH - 1);

  logic [WIDTH-1:0] fifo [0:DEPTH-1];
  logic [PW-1:0] rd, wr;
  logic [CW-1:0] credits, occupied;
  logic forward_valid, return_valid;
  logic [WIDTH-1:0] forward_data;
  logic send_flit, pop_flit;

  assign tx_ready = (credits != 0);
  assign rx_valid = (occupied != 0);
  assign rx_data = rx_valid ? fifo[rd] : '0;
  assign send_flit = tx_ready && tx_valid;
  assign pop_flit = rx_ready && rx_valid;

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      credits <= CW'(DEPTH);
      occupied <= '0;
      rd <= '0;
      wr <= '0;
      forward_valid <= 1'b0;
      return_valid <= 1'b0;
      forward_data <= '0;
    end else begin
      forward_valid <= send_flit;
      return_valid <= pop_flit;
      if (send_flit)
        forward_data <= tx_data;

      case ({send_flit, return_valid})
        2'b10: credits <= credits - 1'b1;
        2'b01: credits <= credits + 1'b1;
        default: ;
      endcase

      if (forward_valid) begin
        fifo[wr] <= forward_data;
        wr <= (wr == LAST) ? '0 : wr + 1'b1;
      end
      if (pop_flit)
        rd <= (rd == LAST) ? '0 : rd + 1'b1;
      case ({forward_valid, pop_flit})
        2'b10: occupied <= occupied + 1'b1;
        2'b01: occupied <= occupied - 1'b1;
        default: ;
      endcase
    end
  end
endmodule
