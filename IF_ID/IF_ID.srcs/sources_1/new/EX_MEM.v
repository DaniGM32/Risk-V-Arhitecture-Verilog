`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/31/2025 09:24:28 PM
// Design Name: 
// Module Name: EX_MEM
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


module EX_MEM(input clk,
              input reset,
              input write, // semnal de scriere pentru registrul de pipeline (stall)
              
              input ZERO_EX,  // flagul zero calculat de ALU in etapa EX
              input [31:0] ALU_OUT_EX,  // rezultatul calculat de ALU in etapa EX
              input [31:0] PC_Branch_EX,  // adresa de salt calculata in etapa EX
              input [31:0] REG_DATA2_EX_FINAL,    // valoarea registrului sursa 2 selectata
              input [4:0] RD_EX,       // adresa registrului destinatie
              input RegWrite_EX,       // semnal de scriere in bancul de registri
              input MemtoReg_EX,       // semnal pentru selectia intre memorie si ALU
              input MemRead_EX,        // semnal pentru activarea citirii din memorie
              input MemWrite_EX,       // semnal pentru activarea scrierii in memorie
              input [1:0] ALUop_EX,    // semnal de control ALUop
              input ALUSrc_EX,         // semnal de selectie intre RS2 si valoarea imediata
              input Branch_EX,         // semnal de identificare a instructiunilor de tip branch
              
              output reg ZERO_MEM,                // flag zero propagat in etapa MEM
              output reg [31:0] ALU_OUT_MEM,      // rezultatul ALU propagat in etapa MEM
              output reg [31:0] PC_Branch_MEM,    // adresa de salt propagata in etapa MEM 
              output reg [31:0] REG_DATA2_MEM_FINAL, // valoarea registrului sursa 2 propagata in MEM
              output reg [4:0] RD_MEM,   // adresa registrului destinatie propagata in MEM 
              output reg RegWrite_MEM,   // semnal RegWrite propagat in etapa MEM
              output reg MemtoReg_MEM,   // semnal MemtoReg propagat in etapa MEM
              output reg MemRead_MEM,    // semnal MemRead propagat in etapa MEM
              output reg MemWrite_MEM,    // semnal MemWrite propagat in etapa MEM
              output reg [1:0] ALUop_MEM,  // semnal ALUop propagat in etapa MEM
              output reg ALUSrc_MEM,   // semnal ALUSrc propagat in etapa MEM
              output reg Branch_MEM);  // semnal Branch propagat in etapa MEM
     
     always@(posedge clk) begin
        if (reset) begin 
         ZERO_MEM <= 0;
         ALU_OUT_MEM <= 0;
         PC_Branch_MEM <= 32'b0;
         REG_DATA2_MEM_FINAL <= 32'b0;
         RD_MEM <= 0;
         RegWrite_MEM <= 0;
         MemtoReg_MEM <= 0;
         MemRead_MEM <= 0;
         MemWrite_MEM <= 0;
         ALUop_MEM <= 0;
         ALUSrc_MEM <= 0;
         Branch_MEM <= 0;
        end 
        else begin
            // aici are loc stallul, daca write e 1, proc functioneaza normal,
            // permite instructiunilor sa avanseze prin pipeline
            // daca write e 0, reg isi pastreaza vechile valori, instr nu progreseaza 
           if (write)
           begin 
             ZERO_MEM <= ZERO_EX;
             ALU_OUT_MEM <= ALU_OUT_EX;
             PC_Branch_MEM <= PC_Branch_EX;
             REG_DATA2_MEM_FINAL <= REG_DATA2_EX_FINAL;
             RD_MEM <= RD_EX;
             RegWrite_MEM <= RegWrite_EX;
             MemtoReg_MEM <= MemtoReg_EX;
             MemRead_MEM <= MemRead_EX;
             MemWrite_MEM <= MemWrite_EX;
             ALUop_MEM <= ALUop_EX;
             ALUSrc_MEM <= ALUSrc_EX;
             Branch_MEM <= Branch_EX;
           end
        end 
     end         
     
endmodule
