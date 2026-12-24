# LogicDesignProject — 4-Bit Signed ALU & FPGA Datapath (Verilog HDL)

A structural and RTL Verilog HDL implementation of a **4-bit signed Arithmetic Logic Unit (ALU)** with three general-purpose registers, a 10-switch control interface, active-low seven-segment BCD magnitude displays, combinational operation encoding, and status flags (**Zero**, **Sign**, **Carry**), verified with a self-checking testbench (`20/20` passing).

## Team Members

- **Adnan Abdulkareem Hussein El-Sherif** — Buffer, Operation MUX [adnan-abdulkareem](https://github.com/adnan-abdulkareem)
- **Ali Mohamed Ali Othman** — Multiplying [aliosman262007-collab](https://github.com/aliosman262007-collab)
- **Mina Hanna Shehata** — Addition, Subtraction, Seven Segments [Mina Hanna](https://github.com/MinaHanna307)
- **Mina Ashraf Fahmy** — ALU [minaashraf-1010](https://github.com/minaashraf-1010)

## Architecture Overview

- **Registers:** Three 4-bit two's-complement registers (`REG0`, `REG1`, `REG2`) updated on `negedge KEY[0]`.
- **Operand Selection:** Two `twobitselector_4bit` multiplexers using `{s1, s2}` selection logic (`SW[7:6]` for Operand A with immediate `SW[3:0]` on `2'b11`; `SW[5:4]` for Operand B with `4'b0` on `2'b11`).
- **ALU Operations (`SW[9:8]`):**
  - `2'b00` — **Addition** (`adder_4bit` / `eight_adder` with sign extension and `carry4bits` output)
  - `2'b01` — **Subtraction** (`Subtraction` via two's-complement inversion and 8-bit addition)
  - `2'b10` — **Multiplication** (`Multiplying` using sign-magnitude conversion, partial products, 8-bit ripple-carry adders, and 4-bit muxes)
  - `2'b11` — **Buffer / Move** (sign-extends Operand A to 8 bits)
- **Writeback Control:** `SW[5:4]` also decodes destination write-enable strobes (`REG0`, `REG1`, `REG2`; `2'b11` leaves all registers unchanged).
- **Flags (`LEDR[2:0]`):**
  - `LEDR[2]` — **Zero** (`~|result`)
  - `LEDR[1]` — **Sign** (`result[7]`)
  - `LEDR[0]` — **Carry** (gated to addition operations only: `(~s1 & ~s2) & add_carry`)
- **Displays:**
  - `HEX2` — Combinational active-low indicator reflecting the active operation before the clock edge.
  - `HEX1:HEX0` — Registered two-digit BCD magnitude of the 8-bit signed result (`abs_8bit` → `bin7_to_bcd` → `bcd_to_7seg`).

## Repository Structure

- `LogicDesignProject.v` — Top-level module and arithmetic/mux/BCD/7-segment building blocks.
- `LogicDesignProject_full_tb.v` — Self-checking simulation testbench covering worked examples, flag transitions, write-protection, combinational `HEX2` updates, and signed edge cases.

## Simulation & Verification

Compile both files together in your Verilog simulator (e.g., Questa/ModelSim) and run `LogicDesignProject_full_tb`:

```sh
vlog LogicDesignProject.v LogicDesignProject_full_tb.v
vsim -c LogicDesignProject_full_tb -do "run -all; quit"
