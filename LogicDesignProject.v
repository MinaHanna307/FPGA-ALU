// Addition (00)

module half_adder(x, y, s, c); //adds two bits
	input x, y;
	output s, c;
	assign s = x ^ y;
	assign c = x & y;
endmodule

module full_adder(a, b, cin, s, cout); //adds two bits with a carry
	input a, b, cin;
	output s, cout;
	wire s0, c0, c1;
	half_adder h1(.x(a), .y(b), .s(s0), .c(c0));
	half_adder h2(.x(s0), .y(cin), .s(s), .c(c1));
	assign cout = c0 | c1;
endmodule

module eight_adder(x, y, z, cout, carry4); //adds two 8-bit numbers
	input [7:0] x,y;
	output [7:0] z;
	output wire carry4;
	output cout;
	wire [5:0] c;
	half_adder h0(.x(x[0]),.y(y[0]),.s(z[0]),.c(c[0]));
	full_adder f1(.a(x[1]),.b(y[1]),.cin(c[0]),.s(z[1]),.cout(c[1]));
	full_adder f2(.a(x[2]),.b(y[2]),.cin(c[1]),.s(z[2]),.cout(c[2]));
	full_adder f3(.a(x[3]),.b(y[3]),.cin(c[2]),.s(z[3]),.cout(carry4));
	full_adder f4(.a(x[4]),.b(y[4]),.cin(carry4),.s(z[4]),.cout(c[3]));
	full_adder f5(.a(x[5]),.b(y[5]),.cin(c[3]),.s(z[5]),.cout(c[4]));
	full_adder f6(.a(x[6]),.b(y[6]),.cin(c[4]),.s(z[6]),.cout(c[5]));
	full_adder f7(.a(x[7]),.b(y[7]),.cin(c[5]),.s(z[7]),.cout(cout));
endmodule

module adder_4bit(a, b, s, cout, carry4bits); //adds two 4-bit numbers and stores the value in an 8-bit number
	input wire [3:0] a, b;
	output wire [7:0] s;
	output wire carry4bits;
	output cout;
	wire [7:0] a_extend, b_extend;
	assign a_extend = {{4{a[3]}}, a};
	assign b_extend = {{4{b[3]}}, b};
	eight_adder add (.x(a_extend), .y(b_extend), .z(s), .cout(cout), .carry4(carry4bits));
endmodule

// Subtraction (01)

