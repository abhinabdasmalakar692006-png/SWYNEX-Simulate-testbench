`timescale 1ns/1ps
// DELIBERATELY WRONG: ignores reset. Used only to prove the testbench catches errors.
module controller (
    input  wire reset,
    input  wire enable,
    input  wire input_a,
    input  wire input_b,
    output wire out
);
    assign out = enable & input_a & input_b;
endmodule
