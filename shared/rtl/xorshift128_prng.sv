/*
 * Copyright (c) 2025 Yusuf Yamak <yamakyusuf@gmail.com>
 *
 * SPDX-License-Identifier: Apache-2.0
 */

/**
 * \brief 128-bit Xorshift Pseudo-Random Number Generator
 *
 * Implements a simple xorshift128 PRNG for generating pseudo-random numbers.
 * Periodically reseeded with complete 128-bit seeds (mithril_entropy).
 *
 * Ports:
 *  - clk_i: Clock
 *  - rst_ni: Active-low reset
 *  - enable_i: Enable PRNG operation
 *  - seed_i: 128-bit seed, XORed into the state
 *  - seed_valid_i: seed_i is complete (one cycle)
 *  - random_o: 128-bit random output
 */
module xorshift128_prng (
    input  logic        clk_i,
    input  logic        rst_ni,
    input  logic        enable_i,
    input  logic [127:0] seed_i,
    input  logic        seed_valid_i,
    output logic [127:0] random_o
);

    logic [127:0] state_q, state_d;
    logic [127:0] xorshift_next, advanced, mixed;

    always_comb begin
        logic [127:0] t;
        t = state_q ^ (state_q << 11);
        xorshift_next = (state_q >> 8) ^ t ^ (t >> 19);
    end

    // A complete seed is XORed in while the PRNG keeps advancing; zero is the xorshift fixed point (ADR-0018).
    assign advanced = enable_i ? xorshift_next : state_q;
    assign mixed    = advanced ^ seed_i;
    assign state_d  = (seed_valid_i && mixed != '0) ? mixed : advanced;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            state_q <= 128'hDEADBEEF_CAFEBABE_DEADC0DE_12345678;
        end else begin
            state_q <= state_d;
        end
    end

    assign random_o = state_q;

endmodule
