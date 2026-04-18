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
// File       : xpl_id_stgreg.v
// Module     : xpl_id_stgreg(STGR)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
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
module xpl_id_stgreg (
    input               i_sys_clk,
    input               i_sys_rst,

    // IF/ID Interface
`ifdef SIM_SOURCE
    input   [`xWidth]   i_id_instr,
`endif
    input   [`xWidth]   i_id_instr_pc,
    input   [1:0]       i_id_instr_skip,
    input   [2:0]       i_id_instr_id,
    input               i_id_instr_vld,

    // Pipeline Control
    input               i_id_stall,
    input               i_id_flush,
    input               i_id_flush_type,
    input   [2:0]       i_id_flush_id,

    // ID/EX Interface
    input               i_id_alu_req,    // result from alu direct ouput
    input               i_id_add_req,    // use adder
    input               i_id_sub_req,    // if add_req, 1: sub 0: add
    input               i_id_sll_req,    // use left shifter
    input               i_id_slt_req,    // use comparer
    input               i_id_sltu_req,   // if slt_req, 0: signed 1:unsigned
    input               i_id_xor_req,    // use xor gate
    input               i_id_srl_req,    // use right shifter
    input               i_id_sra_req,    // if srl_req, 0: zero-padding 1: sign-padding
    input               i_id_or_req,     // use or gate
    input               i_id_and_req,    // use and gate

    input               i_id_bjp_req,    // result from bju direct output
    input               i_id_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    input               i_id_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    input               i_id_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    input               i_id_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    input               i_id_fencei_req,

    input               i_id_lsu_req,
    input               i_id_lb_req,     // load byte
    input               i_id_lh_req,     // load half-word
    input               i_id_lw_req,     // load word
    input               i_id_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    input               i_id_sb_req,     // store byte
    input               i_id_sh_req,     // store half-word
    input               i_id_sw_req,     // store word

    input               i_id_csr_req,    // result from csr direct output, use csr as op2
    input               i_id_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
    input               i_id_csrrw_req,  // if csr_req, 1: raw-padding

    input               i_id_sys_req,    // sys cmd, not support yet, do as nop

    input               i_id_imm_req,    // 1: use immediate as op2
    input               i_id_auipc_req,  // 1: use pc as op1
    input               i_id_zimm_req,   // 1: use zimm as op1

    input   [`xWidth]   i_id_imm,

    input   [4:0]       i_id_rd_addr,
    input   [4:0]       i_id_rs1_addr,
    input   [4:0]       i_id_rs2_addr,
    input   [11:0]      i_id_csr_addr,

    input               i_id_rd_wen,
    input               i_id_rs1_ren,
    input               i_id_rs2_ren,

    // ID/EX Interface
    output              o_id_alu_req,    // result from alu direct ouput
    output              o_id_add_req,    // use adder
    output              o_id_sub_req,    // if add_req, 1: sub 0: add
    output              o_id_sll_req,    // use left shifter
    output              o_id_slt_req,    // use comparer
    output              o_id_sltu_req,   // if slt_req, 0: signed 1:unsigned
    output              o_id_xor_req,    // use xor gate
    output              o_id_srl_req,    // use right shifter
    output              o_id_sra_req,    // if srl_req, 0: zero-padding 1: sign-padding
    output              o_id_or_req,     // use or gate
    output              o_id_and_req,    // use and gate

    output              o_id_bjp_req,    // result from bju direct output
    output              o_id_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    output              o_id_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    output              o_id_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    output              o_id_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    output              o_id_fencei_req,

    output              o_id_lsu_req,
    output              o_id_lb_req,     // load byte
    output              o_id_lh_req,     // load half-word
    output              o_id_lw_req,     // load word
    output              o_id_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    output              o_id_sb_req,     // store byte
    output              o_id_sh_req,     // store half-word
    output              o_id_sw_req,     // store word

    output              o_id_csr_req,    // result from csr direct output, use csr as op2
    output              o_id_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
    output              o_id_csrrw_req,  // if csr_req, 1: raw-padding

    output              o_id_sys_req,    // sys cmd, not support yet, do as nop

    output              o_id_imm_req,    // 1: use immediate as op2
    output              o_id_auipc_req,  // 1: use pc as op1
    output              o_id_zimm_req,   // 1: use zimm as op1

    output  [`xWidth]   o_id_imm,
    // output  [`xWidth]   o_id_rs1,
    // output  [`xWidth]   o_id_rs2,
    // output  [`xWidth]   o_id_csr,

    output  [4:0]       o_id_rd_addr,
    output  [4:0]       o_id_rs1_addr,
    output  [4:0]       o_id_rs2_addr,
    output  [11:0]      o_id_csr_addr,

    output              o_id_rd_wen,
    output              o_id_rs1_ren,
    output              o_id_rs2_ren,

`ifdef SIM_SOURCE
    output  [`xWidth]   o_id_instr,
`endif
    output  [`xWidth]   o_id_instr_pc,
    output  [1:0]       o_id_instr_skip,
    output  [2:0]       o_id_instr_id,
    output              o_id_instr_vld
);

