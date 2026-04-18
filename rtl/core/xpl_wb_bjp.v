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
// File       : xpl_wb_bjp.v
// Module     : xpl_wb_bjp(BJP)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-16
// Version    : v1.0
// Description: Branch Jump Unit.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_wb_bjp (

    // Pure Combinational Logic

    input               i_ex_bjp_req,    // result from bju direct output
    input               i_ex_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    input               i_ex_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    input               i_ex_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    input               i_ex_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    input               i_ex_fencei_req,

    input   [`xWidth]   i_ex_alu_res,
    input               i_ex_alu_cmp_res,

    input   [`xWidth]   i_ex_instr_pc,
    input   [1:0]       i_ex_instr_skip, 
    input   [2:0]       i_ex_instr_id,

    output  [`xWidth]   o_bjp_target,
    output              o_bjp_flush_pc_req,
    output  [`xWidth]   o_bjp_res,
    output              o_bjp_flush_req,
    output              o_bjp_flush_type,
    output  [2:0]       o_bjp_flush_id

    );

    // Direction Predict in IF stage:
    // B-type : jump back taken, jump forward not taken
    // JAL    : taken
    // JALR   : not taken and stall to wait ALU return
    //
    // In BJP Unit, we can get the true result, some instruction must be overwrite:
    // prediction is taken : 
    //     if prediction is true, no need to jump but need flush, type = 0.
    //     if prediction is false, need jump and flush, type = 1. Pipeline will resume if stall
    // prediction is not taken : 
    //     if prediction is true, no need to jump nor flush.
    //     if prediction is false, need jump and flush, type = 0. Pipeline will resume if stall
    //
    //                               ---- qyley NOTE June 16th, 2022

    wire bjp_condi = i_ex_bjp_req 
                   & ~(i_ex_beq_req&i_ex_alu_cmp_res)
                   & ~(i_ex_bne_req&~i_ex_alu_cmp_res) 
                   & ~(i_ex_blt_req&~i_ex_alu_cmp_res) 
                   & ~(i_ex_bge_req&i_ex_alu_cmp_res) ;

    wire instr_bp = |i_ex_instr_skip;

    reg need_jump;
    reg need_flush;
    reg flush_type;
    always @(*) begin
        case ({instr_bp,bjp_condi})
            2'b00: {need_jump, need_flush, flush_type} = 3'b000; // not taken and true, do not flush
            2'b01: {need_jump, need_flush, flush_type} = 3'b111; // not taken and false, flush all
            2'b11: {need_jump, need_flush, flush_type} = 3'b010; // taken and true, flush instr in current branch
            2'b10: {need_jump, need_flush, flush_type} = 3'b101; // taken and false, flush instr not in current branch
            default : {need_jump, need_flush, flush_type} = 3'b000;
        endcase
    end

    wire [`xWidth] pc_callback = i_ex_instr_pc + {i_ex_instr_skip, 2'b0};

    assign o_bjp_res          = i_ex_instr_pc + 4;
    assign o_bjp_target       = i_ex_fencei_req ? o_bjp_res : bjp_condi ? i_ex_alu_res : pc_callback;
    assign o_bjp_flush_pc_req = need_jump;
    assign o_bjp_flush_req    = need_flush;
    assign o_bjp_flush_type   = flush_type;
    assign o_bjp_flush_id     = i_ex_instr_id;

endmodule