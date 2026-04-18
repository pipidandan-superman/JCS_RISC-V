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
// File       : xpl_id_haza.v
// Module     : xpl_id_haza(HAZA)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: Hazard Avoid Unit.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_of_haza (

    input           i_sys_clk,
    input           i_sys_rst,

    input           i_of_stall,

    input           i_dec_nw, // need write
    input   [4:0]   i_dec_nwa, // need write addr
    input   [2:0]   i_dec_bid, // branch id

    input           i_dec_nr0, // need read rs1
    input   [4:0]   i_dec_nra0,
    input           i_dec_nr1, // need read rs2
    input   [4:0]   i_dec_nra1,

    input           i_of_flush,
    input           i_of_flush_type,
    input   [2:0]   i_of_flush_id,

    input           i_wrbk_we,
    input   [4:0]   i_wrbk_wa,
    input   [2:0]   i_wrbk_id,

    output          o_haza_stall_req

);

    // Xplor has a single-emit in-order pipeline.
    // Hence there is no WAW nor WAR hazard exist.
    // The extra cost of Register Rename is no need.
    //
    // Only RAW hazard may occur in pipeline
    // When a RAW hazard occurs, there must be in situation that
    // an earlier instruction need writing a certain GPR but uncommit yet,
    // while another instruction need read this GPR to get operand.
    // Only if the earlier instruction write back or get flushed,
    // other instruction can read this GPR and hazard clear.
    //
    // To trace this kind of hazard in ID stage,
    // we record every instruction which need writing regfile in a trace table.
    // The table contains their branch id and GPR address taht will be write.
    // When an instruction is flushed or written back,
    // We can remove its record by its branch id or GPR address.
    //
    // To avoid this kind of harzard, we use the GPR PENDING flags.
    // If a GPR's address record is in the trace table, its PENDING flag will be set.
    // When a instruction try to read a GPR with high PENDING flag,
    // The IF and ID stage of pipeline will be stalled until PENDING resume low.
    //
    // Since the EX stage can store 4 instruction at most in one period now.
    // The depth of trace table is set as 4.
    //
    //                                      ---- qyley NOTE June 13th, 2022

    // For achieve higher frequency
    // The ID stage has been divided into two stages namely ID and OF
    // And the Harzard Avoid Unit is a part of OF now
    //
    //                                      ---- qyley NOTE June 23th, 2022

    localparam DP = 4;
    reg [2:0] trac_id_r [DP-1:0];
    reg [4:0] trac_wa_r [DP-1:0];
    reg [DP-1:0] trac_vld_r;
    wire [DP-1:0] trac_wv; // trace table write enable vector
    wire [DP-1:0] trac_fv; // trace table flush enable vector
    wire [DP-1:0] trac_rv; // trace table remove enable vector

    wire [DP-1:0] trac_gprv;

    // WV
    // pick most left vld=0 slot
    // RV
    // pick most left vld=1 and wa==wrbk_wa and id==wrbk_id slot
    // FV
    // pick all id==flush_id when flush_type=0 or id!=flush_id when flush_type=1 slot
    wire [DP-1:0] vld_t;
    wire [DP-1:0] vld_rm;
    wire [DP-1:0] vld_rmt;

    wire haza_flush = (( i_of_flush_type & (i_dec_bid!=i_of_flush_id))
                      | (i_of_flush & (i_dec_bid==i_of_flush_id)));

    genvar i;
    genvar j;
    generate
        for (i=0; i<DP; i=i+1) begin
            assign vld_rm[i] = trac_vld_r[i]&(trac_wa_r[i]==i_wrbk_wa)&(trac_id_r[i]==i_wrbk_id);
            assign trac_fv[i] = (( i_of_flush_type & (trac_id_r[i]!=i_of_flush_id))
                              | (i_of_flush & (trac_id_r[i]==i_of_flush_id)));
        end
        for (i=0; i<DP; i=i+1) begin
            if(i==0) begin
                assign vld_t[i] = 1;
                assign vld_rmt[i] = 1;
            end
            else begin
                assign vld_t[i] = vld_t[i-1] & trac_vld_r[i-1];
                assign vld_rmt[i] = vld_rmt[i-1] & ~vld_rm[i-1];
            end
        end
        assign trac_wv = ~trac_vld_r & vld_t;
        assign trac_rv = vld_rm & vld_rmt;


        // Trace Table Slots
        for (i=0; i<DP; i=i+1) begin
            always @(posedge i_sys_clk or posedge i_sys_rst) begin
                if(i_sys_rst) begin
                    trac_id_r[i] <= 0;
                    trac_wa_r[i] <= 0;
                    trac_vld_r[i] <= 0;
                end else begin
                    if(trac_fv[i]&trac_vld_r[i])
                        trac_vld_r[i] <= 0;
                    else if(i_wrbk_we&trac_rv[i])
                        trac_vld_r[i] <= 0;
                    else if(i_dec_nw&trac_wv[i]&~i_of_stall&~haza_flush) begin
                        trac_id_r[i] <= i_dec_bid;
                        trac_wa_r[i] <= i_dec_nwa;
                        trac_vld_r[i] <= 1;
                    end
                end
            end

        `ifdef XPL_HAS_BYPASS
            assign trac_gprv[i] = trac_vld_r[i] & (
                      (i_dec_nr0&(trac_wa_r[i]==i_dec_nra0)&~(i_wrbk_we&(i_wrbk_wa==i_dec_nra0)))
                    | (i_dec_nr1&(trac_wa_r[i]==i_dec_nra1)&~(i_wrbk_we&(i_wrbk_wa==i_dec_nra1)))
                );
        `else 
            assign trac_gprv[i] = trac_vld_r[i] & (
                      (i_dec_nr0&(trac_wa_r[i]==i_dec_nra0))
                    | (i_dec_nr1&(trac_wa_r[i]==i_dec_nra1))
                );
        `endif
        
        end

    endgenerate

    assign o_haza_stall_req = |trac_gprv;

endmodule