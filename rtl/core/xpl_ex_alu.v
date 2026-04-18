///////////////////////////////////////////////////////////////////////////////
//
// Copyright 2022 qyley, UESTC 
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
//
// Project    : Limber XPLOR
// File       : xpl_ex_alu.v
// Module     : xpl_ex_alu(ALU)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-15
// Version    : v1.0
// Description: Arithmetic Logic Unit in EX stage.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_ex_alu (

    // Pure Combinational Logic
    input               i_of_alu_req,
    input               i_of_op_add,   // res = op1 + op2
    input               i_of_op_sub,   // res = op1 - op2, when op_sub = 1, op_add must = 1
    input               i_of_op_sll,   // res = op1 << op2[4:0] (zero-padding)
    input               i_of_op_slt,   // res = 1 if op1 < op2 (signed)
    input               i_of_op_sltu,  // res = 1 if op1 < op2 (unsigned), when op_sltu = 1, op_slt must = 1
    input               i_of_op_xor,   // res = op1 ^ op2 (bitwise-xor)
    input               i_of_op_srl,   // res = op1 >> op2[4:0] (zero-padding)
    input               i_of_op_sra,   // res = op1 >> op2[4:0] (sign-padding), when op_sra = 1, op_srl must = 1
    input               i_of_op_or,    // res = op1 | op2
    input               i_of_op_and,   // res = op1 & op2

    input   [`xWidth]   i_disp_op1,
    input   [`xWidth]   i_disp_op2,

    input   [`xWidth]   i_disp_op3,
    input   [`xWidth]   i_disp_op4, 

    input   [`xWidth]   i_disp_op5, 
    input   [`xWidth]   i_disp_op6, 

    output  [`xWidth]   o_alu_res, // no need data valid because the alu is combinational
    output  [`xWidth]   o_alu_res2, // no need data valid because the alu is combinational
    output              o_alu_cmp_res // no need data valid because the alu is combinational

    );


    // xor gate
    wire [`xWidth] xor_op1 = i_disp_op3;
    wire [`xWidth] xor_op2 = i_disp_op4;
    wire [`xWidth] xor_res = xor_op1 ^ xor_op2;

    // oe gate
    wire [`xWidth] or_res = i_disp_op5 | i_disp_op6;

    // and gate
    wire [`xWidth] and_res = i_disp_op5 & i_disp_op6;

    // adder
    wire [`xWidth] add_op1 = i_disp_op1;
    wire [`xWidth] add_op2 = i_of_op_sub ? (-i_disp_op2) : i_disp_op2;
    wire [`xWidth] add_sub_res = add_op1 + add_op2;

    // left shifter
    wire [`xWidth] sll_res = i_disp_op3 << i_disp_op2[4:0];

    // right shifter
    wire [2*`xLen-1:0] srl_msk = {{`xLen{i_of_op_sra&i_disp_op3[`xLen-1]}}, i_disp_op3};
    wire [`xWidth] srl_res = srl_msk >> i_disp_op2[4:0];

    // comparer
    wire [`xWidth] cmp_op1 = i_disp_op3;
    wire [`xWidth] cmp_op2 = i_disp_op4;
    wire op1_lt_op2 = i_of_op_sltu ? (cmp_op1<cmp_op2) : ($signed(cmp_op1)<$signed(cmp_op2));


    wire[31:0] cmp_res = {{`xLen-1{1'b0}}, op1_lt_op2};

    reg[31:0] alu_datapath_res;
    reg[31:0] alu_datapath_res2;

    always @ (*) begin
        alu_datapath_res = 32'h0;
        case (1'b1)
            i_of_op_add:  alu_datapath_res = add_sub_res;
            i_of_op_xor:  alu_datapath_res = xor_res;
            i_of_op_or:   alu_datapath_res = or_res;
            i_of_op_and:  alu_datapath_res = and_res;
        endcase
    end
    always @ (*) begin
        alu_datapath_res2 = 32'h0;
        case (1'b1)
            i_of_op_sll:  alu_datapath_res2 = sll_res;
            i_of_op_srl:  alu_datapath_res2 = srl_res;
        endcase
    end

    assign o_alu_res = alu_datapath_res;
    assign o_alu_res2 = alu_datapath_res2;
    assign o_alu_cmp_res = ((i_of_op_xor&~i_of_alu_req)&(|xor_res)) 
                         | ((i_of_op_slt)&(op1_lt_op2));

endmodule