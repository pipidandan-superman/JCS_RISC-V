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
// File       : xpl_of_regf.v
// Module     : xpl_of_regf(REGF)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: General Purpose Registers.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_of_regf (

    input               i_sys_clk,
    input               i_sys_rst,

    input               i_wrbk_we,
    input   [4:0]       i_wrbk_wa,
    input   [`xWidth]   i_wrbk_wd,

    input   [4:0]       i_dec_ra0,
    output  [`xWidth]   o_regf_rd0,

    input   [4:0]       i_dec_ra1,
    output  [`xWidth]   o_regf_rd1

);

    wire[`xWidth] gpr_r [32-1:0];
    wire[`xWidth] we;

    genvar i;

    generate
        for (i = 0; i < 32; i = i + 1) begin: gpr_rw
            // x0 cannot be wrote since it is constant-zeros
            if (i == 0) begin: is_x0
                assign we[i] = 1'b0;
                assign gpr_r[i] = 32'h0;
            end else begin: not_x0
                assign we[i] = i_wrbk_we & (i_wrbk_wa == i);
                limber_gnrl_dfflr #(32) dffl_gpr(i_sys_clk, i_sys_rst, we[i], i_wrbk_wd, gpr_r[i]);
            end
        end
    endgenerate

`ifdef XPL_HAS_BYPASS
    // write-back data bypass is support now
    assign o_regf_rd0 = (i_wrbk_we&(i_wrbk_wa==i_dec_ra0)&(i_dec_ra0!=0)) ? i_wrbk_wd : gpr_r[i_dec_ra0];
    assign o_regf_rd1 = (i_wrbk_we&(i_wrbk_wa==i_dec_ra1)&(i_dec_ra1!=0)) ? i_wrbk_wd : gpr_r[i_dec_ra1];
`else 
    assign o_regf_rd0 = gpr_r[i_dec_ra0];
    assign o_regf_rd1 = gpr_r[i_dec_ra1];
`endif

    // for debug
`ifdef SIM_SOURCE
    wire[31:0] ra = gpr_r[1];
    wire[31:0] sp = gpr_r[2];
    wire[31:0] gp = gpr_r[3];
    wire[31:0] tp = gpr_r[4];
    wire[31:0] t0 = gpr_r[5];
    wire[31:0] t1 = gpr_r[6];
    wire[31:0] t2 = gpr_r[7];
    wire[31:0] s0 = gpr_r[8];
    wire[31:0] fp = gpr_r[8];
    wire[31:0] s1 = gpr_r[9];
    wire[31:0] a0 = gpr_r[10];
    wire[31:0] a1 = gpr_r[11];
    wire[31:0] a2 = gpr_r[12];
    wire[31:0] a3 = gpr_r[13];
    wire[31:0] a4 = gpr_r[14];
    wire[31:0] a5 = gpr_r[15];
    wire[31:0] a6 = gpr_r[16];
    wire[31:0] a7 = gpr_r[17];
    wire[31:0] s2 = gpr_r[18];
    wire[31:0] s3 = gpr_r[19];
    wire[31:0] s4 = gpr_r[20];
    wire[31:0] s5 = gpr_r[21];
    wire[31:0] s6 = gpr_r[22];
    wire[31:0] s7 = gpr_r[23];
    wire[31:0] s8 = gpr_r[24];
    wire[31:0] s9 = gpr_r[25];
    wire[31:0] s10 = gpr_r[26];
    wire[31:0] s11 = gpr_r[27];
    wire[31:0] t3 = gpr_r[28];
    wire[31:0] t4 = gpr_r[29];
    wire[31:0] t5 = gpr_r[30];
    wire[31:0] t6 = gpr_r[31];
`endif

endmodule