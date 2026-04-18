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
// File       : xpl_if_bpu.v
// Module     : xpl_if_bpu(BPU)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: Static Branch Predictor.
//              Direction:
//                B-type : jump back taken, jump forward not taken
//                JAL    : taken
//                JALR   : not taken
//              Target:
//                B-type : PC + b_ofs
//                JAL    : PC + j_ofs
//                JALR   : PC + 4
//              Since jalr target need 1~N clk to access RegFile.
//              It will freeze the IF stage until jalr get committed.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_if_bpu (

    input i_sys_clk,
    input i_sys_rst,

    input   [`xWidth]   i_pref_instr_pc,
    input               i_if_stall,
    input               i_if_flush_pc,
    
    input               i_mdec_b,
    input               i_mdec_jal,
    input               i_mdec_jalr,
    input   [`xWidth]   i_mdec_b_ofs,
    input   [`xWidth]   i_mdec_jal_ofs,
    input               i_bjp_commit,

    output              o_bpu_taken,
    output              o_bpu_stall_req,
    output  [`xWidth]   o_bpu_target
);

    // Direction Pred
    // B-type : jump back taken, jump forward not taken
    // JAL    : taken
    // JALR   : not taken and stall to wait ALU return
    wire bjp_en = (i_mdec_b&i_mdec_b_ofs[`xLen-1])|i_mdec_jal;
    wire bjp_stall_req = 1'b0;

    // To avoid too many branch or jump instruction go into the pipeline.
    // If the second branch is predicted as taken,
    // its predict target will overwrite previous branch target.
    // Sometimes it will cause problem.
    // You can avoid it by using other branch predict mechanism.
    // Or just let pipeline stall when a new branch comes but previous one hasn't commit.
    // 
    //                           ---- Qyley NOTE 28th June, 2022      
     reg too_many_bjp;
     always@(posedge i_sys_clk or posedge i_sys_rst)begin
         if(i_sys_rst)begin
             too_many_bjp <= #1 0;
         end else begin
            if(~i_if_stall & ~i_if_flush_pc & too_many_bjp)
                 too_many_bjp <= #1 0;
            else if(~i_if_stall & ~i_if_flush_pc & bjp_en)
                 too_many_bjp <= #1 1;
         end
     end



    wire [`xWidth] bjp_ofs = i_mdec_jal ? i_mdec_jal_ofs : i_mdec_b_ofs;
    wire [`xWidth] bjp_tgt = i_pref_instr_pc + bjp_ofs;

    assign o_bpu_taken = ~too_many_bjp&bjp_en;
//    assign o_bpu_taken = 1'b0;
    assign o_bpu_stall_req = bjp_stall_req;
    assign o_bpu_target = bjp_tgt;
    
endmodule