`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/28/2025 08:56:16 PM
// Design Name: 
// Module Name: forwarding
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


module forwarding(input [4:0] rs1,      // adresa reg sursa 1 in EX
                  input [4:0] rs2,      // adr reg sursa 2 din etapa EX
                  input [4:0] ex_mem_rd,    // adr reg dest in etapa MEM
                  input [4:0] mem_wb_rd,    // adr reg dest in etapa WB
                  input ex_mem_regwrite,    // semnalul de control RegWrite din etapa MEM
                  input mem_wb_regwrite,    // -'- din etapa WB
                  output reg [1:0] forwardA,forwardB);      // semnalele de sel a multiplexoarelor
                                                            // ce vor alege val ce trebuie bypassata
    // rezolva hazardurile de tip raw
    // tratez mai intai toate cazurile pt forwardA si apoi toate cazurile pt forwardB
    always@(*) begin
        if (ex_mem_regwrite && (ex_mem_rd != 5'b0) && (ex_mem_rd == rs1))
            // daca instr din etapa mem scrie in registrii, registrul dest e dif de x0
            // si coincide cu reg sursa din ex
            forwardA <= 2'b10;
        else if (mem_wb_regwrite 
                 && (mem_wb_rd != 5'b0) 
                 && !(ex_mem_regwrite && (ex_mem_rd != 5'b0) 
                 && (ex_mem_rd == rs1)) && (mem_wb_rd == rs1))
            // daca instr din etapa wb scrie in registrii, dest e dif de x0 
            // si coincide cu sursa din ex
            forwardA <= 2'b01;     
        else
            // ALU ia direct datele citite din bancul de registrii (etapa ID) 
            forwardA <= 2'b00;
        
        if(ex_mem_regwrite 
           && (ex_mem_rd != 5'b0) 
           && (ex_mem_rd == rs2))
            forwardB <= 2'b10;
        else if (mem_wb_regwrite 
                 && (mem_wb_rd != 5'b0) 
                 && !(ex_mem_regwrite && (ex_mem_rd != 5'b0) 
                 && (ex_mem_rd == rs2)) 
                 && (mem_wb_rd == rs2))
            forwardB <= 2'b01;
        else 
            forwardB <= 2'b00;
    end  
endmodule
