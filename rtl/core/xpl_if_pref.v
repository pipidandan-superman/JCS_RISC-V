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
// File       : xpl_if_pref.v
// Module     : xpl_if_pref(PREF)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-10
// Version    : v1.0
// Description: Prefetch Buffer.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_if_pref (
    input               i_sys_clk,
    input               i_sys_rst,

    // instruction fetch interface
    output  [`xWidth]   o_pref_fetch_addr,
    output              o_pref_fetch_req,
    input               i_itcm_fetch_grt,
    input   [`xWidth]   i_itcm_fetch_data,
    input               i_itcm_fetch_vld,

    output  [`xWidth]   o_pref_instr_pre,
    output  [`xWidth]   o_pref_pc_pre,
    output              o_pref_instr_vld_pre,

    input   [`xWidth]   i_bpu_target,
    input               i_bpu_taken,

    output  [`xWidth]   o_pref_instr,
    output  [`xWidth]   o_pref_instr_pc,
    output  [1:0]       o_pref_instr_skip,
    output  [2:0]       o_pref_instr_id,
    output              o_pref_instr_vld,

    input               i_if_stall,
    input               i_if_flush,
    input               i_if_flush_pc,
    input               i_if_flush_type,
    input   [2:0]       i_if_flush_id,
    input   [`xWidth]   i_if_flush_target
);

    reg [2:0] branch_id_r;
    wire [2:0] branch_id_pre;
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            branch_id_r <= 0;
        end else begin
            if(~i_if_flush_pc&~i_if_stall&i_bpu_taken)
                branch_id_r <= branch_id_r+1;
            else
                branch_id_r <= branch_id_r;
        end
    end
    
    wire pref_fetch_hsk = o_pref_fetch_req & i_itcm_fetch_grt;
    wire pref_flush = (( i_if_flush_type & (branch_id_pre!=(i_if_flush_id)))
                      | (i_if_flush & (branch_id_pre==i_if_flush_id)));

    reg [`xWidth] pref_pc_r;
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            pref_pc_r <= `pcRstEntry;
        end else begin
            if(i_if_flush_pc)
                pref_pc_r <= i_if_flush_target;
            else if(i_if_stall)
                pref_pc_r <= pref_pc_r;
            else if(i_bpu_taken)
                pref_pc_r <= i_bpu_target;
            else if(pref_fetch_hsk)
                pref_pc_r <= pref_pc_r + `instrLen;
            else
                pref_pc_r <= pref_pc_r;
        end
    end

    wire [`xWidth] pref_pc_pre;
    wire           pref_pc_vld_pre;
    xpl_valid_fifo #(
        .DW(32)
    ) inst_xpl_pc_buffer (
        .i_sys_clk         (i_sys_clk),
        .i_sys_rst         (i_sys_rst),
        .i_pipe_flush_pc   (i_if_flush_pc),
        .i_pipe_flush      (i_if_flush),
        .i_pipe_flush_type (i_if_flush_type),
        .i_pipe_flush_id   (i_if_flush_id),
        .i_ren             (i_itcm_fetch_vld),
        .i_data            (pref_pc_r),
        .i_data_id         (branch_id_r),
        .i_data_vld        (pref_fetch_hsk),
        .o_data            (pref_pc_pre),
        .o_data_id         (branch_id_pre),
        .o_data_vld        (pref_pc_vld_pre)
    );

    // PC_SKIP 
    // Count how many instruction request has been bufferd in itcm when 
    // a branch instruction was fetched.
    // If this branch is taken, the buffered request will disrupt the pc order.
    // So after branch excute those buffered request should be flushed.
    // If this branch is not taken those buffered request can be reserved still.
    // The algorithm is proven safe.
    // 
    //              ----qyley NOTE June 13th, 2022
    
    // pc_skip:
    // 00 : bpu not taken
    // 01 : bpu taken, itcm no buffered instr
    // 10 : bpu taken, itcm buffered 1 instr
    // 11 : bpu taken, itcm buffered 2 instr(will not happend beacuse the latency of itcm is 1 clk)
    reg [1:0] pc_skip;

    always @(*) begin
        if(~i_if_flush_pc&~i_if_stall&i_bpu_taken)
            if(pref_fetch_hsk)
                pc_skip = 2'b10;
            else
                pc_skip = 2'b01;
        else
            pc_skip = 2'b00;
    end

    // Prefetch Buffer
    // Depth: 2
    // Max itcm read delay: 1
    localparam DW = `xLen + `xLen + 2;

    wire itcm_data_vld= pref_pc_vld_pre & i_itcm_fetch_vld;
    wire pbuf_data_vld;
    wire [`xWidth] pbuf_instr;
    wire [`xWidth] pbuf_pc;
    wire [1:0] pbuf_skip;
    wire [2:0] pbuf_id;

    xpl_stage_buffer #(
        .DW(DW)
    ) inst_xpl_pref_buffer (
        .i_sys_clk         (i_sys_clk),
        .i_sys_rst         (i_sys_rst),
        .i_pipe_flush      (i_if_flush),
        .i_pipe_flush_type (i_if_flush_type),
        .i_pipe_flush_id   (i_if_flush_id),
        .i_stall           (i_if_stall),
        .i_data            ({i_itcm_fetch_data, pref_pc_pre, pc_skip}),
        .i_data_id         (branch_id_pre),
        .i_data_vld        (itcm_data_vld),
        .o_data            ({pbuf_instr, pbuf_pc, pbuf_skip}),
        .o_data_id         (pbuf_id),
        .o_data_vld        (pbuf_data_vld)
    );


    assign o_pref_fetch_addr = pref_pc_r;
    assign o_pref_fetch_req = ~i_if_stall&~i_if_flush_pc;

    assign o_pref_instr = pbuf_instr;
    assign o_pref_instr_pc = pbuf_pc;
    assign o_pref_instr_skip = pbuf_skip;
    assign o_pref_instr_id = pbuf_id;
    assign o_pref_instr_vld = pbuf_data_vld;

    assign o_pref_instr_pre = i_itcm_fetch_data;
    assign o_pref_instr_vld_pre = pref_pc_vld_pre & (i_itcm_fetch_vld&~pref_flush);
    assign o_pref_pc_pre = pref_pc_pre;


endmodule