`ifdef SIM_SOURCE
    localparam ID_STGLEN = 32 + `xLen*2 + 15 + 12 + 3 + `xLen + 2 + 3;
`else 
    localparam ID_STGLEN = 32 + `xLen + 15 + 12 + 3 + `xLen + 2 + 3;
`endif
    // If flush condition meet
    // set output invalid, 
    // and be careful to clear the register which has 'EN' pin.
    wire [2:0] stgr_id_nxt = i_id_stall ? o_id_instr_id : i_id_instr_id;
    wire stgr_flush = (( i_id_flush_type & (stgr_id_nxt!=i_id_flush_id))
                      | (i_id_flush & (stgr_id_nxt==i_id_flush_id)));

    limber_gnrl_dfflr #(ID_STGLEN) dfflr(i_sys_clk, i_sys_rst, ~i_id_stall, {
            i_id_alu_req,    // result from alu direct ouput
            i_id_add_req,    // use adder
            i_id_sub_req,    // if add_req, 1: sub 0: add
            i_id_sll_req,    // use left shifter
            i_id_slt_req,    // use comparer
            i_id_sltu_req,   // if slt_req, 0: signed 1:unsigned
            i_id_xor_req,    // use xor gate
            i_id_srl_req,    // use right shifter
            i_id_sra_req,    // if srl_req, 0: zero-padding 1: sign-padding
            i_id_or_req,     // use or gate
            i_id_and_req,    // use and gate

            i_id_bjp_req,    // result from bju direct output
            i_id_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
            i_id_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
            i_id_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
            i_id_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
            i_id_fencei_req,

            i_id_lsu_req,
            i_id_lb_req,     // load byte
            i_id_lh_req,     // load half-word
            i_id_lw_req,     // load word
            i_id_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
            i_id_sb_req,     // store byte
            i_id_sh_req,     // store half-word
            i_id_sw_req,     // store word

            i_id_csr_req,    // result from csr direct output, use csr as op2
            i_id_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
            i_id_csrrw_req,  // if csr_req, 1: raw-padding

            i_id_sys_req,    // sys cmd, not support yet, do as nop

            i_id_imm_req,    // 1: use immediate as op2
            i_id_auipc_req,  // 1: use pc as op1
            i_id_zimm_req,   // 1: use zimm as op1

            i_id_imm,

            i_id_rd_addr,
            i_id_rs1_addr,
            i_id_rs2_addr,
            i_id_csr_addr,

            i_id_rd_wen,
            i_id_rs1_ren,
            i_id_rs2_ren,
        `ifdef SIM_SOURCE
            i_id_instr,
        `endif
            i_id_instr_pc,
            i_id_instr_skip,
            i_id_instr_id
        },{
            o_id_alu_req,    // result from alu direct ouput
            o_id_add_req,    // use adder
            o_id_sub_req,    // if add_req, 1: sub 0: add
            o_id_sll_req,    // use left shifter
            o_id_slt_req,    // use comparer
            o_id_sltu_req,   // if slt_req, 0: signed 1:unsigned
            o_id_xor_req,    // use xor gate
            o_id_srl_req,    // use right shifter
            o_id_sra_req,    // if srl_req, 0: zero-padding 1: sign-padding
            o_id_or_req,     // use or gate
            o_id_and_req,    // use and gate

            o_id_bjp_req,    // result from bju direct output
            o_id_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
            o_id_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
            o_id_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
            o_id_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
            o_id_fencei_req,

            o_id_lsu_req,
            o_id_lb_req,     // load byte
            o_id_lh_req,     // load half-word
            o_id_lw_req,     // load word
            o_id_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
            o_id_sb_req,     // store byte
            o_id_sh_req,     // store half-word
            o_id_sw_req,     // store word

            o_id_csr_req,    // result from csr direct output, use csr as op2
            o_id_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
            o_id_csrrw_req,  // if csr_req, 1: raw-padding

            o_id_sys_req,    // sys cmd, not support yet, do as nop

            o_id_imm_req,    // 1: use immediate as op2
            o_id_auipc_req,  // 1: use pc as op1
            o_id_zimm_req,   // 1: use zimm as op1

            o_id_imm,

            o_id_rd_addr,
            o_id_rs1_addr,
            o_id_rs2_addr,
            o_id_csr_addr,

            o_id_rd_wen,
            o_id_rs1_ren,
            o_id_rs2_ren,
        `ifdef SIM_SOURCE
            o_id_instr,
        `endif
            o_id_instr_pc,
            o_id_instr_skip,
            o_id_instr_id
        }
        );

    reg stgr_vld_r;
    always @(posedge i_sys_clk or posedge i_sys_rst) begin
        if(i_sys_rst) begin
            stgr_vld_r <= #1 0;
        end else begin
            if(stgr_flush)
                stgr_vld_r <= #1 0;
            else if(~i_id_stall)
                stgr_vld_r <= #1 i_id_instr_vld;
            else
                stgr_vld_r <= stgr_vld_r;
        end
    end

    assign o_id_instr_vld = stgr_vld_r;

endmodule