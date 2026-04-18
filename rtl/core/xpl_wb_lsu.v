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
// File       : xpl_wb_lsu.v
// Module     : xpl_wb_lsu(LSU)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-16
// Version    : v1.0
// Description: Load & Store Unit.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_wb_lsu (

    input               i_sys_clk,
    input               i_sys_rst,

    input   [2:0]       i_ex_instr_id,
    input               i_ex_instr_vld,

    input               i_wb_flush,
    input               i_wb_flush_type,
    input   [2:0]       i_wb_flush_id,

    input               i_ex_lsu_req,
    input               i_ex_lb_req,     // load byte
    input               i_ex_lh_req,     // load half-word
    input               i_ex_lw_req,     // load word
    input               i_ex_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    input               i_ex_sb_req,     // store byte
    input               i_ex_sh_req,     // store half-word
    input               i_ex_sw_req,     // store word

    input   [`xWidth]   i_ex_alu_res,

    input   [`xWidth]   i_ex_rs2, //rs2


    output  [`xWidth]   o_lsu_res,
    output              o_lsu_vld,

    // master request channel
    output  [32-1:0]    o_lhb_req_taddr,
    output  [`xLen-1:0] o_lhb_req_wdata,
    output  [3-1:0]     o_lhb_req_tsize,
    output              o_lhb_req_write,
    output              o_lhb_req_valid,
    input               i_lhb_req_ready,
    // master response channel
    input   [`xLen-1:0] i_lhb_rsp_rdata,
    input               i_lhb_rsp_error,
    input               i_lhb_rsp_valid,
    output              o_lhb_rsp_ready

    );

    // If flush condition meet
    // set output invalid, 
    // and be careful to clear the register which has 'EN' pin.
    wire wb_flush = (( i_wb_flush_type & (i_ex_instr_id!=i_wb_flush_id))
                  | (i_wb_flush & (i_ex_instr_id==i_wb_flush_id)));

    reg [1-1:0] lsu_state_r;
    reg [1-1:0] lsu_state_nxt;
    localparam LSU_IDLE = 1'b0;
    localparam LSU_RSP = 1'b1;

    always @(*) begin
        case (lsu_state_r)
            LSU_IDLE : begin
                if(i_ex_instr_vld&i_ex_lsu_req&~wb_flush&i_lhb_req_ready)
                    lsu_state_nxt = LSU_RSP;
                else 
                    lsu_state_nxt = LSU_IDLE;
            end
            LSU_RSP : begin
                if(i_lhb_rsp_valid&o_lhb_rsp_ready)
                    lsu_state_nxt = LSU_IDLE;
                else
                    lsu_state_nxt = LSU_RSP;
            end
            default : lsu_state_nxt = LSU_IDLE;
        endcase
    end

    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            lsu_state_r <= LSU_IDLE;
        end else begin
            lsu_state_r <= lsu_state_nxt;
        end
    end

    assign o_lhb_req_taddr = i_ex_alu_res;
    assign o_lhb_req_wdata = i_ex_rs2;
    assign o_lhb_req_tsize = i_ex_lb_req|i_ex_sb_req ? 1 : i_ex_lh_req|i_ex_sh_req ? 2 : 3;
    assign o_lhb_req_write = i_ex_sw_req;
    //assign o_lhb_req_valid = lsu_state_r==LSU_REQ;
    assign o_lhb_req_valid = i_ex_instr_vld&i_ex_lsu_req&~wb_flush&(lsu_state_r==LSU_IDLE);

    assign o_lhb_rsp_ready = lsu_state_r!=LSU_IDLE;

    assign o_lsu_vld = (i_lhb_rsp_valid&o_lhb_rsp_ready) | (i_ex_instr_vld&i_ex_lsu_req&wb_flush);
    assign o_lsu_res = i_ex_lb_req ? {{`xLen-8{~i_ex_lu_req&i_lhb_rsp_rdata[7]}},i_lhb_rsp_rdata[7:0]} 
                     : i_ex_lh_req ? {{`xLen-16{~i_ex_lu_req&i_lhb_rsp_rdata[15]}},i_lhb_rsp_rdata[15:0]} 
                     : i_lhb_rsp_rdata;

endmodule