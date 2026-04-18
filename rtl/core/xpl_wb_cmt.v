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
// File       : xpl_wb_cmt.v
// Module     : xpl_wb_cmt(CMT)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-15
// Version    : v1.0
// Description: Instruction Commit & Retire.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_wb_cmt (

    input               i_sys_clk,
    input               i_sys_rst,

    input               i_wb_stall,

    input   [`xWidth]   i_ex_instr_pc,
    input               i_ex_instr_vld,
    input   [2:0]       i_ex_instr_id,

    input               i_ex_alu_req,
    input   [`xWidth]   i_ex_alu_res,
    input   [`xWidth]   i_ex_alu_res2,
    input               i_ex_alu_cmp_res,

    input               i_ex_bjp_req,
    input   [`xWidth]   i_bjp_target,
    input   [`xWidth]   i_bjp_res,
    input               i_bjp_flush_pc_req,
    input               i_bjp_flush_req,
    input               i_bjp_flush_type,
    input   [2:0]       i_bjp_flush_id,

    input               i_ex_lsu_req,
    input   [`xWidth]   i_lsu_res,
    input               i_lsu_vld,

    input               i_ex_csr_req,
    input   [`xWidth]   i_ex_csr,
    input               i_ex_csrrw_req,
    input   [`xWidth]   i_ex_csrrw_d,
    input   [11:0]      i_ex_csr_addr,
    input   [4:0]       i_ex_rd_addr,

    input               i_ex_sys_req,

    // stall IF and ID stage if execute not finish
    output              o_cmt_stall_req,

    output              o_cmt_wrbk_req,
    output  [4:0]       o_cmt_wrbk_addr,
    output  [`xWidth]   o_cmt_wrbk_data,

    output              o_cmt_wcsr_req,
    output  [11:0]      o_cmt_wcsr_addr,
    output  [`xWidth]   o_cmt_wcsr_data,

    output              o_cmt_bjp_req,
    output  [`xWidth]   o_cmt_bjp_target,
    output              o_cmt_bjp_ret,

    output              o_cmt_flush_req,
    output              o_cmt_flush_type,
    output  [2:0]       o_cmt_flush_id,

    output              o_cmt_instr_vld
    );
    
    reg commited;
    wire cmt_vld = i_ex_sys_req | i_ex_alu_req | i_ex_bjp_req | (i_ex_lsu_req&i_lsu_vld) | i_ex_csr_req;

    assign o_cmt_wrbk_data = ({`xLen{i_ex_lsu_req}} & i_lsu_res) 
                           | ({`xLen{i_ex_csr_req}} & i_ex_csr)
                           | ({`xLen{i_ex_bjp_req}} & i_bjp_res)
                           | ({`xLen{i_ex_alu_req}} & (i_ex_alu_res|i_ex_alu_res2|{{`xLen-1{1'b0}},i_ex_alu_cmp_res}));
    assign o_cmt_wrbk_addr = i_ex_rd_addr;
    assign o_cmt_wrbk_req  = cmt_vld&o_cmt_instr_vld;

    assign o_cmt_wcsr_data = i_ex_csrrw_req ? i_ex_csrrw_d : i_ex_alu_res;
    assign o_cmt_wcsr_addr = i_ex_csr_addr;
    assign o_cmt_wcsr_req  = i_ex_csr_req&o_cmt_instr_vld;

    assign o_cmt_stall_req = i_ex_instr_vld & ~cmt_vld&~commited;

    assign o_cmt_bjp_req = i_bjp_flush_pc_req&o_cmt_instr_vld;
    assign o_cmt_bjp_target = i_bjp_target;
    assign o_cmt_bjp_ret = i_ex_bjp_req;
    assign o_cmt_flush_req = i_bjp_flush_req&o_cmt_instr_vld;
    assign o_cmt_flush_type = i_bjp_flush_type;
    assign o_cmt_flush_id = i_bjp_flush_id;


    
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            commited <= #1 0;
        end
        else begin
            if(i_wb_stall&cmt_vld&i_ex_instr_vld)
                commited <= #1 1;
            else if(~i_wb_stall)
                commited <= #1 0;
            else
                commited <= #1 commited;
        end
    end

    assign o_cmt_instr_vld = i_ex_instr_vld & ~commited;
endmodule