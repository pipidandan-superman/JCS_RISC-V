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
// File       : xpl_valid_fifo.v
// Module     : xpl_valid_fifo()
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: SYNC FIFO with data valid flag.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------

module xpl_valid_fifo # (
    parameter DW = 8
)(
    input               i_sys_clk,
    input               i_sys_rst,
    input               i_pipe_flush_pc,
    input               i_pipe_flush,
    input               i_pipe_flush_type,
    input    [2:0]      i_pipe_flush_id,
    input               i_ren,
    input    [DW-1:0]   i_data,
    input    [2:0]      i_data_id,
    input               i_data_vld,
    output  [DW-1:0]    o_data,
    output  [2:0]       o_data_id,
    output              o_data_vld
);

    // Stage Input Buffer
    // Depth: 2
    // Signal max delay: 2
    localparam DP = 2;

    wire pbuf_enq ;
    wire pbuf_deq ;

    localparam AW = $clog2(DP)+1;
    wire    [AW-1:0]    fifo_waddr_r;
    wire    [AW-1:0]    fifo_waddr_nxt = fifo_waddr_r + 1;
    wire                fifo_waddr_wen = pbuf_enq;

    wire    [AW-1:0]    fifo_raddr_r;
    wire    [AW-1:0]    fifo_raddr_nxt = fifo_raddr_r + 1;
    wire                fifo_raddr_wen = pbuf_deq;


    limber_gnrl_dfflr #(AW) dfflr_fifo_waddr(i_sys_clk, i_sys_rst, fifo_waddr_wen, fifo_waddr_nxt, fifo_waddr_r);
    limber_gnrl_dfflr #(AW) dfflr_fifo_raddr(i_sys_clk, i_sys_rst, fifo_raddr_wen, fifo_raddr_nxt, fifo_raddr_r);

    wire    [DW-1:0]    fifo_wdata = i_data;
    wire                fifo_wen = pbuf_enq;
    wire    [DW-1:0]    fifo_rdata;
    wire                fifo_empty = fifo_waddr_r==fifo_raddr_r;
    wire                fifo_full = (fifo_waddr_r[AW-2:0]==fifo_raddr_r[AW-2:0])&&(fifo_waddr_r[AW-1]!=fifo_raddr_r[AW-1]);

    assign pbuf_deq = i_ren & ~fifo_empty;
    assign pbuf_enq = ~(fifo_full&~i_ren) & i_data_vld &~i_pipe_flush_pc;

    limber_gnrl_ramdp_nr #(
        .DP(DP),
        .DW(DW),
        .AW(AW-1),
        `ifdef SIM_SOURCE
            .FORCE_X2ZERO(1)
        `else 
            .FORCE_X2ZERO(0)
        `endif
    ) u_ramdpnr_fifo (
        .clk   (i_sys_clk),
        .din   (fifo_wdata),
        .waddr (fifo_waddr_r[AW-2:0]),
        .raddr (fifo_raddr_r[AW-2:0]),
        .cs    (1'b1),
        .we    (fifo_wen),
        .dout  (fifo_rdata)
    );

    reg pbuf_vld [DP-1:0];
    reg [2:0] pbuf_id [DP-1:0];

    genvar i;
    generate
        for(i=0; i<DP; i=i+1)begin
            always @(posedge i_sys_clk or posedge i_sys_rst) begin
                if(i_sys_rst) begin
                    pbuf_id[i] <= 0;
                end else begin
                    if(fifo_wen&fifo_waddr_r[AW-2:0]==i)
                        pbuf_id[i] <= i_data_id;
                end
            end
            always @(posedge i_sys_clk or posedge i_sys_rst) begin
                if(i_sys_rst) begin
                    pbuf_vld[i] <= 0;
                end else begin
                    if(fifo_wen&fifo_waddr_r[AW-2:0]==i)
                        pbuf_vld[i] <= 1'b1;
                    else if(( i_pipe_flush_type & (pbuf_id[i]!=i_pipe_flush_id))
                      | (i_pipe_flush & (pbuf_id[i]==i_pipe_flush_id)))
                        pbuf_vld[i] <= 1'b0;
                end
            end
        end
    endgenerate

    assign o_data = fifo_rdata;
    assign o_data_id = pbuf_id[fifo_raddr_r[AW-2:0]];
    assign o_data_vld = pbuf_vld[fifo_raddr_r[AW-2:0]];

endmodule