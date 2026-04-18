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
// File       : xpl_if.v
// Module     : xpl_if(IF)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: IF stage.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_if (
    input               i_sys_clk,
    input               i_sys_rst,

    // instruction fetch interface
    output  [`xWidth]   o_fetch_addr,
    output              o_fetch_req,
    input               i_fetch_grt,
    input   [`xWidth]   i_fetch_data,
    input               i_fetch_vld,

    // pipeline control signal
    input               i_pipe_if_stall,
    input               i_pipe_flush,
    input               i_pipe_flush_pc,
    input               i_pipe_flush_type,
    input   [2:0]       i_pipe_flush_id,
    input   [`xWidth]   i_pipe_flush_target,
    output              o_if_stall_req,
    //output  [`stWidth]  o_if_stall_code,

    // IF/ID interface
    output  [`xWidth]   o_if_instr,
    output  [`xWidth]   o_if_instr_pc,
    output  [1:0]       o_if_instr_skip,
    output  [2:0]       o_if_instr_id,
    output              o_if_instr_vld
);

    wire [`xWidth] pref_instr_pre;
    wire [`xWidth] pref_pc_pre;
    wire           pref_instr_vld_pre;

    wire [`xWidth] pref_instr;
    wire [`xWidth] pref_instr_pc;
    wire [1:0]     pref_instr_skip;
    wire [2:0]     pref_instr_id;
    wire           pref_instr_vld;

    wire [`xWidth] bpu_target;
    wire           bpu_taken;
    wire           bpu_stall_req;

    wire           mdec_b;
    wire           mdec_jal;
    wire           mdec_jalr;
    wire [`xWidth] mdec_b_ofs;
    wire [`xWidth] mdec_jal_ofs;

    wire if_stall = i_pipe_if_stall;
    assign o_if_stall_req = bpu_stall_req;
    //assign o_if_stall_code = `stJalrCode;

    xpl_if_pref inst_xpl_if_pref
    (
        .i_sys_clk            (i_sys_clk),
        .i_sys_rst            (i_sys_rst),

        .o_pref_fetch_addr    (o_fetch_addr),
        .o_pref_fetch_req     (o_fetch_req),
        .i_itcm_fetch_grt     (i_fetch_grt),
        .i_itcm_fetch_data    (i_fetch_data),
        .i_itcm_fetch_vld     (i_fetch_vld),

        .o_pref_instr_pre     (pref_instr_pre),
        .o_pref_pc_pre        (pref_pc_pre),
        .o_pref_instr_vld_pre (pref_instr_vld_pre),

        .i_bpu_target         (bpu_target),
        .i_bpu_taken          (bpu_taken),

        .o_pref_instr         (pref_instr),
        .o_pref_instr_pc      (pref_instr_pc),
        .o_pref_instr_skip    (pref_instr_skip),
        .o_pref_instr_id      (pref_instr_id),
        .o_pref_instr_vld     (pref_instr_vld),

        .i_if_stall           (if_stall),
        .i_if_flush           (i_pipe_flush),
        .i_if_flush_pc        (i_pipe_flush_pc),
        .i_if_flush_type      (i_pipe_flush_type),
        .i_if_flush_id        (i_pipe_flush_id),
        .i_if_flush_target    (i_pipe_flush_target)
    );

    xpl_if_mdec inst_xpl_if_mdec
    (
        .i_pref_instr     (pref_instr_pre),
        .i_pref_instr_vld (pref_instr_vld_pre),

        .o_mdec_b         (mdec_b),
        .o_mdec_jal       (mdec_jal),
        .o_mdec_jalr      (mdec_jalr),
        .o_mdec_b_ofs     (mdec_b_ofs),
        .o_mdec_jal_ofs   (mdec_jal_ofs)
    );

`ifdef XPL_HAS_BPU
    xpl_if_bpu inst_xpl_if_bpu
    (
        .i_sys_clk       (i_sys_clk),
        .i_sys_rst       (i_sys_rst),
        
        .i_pref_instr_pc (pref_pc_pre),
        .i_if_stall      (if_stall),
        .i_if_flush_pc   (i_pipe_flush_pc),

        .i_mdec_b        (mdec_b),
        .i_mdec_jal      (mdec_jal),
        .i_mdec_jalr     (mdec_jalr),
        .i_mdec_b_ofs    (mdec_b_ofs),
        .i_mdec_jal_ofs  (mdec_jal_ofs),
        
        .i_bjp_commit    (i_pipe_flush|i_pipe_flush_type),

        .o_bpu_taken     (bpu_taken),
        .o_bpu_stall_req (bpu_stall_req),
        .o_bpu_target    (bpu_target)
    );
`else 
    assign bpu_taken = 1'b0;
    assign bpu_stall_req = 1'b0;
    assign bpu_target = {`xLen{1'b0}};
`endif

    xpl_if_stgreg inst_xpl_if_stgreg
    (
        .i_sys_clk        (i_sys_clk),
        .i_sys_rst        (i_sys_rst),

        .i_pref_instr     (pref_instr),
        .i_pref_instr_pc  (pref_instr_pc),
        .i_pref_instr_skip(pref_instr_skip),
        .i_pref_instr_id  (pref_instr_id),
        .i_pref_instr_vld (pref_instr_vld),

        .o_stgr_instr     (o_if_instr),
        .o_stgr_instr_pc  (o_if_instr_pc),
        .o_stgr_instr_skip(o_if_instr_skip),
        .o_stgr_instr_id  (o_if_instr_id),
        .o_stgr_instr_vld (o_if_instr_vld),

        .i_if_flush       (i_pipe_flush),
        .i_if_flush_id    (i_pipe_flush_id),
        .i_if_flush_type  (i_pipe_flush_type),
        .i_if_stall       (if_stall)
    );

endmodule