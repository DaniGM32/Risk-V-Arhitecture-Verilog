`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/28/2025 03:22:11 PM
// Design Name: 
// Module Name: ALU
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module ALU(input [3:0] ALUop,       // ALUinput ce selecteaza operatia
           input [31:0] ina,inb,    // operanzii ce iau parte la operatie
           output zero,             // semnal ce verifica daca rezultatul este 0
           output reg [31:0] out);  // rezultatul operatiei

    always@(*)
    begin 
        case(ALUop)
            // add (i)
            4'b0010: 
                out <= ina + inb;
            //  beq, bne 
            4'b0110: 
                out <= ina - inb;
            // and (i)
            4'b0000:            
                out <= ina & inb;
            // or (i)
            4'b0001:
                out <= ina | inb;
            // xor (i)
            4'b0011:
                out <= ina ^ inb;
            // srl (i)
            4'b0101:
                out <= ina >> inb[4:0];
            // sll (i)
            4'b0100:
                out <= ina << inb[4:0];
            // sra (i)
            4'b1001:    
                out <= $signed(ina) >>> inb[4:0];
            // bltu, bgeu
            4'b0111:
                out <= (ina < inb) ? 32'b1 : 32'b0;
            // blt, bge
            4'b1000:
                out <= ($signed(ina) < $signed(inb)) ? 32'b1 : 32'b0; 
            
            default: begin
                out <= 32'b0;
            end
        endcase 
    end        
    
    // semnal pt instructiuni de genul beq, ca sa verif
    // daca e indeplinita conditia de salt
    assign zero = (out==32'b0)? 1'b1 : 1'b0;    
    
endmodule
