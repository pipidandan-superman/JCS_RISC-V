#!/usr/bin/python
# -*- coding: utf-8 -*-
import sys
import filecmp
import subprocess
import sys
import os


# 主函数
def main():
    rtl_dir = sys.argv[1]

    tb_file = r'/rtl/sys/xpl32f4_minsys_tb.v'

    # iverilog程序
    iverilog_cmd = ['iverilog']
    # 顶层模块
    #iverilog_cmd += ['-s', r'xpl32f4_minsys_tb']
    # 编译生成文件
    iverilog_cmd += ['-o', r'out.vvp']
    # 头文件(xpl_xparams.v)路径
    iverilog_cmd += ['-I', rtl_dir + r'/rtl/include']
    # 宏定义，仿真输出文件
    iverilog_cmd += ['-D', r'OUTPUT="signature.output"']
    iverilog_cmd += ['-D', r'IVERILOG']
    iverilog_cmd += ['-D', r'SIM_SOURCE']
    # testbench文件
    iverilog_cmd.append(rtl_dir + tb_file)
    # ../rtl/core
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_if.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_if_bpu.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_if_mdec.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_if_pref.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_if_stgreg.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_id.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_id_dec.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_id_stgreg.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_of.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_of_csr.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_of_haza.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_of_regf.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_of_stgreg.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_ex.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_ex_alu.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_ex_disp.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_ex_stgreg.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_wb.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_wb_bjp.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_wb_cmt.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_wb_lsu.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_wb_stgreg.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl_pipe_ctrl.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/core/xpl32f4_core.v')

    # ../rtl/periph
    iverilog_cmd.append(rtl_dir + r'/rtl/periph/uart/uart_recv.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/periph/uart/uart_send.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/periph/uart/xpl_debug_uart.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/periph/uart/xpl_uart_assert.v')

    # ../rtl/general
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_arbiter.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_dff.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_dffl.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_dfflr.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_dffr.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_ffchain.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_fifo_asyn.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_fifo_syn.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_flop_sync.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_latch.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_ramdp_nr.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_ramsp_nr.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_gnrl_ramtdp.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/general/limber_sim_ram.v')

    # ../rtl/specific
    iverilog_cmd.append(rtl_dir + r'/rtl/specific/xpl_lhb_bram.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/specific/xpl_stage_buffer.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/specific/xpl_valid_fifo.v')

    # ../rtl/lhb
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_3x3.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_miso_0.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_miso_1.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_miso_2.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_simo_0.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_simo_1.v')
    iverilog_cmd.append(rtl_dir + r'/rtl/lhb/limber_lhb_matrix_simo_2.v')

    # ../rtl/sys
    iverilog_cmd.append(rtl_dir + r'/rtl/sys/xpl32f4_minsys.v')

    # ../rtl/tracer
    #iverilog_cmd.append(rtl_dir + r'/rtl/sim/tracer.sv')

    # 编译
    process = subprocess.Popen(iverilog_cmd)
    process.wait(timeout=5)

if __name__ == '__main__':
    sys.exit(main())
