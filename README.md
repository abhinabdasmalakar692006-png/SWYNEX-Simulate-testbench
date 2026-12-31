# SWYNEX VLSI Design Internship, Task 03: Simulate testbench

All data is synthetic (fictional practice case).

## Files
| Path | Role |
|---|---|
| `data/practice-data.csv` | Input: 16 supplied records, unchanged |
| `data/data-dictionary.csv` | Supplied field descriptions |
| `data/validation-template.csv` | Supplied blank template |
| `data/synthetic-missing-input.csv` | Synthetic input I added: blank `input_b` |
| `rtl/controller.v` | Design under test (baseline) |
| `tb/tb_controller.v` | **Testbench (main deliverable)** |
| `tb/controller_faulty.v` | Deliberately wrong design, to check the testbench |
| `run.sh` | Compile, simulate, fault check |
| `results/` | Output: logs, comparison, validation table, waveform |

## Tools and steps
Icarus Verilog 12.0 (`-g2012`). From this folder run `bash run.sh`.
GTKWave can optionally open `results/waveform.vcd`.

Workflow: CSV input -> testbench parses each record -> drives the design ->
compares `out` with `expected_output` (using `===`) -> writes logs and CSV results.

## Results
- Practice records: 16 of 16 passed, 0 rejected (`results/comparison.csv`).
  These are all 16 combinations of the four 1-bit inputs.
- Validation: 3 of 3 passed (`results/validation-results.csv`).
- Fault check: with reset ignored, the testbench reports failures at T16 and
  VAL-T03 (`results/fault-injection.log`).

`T01`-`T03` in the validation table are the template's test IDs. They are
separate from the `case_id` values in the practice data.

## Assumptions
- The preceding task's output was not available for this task, so
  `rtl/controller.v` is a baseline reconstructed from the practice data, as the
  learning guide allows: `out = ~reset & enable & input_a & input_b`.
- The design is combinational (the data has no clock or sequence information).
- `reset` is active high and overrides `enable`.
- Documented constraint: enable requested during reset must not raise the output.
- Fields are unitless single bits. A missing or non-binary value is rejected,
  never replaced.
- 10 ns settling time per vector.

## Limitations
- Functional RTL simulation only: no synthesis, gate-level or timing checks.
- No clocked behaviour or reset release is tested.
- The CSV reader expects the six columns in the given order, does not handle
  quoted fields, and does not check the header or `case_id` values.

## Change made during testing
The first run rejected all 16 records because the CSV has Windows (CRLF) line
endings and Verilog has no `\r` escape. The parser now skips character code 13.

## Data check
No credentials, personal information or confidential files are included.
