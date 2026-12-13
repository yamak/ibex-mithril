/*
 * SPDX-License-Identifier: Apache-2.0
 */

// Entropy from the core's neoTRNG (Mithril ADR-0018, ADR-0019). After reset the first 16 bytes form the PAC key;
// afterwards each reseed request collects 16 fresh bytes into a seed. neoTRNG needs its enable held until it delivers,
// so the enable stays high while bytes are owed.
module mithril_entropy (
  input  logic         clk_i,
  input  logic         rst_ni,

  output logic         trng_enable_o,
  input  logic         trng_valid_i,
  input  logic [7:0]   trng_data_i,

  output logic [127:0] key_o,
  output logic         key_valid_o,

  input  logic         reseed_req_i,
  output logic [127:0] seed_o,
  output logic         seed_valid_o
);

  logic [127:0] key_q, seed_q;
  logic         key_valid_q, pending_q, seed_valid_q;
  logic [3:0]   byte_cnt_q;
  logic         take, last;

  assign trng_enable_o = ~key_valid_q | pending_q;
  assign take          = trng_enable_o & trng_valid_i;
  assign last          = take & (byte_cnt_q == 4'd15);

  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      key_q        <= '0;
      seed_q       <= '0;
      key_valid_q  <= 1'b0;
      pending_q    <= 1'b0;
      seed_valid_q <= 1'b0;
      byte_cnt_q   <= '0;
    end else begin
      seed_valid_q <= last & key_valid_q;
      if (take) begin
        byte_cnt_q <= byte_cnt_q + 4'd1;
        if (!key_valid_q) key_q  <= {key_q[119:0], trng_data_i};
        else              seed_q <= {seed_q[119:0], trng_data_i};
      end else if (seed_valid_q) begin
        seed_q <= '0;
      end
      if (last && !key_valid_q) key_valid_q <= 1'b1;
      if (last && key_valid_q)  pending_q   <= 1'b0;
      else if (key_valid_q && reseed_req_i) pending_q <= 1'b1;
    end
  end

  assign key_o        = key_q;
  assign key_valid_o  = key_valid_q;
  assign seed_o       = seed_q;
  assign seed_valid_o = seed_valid_q;

endmodule
