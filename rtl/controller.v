`timescale 1ns/1ps
// Baseline digital controller, reconstructed from data/practice-data.csv.
// Combinational: output is 1 only when not in reset, enabled, and both inputs are 1.
module controller (
    input  wire reset,     // active high
    input  wire enable,
    input  wire input_a,
    input  wire input_b,
    output wire out
);
    assign out = ~reset & enable & input_a & input_b;
endmodule
