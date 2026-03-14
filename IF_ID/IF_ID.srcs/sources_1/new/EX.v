`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/29/2025 01:29:43 PM
// Design Name: 
// Module Name: EX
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


module EX(input [31:0] IMM_EX,          // valoarea immediate in ex  
          input [31:0] REG_DATA1_EX,    // val reg sursa 1
          input [31:0] REG_DATA2_EX,    // val reg sursa 2
          input [31:0] PC_EX,           // adr instr curenta in ex
          input [2:0] FUNCT3_EX,        // funct3 pt instr din ex
          input [6:0] FUNCT7_EX,        // funct7 pt instr din ex
          input [4:0] RD_EX,            // adr reg dest
          input [4:0] RS1_EX,           // adr reg sursa 1
          input [4:0] RS2_EX,           // adr reg sursa 2
          input RegWrite_EX,            // semnal de scriere in bancu de registri
          input MemtoReg_EX,            // semnal de sel propagat pana la etapa wb (nu l fol aici)
          input MemRead_EX,             // semnal pt act citire din memorie
          input MemWrite_EX,            // semnal pt act scriere in memorie
          input [1:0] ALUop_EX,         // semnal de control aluop
          input ALUSrc_EX,              // semnal de sel intre rs2 si val imediata
          input Branch_EX,              // semnal de identificare a instructiunilor de tip branch
          input [1:0] forwardA,forwardB,    // semnalele de sel pt mux urile de forwarding
          
          input [31:0] ALU_DATA_WB,     // val calculata de alu prezenta in wb
          input [31:0] ALU_OUT_MEM,     // val calculata de alu prezenta in mem
          
          output ZERO_EX,               // flag 0 calculat de alu
          output [31:0] ALU_OUT_EX,     // rez calculat de alu in ex
          output [31:0] PC_Branch_EX,   // adr de salt calculata in ex
          output [31:0] REG_DATA2_EX_FINAL  // val reg sursa 2 selectata dintre val prez in etapele ex, mem si wb
          );
          
wire [31:0] OUTPUT_MUX_1, OUTPUT_MUX_2, OUTPUT_MUX_3;
wire [3:0] ALU_cont;

//          always @* begin
//                  $display("valori inainte de primul mux4_1");
//                  $display("%h",REG_DATA1_EX);
//                  $display("%h",REG_DATA2_EX);
//                  $display("%h",ALU_DATA_WB);
//                  $display("%h",ALU_OUT_MEM);
//          end
          // muxurile astea rezolva RAW
          // treb sa aleg intre val citite din reg_data1 sau reg_data2 sau val bypassuite din etapele urm
          // wb sau ex
          mux4_1 MUX1(REG_DATA1_EX,
                      ALU_DATA_WB, 
                      ALU_OUT_MEM,
                      0,
                      forwardA,
                      OUTPUT_MUX_1);
                      
//          always @* begin
//                  $display("valori inainte de al doilea mux4_1");
//                  $display("%h",REG_DATA1_EX);
//                  $display("%h",REG_DATA2_EX);
//                  $display("%h",ALU_DATA_WB);
//                  $display("%h",ALU_OUT_MEM);
//          end
        
                      
          mux4_1 MUX2(REG_DATA2_EX,
                      ALU_DATA_WB, 
                      ALU_OUT_MEM,
                      0,
                      forwardB,
                      OUTPUT_MUX_2);
                      
//          always @* begin
//                 $display("valori dupa muxurile 4_1, inainte de 2_1");
//                 $display("%h",OUT_MUX_2);
//                 $display("%h",IMM_EX);
//                 $display("%b",ALUSrc_EX);
//                 $display("%h",OUT_MUX_3);
//         end

         mux2_1 MUX3(OUTPUT_MUX_2,
                         IMM_EX,        
                         ALUSrc_EX,
                         OUTPUT_MUX_3);

         ALUcontrol ALUControlUnit(ALUop_EX,    
                                   FUNCT7_EX,    
                                   FUNCT3_EX,
                                   ALU_cont);
         ALU ALUModule(ALU_cont,
                         OUTPUT_MUX_1,
                         OUTPUT_MUX_3,
                         ZERO_EX,
                         ALU_OUT_EX);

//         always @* begin
//                $display("valorile dupa ALU");
//                $display("%h",ALU_cont);
//                $display("%h",OUT_MUX_1);
//                $display("%b",OUT_MUX_3);
//                $display("%h",ALU_OUT_EX);
//         end                
         // in cazu unei instructiuni de tip branch, procesorul sare
         // la adresa calculata de modulul de mai jos           
         adder ADDER_EX(PC_EX,
                      IMM_EX,
                      PC_Branch_EX);
        
        assign REG_DATA2_EX_FINAL = OUTPUT_MUX_2;
endmodule
