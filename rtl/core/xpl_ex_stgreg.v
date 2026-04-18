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
// File       : xpl_ex_stgreg.v
// Module     : xpl_ex_stgreg(ALU)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-15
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
module xpl_ex_stgreg (
    input               i_sys_clk,
    input               i_sys_rst,

    // Pipeline Control
    input               i_ex_stall,
    input               i_ex_flush,
    input               i_ex_flush_type,
    input   [2:0]       i_ex_flush_id,

    //
    input   [`xWidth]   i_of_instr_pc,
`ifdef SIM_SOURCE
    input   [`xWidth]   i_of_instr,
    input   [`xWidth]   i_of_rs1,
    input   [`xWidth]   i_of_imm,
`endif
    input   [1:0]       i_of_instr_skip, 
    input   [2:0]       i_of_instr_id,
    input               i_of_instr_vld,

    input               i_ex_alu_req,
    input               i_ex_bjp_req,
    input               i_ex_lsu_req,
    input               i_ex_csr_req,
    input               i_ex_csrrw_req,
    input               i_ex_sys_req,
    input               i_ex_lb_req,     // load byte
    input               i_ex_lh_req,     // load half-word
    input               i_ex_lw_req,     // load word
    input               i_ex_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    input               i_ex_sb_req,     // store byte
    input               i_ex_sh_req,     // store half-word
    input               i_ex_sw_req,     // store word
    input               i_ex_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    input               i_ex_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    input               i_ex_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    input               i_ex_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    input               i_ex_fencei_req,

    input   [`xWidth]   i_ex_csr,
    input   [`xWidth]   i_ex_rs2,
    input   [`xWidth]   i_ex_csrrw_d,
    input   [`xWidth]   i_ex_alu_res,
    input   [`xWidth]   i_ex_alu_res2,
    input               i_ex_alu_cmp_res,
    input   [11:0]      i_ex_csr_addr,
    input   [4:0]       i_ex_rd_addr,
    //
    output  [`xWidth]   o_ex_instr_pc,
`ifdef SIM_SOURCE
    output  [`xWidth]   o_ex_instr,
    output  [`xWidth]   o_ex_rs1,
    output  [`xWidth]   o_ex_imm,
`endif
    output  [1:0]       o_ex_instr_skip, 
    output  [2:0]       o_ex_instr_id,
    output              o_ex_instr_vld,

    output              o_ex_alu_req,
    output              o_ex_bjp_req,
    output              o_ex_lsu_req,
    output              o_ex_csr_req,
    output              o_ex_csrrw_req,
    output              o_ex_sys_req,
    output              o_ex_lb_req,     // load byte
    output              o_ex_lh_req,     // load half-word
    output              o_ex_lw_req,     // load word
    output              o_ex_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    output              o_ex_sb_req,     // store byte
    output              o_ex_sh_req,     // store half-word
    output              o_ex_sw_req,     // store word
    output              o_ex_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    output              o_ex_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    output              o_ex_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    output              o_ex_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    output              o_ex_fencei_req,

    output  [`xWidth]   o_ex_csr,
    output  [`xWidth]   o_ex_rs2,
    output  [`xWidth]   o_ex_csrrw_d,
    output  [`xWidth]   o_ex_alu_res,
    output  [`xWidth]   o_ex_alu_res2,
    output              o_ex_alu_cmp_res,
    output  [11:0]      o_ex_csr_addr,
    output  [4:0]       o_ex_rd_addr
    );

`ifdef SIM_SOURCE
    localparam EX_STGLEN = 18+`xLen*5+1+12+5+`xLen*4+2+3;
`else 
    localparam EX_STGLEN = 18+`xLen*5+1+12+5+`xLen+2+3;
`endif
    // If flush condition meet
    // set output invalid, 
    // and be careful to clear the register which has 'EN' pin.
    wire [2:0] stgr_id_nxt = i_ex_stall ? o_ex_instr_id : i_of_instr_id;
    wire stgr_flush = (( i_ex_flush_type & (stgr_id_nxt!=i_ex_flush_id))
                      | (i_ex_flush & (stgr_id_nxt==i_ex_flush_id)));

    limber_gnrl_dfflr #(EX_STGLEN) dfflr(i_sys_clk, i_sys_rst, ~i_ex_stall, {
            i_of_instr_pc,
        `ifdef SIM_SOURCE
            i_of_instr,
            i_of_rs1,
            i_of_imm,
        `endif
            i_of_instr_skip, 
            i_of_instr_id,

            i_ex_alu_req,
            i_ex_bjp_req,
            i_ex_lsu_req,
            i_ex_csr_req,
            i_ex_csrrw_req,
            i_ex_sys_req,
            i_ex_lb_req,     // load byte
            i_ex_lh_req,     // load half-word
            i_ex_lw_req,     // load word
            i_ex_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
            i_ex_sb_req,     // store byte
            i_ex_sh_req,     // store half-word
            i_ex_sw_req,     // store word
            i_ex_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
            i_ex_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
            i_ex_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
            i_ex_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
            i_ex_fencei_req,

            i_ex_csr,
            i_ex_rs2,
            i_ex_csrrw_d,
            i_ex_alu_res,
            i_ex_alu_res2,
            i_ex_alu_cmp_res,
            i_ex_csr_addr,
            i_ex_rd_addr
        },{
            o_ex_instr_pc,
        `ifdef SIM_SOURCE
            o_ex_instr,
            o_ex_rs1,
            o_ex_imm,
        `endif
            o_ex_instr_skip, 
            o_ex_instr_id,

            o_ex_alu_req,
            o_ex_bjp_req,
            o_ex_lsu_req,
            o_ex_csr_req,
            o_ex_csrrw_req,
            o_ex_sys_req,
            o_ex_lb_req,     // load byte
            o_ex_lh_req,     // load half-word
            o_ex_lw_req,     // load word
            o_ex_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
            o_ex_sb_req,     // store byte
            o_ex_sh_req,     // store half-word
            o_ex_sw_req,     // store word
            o_ex_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
            o_ex_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
            o_ex_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
            o_ex_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
            o_ex_fencei_req,

            o_ex_csr,
            o_ex_rs2,
            o_ex_csrrw_d,
            o_ex_alu_res,
            o_ex_alu_res2,
            o_ex_alu_cmp_res,
            o_ex_csr_addr,
            o_ex_rd_addr
        }
    );

    reg stgr_vld_r;
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            stgr_vld_r <= #1 0;
        end else begin
            if(stgr_flush)
                stgr_vld_r <= #1 0;
            else if(~i_ex_stall)
                stgr_vld_r <= #1 i_of_instr_vld;
            else
                stgr_vld_r <= stgr_vld_r;
        end
    end

    assign o_ex_instr_vld = stgr_vld_r;

endmodule