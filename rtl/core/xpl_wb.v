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
// File       : xpl_wb.v
// Module     : xpl_wb(WB)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-23
// Version    : v1.0
// Description: Write-back Stage.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_wb (
    input               i_sys_clk,
    input               i_sys_rst,

    // pipeline control signal
    input               i_pipe_wb_stall,
    output              o_wb_stall_req,
    input               i_pipe_flush,
    input               i_pipe_flush_type,
    input   [2:0]       i_pipe_flush_id,

    // EX/WB Interface
    input   [`xWidth]   i_ex_instr_pc,
`ifdef SIM_SOURCE
    input   [`xWidth]   i_ex_instr,
    input   [`xWidth]   i_ex_rs1,
    input   [`xWidth]   i_ex_imm,
`endif
    input   [1:0]       i_ex_instr_skip, 
    input   [2:0]       i_ex_instr_id,
    input               i_ex_instr_vld,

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

    // WB interface
`ifdef SIM_SOURCE
    output  [`xWidth]   o_wb_instr_pc,
    output  [`xWidth]   o_wb_instr,
    output  [`xWidth]   o_wb_rs1,
    output  [`xWidth]   o_wb_rs2,
    output  [`xWidth]   o_wb_csr,
    output  [`xWidth]   o_wb_imm,
`endif

    output              o_wb_wrbk_req,
    output  [4:0]       o_wb_wrbk_addr,
    output  [`xWidth]   o_wb_wrbk_data,

    output              o_wb_wcsr_req,
    output  [11:0]      o_wb_wcsr_addr,
    output  [`xWidth]   o_wb_wcsr_data,

    output              o_wb_bjp_req,
    output  [`xWidth]   o_wb_bjp_target,
    output              o_wb_bjp_ret,

    output              o_wb_flush_req,
    output              o_wb_flush_type,
    output  [2:0]       o_wb_flush_id,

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


    wire [`xWidth]  lsu_res;
    wire            lsu_vld;

    wire [`xWidth]  bjp_target;
    wire            bjp_flush_pc_req;
    wire [`xWidth]  bjp_res;
    wire            bjp_flush_req;
    wire            bjp_flush_type;
    wire [2:0]      bjp_flush_id;

    wire            cmt_wrbk_req;
    wire [4:0]      cmt_wrbk_addr;
    wire [`xWidth]  cmt_wrbk_data;
    wire            cmt_wcsr_req;
    wire [11:0]     cmt_wcsr_addr;
    wire [`xWidth]  cmt_wcsr_data;
    wire            cmt_bjp_req;
    wire [`xWidth]  cmt_bjp_target;
    wire            cmt_bjp_ret;
    wire            cmt_flush_req;
    wire            cmt_flush_type;
    wire [2:0]      cmt_flush_id;
    wire            cmt_instr_vld;

    xpl_wb_cmt inst_xpl_wb_cmt
    (
        .i_sys_clk          (i_sys_clk),
        .i_sys_rst          (i_sys_rst),
        .i_wb_stall         (i_pipe_wb_stall),
        .i_ex_instr_pc      (i_ex_instr_pc),
        .i_ex_instr_vld     (i_ex_instr_vld),
        .i_ex_instr_id      (i_ex_instr_id),
        .i_ex_alu_req       (i_ex_alu_req),
        .i_ex_alu_res       (i_ex_alu_res),
        .i_ex_alu_res2      (i_ex_alu_res2),
        .i_ex_alu_cmp_res   (i_ex_alu_cmp_res),
        .i_ex_bjp_req       (i_ex_bjp_req),
        .i_bjp_target       (bjp_target),
        .i_bjp_res          (bjp_res),
        .i_bjp_flush_pc_req (bjp_flush_pc_req),
        .i_bjp_flush_req    (bjp_flush_req),
        .i_bjp_flush_type   (bjp_flush_type),
        .i_bjp_flush_id     (bjp_flush_id),
        .i_ex_lsu_req       (i_ex_lsu_req),
        .i_lsu_res          (lsu_res),
        .i_lsu_vld          (lsu_vld),
        .i_ex_csr_req       (i_ex_csr_req),
        .i_ex_csr           (i_ex_csr),
        .i_ex_csrrw_req     (i_ex_csrrw_req),
        .i_ex_csrrw_d       (i_ex_csrrw_d),
        .i_ex_csr_addr      (i_ex_csr_addr),
        .i_ex_rd_addr       (i_ex_rd_addr),
        .i_ex_sys_req       (i_ex_sys_req),
        .o_cmt_stall_req    (o_wb_stall_req),
        .o_cmt_wrbk_req     (cmt_wrbk_req),
        .o_cmt_wrbk_addr    (cmt_wrbk_addr),
        .o_cmt_wrbk_data    (cmt_wrbk_data),
        .o_cmt_wcsr_req     (cmt_wcsr_req),
        .o_cmt_wcsr_addr    (cmt_wcsr_addr),
        .o_cmt_wcsr_data    (cmt_wcsr_data),
        .o_cmt_bjp_req      (cmt_bjp_req),
        .o_cmt_bjp_target   (cmt_bjp_target),
        .o_cmt_bjp_ret      (cmt_bjp_ret),
        .o_cmt_flush_req    (cmt_flush_req),
        .o_cmt_flush_type   (cmt_flush_type),
        .o_cmt_flush_id     (cmt_flush_id),
        .o_cmt_instr_vld    (cmt_instr_vld)
    );


    xpl_wb_bjp inst_xpl_wb_bjp
    (
        .i_ex_bjp_req       (i_ex_bjp_req),
        .i_ex_beq_req       (i_ex_beq_req),
        .i_ex_bne_req       (i_ex_bne_req),
        .i_ex_blt_req       (i_ex_blt_req),
        .i_ex_bge_req       (i_ex_bge_req),
        .i_ex_fencei_req    (i_ex_fencei_req),
        .i_ex_alu_res       (i_ex_alu_res),
        .i_ex_alu_cmp_res   (i_ex_alu_cmp_res),
        .i_ex_instr_pc      (i_ex_instr_pc),
        .i_ex_instr_skip    (i_ex_instr_skip),
        .i_ex_instr_id      (i_ex_instr_id),
        .o_bjp_target       (bjp_target),
        .o_bjp_flush_pc_req (bjp_flush_pc_req),
        .o_bjp_res          (bjp_res),
        .o_bjp_flush_req    (bjp_flush_req),
        .o_bjp_flush_type   (bjp_flush_type),
        .o_bjp_flush_id     (bjp_flush_id)
    );

    xpl_wb_lsu inst_xpl_wb_lsu
    (
        .i_sys_clk       (i_sys_clk),
        .i_sys_rst       (i_sys_rst),
        .i_ex_instr_id   (i_ex_instr_id),
        .i_ex_instr_vld  (cmt_instr_vld),
        .i_wb_flush      (i_pipe_flush),
        .i_wb_flush_type (i_pipe_flush_type),
        .i_wb_flush_id   (i_pipe_flush_id),
        .i_ex_lsu_req    (i_ex_lsu_req),
        .i_ex_lb_req     (i_ex_lb_req),
        .i_ex_lh_req     (i_ex_lh_req),
        .i_ex_lw_req     (i_ex_lw_req),
        .i_ex_lu_req     (i_ex_lu_req),
        .i_ex_sb_req     (i_ex_sb_req),
        .i_ex_sh_req     (i_ex_sh_req),
        .i_ex_sw_req     (i_ex_sw_req),
        .i_ex_alu_res    (i_ex_alu_res),
        .i_ex_rs2        (i_ex_rs2),
        .o_lsu_res       (lsu_res),
        .o_lsu_vld       (lsu_vld),
        .o_lhb_req_taddr (o_lhb_req_taddr),
        .o_lhb_req_wdata (o_lhb_req_wdata),
        .o_lhb_req_tsize (o_lhb_req_tsize),
        .o_lhb_req_write (o_lhb_req_write),
        .o_lhb_req_valid (o_lhb_req_valid),
        .i_lhb_req_ready (i_lhb_req_ready),
        .i_lhb_rsp_rdata (i_lhb_rsp_rdata),
        .i_lhb_rsp_error (i_lhb_rsp_error),
        .i_lhb_rsp_valid (i_lhb_rsp_valid),
        .o_lhb_rsp_ready (o_lhb_rsp_ready)
    );

    xpl_wb_stgreg inst_xpl_wb_stgreg
    (
        .i_sys_clk        (i_sys_clk),
        .i_sys_rst        (i_sys_rst),
        .i_wb_stall       (i_pipe_wb_stall),
        .i_wb_flush       (i_pipe_flush),
        .i_wb_flush_type  (i_pipe_flush_type),
        .i_wb_flush_id    (i_pipe_flush_id),
    `ifdef SIM_SOURCE
        .i_ex_instr_pc    (i_ex_instr_pc),
        .i_ex_instr       (i_ex_instr),
        .i_ex_rs1         (i_ex_rs1),
        .i_ex_rs2         (i_ex_rs2),
        .i_ex_csr         (i_ex_csr),
        .i_ex_imm         (i_ex_imm),
    `endif
        .i_ex_instr_id    (i_ex_instr_id),
        .i_ex_instr_vld   (cmt_instr_vld),
        .i_cmt_wrbk_req   (cmt_wrbk_req),
        .i_cmt_wrbk_addr  (cmt_wrbk_addr),
        .i_cmt_wrbk_data  (cmt_wrbk_data),
        .i_cmt_wcsr_req   (cmt_wcsr_req),
        .i_cmt_wcsr_addr  (cmt_wcsr_addr),
        .i_cmt_wcsr_data  (cmt_wcsr_data),
        .i_cmt_bjp_req    (cmt_bjp_req),
        .i_cmt_bjp_target (cmt_bjp_target),
        .i_cmt_bjp_ret    (cmt_bjp_ret),
        .i_cmt_flush_req  (cmt_flush_req),
        .i_cmt_flush_type (cmt_flush_type),
        .i_cmt_flush_id   (cmt_flush_id),
    `ifdef SIM_SOURCE
        .o_wb_instr_pc    (o_wb_instr_pc),
        .o_wb_instr       (o_wb_instr),
        .o_wb_rs1         (o_wb_rs1),
        .o_wb_rs2         (o_wb_rs2),
        .o_wb_csr         (o_wb_csr),
        .o_wb_imm         (o_wb_imm),
    `endif
        .o_wb_wrbk_req    (o_wb_wrbk_req),
        .o_wb_wrbk_addr   (o_wb_wrbk_addr),
        .o_wb_wrbk_data   (o_wb_wrbk_data),
        .o_wb_wcsr_req    (o_wb_wcsr_req),
        .o_wb_wcsr_addr   (o_wb_wcsr_addr),
        .o_wb_wcsr_data   (o_wb_wcsr_data),
        .o_wb_bjp_req     (o_wb_bjp_req),
        .o_wb_bjp_target  (o_wb_bjp_target),
        .o_wb_bjp_ret     (o_wb_bjp_ret),
        .o_wb_flush_req   (o_wb_flush_req),
        .o_wb_flush_type  (o_wb_flush_type),
        .o_wb_flush_id    (o_wb_flush_id)
    );




endmodule