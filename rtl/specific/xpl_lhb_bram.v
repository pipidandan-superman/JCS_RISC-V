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
// File       : xpl_lhb_bram.v
// Module     : xpl_lhb_bram()
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: LHB memory. DO NOT support misalign read/write.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_lhb_bram #(
    parameter DW = 32,
    parameter AW = 15,
    parameter LO = 32'h0000_0000
)(
    input               i_clk,
    input               i_rst,
    input               i_ena,
    // master request channel
    input   [32-1:0]    i_lhb_req_taddr,
    input   [DW-1:0]    i_lhb_req_wdata,
    input   [3-1:0]     i_lhb_req_tsize,
    input               i_lhb_req_write,
    input               i_lhb_req_valid,
    output              o_lhb_req_ready,
    // master response channel
    output  [DW-1:0]    o_lhb_rsp_rdata,
    output              o_lhb_rsp_error,
    output              o_lhb_rsp_valid,
    input               i_lhb_rsp_ready
);

    wire [DW-1:0] ram_rdata;
    //wire req_taddr_en = i_lhb_req_taddr[31:AW]==(LO>>AW);
    wire req_write_en = i_lhb_req_write;
    wire req_read_en = ~i_lhb_req_write;
    wire req_en = i_lhb_req_valid;
    wire ram_wen = req_write_en & req_en;
    //wire ram_ren = req_read_en & req_en;

    reg [3:0] wem;
    reg [31:0] wdata;
    always @(*) begin
        if(ram_wen)
            if(i_lhb_req_tsize==3)
                wem = 4'b1111;
            else if(i_lhb_req_tsize==2)
                if(i_lhb_req_taddr[1]==1)
                    wem = 4'b1100;
                else
                    wem = 4'b0011;
            else
                if(i_lhb_req_taddr[1:0]==3)
                    wem = 4'b1000;
                else if(i_lhb_req_taddr[1:0]==2)
                    wem = 4'b0100;
                else if(i_lhb_req_taddr[1:0]==1)
                    wem = 4'b0010;
                else
                    wem = 4'b0001;
        else
            wem = 4'b0000;
    
    end

    reg [1:0] len;
    always @(*) begin
        if(i_lhb_req_tsize==3)
            wdata = i_lhb_req_wdata;
        else if(i_lhb_req_tsize==2)
            if(i_lhb_req_taddr[1]==1)
                wdata = {i_lhb_req_wdata[15:0],16'b0};
            else
                wdata = i_lhb_req_wdata;
        else
            if(i_lhb_req_taddr[1:0]==3)
                wdata = {i_lhb_req_wdata[7:0],24'b0};
            else if(i_lhb_req_taddr[1:0]==2)
                wdata = {i_lhb_req_wdata[15:0],16'b0};
            else if(i_lhb_req_taddr[1:0]==1)
                wdata = {i_lhb_req_wdata[23:0],8'b0};
            else
                wdata = i_lhb_req_wdata;

        if(i_lhb_req_tsize==3)
            len = 0;
        else if(i_lhb_req_tsize==2)
            if(i_lhb_req_taddr[1]==1)
                len = 2;
            else
                len = 0;
        else
            if(i_lhb_req_taddr[1:0]==3)
                len = 3;
            else if(i_lhb_req_taddr[1:0]==2)
                len = 2;
            else if(i_lhb_req_taddr[1:0]==1)
                len = 1;
            else
                len = 0;
    end

`ifdef FPGA_SOURCE

    bram_32k inst_bram_32k (
        .clka(i_clk), 
        .ena(i_ena), 
        .wea(wem), 
        .addra(i_lhb_req_taddr[AW-1:2]), 
        .dina(wdata), 
        .douta(ram_rdata)
    );

`else 
    limber_sim_ram #(
        .DP(1<<(AW-2)),
        .FORCE_X2ZERO(1),
        .DW(DW),
        .MW(DW/8),
        .AW(AW-2),
        .INIT_EN(0),
        .INIT_SRC()
    ) inst_limber_sim_ram (
        .clk  (i_clk),
        .din  (wdata),
        .addr (i_lhb_req_taddr[AW-1:2]),
        .cs   (i_ena),
        .we   (ram_wen),
        .wem  (wem),
        .dout (ram_rdata)
    );
`endif


    reg req_done;
    always @(posedge i_clk or posedge i_rst)begin
        if(i_rst) begin
            {req_done} <= 0;
        end
        else begin
            {req_done} <= #1 {req_en};
        end
    end

    reg [1:0] len_d1;
    always @(posedge i_clk or posedge i_rst)begin
        if(i_rst) begin
            len_d1 <= 0;
        end
        else begin
            len_d1 <= #1 len;
        end
    end

    reg [31:0] lhb_rdata;
    always @(*) begin
        if(len_d1==3)
            lhb_rdata = {24'b0,ram_rdata[31:24]};
        else if(len_d1==2)
            lhb_rdata = {16'b0,ram_rdata[31:16]};
        else if(len_d1==1)
            lhb_rdata = {8'b0,ram_rdata[31:8]};
        else
            lhb_rdata = ram_rdata;
    end

    assign o_lhb_rsp_error = 0;
    assign o_lhb_rsp_valid = req_done;
    assign o_lhb_rsp_rdata = lhb_rdata;
    assign o_lhb_req_ready = 1'b1;

endmodule