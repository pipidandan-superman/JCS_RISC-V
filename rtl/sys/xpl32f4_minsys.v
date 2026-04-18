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
// File       : xpl32f4_minsys.v
// Module     : xpl32f4_minsys(XPLMSYS)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-22
// Version    : v1.0
// Description: Minimum system of Limber XPLOR 32bit Format-4 core.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
module xpl32f4_minsys (
    input               i_sys_clk,
    input               i_sys_rst,

    input               i_uart_rxd,
    output              o_uart_txd
    );

    wire [32-1:0] m0_lhb_req_taddr;
    wire [32-1:0] m0_lhb_req_wdata = 32'd0;
    wire [3-1:0] m0_lhb_req_tsize = 3'd3;
    wire m0_lhb_req_write = 1'b0;
    wire m0_lhb_req_valid;
    wire m0_lhb_req_ready;
    wire [32-1:0] m0_lhb_rsp_rdata;
    wire m0_lhb_rsp_error;
    wire m0_lhb_rsp_valid;
    wire m0_lhb_rsp_ready = 1'b1;

    wire [32-1:0] m1_lhb_req_taddr;
    wire [32-1:0] m1_lhb_req_wdata;
    wire [3-1:0] m1_lhb_req_tsize;
    wire m1_lhb_req_write;
    wire m1_lhb_req_valid;
    wire m1_lhb_req_ready;
    wire [32-1:0] m1_lhb_rsp_rdata;
    wire m1_lhb_rsp_error;
    wire m1_lhb_rsp_valid;
    wire m1_lhb_rsp_ready;

    wire [32-1:0] m2_lhb_req_taddr;
    wire [32-1:0] m2_lhb_req_wdata;
    wire [3-1:0] m2_lhb_req_tsize;
    wire m2_lhb_req_write;
    wire m2_lhb_req_valid;
    wire m2_lhb_req_ready;
    wire [32-1:0] m2_lhb_rsp_rdata;
    wire m2_lhb_rsp_error;
    wire m2_lhb_rsp_valid;
    wire m2_lhb_rsp_ready;

    wire [32-1:0] s0_lhb_req_taddr;
    wire [32-1:0] s0_lhb_req_wdata;
    wire [3-1:0] s0_lhb_req_tsize;
    wire s0_lhb_req_write;
    wire s0_lhb_req_valid;
    wire s0_lhb_req_ready;
    wire [32-1:0] s0_lhb_rsp_rdata;
    wire s0_lhb_rsp_error;
    wire s0_lhb_rsp_valid;
    wire s0_lhb_rsp_ready;

    wire [32-1:0] s1_lhb_req_taddr;
    wire [32-1:0] s1_lhb_req_wdata;
    wire [3-1:0] s1_lhb_req_tsize;
    wire s1_lhb_req_write;
    wire s1_lhb_req_valid;
    wire s1_lhb_req_ready;
    wire [32-1:0] s1_lhb_rsp_rdata;
    wire s1_lhb_rsp_error;
    wire s1_lhb_rsp_valid;
    wire s1_lhb_rsp_ready;

    wire [32-1:0] s2_lhb_req_taddr;
    wire [32-1:0] s2_lhb_req_wdata;
    wire [3-1:0] s2_lhb_req_tsize;
    wire s2_lhb_req_write;
    wire s2_lhb_req_valid;
    wire s2_lhb_req_ready;
    wire [32-1:0] s2_lhb_rsp_rdata;
    wire s2_lhb_rsp_error;
    wire s2_lhb_rsp_valid;
    wire s2_lhb_rsp_ready;

    xpl32f4_core inst_xpl32f4_core
    (
        .i_sys_clk       (i_sys_clk),
        .i_sys_rst       (i_sys_rst),
        .o_fetch_addr    (m0_lhb_req_taddr),
        .o_fetch_req     (m0_lhb_req_valid),
        .i_fetch_grt     (m0_lhb_req_ready),
        .i_fetch_data    (m0_lhb_rsp_rdata),
        .i_fetch_vld     (m0_lhb_rsp_valid),
        .o_lhb_req_taddr (m1_lhb_req_taddr),
        .o_lhb_req_wdata (m1_lhb_req_wdata),
        .o_lhb_req_tsize (m1_lhb_req_tsize),
        .o_lhb_req_write (m1_lhb_req_write),
        .o_lhb_req_valid (m1_lhb_req_valid),
        .i_lhb_req_ready (m1_lhb_req_ready),
        .i_lhb_rsp_rdata (m1_lhb_rsp_rdata),
        .i_lhb_rsp_error (m1_lhb_rsp_error),
        .i_lhb_rsp_valid (m1_lhb_rsp_valid),
        .o_lhb_rsp_ready (m1_lhb_rsp_ready)
    );

    
    limber_lhb_matrix_3x3 #(
        .DW(32)
    ) inst_limber_lhb_matrix_3x3 (
        .i_clk              (i_sys_clk),
        .i_rst              (i_sys_rst),
        .i_m0_lhb_req_taddr (m0_lhb_req_taddr),
        .i_m0_lhb_req_wdata (m0_lhb_req_wdata),
        .i_m0_lhb_req_tsize (m0_lhb_req_tsize),
        .i_m0_lhb_req_write (m0_lhb_req_write),
        .i_m0_lhb_req_valid (m0_lhb_req_valid),
        .o_m0_lhb_req_ready (m0_lhb_req_ready),
        .o_m0_lhb_rsp_rdata (m0_lhb_rsp_rdata),
        .o_m0_lhb_rsp_error (m0_lhb_rsp_error),
        .o_m0_lhb_rsp_valid (m0_lhb_rsp_valid),
        .i_m0_lhb_rsp_ready (m0_lhb_rsp_ready),
        .i_m1_lhb_req_taddr (m1_lhb_req_taddr),
        .i_m1_lhb_req_wdata (m1_lhb_req_wdata),
        .i_m1_lhb_req_tsize (m1_lhb_req_tsize),
        .i_m1_lhb_req_write (m1_lhb_req_write),
        .i_m1_lhb_req_valid (m1_lhb_req_valid),
        .o_m1_lhb_req_ready (m1_lhb_req_ready),
        .o_m1_lhb_rsp_rdata (m1_lhb_rsp_rdata),
        .o_m1_lhb_rsp_error (m1_lhb_rsp_error),
        .o_m1_lhb_rsp_valid (m1_lhb_rsp_valid),
        .i_m1_lhb_rsp_ready (m1_lhb_rsp_ready),
        .i_m2_lhb_req_taddr (m2_lhb_req_taddr),
        .i_m2_lhb_req_wdata (m2_lhb_req_wdata),
        .i_m2_lhb_req_tsize (m2_lhb_req_tsize),
        .i_m2_lhb_req_write (m2_lhb_req_write),
        .i_m2_lhb_req_valid (m2_lhb_req_valid),
        .o_m2_lhb_req_ready (m2_lhb_req_ready),
        .o_m2_lhb_rsp_rdata (m2_lhb_rsp_rdata),
        .o_m2_lhb_rsp_error (m2_lhb_rsp_error),
        .o_m2_lhb_rsp_valid (m2_lhb_rsp_valid),
        .i_m2_lhb_rsp_ready (m2_lhb_rsp_ready),
        .o_s0_lhb_req_taddr (s0_lhb_req_taddr),
        .o_s0_lhb_req_wdata (s0_lhb_req_wdata),
        .o_s0_lhb_req_tsize (s0_lhb_req_tsize),
        .o_s0_lhb_req_write (s0_lhb_req_write),
        .o_s0_lhb_req_valid (s0_lhb_req_valid),
        .i_s0_lhb_req_ready (s0_lhb_req_ready),
        .i_s0_lhb_rsp_rdata (s0_lhb_rsp_rdata),
        .i_s0_lhb_rsp_error (s0_lhb_rsp_error),
        .i_s0_lhb_rsp_valid (s0_lhb_rsp_valid),
        .o_s0_lhb_rsp_ready (s0_lhb_rsp_ready),
        .o_s1_lhb_req_taddr (s1_lhb_req_taddr),
        .o_s1_lhb_req_wdata (s1_lhb_req_wdata),
        .o_s1_lhb_req_tsize (s1_lhb_req_tsize),
        .o_s1_lhb_req_write (s1_lhb_req_write),
        .o_s1_lhb_req_valid (s1_lhb_req_valid),
        .i_s1_lhb_req_ready (s1_lhb_req_ready),
        .i_s1_lhb_rsp_rdata (s1_lhb_rsp_rdata),
        .i_s1_lhb_rsp_error (s1_lhb_rsp_error),
        .i_s1_lhb_rsp_valid (s1_lhb_rsp_valid),
        .o_s1_lhb_rsp_ready (s1_lhb_rsp_ready),
        .o_s2_lhb_req_taddr (s2_lhb_req_taddr),
        .o_s2_lhb_req_wdata (s2_lhb_req_wdata),
        .o_s2_lhb_req_tsize (s2_lhb_req_tsize),
        .o_s2_lhb_req_write (s2_lhb_req_write),
        .o_s2_lhb_req_valid (s2_lhb_req_valid),
        .i_s2_lhb_req_ready (s2_lhb_req_ready),
        .i_s2_lhb_rsp_rdata (s2_lhb_rsp_rdata),
        .i_s2_lhb_rsp_error (s2_lhb_rsp_error),
        .i_s2_lhb_rsp_valid (s2_lhb_rsp_valid),
        .o_s2_lhb_rsp_ready (s2_lhb_rsp_ready)
    );


    xpl_lhb_bram #(
        .DW(32),
        .AW(15),
        .LO(32'h0000_0000)
    ) inst_xpl_itcm (
        .i_clk           (i_sys_clk),
        .i_rst           (i_sys_rst),
        .i_ena           (1'b1),
        .i_lhb_req_taddr (s0_lhb_req_taddr),
        .i_lhb_req_wdata (s0_lhb_req_wdata),
        .i_lhb_req_tsize (s0_lhb_req_tsize),
        .i_lhb_req_write (s0_lhb_req_write),
        .i_lhb_req_valid (s0_lhb_req_valid),
        .o_lhb_req_ready (s0_lhb_req_ready),
        .o_lhb_rsp_rdata (s0_lhb_rsp_rdata),
        .o_lhb_rsp_error (s0_lhb_rsp_error),
        .o_lhb_rsp_valid (s0_lhb_rsp_valid),
        .i_lhb_rsp_ready (s0_lhb_rsp_ready)
    );


    xpl_lhb_bram #(
        .DW(32),
        .AW(15),
        .LO(32'h1000_0000)
    ) inst_xpl_dtcm (
        .i_clk           (i_sys_clk),
        .i_rst           (i_sys_rst),
        .i_ena           (1'b1),
        .i_lhb_req_taddr (s1_lhb_req_taddr),
        .i_lhb_req_wdata (s1_lhb_req_wdata),
        .i_lhb_req_tsize (s1_lhb_req_tsize),
        .i_lhb_req_write (s1_lhb_req_write),
        .i_lhb_req_valid (s1_lhb_req_valid),
        .o_lhb_req_ready (s1_lhb_req_ready),
        .o_lhb_rsp_rdata (s1_lhb_rsp_rdata),
        .o_lhb_rsp_error (s1_lhb_rsp_error),
        .o_lhb_rsp_valid (s1_lhb_rsp_valid),
        .i_lhb_rsp_ready (s1_lhb_rsp_ready)
    );

    xpl_debug_uart #(
        .DW(32),
        .AW(15),
        .LO(32'h2000_0000),
        `ifdef SIM_SOURCE
        .CLK_FREQ(10_000_000),
        `else
        .CLK_FREQ(100_000_000),
        `endif
        .UART_BPS(115200)
    ) inst_xpl_debug_uart (
        .i_sys_clk       (i_sys_clk),
        .i_sys_rst       (i_sys_rst),
        .i_uart_rxd      (i_uart_rxd),
        .o_uart_txd      (o_uart_txd),
        .i_lhb_req_taddr (s2_lhb_req_taddr),
        .i_lhb_req_wdata (s2_lhb_req_wdata),
        .i_lhb_req_tsize (s2_lhb_req_tsize),
        .i_lhb_req_write (s2_lhb_req_write),
        .i_lhb_req_valid (s2_lhb_req_valid),
        .o_lhb_req_ready (s2_lhb_req_ready),
        .o_lhb_rsp_rdata (s2_lhb_rsp_rdata),
        .o_lhb_rsp_error (s2_lhb_rsp_error),
        .o_lhb_rsp_valid (s2_lhb_rsp_valid),
        .i_lhb_rsp_ready (s2_lhb_rsp_ready),
        .o_lhb1_req_taddr(m2_lhb_req_taddr),
        .o_lhb1_req_wdata(m2_lhb_req_wdata),
        .o_lhb1_req_tsize(m2_lhb_req_tsize),
        .o_lhb1_req_write(m2_lhb_req_write),
        .o_lhb1_req_valid(m2_lhb_req_valid),
        .i_lhb1_req_ready(m2_lhb_req_ready),
        .i_lhb1_rsp_rdata(m2_lhb_rsp_rdata),
        .i_lhb1_rsp_error(m2_lhb_rsp_error),
        .i_lhb1_rsp_valid(m2_lhb_rsp_valid),
        .o_lhb1_rsp_ready(m2_lhb_rsp_ready)
    );

endmodule