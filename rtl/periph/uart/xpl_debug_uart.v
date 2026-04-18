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
//-------------------------------------------------------------------------------------------
//
// Project    : Limber sys
// File       : xpl_debug_uart.v
// Module     : xpl_debug_uart()
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-7-2
// Version    : v1.0
// Description: Xplor debug uart.
//              
//
//-------------------------------------------------------------------------------------------

module xpl_debug_uart#(
    parameter DW = 32,
    parameter AW = 14,
    parameter LO = 32'h0000_0000,
    //parameter define
    parameter  CLK_FREQ = 100_000_000,        //sys freq
    parameter  UART_BPS = 115200           //uart baud rate
)(
    input               i_sys_clk,
    input               i_sys_rst,  // rst=1: download,  rst=0: uart

    input               i_uart_rxd,
    output              o_uart_txd,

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
    input               i_lhb_rsp_ready,

    // Debug ...
    // master request channel
    output  [32-1:0]    o_lhb1_req_taddr,
    output  [DW-1:0]    o_lhb1_req_wdata,
    output  [3-1:0]     o_lhb1_req_tsize,
    output              o_lhb1_req_write,
    output              o_lhb1_req_valid,
    input               i_lhb1_req_ready,
    // master response channel
    input   [DW-1:0]    i_lhb1_rsp_rdata,
    input               i_lhb1_rsp_error,
    input               i_lhb1_rsp_valid,
    output              o_lhb1_rsp_ready
    );
        

    //*****************************************************
    //**                    main code
    //*****************************************************


    //wire define   
    wire uart_icb_req_write = i_lhb_req_valid&i_lhb_req_write;
    wire uart_icb_req_read = i_lhb_req_valid&~i_lhb_req_write;
    wire       uart_recv_done;
    wire [7:0] uart_recv_data;
    wire       uart_tx_busy;
    wire       uart_send_en = uart_icb_req_write&~uart_tx_busy;
    wire [7:0] uart_send_data = i_lhb_req_wdata[7:0];

       
    uart_recv #(                          
        .CLK_FREQ       (CLK_FREQ),         
        .UART_BPS       (UART_BPS))
    u_uart_recv(                 
        .sys_clk        (i_sys_clk), 
        .sys_rst_n      (~i_sys_rst),
        
        .uart_rxd       (i_uart_rxd),
        .uart_done      (uart_recv_done),
        .uart_data      (uart_recv_data)
    );
     
    uart_send #(                          
        .CLK_FREQ       (CLK_FREQ),
        .UART_BPS       (UART_BPS))
    u_uart_send(                 
        .sys_clk        (i_sys_clk),
        .sys_rst_n      (~i_sys_rst),
         
        .uart_en        (uart_send_en),
        .uart_din       (uart_send_data),
        .uart_tx_busy   (uart_tx_busy),
        .uart_txd       (o_uart_txd)
    );

    wire [7:0] dl_rcv_data;
    wire       dl_rcv_done;

    uart_recv #(                          
        .CLK_FREQ       (CLK_FREQ),         
        .UART_BPS       (UART_BPS))
    u_uart_download(                 
        .sys_clk        (i_sys_clk), 
        .sys_rst_n      (i_sys_rst),
        
        .uart_rxd       (i_uart_rxd),
        .uart_done      (dl_rcv_done),
        .uart_data      (dl_rcv_data)
    );

`ifdef SIM_SOURCE
    xpl_uart_assert inst_xpl_uart_assert (.clk(i_sys_clk), .data(uart_send_data), .tx_en(uart_send_en));
`endif

    reg [31:0] conf_data;
    reg        conf_wen;
    reg [AW-1:0] conf_addr;

    wire dl_rcv_done_r;
    limber_gnrl_dff #(1) dffdl_rcv_done(i_sys_clk, dl_rcv_done, dl_rcv_done_r);
    wire dl_rcv_pulse = ~dl_rcv_done_r&dl_rcv_done;

    always @(posedge i_sys_clk) begin
        if(~i_sys_rst) begin
            conf_data <= 0;
            conf_wen <= 0;
            conf_addr <= -4;
        end else begin
            if(dl_rcv_pulse) begin
                case(conf_addr[1:0])
                    2'd0 : conf_data[7:0] <= dl_rcv_data;
                    2'd1 : conf_data[15:8] <= dl_rcv_data;
                    2'd2 : conf_data[23:16] <= dl_rcv_data;
                    2'd3 : conf_data[31:24] <= dl_rcv_data;
                endcase
                if(conf_addr[1:0]==3)
                    conf_wen <= 1;
                else
                    conf_wen <= 0;
                conf_addr <= conf_addr+1;
            end
            else begin
                if(o_lhb1_req_valid&i_lhb1_req_ready)
                    conf_wen <= 0;
            end
        end
    end
    reg rsp_vld;
    always @(posedge i_sys_clk) begin
        if(i_sys_rst) begin
            rsp_vld <= 0;
        end else begin
            rsp_vld <= i_lhb_req_valid;
        end
    end

    assign o_lhb1_req_valid = conf_wen;
    assign o_lhb1_req_write = 1'b1;
    assign o_lhb1_req_tsize = 3'd3;
    assign o_lhb1_req_taddr = {{32-AW{1'b0}}, conf_addr};
    assign o_lhb1_req_wdata = conf_data;
    assign o_lhb1_rsp_ready = 1'b1;

    assign o_lhb_req_ready = 1'b1;
    assign o_lhb_rsp_error = 1'b0;
    assign o_lhb_rsp_rdata = {32{uart_tx_busy}};
    assign o_lhb_rsp_valid = rsp_vld;
    
endmodule