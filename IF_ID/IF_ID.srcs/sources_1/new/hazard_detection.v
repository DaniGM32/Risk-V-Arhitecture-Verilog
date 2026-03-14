`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/28/2025 02:12:57 PM
// Design Name: 
// Module Name: hazard_detection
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


module hazard_detection(input [4:0] rd,     // adr reg destinatie din EX
                        input [4:0] rs1,    // adr reg sursa1 decodif in ID
                        input [4:0] rs2,    // adr reg sursa2 decodif in ID
                        input MemRead,      // semnal de control MemRead din EX
                        output reg PCwrite, // semnalul ce controleaza scrierea in reg PC
                        output reg IF_IDwrite,      // semnal ce controleaza scrierea in reg IF_ID
                        output reg control_sel);    // semnal transmis spre unitatea de control
    // MemRead verifica daca instr din EX este un load
    always@(*) begin 
        // daca reg dest al instr load din EX coincide cu oricare
        // din reg sursa ai instructiunii din ID
        if (MemRead && ((rd == rs1)||(rd == rs2))) begin 
              PCwrite = 1'b0;
              IF_IDwrite = 1'b0;
              control_sel = 1'b1;
        end
        else begin 
              PCwrite = 1'b1;
              IF_IDwrite = 1'b1;
              control_sel = 1'b0;
        end  
    end                         
    
endmodule
