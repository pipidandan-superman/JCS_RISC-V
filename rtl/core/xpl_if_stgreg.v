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
// File       : xpl_if_stgreg.v
// Module     : xpl_if_stgreg(STGR)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-12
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
module xpl_if_stgreg (
    input               i_sys_clk,
    input               i_sys_rst,

    input   [`xWidth]   i_pref_instr,
    input   [`xWidth]   i_pref_instr_pc,
    input   [1:0]       i_pref_instr_skip,
    input   [2:0]       i_pref_instr_id,
    input               i_pref_instr_vld,

    output  [`xWidth]   o_stgr_instr,
    output  [`xWidth]   o_stgr_instr_pc,
    output  [1:0]       o_stgr_instr_skip,
    output  [2:0]       o_stgr_instr_id,
    output              o_stgr_instr_vld,

    input               i_if_flush,
    input               i_if_flush_type,
    input   [2:0]       i_if_flush_id,
    input               i_if_stall
);

    localparam IF_STGLEN = `xLen + `xLen + 2 + 3;
    reg [IF_STGLEN-1:0] stgr_r;
    // If flush condition meet
    // set output invalid, 
    // and be careful to clear the register which has 'EN' pin.
    wire [2:0] stgr_id_nxt = i_if_stall ? o_stgr_instr_id : i_pref_instr_id;
    wire stgr_flush = (( i_if_flush_type & (stgr_id_nxt!=(i_if_flush_id)))
                      | (i_if_flush & (stgr_id_nxt==i_if_flush_id)));

    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            stgr_r <= #1 0;
        end else begin
            if(~i_if_stall)
                stgr_r <= #1 {i_pref_instr, i_pref_instr_pc, i_pref_instr_skip, i_pref_instr_id};
        end
    end

    reg stgr_vld_r;
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            stgr_vld_r <= #1 0;
        end else begin
            if(stgr_flush)
                stgr_vld_r <= #1 0;
            else if(~i_if_stall)
                stgr_vld_r <= #1 i_pref_instr_vld;
        end
    end

    assign o_stgr_instr = stgr_r[IF_STGLEN-1:IF_STGLEN-`xLen];
    assign o_stgr_instr_pc = stgr_r[`xLen+5-1:5];
    assign o_stgr_instr_skip = stgr_r[4:3];
    assign o_stgr_instr_id = stgr_r[2:0];
    assign o_stgr_instr_vld = stgr_vld_r;

endmodule