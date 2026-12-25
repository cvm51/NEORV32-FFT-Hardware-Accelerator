
`timescale 1ns / 1ps

module tb_fft16_core;

    reg clk;
    reg rst;

    reg load_en;
    reg [3:0] load_addr;

    reg signed [15:0] load_real;
    reg signed [15:0] load_imag;

    reg start;
    reg [3:0] read_addr;

    wire busy;
    wire done;

    wire signed [15:0] out_real;
    wire signed [15:0] out_imag;

    integer i;
    integer freq_value;
    integer timeout_count;

    integer sample_real [0:15];
    integer sample_imag [0:15];

    real angle;
    real sum_real;
    real sum_imag;

    integer expected_real;
    integer expected_imag;

    integer diff_real;
    integer diff_imag;

    integer total_errors;
    integer test_errors;
    integer test_number;

    reg fft_ok;

    parameter TOLERANCE = 12;

    // =========================================
    // DUT
    // =========================================

    fft16_core uut (
        .clk(clk),
        .rst(rst),

        .load_en(load_en),
        .load_addr(load_addr),

        .load_real(load_real),
        .load_imag(load_imag),

        .start(start),

        .busy(busy),
        .done(done),

        .read_addr(read_addr),

        .out_real(out_real),
        .out_imag(out_imag)
    );

    // 100 MHz clock
    always #5 clk = ~clk;


    // =========================================
    // LOAD ONE SAMPLE
    // =========================================

    task load_sample;

        input [3:0] address;
        input signed [15:0] real_value;
        input signed [15:0] imag_value;

        begin

            @(negedge clk);

            load_en = 1'b1;
            load_addr = address;

            load_real = real_value;
            load_imag = imag_value;

            sample_real[address] = real_value;
            sample_imag[address] = imag_value;

            @(negedge clk);

            load_en = 1'b0;

        end

    endtask


    // =========================================
    // START FFT AND WAIT FOR COMPLETION
    // =========================================

    task run_fft;

        begin

            fft_ok = 1'b0;

            // Wait until core is idle
            if (busy !== 1'b0) begin

                $display("ERROR: FFT core is not idle");

            end

            else begin

                @(negedge clk);

                start = 1'b1;

                @(negedge clk);

                start = 1'b0;

                timeout_count = 0;

                while ((done !== 1'b1) &&
                       (timeout_count < 300)) begin

                    @(negedge clk);

                    timeout_count = timeout_count + 1;

                end

                if (done === 1'b1) begin

                    fft_ok = 1'b1;

                    $display("PASS: FFT COMPLETED");
                    $display("Completion cycles = %0d",
                             timeout_count);

                end

                else begin

                    fft_ok = 1'b0;

                    $display("FAIL: FFT TIMEOUT");
                    $display("Timeout cycles = %0d",
                             timeout_count);

                end

            end

        end

    endtask


    // =========================================
    // DISPLAY ALL 16 OUTPUT BINS
    // =========================================

    task display_results;

        integer k;

        begin

            $display("--------------------------------");

            for (k = 0; k < 16; k = k + 1) begin

                read_addr = k;

                #1;

                $display(
                    "X[%0d] = %0d + j(%0d)",
                    k,
                    out_real,
                    out_imag
                );

            end

            $display("--------------------------------");

        end

    endtask


    // =========================================
    // REFERENCE DFT CHECK
    // =========================================

    task check_reference;

        integer k;
        integer sample_index;
        integer local_errors;

        begin

            local_errors = 0;

            $display("");
            $display("REFERENCE DFT VERIFICATION");

            for (k = 0; k < 16; k = k + 1) begin

                sum_real = 0.0;
                sum_imag = 0.0;

                for (
                    sample_index = 0;
                    sample_index < 16;
                    sample_index = sample_index + 1
                ) begin

                    angle =
                        2.0 * 3.141592653589793 *
                        k * sample_index / 16.0;

                    sum_real = sum_real
                        + sample_real[sample_index] * $cos(angle)
                        + sample_imag[sample_index] * $sin(angle);

                    sum_imag = sum_imag
                        + sample_imag[sample_index] * $cos(angle)
                        - sample_real[sample_index] * $sin(angle);

                end

                expected_real = $rtoi(sum_real);
                expected_imag = $rtoi(sum_imag);

                read_addr = k;

                #1;

                diff_real = out_real - expected_real;
                diff_imag = out_imag - expected_imag;

                if (diff_real < 0)
                    diff_real = -diff_real;

                if (diff_imag < 0)
                    diff_imag = -diff_imag;

                if ((diff_real > TOLERANCE) ||
                    (diff_imag > TOLERANCE)) begin

                    local_errors = local_errors + 1;

                    $display(
                        "FAIL X[%0d]: DUT=%0d+j(%0d), REF=%0d+j(%0d), ERROR=(%0d,%0d)",
                        k,
                        out_real,
                        out_imag,
                        expected_real,
                        expected_imag,
                        diff_real,
                        diff_imag
                    );

                end
                else begin

                    $display(
                        "PASS X[%0d]: DUT=%0d+j(%0d)",
                        k,
                        out_real,
                        out_imag
                    );

                end

            end

            test_errors = local_errors;
            total_errors = total_errors + local_errors;

            if (local_errors == 0) begin

                $display(
                    "PASS: ALL 16 OUTPUT BINS MATCH REFERENCE"
                );

            end
            else begin

                $display(
                    "FAIL: %0d OUTPUT BINS MISMATCHED",
                    local_errors
                );

            end

        end

    endtask


    // =========================================
    // RESET CORE BETWEEN TESTS
    // =========================================

    task reset_core;

        begin

            @(negedge clk);

            start = 1'b0;
            load_en = 1'b0;

            rst = 1'b1;

            repeat (3)
                @(negedge clk);

            rst = 1'b0;

            repeat (2)
                @(negedge clk);

        end

    endtask


    // =========================================
    // MAIN TEST SEQUENCE
    // =========================================

    initial begin

        clk = 1'b0;
        rst = 1'b1;

        start = 1'b0;
        load_en = 1'b0;

        load_addr = 4'd0;

        load_real = 16'sd0;
        load_imag = 16'sd0;

        read_addr = 4'd0;

        total_errors = 0;
        test_errors = 0;
        test_number = 0;

        fft_ok = 1'b0;

        // Initialize reference arrays
        for (i = 0; i < 16; i = i + 1) begin

            sample_real[i] = 0;
            sample_imag[i] = 0;

        end

        repeat (5)
            @(negedge clk);

        rst = 1'b0;

        repeat (2)
            @(negedge clk);


        // =====================================
        // TEST 1: IMPULSE INPUT
        // =====================================

        test_number = 1;

        $display("");
        $display("================================");
        $display("TEST 1: IMPULSE INPUT");
        $display("================================");

        for (i = 0; i < 16; i = i + 1) begin

            if (i == 0)

                load_sample(
                    i,
                    16'sd1000,
                    16'sd0
                );

            else

                load_sample(
                    i,
                    16'sd0,
                    16'sd0
                );

        end

        run_fft;

        if (fft_ok) begin

            display_results;
            check_reference;

        end
        else begin

            total_errors = total_errors + 1;
            $display("TEST 1 SKIPPED: FFT TIMEOUT");

        end


        // =====================================
        // TEST 2: DC INPUT
        // =====================================

        reset_core;

        test_number = 2;

        $display("");
        $display("================================");
        $display("TEST 2: DC INPUT");
        $display("================================");

        for (i = 0; i < 16; i = i + 1)

            load_sample(
                i,
                16'sd1000,
                16'sd0
            );

        run_fft;

        if (fft_ok) begin

            display_results;
            check_reference;

        end
        else begin

            total_errors = total_errors + 1;
            $display("TEST 2 SKIPPED: FFT TIMEOUT");

        end


        // =====================================
        // TEST 3: GENERAL INPUT
        // =====================================

        reset_core;

        test_number = 3;

        $display("");
        $display("================================");
        $display("TEST 3: GENERAL INPUT");
        $display("================================");

        for (i = 0; i < 16; i = i + 1) begin

            load_sample(
                i,
                ((i * 7) % 13) - 6,
                (i % 3) - 1
            );

        end

        run_fft;

        if (fft_ok) begin

            display_results;
            check_reference;

        end
        else begin

            total_errors = total_errors + 1;
            $display("TEST 3 SKIPPED: FFT TIMEOUT");

        end


        // =====================================
        // TEST 4: FREQUENCY INPUT
        // COSINE FREQUENCY BIN = 2
        // =====================================

        reset_core;

        test_number = 4;

        $display("");
        $display("================================");
        $display("TEST 4: FREQUENCY INPUT");
        $display("COSINE FREQUENCY BIN = 2");
        $display("================================");

        for (i = 0; i < 16; i = i + 1) begin

            freq_value = $rtoi(
                1000.0 * $cos(
                    2.0 * 3.141592653589793 * 2 * i / 16.0
                )
            );

            load_sample(
                i,
                freq_value,
                16'sd0
            );

        end

        run_fft;

        if (fft_ok) begin

            display_results;
            check_reference;

        end
        else begin

            total_errors = total_errors + 1;
            $display("TEST 4 SKIPPED: FFT TIMEOUT");

        end


        // =====================================
        // FINAL REPORT
        // =====================================

        $display("");
        $display("================================");
        $display("FFT16 FINAL TEST REPORT");
        $display("================================");

        $display("Total test cases : 4");
        $display("Total errors     : %0d", total_errors);

        if (total_errors == 0) begin

            $display("");
            $display("ALL FFT-16 TESTS PASSED");

        end
        else begin

            $display("");
            $display("FFT-16 VERIFICATION FAILED");

        end

        $display("================================");

        $finish;

    end

    // =========================================
    // GLOBAL SIMULATION WATCHDOG
    // =========================================

    initial begin

        #100000;

        $display("FATAL: GLOBAL SIMULATION TIMEOUT");

        $finish;

    end

endmodule
