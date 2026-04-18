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
// File       : xpl_pipe_ctrl.v
// Module     : xpl_pipe_ctrl(CTRL)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-22
// Version    : v1.0
// Description: Pipeline Controller.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_pipe_ctrl (

    input               i_sys_clk,
    input               i_sys_rst,

    // IF
    input               i_if_stall_req,
    // OF
    input               i_of_stall_req,
    // WB
    input               i_wb_stall_req,
    input               i_wb_wrbk_req,

    output              o_pipe_if_stall,
    output              o_pipe_id_stall,
    output              o_pipe_of_stall,
    output              o_pipe_ex_stall,
    output              o_pipe_wb_stall,

    // Pipeline flush request
    input   [`xWidth]   i_wb_target,
    input               i_wb_flush_pc_req,
    input               i_wb_flush_req,
    input               i_wb_flush_type,
    input   [2:0]       i_wb_flush_id,

    // Pipeline flush
    output              o_pipe_flush,
    output              o_pipe_flush_pc,
    output              o_pipe_flush_type,
    output  [2:0]       o_pipe_flush_id,
    output  [`xWidth]   o_pipe_flush_target
    );

     //reg if_stall;
     reg of_stall;
     //reg ex_stall;
     always @(posedge i_sys_clk or posedge i_sys_rst) begin
         if(i_sys_rst) begin
             of_stall <= 0;
         end else begin
            if(~i_wb_stall_req)
                of_stall <= i_of_stall_req;
//            else if(~i_of_stall_req)
//                of_stall <= 0;
         end
     end
    assign o_pipe_if_stall = o_pipe_of_stall;
    assign o_pipe_id_stall = o_pipe_of_stall;
    assign o_pipe_of_stall = i_of_stall_req|i_wb_stall_req;
    assign o_pipe_ex_stall = i_wb_stall_req;
    assign o_pipe_wb_stall = of_stall;


        
    assign o_pipe_flush = i_wb_flush_req;
    assign o_pipe_flush_pc = i_wb_flush_pc_req;
    assign o_pipe_flush_type = i_wb_flush_type;
    assign o_pipe_flush_id = i_wb_flush_id;
    assign o_pipe_flush_target = i_wb_target;

endmodule