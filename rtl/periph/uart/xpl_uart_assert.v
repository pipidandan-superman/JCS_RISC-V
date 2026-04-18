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
// File       : xpl_uart_assert.v
// Module     : xpl_uart_assert()
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-7-2
// Version    : v1.0
// Description: UART assert.
//              
//
//-------------------------------------------------------------------------------------------


module xpl_uart_assert(
    input clk,
    input [7:0] data,
    input tx_en
    );
 
 
 
// inner wire & reg
 
/* none */
 
// always clause defined here
 
always @(posedge clk)
begin
    if(tx_en == 1)
    begin
        $write("%s", data);
    end
end
 
endmodule
