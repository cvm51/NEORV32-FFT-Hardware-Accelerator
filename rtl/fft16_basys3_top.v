`timescale 1ns / 1ps

module fft16_basys3_top (
    input  wire        clk,       // Basys 3 100 MHz clock
    input  wire        btnC,      // Center push button: reset
    input  wire [4:0]  sw,        // Switches
    output wire [15:0] led        // 16 LEDs
);

    // ----------------------------------
    // 1. Synchronized reset
    // ----------------------------------

    reg [1:0] rst_sync;

    always @(posedge clk or posedge btnC) begin
        if (btnC)
            rst_sync <= 2'b11;
        else
            rst_sync <= {rst_sync[0], 1'b0};
    end

    wire rst = rst_sync[1];

    // ----------------------------------
    // 2. Controller states
    // ----------------------------------

    localparam IDLE_LOAD = 2'b00;
    localparam START_FFT = 2'b01;
    localparam WAIT_FFT  = 2'b10;
    localparam FINISHED  = 2'b11;

    reg [1:0] state;
    reg [3:0] load_count;

    // ----------------------------------
    // 3. FFT input signals
    // ----------------------------------

    wire load_en;
    wire start;

    wire [3:0] load_addr;

    wire signed [15:0] load_real;
    wire signed [15:0] load_imag;

    assign load_en   = (state == IDLE_LOAD);
    assign start     = (state == START_FFT);

    assign load_addr = load_count;

    // Impulse input:
    // Sample 0 = 1000 + j0
    // Sample 1 to 15 = 0 + j0

    assign load_real = (load_count == 4'd0)
                       ? 16'sd1000 : 16'sd0;

    assign load_imag = 16'sd0;

    // ----------------------------------
    // 4. FFT output signals
    // ----------------------------------

    wire busy;
    wire done;

    wire signed [15:0] out_real;
    wire signed [15:0] out_imag;

    // ----------------------------------
    // 5. Controller FSM
    // ----------------------------------

    always @(posedge clk) begin

        if (rst) begin
            state      <= IDLE_LOAD;
            load_count <= 4'd0;
        end

        else begin

            case (state)

                IDLE_LOAD: begin

                    if (load_count == 4'd15) begin
                        load_count <= 4'd0;
                        state      <= START_FFT;
                    end

                    else begin
                        load_count <= load_count + 1'b1;
                    end

                end

                START_FFT: begin
                    state <= WAIT_FFT;
                end

                WAIT_FFT: begin
                    if (done)
                        state <= FINISHED;
                end

                FINISHED: begin
                    state <= FINISHED;
                end

                default: begin
                    state      <= IDLE_LOAD;
                    load_count <= 4'd0;
                end

            endcase

        end
    end

    // ----------------------------------
    // 6. FFT-16 core instantiation
    // ----------------------------------

    fft16_core FFT_CORE (

        .clk(clk),
        .rst(rst),

        .load_en(load_en),
        .load_addr(load_addr),
        .load_real(load_real),
        .load_imag(load_imag),

        .start(start),

        .busy(busy),
        .done(done),

        .read_addr(sw[3:0]),

        .out_real(out_real),
        .out_imag(out_imag)

    );

    // ----------------------------------
    // 7. Display FFT result on LEDs
    // ----------------------------------

    // SW[3:0] = Select FFT output bin (0 to 15)
    // SW[4]   = 0: Real output
    // SW[4]   = 1: Imaginary output

    // Display result only after FFT completion.

    assign led = (state == FINISHED)
                 ? (sw[4] ? out_imag : out_real)
                 : 16'h0000;

endmodule
