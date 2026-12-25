
`timescale 1ns / 1ps

module fft16_core (

    input wire clk,
    input wire rst,

    // =====================================
    // INPUT INTERFACE
    // =====================================

    input wire load_en,
    input wire [3:0] load_addr,

    input wire signed [15:0] load_real,
    input wire signed [15:0] load_imag,

    // =====================================
    // CONTROL INTERFACE
    // =====================================

    input wire start,
    output reg busy,
    output reg done,

    // =====================================
    // OUTPUT INTERFACE
    // =====================================

    input wire [3:0] read_addr,

    output wire signed [15:0] out_real,
    output wire signed [15:0] out_imag

);

    // =====================================
    // 1. FFT DATA MEMORY
    // =====================================

    reg signed [15:0] real_mem [0:15];
    reg signed [15:0] imag_mem [0:15];

    // =====================================
    // 2. CONTROLLER STATES
    // =====================================

    localparam CORE_IDLE  = 2'b00;
    localparam CORE_ISSUE = 2'b01;
    localparam CORE_WAIT  = 2'b10;

    reg [1:0] core_state;

    // =====================================
    // 3. FFT STAGE CONTROL
    // =====================================

    reg [2:0] stage;

    reg [4:0] group_base;

    reg [3:0] j;

    reg [4:0] half_size;
    reg [4:0] group_size;

    // =====================================
    // 4. ADDRESS CONTROL
    // =====================================

    reg [3:0] addr_a;
    reg [3:0] addr_b;

    reg [3:0] tw_addr;

    integer i;

    // =====================================
    // 5. BIT REVERSAL FUNCTION
    // =====================================

    function [3:0] bit_reverse;

        input [3:0] value;

        begin

            bit_reverse = {
                value[0],
                value[1],
                value[2],
                value[3]
            };

        end

    endfunction

    // =====================================
    // 6. ADDRESS AND TWIDDLE CALCULATION
    // =====================================

    always @(*) begin

        half_size = 5'd1 << stage;

        group_size = half_size << 1;

        addr_a = group_base + j;

        addr_b = addr_a + half_size;

        tw_addr = j << (3 - stage);

    end

    // =====================================
    // 7. TWIDDLE ROM
    // =====================================

    wire signed [15:0] tw_real;
    wire signed [15:0] tw_imag;

    fft16_twiddle_rom TWIDDLE (

        .address(tw_addr),

        .tw_real(tw_real),
        .tw_imag(tw_imag)

    );

    // =====================================
    // 8. PIPELINED BUTTERFLY SIGNALS
    // =====================================

    wire bf_start;

    wire bf_valid;

    wire signed [15:0] yr;
    wire signed [15:0] yi;

    wire signed [15:0] zr;
    wire signed [15:0] zi;

    // Issue one butterfly in CORE_ISSUE state
    assign bf_start = (core_state == CORE_ISSUE);

    // =====================================
    // 9. PIPELINED BUTTERFLY INSTANCE
    // =====================================

    fft16_butterfly BUTTERFLY (

        .clk(clk),

        .rst(rst),

        .start(bf_start),

        .ar(real_mem[addr_a]),
        .ai(imag_mem[addr_a]),

        .br(real_mem[addr_b]),
        .bi(imag_mem[addr_b]),

        .wr(tw_real),
        .wi(tw_imag),

        .valid(bf_valid),

        .yr(yr),
        .yi(yi),

        .zr(zr),
        .zi(zi)

    );

    // =====================================
    // 10. OUTPUT READ PORT
    // =====================================

    assign out_real = real_mem[read_addr];

    assign out_imag = imag_mem[read_addr];

    // =====================================
    // 11. MAIN FFT CONTROLLER
    // =====================================

    always @(posedge clk) begin

        if (rst) begin

            busy <= 1'b0;

            done <= 1'b0;

            core_state <= CORE_IDLE;

            stage <= 3'd0;

            group_base <= 5'd0;

            j <= 4'd0;

            // Clear FFT memory
            for (i = 0; i < 16; i = i + 1) begin

                real_mem[i] <= 16'sd0;

                imag_mem[i] <= 16'sd0;

            end

        end

        else begin

            // Default done pulse
            done <= 1'b0;

            case (core_state)

                // =================================
                // STATE 1: IDLE / INPUT LOADING
                // =================================

                CORE_IDLE: begin

                    busy <= 1'b0;

                    // Load input in bit-reversed order
                    if (load_en && !busy) begin

                        real_mem[bit_reverse(load_addr)]
                            <= load_real;

                        imag_mem[bit_reverse(load_addr)]
                            <= load_imag;

                    end

                    // Start FFT
                    if (start && !busy) begin

                        busy <= 1'b1;

                        stage <= 3'd0;

                        group_base <= 5'd0;

                        j <= 4'd0;

                        core_state <= CORE_ISSUE;

                    end

                end

                // =================================
                // STATE 2: ISSUE BUTTERFLY
                // =================================

                CORE_ISSUE: begin

                    // Butterfly captures input at this clock edge
                    // and starts its three-stage pipeline.

                    core_state <= CORE_WAIT;

                end

                // =================================
                // STATE 3: WAIT FOR VALID RESULT
                // =================================

                CORE_WAIT: begin

                    if (bf_valid) begin

                        // Write first butterfly result
                        real_mem[addr_a] <= yr;

                        imag_mem[addr_a] <= yi;

                        // Write second butterfly result
                        real_mem[addr_b] <= zr;

                        imag_mem[addr_b] <= zi;

                        // =================================
                        // NEXT BUTTERFLY
                        // =================================

                        if (j == (half_size - 1'b1)) begin

                            j <= 4'd0;

                            // =================================
                            // NEXT GROUP
                            // =================================

                            if ((group_base + group_size) < 5'd16) begin

                                group_base <=
                                    group_base + group_size;

                                core_state <= CORE_ISSUE;

                            end

                            // =================================
                            // NEXT FFT STAGE
                            // =================================

                            else begin

                                group_base <= 5'd0;

                                if (stage == 3'd3) begin

                                    // All FFT operations completed

                                    busy <= 1'b0;

                                    done <= 1'b1;

                                    core_state <= CORE_IDLE;

                                end

                                else begin

                                    stage <= stage + 1'b1;

                                    core_state <= CORE_ISSUE;

                                end

                            end

                        end

                        // =================================
                        // NEXT J INDEX
                        // =================================

                        else begin

                            j <= j + 1'b1;

                            core_state <= CORE_ISSUE;

                        end

                    end

                end

                // =================================
                // DEFAULT STATE
                // =================================

                default: begin

                    busy <= 1'b0;

                    done <= 1'b0;

                    stage <= 3'd0;

                    group_base <= 5'd0;

                    j <= 4'd0;

                    core_state <= CORE_IDLE;

                end

            endcase

        end

    end

endmodule

