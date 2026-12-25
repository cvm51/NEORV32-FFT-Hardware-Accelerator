
`timescale 1ns / 1ps

module fft16_butterfly (
    input wire clk,
    input wire rst,
    input wire start,

    input wire signed [15:0] ar,
    input wire signed [15:0] ai,
    input wire signed [15:0] br,
    input wire signed [15:0] bi,

    input wire signed [15:0] wr,
    input wire signed [15:0] wi,

    output reg valid,

    output reg signed [15:0] yr,
    output reg signed [15:0] yi,
    output reg signed [15:0] zr,
    output reg signed [15:0] zi
);

    // Stage 1: Complex multiplication

    reg signed [31:0] mult_rr_s1;
    reg signed [31:0] mult_ii_s1;
    reg signed [31:0] mult_ri_s1;
    reg signed [31:0] mult_ir_s1;

    reg signed [15:0] ar_s1;
    reg signed [15:0] ai_s1;
    reg signed [15:0] br_s1;
    reg signed [15:0] bi_s1;

    reg unity_s1;
    reg valid_s1;

    // Explicit 33-bit intermediate arithmetic
    wire signed [32:0] product_real;
    wire signed [32:0] product_imag;

    assign product_real =
        {mult_rr_s1[31], mult_rr_s1} -
        {mult_ii_s1[31], mult_ii_s1};

    assign product_imag =
        {mult_ri_s1[31], mult_ri_s1} +
        {mult_ir_s1[31], mult_ir_s1};

    // Stage 2

    reg signed [15:0] ar_s2;
    reg signed [15:0] ai_s2;
    reg signed [15:0] tr_s2;
    reg signed [15:0] ti_s2;

    reg valid_s2;

    // Stage 3

    always @(posedge clk) begin

        if (rst) begin

            valid_s1 <= 1'b0;
            valid_s2 <= 1'b0;
            valid    <= 1'b0;

            mult_rr_s1 <= 0;
            mult_ii_s1 <= 0;
            mult_ri_s1 <= 0;
            mult_ir_s1 <= 0;

            ar_s1 <= 0;
            ai_s1 <= 0;
            br_s1 <= 0;
            bi_s1 <= 0;

            unity_s1 <= 0;

            ar_s2 <= 0;
            ai_s2 <= 0;
            tr_s2 <= 0;
            ti_s2 <= 0;

            yr <= 0;
            yi <= 0;
            zr <= 0;
            zi <= 0;

        end else begin

            valid_s1 <= start;
            valid_s2 <= valid_s1;
            valid    <= valid_s2;

            // Stage 1
            if (start) begin

                mult_rr_s1 <= br * wr;
                mult_ii_s1 <= bi * wi;
                mult_ri_s1 <= br * wi;
                mult_ir_s1 <= bi * wr;

                ar_s1 <= ar;
                ai_s1 <= ai;
                br_s1 <= br;
                bi_s1 <= bi;

                unity_s1 <=
                    (wr == 16'sd32767) &&
                    (wi == 16'sd0);

            end

            // Stage 2
            if (valid_s1) begin

                ar_s2 <= ar_s1;
                ai_s2 <= ai_s1;

                if (unity_s1) begin
                    tr_s2 <= br_s1;
                    ti_s2 <= bi_s1;
                end else begin
                    tr_s2 <= product_real[30:15];
                    ti_s2 <= product_imag[30:15];
                end

            end

            // Stage 3
            if (valid_s2) begin

                yr <= ar_s2 + tr_s2;
                yi <= ai_s2 + ti_s2;

                zr <= ar_s2 - tr_s2;
                zi <= ai_s2 - ti_s2;

            end

        end
    end

endmodule
