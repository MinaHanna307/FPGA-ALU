`timescale 1ns / 1ps

module LogicDesignProject_full_tb;

    // Inputs to UUT
    reg [1:0] KEY;
    reg [9:0] SW;

    // Outputs from UUT
    wire [2:0] LEDR;
    wire [6:0] HEX0;
    wire [6:0] HEX1;
    wire [6:0] HEX2;

    // Test counters
    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate Unit Under Test
    LogicDesignProject uut (
        .KEY(KEY),
        .SW(SW),
        .LEDR(LEDR),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2)
    );

    // Decode active-low 7-segment display back to decimal digit (0..9), or -1 if unrecognized
    function integer decode_7seg;
        input [6:0] seg;
        begin
            case (seg)
                7'b1000000: decode_7seg = 0;
                7'b1111001: decode_7seg = 1;
                7'b0100100: decode_7seg = 2;
                7'b0110000: decode_7seg = 3;
                7'b0011001: decode_7seg = 4;
                7'b0010010: decode_7seg = 5;
                7'b0000010: decode_7seg = 6;
                7'b1111000: decode_7seg = 7;
                7'b0000000: decode_7seg = 8;
                7'b0010000: decode_7seg = 9;
                default:    decode_7seg = -1;
            endcase
        end
    endfunction

    // Encode decimal digit (0..9) to active-low 7-segment pattern for error reporting
    function [6:0] digit_to_7seg;
        input integer d;
        begin
            case (d)
                0: digit_to_7seg = 7'b1000000;
                1: digit_to_7seg = 7'b1111001;
                2: digit_to_7seg = 7'b0100100;
                3: digit_to_7seg = 7'b0110000;
                4: digit_to_7seg = 7'b0011001;
                5: digit_to_7seg = 7'b0010010;
                6: digit_to_7seg = 7'b0000010;
                7: digit_to_7seg = 7'b1111000;
                8: digit_to_7seg = 7'b0000000;
                9: digit_to_7seg = 7'b0010000;
                default: digit_to_7seg = 7'b1111111;
            endcase
        end
    endfunction

    // Matches HEX2 combinational equations in LogicDesignProject:
    // op=2'b00 (Add): {SW[9]=0, SW[8]=0} -> 7'b1000000
    // op=2'b01 (Sub): {SW[9]=0, SW[8]=1} -> 7'b1111001
    // op=2'b10 (Mul): {SW[9]=1, SW[8]=0} -> 7'b0100100
    // op=2'b11 (Mov): {SW[9]=1, SW[8]=1} -> 7'b0110000
    function [6:0] expected_hex2;
        input [1:0] op;
        begin
            case (op)
                2'b00: expected_hex2 = 7'b1000000;
                2'b01: expected_hex2 = 7'b1111001;
                2'b10: expected_hex2 = 7'b0100100;
                2'b11: expected_hex2 = 7'b0110000;
                default: expected_hex2 = 7'b1111111;
            endcase
        end
    endfunction

    // Check expected outputs and register states after a clock cycle
    task check_state;
        input [511:0] test_name;
        input integer exp_disp_val;     // Expected decimal magnitude shown on HEX1:HEX0 (0..99)
        input [6:0]   exp_hex2;         // Expected HEX2 pattern for current SW[9:8]
        input         exp_carry;        // Expected LEDR[0] (carry)
        input         exp_sign;         // Expected LEDR[1] (sign = result[7])
        input         exp_zero;         // Expected LEDR[2] (zero = ~|result)
        input [3:0]   exp_r0;
        input [3:0]   exp_r1;
        input [3:0]   exp_r2;
        integer tens_d, ones_d, actual_disp, exp_tens, exp_ones;
        reg ok;
        begin
            #1; // Allow non-blocking assignments to settle
            tens_d = decode_7seg(HEX1);
            ones_d = decode_7seg(HEX0);
            exp_tens = exp_disp_val / 10;
            exp_ones = exp_disp_val % 10;

            ok = 1'b1;
            if (tens_d !== exp_tens || ones_d !== exp_ones) ok = 1'b0;
            if (HEX2 !== exp_hex2) ok = 1'b0;
            if (LEDR[0] !== exp_carry || LEDR[1] !== exp_sign || LEDR[2] !== exp_zero) ok = 1'b0;
            if (uut.REG0 !== exp_r0 || uut.REG1 !== exp_r1 || uut.REG2 !== exp_r2) ok = 1'b0;

            if (ok) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s | Disp=%0d%0d | HEX2=%b | ZSC=%b%b%b | R0=%0d R1=%0d R2=%0d",
                         test_name, tens_d, ones_d, HEX2, LEDR[2], LEDR[1], LEDR[0],
                         $signed(uut.REG0), $signed(uut.REG1), $signed(uut.REG2));
            end else begin
                fail_count = fail_count + 1;
                actual_disp = (tens_d < 0 || ones_d < 0) ? -1 : (tens_d * 10 + ones_d);
                $display("[FAIL] %0s", test_name);
                $display("       Expected: Disp=%0d (HEX1=%b, HEX0=%b), HEX2=%b, ZSC=%b%b%b, R0=%0d, R1=%0d, R2=%0d",
                         exp_disp_val, digit_to_7seg(exp_tens), digit_to_7seg(exp_ones),
                         exp_hex2, exp_zero, exp_sign, exp_carry,
                         $signed(exp_r0), $signed(exp_r1), $signed(exp_r2));
                $display("       Actual  : Disp=%0d (HEX1=%b, HEX0=%b), HEX2=%b, ZSC=%b%b%b, R0=%0d, R1=%0d, R2=%0d",
                         actual_disp, HEX1, HEX0, HEX2, LEDR[2], LEDR[1], LEDR[0],
                         $signed(uut.REG0), $signed(uut.REG1), $signed(uut.REG2));
            end
        end
    endtask

    // Apply switches and pulse KEY[0] (active-low tactile switch)
    task apply_and_clock;
        input [1:0] op;
        input [1:0] opA_sel;
        input [1:0] opB_dest_sel;
        input [3:0] imm_val;
        begin
            SW = {op, opA_sel, opB_dest_sel, imm_val};
            #10;
            // Rising edge of KEY[0] must not clock state
            KEY[0] = 1'b1;
            #5;
            // Falling edge (negedge KEY[0]) clocks the registers and outputs
            KEY[0] = 1'b0;
            #10;
            KEY[0] = 1'b1;
            #4;
        end
    endtask

    initial begin
        // Initialize registers and inputs cleanly for simulation
        uut.REG0 = 4'd0;
        uut.REG1 = 4'd0;
        uut.REG2 = 4'd0;
        KEY      = 2'b11;
        SW       = 10'd0;
        #10;

        $display("======================================================================");
        $display("Running Full Specification & Edge-Case Testbench (LogicDesignProject)");
        $display("======================================================================");

        // ----------------------------------------------------------------------
        // 1. Worked Example from Specification
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b11, 2'b00, 4'b0101);
        check_state("1a. Spec Ex: Move Imm(5) -> REG0", 5, expected_hex2(2'b11),
                    1'b0, 1'b0, 1'b0, 4'd5, 4'd0, 4'd0);

        apply_and_clock(2'b11, 2'b11, 2'b01, 4'b0111);
        check_state("1b. Spec Ex: Move Imm(7) -> REG1", 7, expected_hex2(2'b11),
                    1'b0, 1'b0, 1'b0, 4'd5, 4'd7, 4'd0);

        apply_and_clock(2'b00, 2'b00, 2'b01, 4'b0111);
        check_state("1c. Spec Ex: Add REG0(5) + REG1(7) -> REG1", 12, expected_hex2(2'b00),
                    1'b0, 1'b0, 1'b0, 4'd5, 4'b1100, 4'd0);

        // ----------------------------------------------------------------------
        // 2. Carry Flag & Zero Flag on Addition + Clearing on Subsequent Op
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b11, 2'b00, 4'b1001); // REG0 = 4'b1001 (-7 signed)
        apply_and_clock(2'b11, 2'b11, 2'b10, 4'b0111); // REG2 = 4'b0111 (+7 signed)

        apply_and_clock(2'b00, 2'b00, 2'b10, 4'b0000); // -7 + 7 = 0, carry4bits = 1
        check_state("2a. Add REG0(-7) + REG2(7) -> Carry=1, Disp=00, Zero=1", 0, expected_hex2(2'b00),
                    1'b1, 1'b0, 1'b1, 4'b1001, 4'b1100, 4'd0);

        apply_and_clock(2'b11, 2'b00, 2'b10, 4'b0000); // Move REG0(-7) -> REG2, mag=7, Sign=1, Carry=0
        check_state("2b. Move REG0(-7) -> REG2 clears Carry to 0", 7, expected_hex2(2'b11),
                    1'b0, 1'b1, 1'b0, 4'b1001, 4'b1100, 4'b1001);

        // ----------------------------------------------------------------------
        // 3. Subtraction (Positive, Zero, and Self-Subtraction)
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b11, 2'b01, 4'b0110); // REG1 = 6
        apply_and_clock(2'b11, 2'b11, 2'b10, 4'b0011); // REG2 = 3

        apply_and_clock(2'b01, 2'b01, 2'b10, 4'b0000); // REG1(6) - REG2(3) = +3 -> REG2
        check_state("3a. Sub REG1(6) - REG2(3) -> +3 (Sign=0, Zero=0)", 3, expected_hex2(2'b01),
                    1'b0, 1'b0, 1'b0, 4'b1001, 4'd6, 4'd3);

        apply_and_clock(2'b01, 2'b10, 2'b10, 4'b0000); // REG2(3) - REG2(3) = 0 -> REG2
        check_state("3b. Sub REG2(3) - REG2(3) -> 0 (Zero=1)", 0, expected_hex2(2'b01),
                    1'b0, 1'b0, 1'b1, 4'b1001, 4'd6, 4'd0);

        apply_and_clock(2'b01, 2'b01, 2'b10, 4'b0000); // REG1(6) - REG2(0) = +6 -> REG2
        check_state("3c. Sub REG1(6) - REG2(0) -> +6 (Sign=0, Zero=0)", 6, expected_hex2(2'b01),
                    1'b0, 1'b0, 1'b0, 4'b1001, 4'd6, 4'd6);

        // ----------------------------------------------------------------------
        // 4. Multiplication (Pos*Neg, Neg*Neg, Zero)
        // ----------------------------------------------------------------------
        apply_and_clock(2'b10, 2'b01, 2'b00, 4'b0000); // REG1(6) * REG0(-7) = -42 -> REG0 (4'b0110 = 6)
        check_state("4a. Mul REG1(6) * REG0(-7) -> -42 (Sign=1, Disp=42)", 42, expected_hex2(2'b10),
                    1'b0, 1'b1, 1'b0, 4'd6, 4'd6, 4'd6);

        apply_and_clock(2'b11, 2'b11, 2'b10, 4'b1110); // REG2 = -2 (4'b1110)
        apply_and_clock(2'b10, 2'b00, 2'b10, 4'b0000); // REG0(6) * REG2(-2) = -12 -> REG2 (4'b0100 = 4)
        check_state("4b. Mul REG0(6) * REG2(-2) -> -12 (Sign=1, Disp=12)", 12, expected_hex2(2'b10),
                    1'b0, 1'b1, 1'b0, 4'd6, 4'd6, 4'd4);

        apply_and_clock(2'b10, 2'b10, 2'b11, 4'b0000); // REG2(4) * 0 (srcB=11) = 0 (Zero=1, no reg write)
        check_state("4c. Mul REG2(4) * 0 (srcB=11) -> 0 (Zero=1, no reg write)", 0, expected_hex2(2'b10),
                    1'b0, 1'b0, 1'b1, 4'd6, 4'd6, 4'd4);

        // ----------------------------------------------------------------------
        // 5. Unused Destination (2'b11) Does Not Overwrite Any Register
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b11, 2'b11, 4'b0100);
        check_state("5. Move Imm(4) with dest=11 -> Disp=04, R0/R1/R2 unchanged", 4, expected_hex2(2'b11),
                    1'b0, 1'b0, 1'b0, 4'd6, 4'd6, 4'd4);

        // ----------------------------------------------------------------------
        // 6. Edge Cases: Min/Max 4-bit Signed (-8 and +7), -8 * +7 = -56, -8 * -8 = +64
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b11, 2'b00, 4'b1000); // REG0 = -8 (4'b1000)
        check_state("6a. Edge: Move Imm(-8 = 4'b1000) -> REG0 (Disp=08, Sign=1)", 8, expected_hex2(2'b11),
                    1'b0, 1'b1, 1'b0, 4'b1000, 4'd6, 4'd4);

        apply_and_clock(2'b11, 2'b11, 2'b01, 4'b0111); // REG1 = +7 (4'b0111)
        check_state("6b. Edge: Move Imm(+7 = 4'b0111) -> REG1 (Disp=07, Sign=0)", 7, expected_hex2(2'b11),
                    1'b0, 1'b0, 1'b0, 4'b1000, 4'b0111, 4'd4);

        // Mul REG0(-8) * REG1(+7) = -56 -> mag=56, Sign=1 -> REG1 (-56 & 15 = 8 = 4'b1000 = -8)
        apply_and_clock(2'b10, 2'b00, 2'b01, 4'b0000);
        check_state("6c. Edge: Mul REG0(-8) * REG1(+7) -> -56 (Disp=56, Sign=1, R1=-8)", 56, expected_hex2(2'b10),
                    1'b0, 1'b1, 1'b0, 4'b1000, 4'b1000, 4'd4);

        // Mul REG0(-8) * REG1(-8) = +64 -> mag=64 (max BCD value), Sign=0 -> REG1 (64 & 15 = 0 = 4'b0000)
        apply_and_clock(2'b10, 2'b00, 2'b01, 4'b0000);
        check_state("6d. Edge: Mul REG0(-8) * REG1(-8) -> +64 (Disp=64, Sign=0, R1=0)", 64, expected_hex2(2'b10),
                    1'b0, 1'b0, 1'b0, 4'b1000, 4'b0000, 4'd4);

        // ----------------------------------------------------------------------
        // 7. Edge Cases: Negative + Zero (-1 + 0 = -1) & Negative * Negative (-1 * -1 = +1)
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b11, 2'b00, 4'b1111); // REG0 = -1 (4'b1111)
        apply_and_clock(2'b11, 2'b11, 2'b10, 4'b0000); // REG2 =  0 (4'b0000)
        apply_and_clock(2'b11, 2'b11, 2'b01, 4'b0001); // REG1 = +1 (4'b0001)

        // Add REG0(-1) + REG2(0) = -1 -> Disp=01, Sign=1, Zero=0, Carry=0 -> REG2 = -1 (4'b1111)
        apply_and_clock(2'b00, 2'b00, 2'b10, 4'b0000);
        check_state("7a. Edge: Add REG0(-1) + REG2(0) -> -1 (Disp=01, Sign=1, R2=-1)", 1, expected_hex2(2'b00),
                    1'b0, 1'b1, 1'b0, 4'b1111, 4'b0001, 4'b1111);

        // Mul REG2(-1) * REG2(-1) = +1 -> Disp=01, Sign=0, Zero=0, Carry=0 -> REG2 = +1 (4'b0001)
        apply_and_clock(2'b10, 2'b10, 2'b10, 4'b0000);
        check_state("7b. Edge: Mul REG2(-1) * REG2(-1) -> +1 (Disp=01, Sign=0, R2=1)", 1, expected_hex2(2'b10),
                    1'b0, 1'b0, 1'b0, 4'b1111, 4'b0001, 4'b0001);

        // ----------------------------------------------------------------------
        // 8. Edge Cases: Immediate Switches Ignored When Operand A Selects Register
        // ----------------------------------------------------------------------
        apply_and_clock(2'b11, 2'b01, 2'b10, 4'b1111);
        check_state("8. Edge: Imm=1111 ignored when srcA=REG1(+1) -> REG2=1", 1, expected_hex2(2'b11),
                    1'b0, 1'b0, 1'b0, 4'b1111, 4'b0001, 4'b0001);

        // ----------------------------------------------------------------------
        // 9. Combinational HEX2 Update Prior to Clock Edge
        // ----------------------------------------------------------------------
        SW = 10'b01_00_00_0000;
        #5;
        if (HEX2 === expected_hex2(2'b01)) begin
            pass_count = pass_count + 1;
            $display("[PASS] 9. Combinational HEX2 updates immediately to Subtraction before clock edge");
        end else begin
            fail_count = fail_count + 1;
            $display("[FAIL] 9. HEX2=%b expected %b before clock edge", HEX2, expected_hex2(2'b01));
        end

        $display("======================================================================");
        $display("Summary: %0d PASSED, %0d FAILED", pass_count, fail_count);
        $display("======================================================================");
        $finish;
    end

endmodule