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
// File       : xpl_if_mdec.v
// Module     : xpl_if_mdec(MDEC)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-11
// Version    : v1.0
// Description: micro-decode.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_if_mdec (

    // Pure Combinational

    input   [`xWidth]   i_pref_instr,
    input               i_pref_instr_vld,

    output              o_mdec_b,
    output              o_mdec_jal,
    output              o_mdec_jalr,
    output  [`xWidth]   o_mdec_b_ofs,
    output  [`xWidth]   o_mdec_jal_ofs
);

    wire [6:0] predec_opcode = i_pref_instr[`opcodeWidth];

    wire predec_jalr = predec_opcode==`RV32I_JALR;
    wire predec_b = predec_opcode==`RV32I_B;
    wire predec_jal = predec_opcode==`RV32I_JAL;
    wire [`xWidth] predec_b_ofs = {{`xLen-12{i_pref_instr[31]}}, i_pref_instr[7], i_pref_instr[30:25], i_pref_instr[11:8], 1'b0};
    wire [`xWidth] predec_jal_ofs = {{`xLen-20{i_pref_instr[31]}}, i_pref_instr[19:12], i_pref_instr[20], i_pref_instr[30:21], 1'b0};

    assign o_mdec_b = i_pref_instr_vld & predec_b;
    assign o_mdec_jal = i_pref_instr_vld & predec_jal;
    assign o_mdec_jalr = i_pref_instr_vld & predec_jalr;
    assign o_mdec_b_ofs = predec_b_ofs;
    assign o_mdec_jal_ofs = predec_jal_ofs;

endmodule