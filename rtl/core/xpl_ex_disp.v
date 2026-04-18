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
// File       : xpl_ex_disp.v
// Module     : xpl_ex_disp(DISP)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-15
// Version    : v1.0
// Description: Dispacther of operand and opcode.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_ex_disp (

    // input i_sys_clk,
    // input i_sys_rst,

    // input   [2:0]       i_of_instr_id,
    // input   [1:0]       i_of_instr_skip,
    // input               i_of_instr_vld,

    input               i_of_bjp_req,
    input               i_of_csr_req,    // result from csr direct output, use csr as op2
    input               i_of_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
    input               i_of_imm_req,    // 1: use immediate as op2
    input               i_of_auipc_req,  // 1: use pc as op1
    input               i_of_zimm_req,   // 1: use zimm as op1

    input   [`xWidth]   i_of_rs1,
    input   [`xWidth]   i_of_rs2,
    input   [`xWidth]   i_of_imm,
    input   [`xWidth]   i_of_csr,
    input   [`xWidth]   i_of_instr_pc,

    output  [`xWidth]   o_disp_op1, // add
    output  [`xWidth]   o_disp_op2, // add/shifter
    output  [`xWidth]   o_disp_op3, // cmp/xor/shift
    output  [`xWidth]   o_disp_op4, // cmp/xor
    output  [`xWidth]   o_disp_op5, // and/or
    output  [`xWidth]   o_disp_op6, // and/or

    output  [`xWidth]   o_disp_csrrw_d

);
    wire [`xWidth] zimm_full = i_of_csrrc_req ? {{`xLen-5{1'b1}}, ~i_of_imm[4:0]} : {{`xLen-5{1'b0}}, i_of_imm[4:0]};

    // op1 fed Adder
    assign o_disp_op1 = i_of_auipc_req ? i_of_instr_pc : i_of_rs1;
    // op2 fed Adder/Shifter
    assign o_disp_op2 = i_of_imm_req ? i_of_imm : i_of_rs2;
    // op3 fed Comparer/XOR gate/Shifter
    assign o_disp_op3 = i_of_rs1;
    // op4 fed Comparer/XOR gate
    assign o_disp_op4 = ~i_of_bjp_req&i_of_imm_req? i_of_imm : i_of_rs2;
    // op5 fed and/or gate
    assign o_disp_op5 = i_of_zimm_req ? zimm_full : i_of_rs1;
    // op6 fed and/or gate
    assign o_disp_op6 = i_of_csr_req ? i_of_csr : i_of_imm_req ? i_of_imm : i_of_rs2;

    // csrrw_d use to do csrrw calculate(direct output to commit)
    assign o_disp_csrrw_d = i_of_zimm_req ? {i_of_csr[`xLen-1:5], i_of_imm[4:0]} : i_of_rs1;

endmodule