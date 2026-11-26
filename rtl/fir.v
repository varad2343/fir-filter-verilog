// 16-tap symmetric FIR low-pass filter, Q15, pipelined (6 clocks latency), one sample per clock.
// Symmetry lets 8 multipliers do the work of 16.
`timescale 1ns/1ps
module fir (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,
    input  wire signed [15:0] in_data,
    output reg                out_valid,
    output reg  signed [15:0] out_data
);
    wire signed [15:0] c [0:7];
`include "coeffs.vh"

    reg signed [15:0] d    [0:15];  // delay line
    reg signed [16:0] pre  [0:7];   // pre-adder
    reg signed [32:0] prod [0:7];   // multipliers
    reg signed [34:0] part [0:3];   // adder tree, level 1
    reg signed [36:0] acc;          // adder tree, level 2
    reg [4:0] v;                    // valid bit travelling with each stage
    integer i;

    wire signed [36:0] rounded = (acc + 37'sd16384) >>> 15;

    always @(posedge clk) begin
        if (rst) begin
            v         <= 5'b0;
            out_valid <= 1'b0;
            out_data  <= 16'sd0;
            for (i = 0; i < 16; i = i + 1) d[i] <= 16'sd0;
        end else begin
            v         <= {v[3:0], in_valid};
            out_valid <= v[4];
            if (in_valid) begin
                d[0] <= in_data;
                for (i = 1; i < 16; i = i + 1) d[i] <= d[i-1];
            end
            if (v[0]) for (i = 0; i < 8; i = i + 1) pre[i]  <= d[i] + d[15-i];
            if (v[1]) for (i = 0; i < 8; i = i + 1) prod[i] <= pre[i] * c[i];
            if (v[2]) for (i = 0; i < 4; i = i + 1) part[i] <= prod[2*i] + prod[2*i+1];
            if (v[3]) acc <= (part[0] + part[1]) + (part[2] + part[3]);
            if (v[4]) begin                 // round and saturate
                if      (rounded >  37'sd32767) out_data <= 16'sh7fff;
                else if (rounded < -37'sd32768) out_data <= 16'sh8000;
                else                            out_data <= rounded[15:0];
            end
        end
    end
endmodule
