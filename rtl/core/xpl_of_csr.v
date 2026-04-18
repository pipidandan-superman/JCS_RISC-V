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
// File       : xpl_of_csr.v
// Module     : xpl_of_csr(CSR)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: Control & Status Register.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_of_csr (

    input               i_sys_clk,
    input               i_sys_rst,

    input               i_csr_we,
    input   [11:0]      i_csr_wa,
    input   [`xWidth]   i_csr_wd,

    input   [11:0]      i_csr_ra,
    output  [`xWidth]   o_csr_rd,

    input               i_wb_instr_retire,
    input               i_wb_bjp_retire,
    input               i_wb_bjp_miss

);

    // CYCLE URO
    wire [64-1:0] cycle_r;
    wire [64-1:0] cycle_nxt = cycle_r + 1;
    limber_gnrl_dffr #(64) csr_cycle(i_sys_clk, i_sys_rst, cycle_nxt, cycle_r);

    // INSTRET URO
    wire [64-1:0] instret_r;
    wire [64-1:0] instret_nxt = instret_r + 1;
    limber_gnrl_dfflr #(64) csr_instret(i_sys_clk, i_sys_rst, i_wb_instr_retire, instret_nxt, instret_r);


    // BJPRET
    wire [64-1:0] bjpret_r;
    wire [64-1:0] bjpret_nxt = bjpret_r + 1;
    wire bjpret_wen = i_wb_bjp_retire & i_wb_instr_retire;
    limber_gnrl_dfflr #(64) csr_bjpret(i_sys_clk, i_sys_rst, bjpret_wen, bjpret_nxt, bjpret_r);

    // BJPHIT
    wire [64-1:0] bjphit_r;
    wire [64-1:0] bjphit_nxt = bjphit_r + 1;
    wire bjphit_wen = i_wb_instr_retire & i_wb_bjp_retire & ~i_wb_bjp_miss;
    limber_gnrl_dfflr #(64) csr_bjphit(i_sys_clk, i_sys_rst, bjphit_wen, bjphit_nxt, bjphit_r);

    reg [`xWidth] csr_ret;
    always @(*) begin
        csr_ret = 32'b0;
        case(i_csr_ra)
            `CSR_CYCLE : csr_ret    = cycle_r[31:0];
            `CSR_CYCLEH : csr_ret   = cycle_r[63:32];
            `CSR_INSTRET : csr_ret  = instret_r[31:0];
            `CSR_INSTRETH : csr_ret = instret_r[63:32];
            `CSR_BJPRET : csr_ret   = bjpret_r[31:0];
            `CSR_BJPRETH : csr_ret  = bjpret_r[63:32];
            `CSR_BJPHIT : csr_ret   = bjphit_r[31:0];
            `CSR_BJPHITH : csr_ret  = bjphit_r[63:32];
            default : csr_ret       = 32'b0;
        endcase
    end
    assign o_csr_rd = csr_ret;

endmodule