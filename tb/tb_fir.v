`timescale 1ns/1ps
module tb_fir;
`include "count.vh"
    reg clk = 0, rst = 1, in_valid = 0;
    reg signed [15:0] in_data = 0;
    wire out_valid;
    wire signed [15:0] out_data;
    reg [15:0] x [0:N-1], y [0:N-1];
    integer sent = 0, got = 0, errors = 0, seed = 1, cycles = 0;

    fir dut (.clk(clk), .rst(rst), .in_valid(in_valid), .in_data(in_data),
             .out_valid(out_valid), .out_data(out_data));

    always #5 clk = ~clk;

    // random gaps on the input check that every stage honours its valid bit
    always @(negedge clk) begin
        if (!rst && sent < N && ($random(seed) & 3) != 0) begin
            in_valid <= 1; in_data <= x[sent]; sent = sent + 1;
        end else begin
            in_valid <= 0; in_data <= $random(seed);
        end
    end

    always @(posedge clk) if (!rst && out_valid) begin
        if (out_data !== $signed(y[got])) begin
            errors = errors + 1;
            if (errors < 10) $display("sample %0d: got %h expected %h", got, out_data, y[got]);
        end
        got = got + 1;
    end

    initial begin
        $readmemh("input.hex", x);
        $readmemh("expected.hex", y);
        repeat (4) @(negedge clk);
        rst = 0;
        while (got < N && cycles < 4*N + 100) begin @(posedge clk); cycles = cycles + 1; end
        repeat (20) @(posedge clk);
        if (errors == 0 && got == N) $display("ALL TESTS PASSED (%0d samples)", N);
        else $display("FAILED: %0d errors, %0d of %0d outputs", errors, got, N);
        $finish;
    end
endmodule