module inverter_4bit(a, b); //outputs two's complement for a 4-bit number and stores it in an 8-bit number
	input wire [3:0] a;
	output wire [7:0] b;
	wire [3:0] a_inv;
	assign a_inv = ~a;
	adder_4bit twos (.a(a_inv), .b(4'b0001), .s(b), .cout());
endmodule

module Subtraction(a, b, s); //subtracts two 4-bit numbers and stores the result in an 8-bit number
	input wire [3:0] a, b;
	output wire [7:0] s;
	wire [7:0] b_inv;
	inverter_4bit inv (.a(b), .b(b_inv)); //outputs two's complement of the second operand
	eight_adder sub (.x({{4{a[3]}}, a}), .y(b_inv), .z(s), .cout()); //does subtraction by adding the first operand to two's complement of the second
endmodule

// Multiplication (10)

module repeaat(x,y); //extends one bit into 4 bits
	input x;
	output[3:0]y;
	assign y = {4{x}};
endmodule

module onebitselector (a, b, s, cout); //2x1MUX (16x8) for 8-bit numbers
	input [7:0] a, b;
	input s;
	output [7:0] cout;
	assign cout = ({8{s}} & b) | (~{8{s}} & a);
endmodule

module onebitselector_4bit (a, b, s, cout); //2x1MUX (8x4) for 4-bit numbers
	input [3:0] a, b;
	input s;
	output [3:0] cout;
	assign cout = ({4{s}} & b) | (~{4{s}} & a);
endmodule

module twobitselector (a, b, c, d, s1, s2, coutf); //4x1MUX (32x8) for 8-bit numbers
	input [7:0] a, b, c, d;
	input s1, s2;
	output [7:0] coutf;
	wire [7:0] c1, c2;
	onebitselector o1 (.a(a),  .b(b),  .s(s2), .cout(c1));
	onebitselector o2 (.a(c),  .b(d),  .s(s2), .cout(c2));
	onebitselector o3 (.a(c1), .b(c2), .s(s1), .cout(coutf));
endmodule

module twobitselector_4bit (a, b, c, d, s1, s2, coutf); //4x1MUX (16x4) for 4-bit numbers
	input [3:0] a, b, c, d;
	input s1, s2;
	output [3:0] coutf;
	wire [3:0] c1, c2;
	onebitselector_4bit o1 (.a(a),  .b(b),  .s(s2), .cout(c1));
	onebitselector_4bit o2 (.a(c),  .b(d),  .s(s2), .cout(c2));
	onebitselector_4bit o3 (.a(c1), .b(c2), .s(s1), .cout(coutf));
endmodule

module Multiplying(A, B, Result);
	input wire [3:0] A, B;
	output wire [7:0] Result;
	wire [7:0] A_inv_full, B_inv_full; //8-bit negative of the numbers to use the inverter_4bit already used above
	wire [3:0] A_multiply, B_multiply; //4-bit number that will be used in the operation
	wire [3:0] b0, b1, b2, b3; //are the extended bits of B to be anded with A
	wire [3:0] p0, p1, p2, p3; //are the product of anding A with each extended bit from B
	wire [7:0] q0, q1, q2, q3; //will be prepared to be added to get the pos_prod
	wire [7:0] s1, s2, pos_prod, neg_prod; //pos_prod will be the absolute value (positive) of the product and neg_prod will be the product if A or B is negative
	wire neg; //indicates whether the product should be negative or not
	
	inverter_4bit invA (.a(A), .b(A_inv_full)); //negative A
	inverter_4bit invB (.a(B), .b(B_inv_full)); //negative B
	onebitselector_4bit selA (.a(A), .b(A_inv_full[3:0]), .s(A[3]), .cout(A_multiply)); //chooses between A or its complement whether the MSB is 1 (negative so it uses the complement) or 0 (positive so it uses the number itself)
	onebitselector_4bit selB (.a(B), .b(B_inv_full[3:0]), .s(B[3]), .cout(B_multiply)); //same as above but for B

	repeaat r0 (.x(B_multiply[0]), .y(b0)); //extend each bit of B
	repeaat r1 (.x(B_multiply[1]), .y(b1));
	repeaat r2 (.x(B_multiply[2]), .y(b2));
	repeaat r3 (.x(B_multiply[3]), .y(b3));
	assign p0 = A_multiply & b0; //and the extended bits with A
	assign p1 = A_multiply & b1;
	assign p2 = A_multiply & b2;
	assign p3 = A_multiply & b3;
	assign q0 = {4'b0000, p0}; //move each and product and use it as 8-bits so it can be used in eight_adder
	assign q1 = {3'b000,  p1, 1'b0};
	assign q2 = {2'b00,   p2, 2'b00};
	assign q3 = {1'b0,    p3, 3'b000};

	eight_adder d1 (.x(q0), .y(q1), .z(s1), .cout()); //add the first and second product
	eight_adder d2 (.x(q2), .y(q3), .z(s2), .cout()); //the third and fourth
	eight_adder d3 (.x(s1), .y(s2), .z(pos_prod), .cout()); //get the positive product

	assign neg = A[3] ^ B[3]; //outputs one if only one of A or B is negative
	eight_adder negative_prod (.x(~pos_prod), .y(8'b00000001), .z(neg_prod), .cout()); //gets two's complement of the product (We couldn't use inverter_4bit because it accepts 4-bit values)

	onebitselector_4bit sel_lo (.a(pos_prod[3:0]), .b(neg_prod[3:0]), .s(neg), .cout(Result[3:0]));
	onebitselector_4bit sel_hi (.a(pos_prod[7:4]), .b(neg_prod[7:4]), .s(neg), .cout(Result[7:4]));
endmodule

// Buffer (11)

module buffer(a, b);
	input [3:0] a;
	output [7:0] b;
	assign b = {{4{a[3]}}, a};
endmodule

//choose operation
module mux_operation(x, y, s1, s2, Result, Carry);
	input [3:0] x, y;
	input s1, s2;
	output [7:0] Result;
	output Carry;
	wire add_carry;
	wire [7:0] Adder, Subtractor, Multiplier, Buffer; //will store each operation's output

	adder_4bit add_res (.a(x) , .b(y) , .s(Adder), .cout(), .carry4bits(add_carry));
	Subtraction sub_res (.a(x) , .b(y), .s(Subtractor));
	Multiplying mul_res (.A(x), .B(y), .Result(Multiplier));
	buffer buff (.a(x), .b(Buffer));
	
	twobitselector select_result (.a(Adder), .b(Subtractor), .c(Multiplier), .d(Buffer), .s1(s1), .s2(s2), .coutf(Result));
	assign Carry = (~s1 & ~s2) & add_carry;
endmodule

module abs_8bit(in, mag); //gets the absolute value of an 8-bit number
	input wire [7:0] in;
	output wire [7:0] mag;
	wire [7:0] neg_in;

	eight_adder neg (.x(~in), .y(8'b00000001), .z(neg_in), .cout());
	onebitselector sel (.a(in), .b(neg_in), .s(in[7]), .cout(mag));
endmodule

module bin7_to_bcd(b, tens, ones); //converts 7-bit unsigned magnitude (0 to 64) to two BCD digits
	input wire [6:0] b;
	output wire [3:0] tens, ones;

	wire ge10, ge20, ge30, ge40, ge50, ge60; //each one becomes 1 if the number is greater than or equal to its coefficient
	wire t2, t1, t0; //encoded tens bits
	wire [7:0] neg_tens_x10, diff; //two's complement of (10 * tens) and remainder

	assign ge60 = b[6] | (b[5] & b[4] & b[3] & b[2]); //checks if b >= 60
	assign ge50 = b[6] | (b[5] & b[4] & (b[3] | b[2] | b[1])); // >= 50
	assign ge40 = b[6] | (b[5] & (b[4] | b[3])); // >= 40
	assign ge30 = b[6] | b[5] | (b[4] & b[3] & b[2] & b[1]); // >= 30
	assign ge20 = b[6] | b[5] | (b[4] & (b[3] | b[2])); // >= 20
	assign ge10 = b[6] | b[5] | b[4] | (b[3] & (b[2] | b[1])); // >= 10

	assign t2 = ge40; //tens MSB
	assign t1 = ge20 ^ ge40 ^ ge60; //tens middle bit
	assign t0 = ge10 ^ ge20 ^ ge30 ^ ge40 ^ ge50 ^ ge60; //tens LSB
	assign tens = {1'b0, t2, t1, t0}; //4-bit tens BCD

	assign neg_tens_x10[0] = 1'b0; 
	assign neg_tens_x10[1] = t0; 
	assign neg_tens_x10[2] = t1 ^ t0; 
	assign neg_tens_x10[3] = t2 ^ (t1 & ~t0); 
	assign neg_tens_x10[4] = ~t1 & (t2 ^ t0); 
	assign neg_tens_x10[5] = ~t2 & (t1 | t0); 
	assign neg_tens_x10[6] = ge10; //sign extension
	assign neg_tens_x10[7] = ge10; //sign extension
	
	eight_adder sub10 (.x({1'b0, b}), .y(neg_tens_x10), .z(diff), .cout()); //subtracts (10 * tens) from b
	assign ones = diff[3:0]; //4-bit ones BCD output
endmodule

module bcd_to_7seg(d, seg); //converts BCD value to seven segment rendering
	input wire [3:0] d;
	output wire [6:0] seg;
	wire A, B, C, D; //individual BCD bits from MSB to LSB

	assign A = d[3];
	assign B = d[2];
	assign C = d[1];
	assign D = d[0];

	assign seg[0] = ~A & ~C & (B ^ D); //segment a
	assign seg[1] = B & (C ^ D); //segment b
	assign seg[2] = ~A & ~B & C & ~D; //segment c
	assign seg[3] = (B & (C ~^ D)) | (~A & ~B & ~C & D); //segment d
	assign seg[4] = D | (B & ~C); //segment e
	assign seg[5] = (~A & ~B & (C | D)) | (B & C & D); //segment f
	assign seg[6] = (~A & ~B & ~C) | (B & C & D); //segment g
endmodule

module LogicDesignProject (
input wire [1:0] KEY, //key[0] for clk and key[1] for reset
input wire [9:0] SW, //10 switches used for fpga operation
output reg [2:0] LEDR, //3 LEDs one for sign and one for carry and one for zero
output reg [6:0] HEX0, //seven segments
output reg [6:0] HEX1,
output wire [6:0] HEX2); //HEX2 is a wire so it can change as the user flips switches
	reg [3:0] REG0, REG1, REG2; // registries used
	wire [3:0] firstOP, secondOP; //first and second operand
	wire [7:0] result; //result 
	wire carryOP; //carry
	wire [3:0] switchOP = {SW[3], SW[2], SW[1], SW[0]}; //switch input (the right most switches)
	
	twobitselector_4bit REG1Select(.a(REG0), .b(REG1), .c(REG2), .d(switchOP), .s1(SW[7]), .s2(SW[6]), .coutf(firstOP)); //selects the first register
	twobitselector_4bit REG2Select(.a(REG0), .b(REG1), .c(REG2), .d(4'b0), .s1(SW[5]), .s2(SW[4]), .coutf(secondOP));//selects the second register
	
	mux_operation project(.x(firstOP), .y(secondOP), .s1(SW[9]), .s2(SW[8]), .Result(result), .Carry(carryOP)); //selects the operation from the left most switches and does it on the first and second operand
	
	wire r0Result = (~SW[5]) & (~SW[4]); //will be used in multiplexer to change the value of REG0
	wire r1Result = (~SW[5]) &  SW[4];  //will be used in multiplexer to change the value of REG1
	wire r2Result =  SW[5]  & (~SW[4]); //will be used in multiplexer to change the value of REG2
	
	wire [3:0] REG0New, REG1New, REG2New; //each one will change depending on user input
	wire [3:0] result_4bit = result[3:0]; //the truncated part of the result to be stored in the registers
	onebitselector_4bit mux_r0 (.a(REG0), .b(result_4bit), .s(r0Result), .cout(REG0New)); //if the user chooses the corresponding switches the value will change if not the value will remain constant
	onebitselector_4bit mux_r1 (.a(REG1), .b(result_4bit), .s(r1Result), .cout(REG1New));
	onebitselector_4bit mux_r2 (.a(REG2), .b(result_4bit), .s(r2Result), .cout(REG2New));
	
	assign HEX2[0] = SW[8] & ~SW[9]; //HEX2 is the operation result display
	assign HEX2[1] = 0;
	assign HEX2[2] = SW[9] & ~SW[8];
	assign HEX2[3] = SW[8] & ~SW[9];
	assign HEX2[4] = SW[8];
	assign HEX2[5] = SW[9] | SW[8];
	assign HEX2[6] = ~SW[9];
	
	wire [7:0] mag; //gets the positive magnitude of the result
	wire [3:0] tens, ones; //will store values for tens (HEX1) and ones (HEX0) values
	wire [6:0] HEX0_next, HEX1_next; //will store the 7-bit value that will light the seven segment

	abs_8bit get_mag (.in(result), .mag(mag));
	bin7_to_bcd to_bcd (.b(mag[6:0]), .tens(tens), .ones(ones));
	bcd_to_7seg dec_hex1 (.d(tens), .seg(HEX1_next));
	bcd_to_7seg dec_hex0 (.d(ones), .seg(HEX0_next));
	
	always @(negedge KEY[0] /*or negedge KEY[1]*/) begin
		/*if (KEY[1] == 0) begin (Optional Reset button)
			REG0 <= 4'b0000; //reset all registers to 0
			REG1 <= 4'b0000;
			REG2 <= 4'b0000;

			HEX0 <= 7'b1000000; // display 0 on result seven segments 
			HEX1 <= 7'b1000000; 

			LEDR <= 3'b100;     // clear all LEDs and keep 0 flag on
		end else begin*/
			REG0 <= REG0New;
			REG1 <= REG1New;
			REG2 <= REG2New;

			HEX0 <= HEX0_next;
			HEX1 <= HEX1_next;

			LEDR[0] <= carryOP; //carry flag
			LEDR[1] <= result[7]; //sign flag
			LEDR[2] <= ~(result[7] | result[6] | result[5] | result[4] | result[3] | result[2] | result[1] | result[0]); //zero flag
		//end
	end
endmodule