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
// File       : xpl_wb_stgreg.v
// Module     : xpl_wb_stgreg(STGR)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-23
// Version    : v1.0
// Description: Stage Registers.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_wb_stgreg (
    input               i_sys_clk,
    input               i_sys_rst,

    // Pipeline Control
    input               i_wb_stall,
    input               i_wb_flush,
    input               i_wb_flush_type,
    input   [2:0]       i_wb_flush_id,
    input   [2:0]       i_ex_instr_id,
    input               i_ex_instr_vld,

    //
`ifdef SIM_SOURCE
    input   [`xWidth]   i_ex_instr_pc,
    input   [`xWidth]   i_ex_instr,
    input   [`xWidth]   i_ex_rs1,
    input   [`xWidth]   i_ex_rs2,
    input   [`xWidth]   i_ex_csr,
    input   [`xWidth]   i_ex_imm,
`endif

    input               i_cmt_wrbk_req,
    input   [4:0]       i_cmt_wrbk_addr,
    input   [`xWidth]   i_cmt_wrbk_data,

    input               i_cmt_wcsr_req,
    input   [11:0]      i_cmt_wcsr_addr,
    input   [`xWidth]   i_cmt_wcsr_data,

    input               i_cmt_bjp_req,
    input   [`xWidth]   i_cmt_bjp_target,
    input               i_cmt_bjp_ret,

    input               i_cmt_flush_req,
    input               i_cmt_flush_type,
    input   [2:0]       i_cmt_flush_id,
    //
`ifdef SIM_SOURCE
    output  [`xWidth]   o_wb_instr_pc,
    output  [`xWidth]   o_wb_instr,
    output  [`xWidth]   o_wb_rs1,
    output  [`xWidth]   o_wb_rs2,
    output  [`xWidth]   o_wb_csr,
    output  [`xWidth]   o_wb_imm,
`endif

    output              o_wb_wrbk_req,
    output  [4:0]       o_wb_wrbk_addr,
    output  [`xWidth]   o_wb_wrbk_data,

    output              o_wb_wcsr_req,
    output  [11:0]      o_wb_wcsr_addr,
    output  [`xWidth]   o_wb_wcsr_data,

    output              o_wb_bjp_req,
    output  [`xWidth]   o_wb_bjp_target,
    output              o_wb_bjp_ret,

    output              o_wb_flush_req,
    output              o_wb_flush_type,
    output  [2:0]       o_wb_flush_id
    );

`ifdef SIM_SOURCE
    localparam WB_STGLEN = 1+5+1+12+1+1+1+3+`xLen*9+1;
`else 
    localparam WB_STGLEN = 1+5+1+12+1+1+1+3+`xLen*3+1;
`endif
    // If flush condition meet
    // set output invalid, 
    // and be careful to clear the register which has 'EN' pin.
    wire stgr_flush = (( i_wb_flush_type & (i_ex_instr_id!=i_wb_flush_id))
                    | (i_wb_flush & (i_ex_instr_id==i_wb_flush_id)));

    wire wb_wrbk_req;
    wire wb_wcsr_req;
    wire wb_bjp_req;
    wire wb_flush_req;
    wire wb_flush_type;

    limber_gnrl_dffr #(WB_STGLEN) dfflr(i_sys_clk, i_sys_rst, {
        `ifdef SIM_SOURCE
            i_ex_instr_pc,
            i_ex_instr,
            i_ex_rs1,
            i_ex_rs2,
            i_ex_csr,
            i_ex_imm,
        `endif

            i_cmt_wrbk_req,
            i_cmt_wrbk_addr,
            i_cmt_wrbk_data,

            i_cmt_wcsr_req,
            i_cmt_wcsr_addr,
            i_cmt_wcsr_data,

            i_cmt_bjp_req,
            i_cmt_bjp_target,
            i_cmt_bjp_ret,

            i_cmt_flush_req,
            i_cmt_flush_type,
            i_cmt_flush_id
        },{
        `ifdef SIM_SOURCE
            o_wb_instr_pc,
            o_wb_instr,
            o_wb_rs1,
            o_wb_rs2,
            o_wb_csr,
            o_wb_imm,
        `endif

            wb_wrbk_req,
            o_wb_wrbk_addr,
            o_wb_wrbk_data,

            wb_wcsr_req,
            o_wb_wcsr_addr,
            o_wb_wcsr_data,

            wb_bjp_req,
            o_wb_bjp_target,
            o_wb_bjp_ret,

            wb_flush_req,
            wb_flush_type,
            o_wb_flush_id
        }
    );

    reg stgr_vld_r;
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            stgr_vld_r <= #1 0;
        end else begin
            if(stgr_flush)
                stgr_vld_r <= #1 0;
            else
                stgr_vld_r <= #1 i_ex_instr_vld;
        end
    end

    assign o_wb_wrbk_req = wb_wrbk_req & stgr_vld_r;
    assign o_wb_wcsr_req = wb_wcsr_req & stgr_vld_r;
    assign o_wb_bjp_req = wb_bjp_req & stgr_vld_r;
    assign o_wb_flush_req = wb_flush_req & stgr_vld_r;
    assign o_wb_flush_type = wb_flush_type & stgr_vld_r;

endmodule