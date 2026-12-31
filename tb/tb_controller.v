`timescale 1ns/1ps
// Self-checking testbench. Run from the project root (see run.sh).
module tb_controller;
    reg  reset, enable, input_a, input_b;
    wire out;

    controller dut (.reset(reset), .enable(enable), .input_a(input_a),
                    .input_b(input_b), .out(out));

    // One parsed CSV line: 6 fields of up to 32 characters
    reg [8*32:1] field [0:5];
    integer      len [0:5];
    integer      nf;

    integer records, passed, failed, rejected, val_failed;
    integer vfd, cfd;

    task read_line(input integer fd, output integer got);
        integer c, i;
        begin
            for (i = 0; i < 6; i = i + 1) begin field[i] = 0; len[i] = 0; end
            nf = 1; got = 0;
            c = $fgetc(fd);
            while (c != -1 && c != "\n") begin
                got = 1;
                if (c == ",") nf = nf + 1;
                else if (c != 8'd13 && nf <= 6) begin
                    field[nf-1] = {field[nf-1], c[7:0]};
                    len[nf-1] = len[nf-1] + 1;
                end
                c = $fgetc(fd);
            end
            if (c == "\n") got = 1;
        end
    endtask

    function is_bit(input integer i);
        is_bit = (len[i] == 1) && (field[i][8:1] == "0" || field[i][8:1] == "1");
    endfunction

    task drive(input r, input e, input a, input b);
        begin
            reset = r; enable = e; input_a = a; input_b = b;
            #10;
        end
    endtask

    // Apply every record of a CSV file and compare the DUT with expected_output
    task run_file(input [8*128:1] path);
        integer fd, got, i, ok;
        reg exp;
        begin
            records = 0; passed = 0; failed = 0; rejected = 0;
            fd = $fopen(path, "r");
            if (fd == 0) $fatal(1, "Cannot open input file %0s", path);
            read_line(fd, got);                      // header
            read_line(fd, got);
            while (got) begin
                records = records + 1;
                ok = (nf == 6);
                for (i = 1; i < 6; i = i + 1) if (!is_bit(i)) ok = 0;
                if (!ok) begin
                    rejected = rejected + 1;
                    $display("REJECT %0s : missing or non-binary field (not replaced, not simulated)", field[0]);
                end else begin
                    drive(field[1][1], field[2][1], field[3][1], field[4][1]);
                    exp = field[5][1];
                    if (out === exp) passed = passed + 1;
                    else failed = failed + 1;
                    $display("%s %0s reset=%b enable=%b a=%b b=%b expected=%b observed=%b",
                             (out === exp) ? "PASS  " : "FAIL  ", field[0],
                             reset, enable, input_a, input_b, exp, out);
                    if (cfd != 0)
                        $fwrite(cfd, "%0s,%b,%b,%b,%b,%b,%b,%0s\n", field[0], reset, enable,
                                input_a, input_b, exp, out, (out === exp) ? "PASS" : "FAIL");
                end
                read_line(fd, got);
            end
            $fclose(fd);
        end
    endtask

    task record(input [8*8:1] id, input [8*32:1] name, input [8*64:1] expected,
                input [8*64:1] observed, input ok, input [8*96:1] evidence);
        begin
            if (!ok) val_failed = val_failed + 1;
            $display("%0s VAL-%0s %0s : expected %0s, observed %0s",
                     ok ? "PASS  " : "FAIL  ", id, name, expected, observed);
            if (vfd != 0)
                $fwrite(vfd, "%0s,%0s,%0s,%0s,%0s,%0s\n", id, name, expected, observed,
                        ok ? "PASS" : "FAIL", evidence);
        end
    endtask

    reg [8*64:1] obs;
    reg write_results;
    integer main_records, main_passed, main_failed, main_rejected;

    initial begin
        val_failed = 0; vfd = 0; cfd = 0;
        write_results = !$test$plusargs("NOWRITE");
        if (write_results) begin
            cfd = $fopen("results/comparison.csv", "w");
            vfd = $fopen("results/validation-results.csv", "w");
            $fwrite(cfd, "case_id,reset,enable,input_a,input_b,expected_output,observed_output,pass_fail\n");
            $fwrite(vfd, "test_id,test_case,expected,observed,pass_fail,evidence\n");
            $dumpfile("results/waveform.vcd");
            $dumpvars(0, tb_controller);
        end

        $display("--- Practice data (synthetic) ---");
        run_file("data/practice-data.csv");
        main_records = records; main_passed = passed;
        main_failed = failed;   main_rejected = rejected;
        if (cfd != 0) $fclose(cfd);
        cfd = 0;

        $display("--- Validation cases ---");
        drive(0, 1, 1, 1);
        $sformat(obs, "out=%b", out);
        record("T01", "Normal input", "out=1", obs, out === 1'b1,
               "results/simulation.log VAL-T01");

        // Missing input, part 1: blank CSV field must be rejected
        run_file("data/synthetic-missing-input.csv");
        $sformat(obs, "rejected=%0d simulated=%0d", rejected, passed + failed);
        // Missing input, part 2: undriven signal must show as unknown
        drive(0, 1, 1, 1'bx);
        $sformat(obs, "%0s and out=%b", obs, out);
        record("T02", "Missing or empty input", "rejected=1 simulated=0 and out=x", obs,
               rejected == 1 && passed + failed == 0 && out === 1'bx,
               "results/simulation.log REJECT SYN-MISSING and VAL-T02");

        // Constraint: enable requested during reset must not raise the output
        drive(1, 1, 1, 1);
        $sformat(obs, "out=%b", out);
        record("T03", "Constraint violation", "out=0", obs, out === 1'b0,
               "results/simulation.log VAL-T03");

        if (vfd != 0) $fclose(vfd);

        $display("--- Summary ---");
        $display("Practice records: %0d  passed: %0d  failed: %0d  rejected: %0d",
                 main_records, main_passed, main_failed, main_rejected);
        $display("Validation cases: 3  failed: %0d", val_failed);
        if (main_records != 16 || main_failed != 0 || main_rejected != 0 || val_failed != 0)
            $fatal(1, "RESULT: FAIL");
        $display("RESULT: PASS");
        $finish;
    end
endmodule
