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
// File       : xpl_stage_buffer.v
// Module     : xpl_stage_buffer()
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-23
// Version    : v1.0
// Description: 2 Depth Input Buffer.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------

module xpl_stage_buffer # (
    parameter DW = 8
)(
    input               i_sys_clk,
    input               i_sys_rst,
    input               i_pipe_flush,
    input               i_pipe_flush_type,
    input    [2:0]      i_pipe_flush_id,
    input               i_stall,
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
    wire pbuf_empty;
    wire pbuf_full;
    reg [DW-1+3:0] pbuf_slot [DP-1:0];

    wire pbuf_flush = (( i_pipe_flush_type & (i_data_id!=i_pipe_flush_id))
                      | (i_pipe_flush & (i_data_id==i_pipe_flush_id)));

    wire pbuf_enq = ~pbuf_flush & (i_stall | ~pbuf_empty) & i_data_vld;
    wire pbuf_deq = ~i_stall & ~pbuf_empty;
    wire pbuf_flush_neq = i_pipe_flush_type;
    wire pbuf_flush_eq = i_pipe_flush;
    wire pbuf0_id_eq = pbuf_slot[0][2:0]==i_pipe_flush_id;
    wire pbuf1_id_eq = pbuf_slot[1][2:0]==i_pipe_flush_id;
    wire pbuf0_flush = (pbuf_flush_neq&~pbuf0_id_eq)|(pbuf_flush_eq&pbuf0_id_eq);
    wire pbuf1_flush = (pbuf_flush_neq&~pbuf1_id_eq)|(pbuf_flush_eq&pbuf1_id_eq);

    reg [DP-1:0] pbuf_state_r;
    reg [DP-1:0] pbuf_state_nxt;
    localparam PBUF_EMPTY = 2'b00;
    localparam PBUF_TAKE0 = 2'b10;
    localparam PBUF_TAKE1 = 2'b01;
    localparam PBUF_FULL  = 2'b11;

    always @(*) begin
        case (pbuf_state_r)
            PBUF_EMPTY : begin
                if(pbuf_enq && ~pbuf_deq)
                    pbuf_state_nxt = PBUF_TAKE0;
                else 
                    pbuf_state_nxt = PBUF_EMPTY;
            end
            PBUF_TAKE0 : begin
                if(pbuf0_flush | (~pbuf_enq&&pbuf_deq))
                    pbuf_state_nxt = PBUF_EMPTY;
                else if(pbuf_enq&&~pbuf_deq)
                    pbuf_state_nxt = PBUF_FULL;
                else
                    pbuf_state_nxt = PBUF_TAKE0;
            end
            PBUF_FULL : begin
                if((~pbuf_enq&&pbuf_deq)|(~pbuf0_flush&&pbuf1_flush))
                    pbuf_state_nxt = PBUF_TAKE0;
                else if(pbuf0_flush&&~pbuf1_flush)
                    pbuf_state_nxt = PBUF_TAKE1;
                else if(pbuf0_flush&&pbuf1_flush)
                    pbuf_state_nxt = PBUF_EMPTY;
                else
                    pbuf_state_nxt = PBUF_FULL;
            end
            PBUF_TAKE1 : begin
                if(pbuf1_flush | (~pbuf_enq&&pbuf_deq))
                    pbuf_state_nxt = PBUF_EMPTY;
                else if(pbuf_enq&&~pbuf_deq)
                    pbuf_state_nxt = PBUF_FULL;
                else
                    pbuf_state_nxt = PBUF_TAKE1;
            end
            default : pbuf_state_nxt = PBUF_EMPTY;
        endcase
    end

    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            pbuf_state_r <= PBUF_EMPTY;
        end else begin
            pbuf_state_r <= pbuf_state_nxt;
        end
    end

    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            pbuf_slot[0] <= 0;
        end else begin
            if(pbuf_enq)
                pbuf_slot[0] <= {i_data, i_data_id};
        end
    end

    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            pbuf_slot[1] <= 0;
        end else begin
            if(pbuf_enq&&(pbuf_state_r!=PBUF_TAKE1))
                pbuf_slot[1] <= pbuf_slot[0];
        end
    end


    assign pbuf_empty = pbuf_state_r==PBUF_EMPTY;
    assign pbuf_full  = pbuf_state_r==PBUF_FULL;

    assign o_data = pbuf_state_r==PBUF_EMPTY ? i_data
                              : pbuf_state_r==PBUF_TAKE0 ? pbuf_slot[0][DW+3-1:3]
                              : pbuf_slot[1][DW+3-1:3];
    assign o_data_id = pbuf_state_r==PBUF_EMPTY ? i_data_id
                           : pbuf_state_r==PBUF_TAKE0 ? pbuf_slot[0][2:0]
                           : pbuf_slot[1][2:0];
    assign o_data_vld = ~pbuf_empty | i_data_vld;

endmodule