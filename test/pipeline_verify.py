#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
RISC-V CPU Pipeline Verification Script
========================================
自动化流水线验证脚本，执行仿真并生成验证报告

使用方法:
    python pipeline_verify.py

依赖:
    pip install pillow selenium
"""

import os
import sys
import subprocess
import json
import shutil
from datetime import datetime

# ===================== 配置区域 =====================
PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEST_DIR = os.path.dirname(os.path.abspath(__file__))
RTL_DIR = os.path.join(PROJECT_ROOT, "rtl")
RESULTS_DIR = os.path.join(TEST_DIR, "verification_results")

# 测试程序路径
HELLOWORLD_BIN = os.path.join(PROJECT_ROOT, "example", "helloworld", "helloworld.bin")

# GTKWave信号列表 - 用于波形查看
SIGNAL_GROUPS = {
    "IF": [
        "dut.inst_xpl32f4_core.o_fetch_addr",
        "dut.inst_xpl32f4_core.o_fetch_req",
        "dut.inst_xpl32f4_core.i_fetch_vld",
        "dut.inst_xpl32f4_core.inst_xpl_if.o_if_instr",
        "dut.inst_xpl32f4_core.inst_xpl_if.o_if_instr_pc",
        "dut.inst_xpl32f4_core.inst_xpl_if.o_if_instr_vld",
        "dut.inst_xpl32f4_core.inst_xpl_if.o_if_instr_id",
        "dut.inst_xpl32f4_core.pipe_if_stall",
        "dut.inst_xpl32f4_core.pipe_flush",
    ],
    "ID": [
        "dut.inst_xpl32f4_core.id_alu_req",
        "dut.inst_xpl32f4_core.id_lsu_req",
        "dut.inst_xpl32f4_core.id_bjp_req",
        "dut.inst_xpl32f4_core.id_rd_addr",
        "dut.inst_xpl32f4_core.id_rs1_addr",
        "dut.inst_xpl32f4_core.id_rs2_addr",
        "dut.inst_xpl32f4_core.id_imm",
        "dut.inst_xpl32f4_core.id_rd_wen",
        "dut.inst_xpl32f4_core.id_instr_vld",
    ],
    "OF": [
        "dut.inst_xpl32f4_core.of_rs1",
        "dut.inst_xpl32f4_core.of_rs2",
        "dut.inst_xpl32f4_core.of_imm",
        "dut.inst_xpl32f4_core.of_rd_addr",
        "dut.inst_xpl32f4_core.of_instr_pc",
        "dut.inst_xpl32f4_core.of_instr_vld",
        "dut.inst_xpl32f4_core.o_of_stall_req",
        "dut.inst_xpl32f4_core.pipe_of_stall",
    ],
    "EX": [
        "dut.inst_xpl32f4_core.ex_alu_res",
        "dut.inst_xpl32f4_core.ex_alu_res2",
        "dut.inst_xpl32f4_core.ex_alu_cmp_res",
        "dut.inst_xpl32f4_core.ex_rd_addr",
        "dut.inst_xpl32f4_core.ex_instr_pc",
        "dut.inst_xpl32f4_core.ex_instr_vld",
        "dut.inst_xpl32f4_core.ex_lsu_req",
        "dut.inst_xpl32f4_core.ex_bjp_req",
    ],
    "WB": [
        "dut.inst_xpl32f4_core.wb_wrbk_req",
        "dut.inst_xpl32f4_core.wb_wrbk_addr",
        "dut.inst_xpl32f4_core.wb_wrbk_data",
        "dut.inst_xpl32f4_core.wb_bjp_req",
        "dut.inst_xpl32f4_core.wb_bjp_target",
        "dut.inst_xpl32f4_core.wb_flush_req",
        "dut.inst_xpl32f4_core.wb_flush_id",
    ],
    "GPR": [
        "dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[0]",
        "dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[1]",
        "dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[3]",
        "dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[26]",
        "dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[27]",
    ],
    "PIPE_CTRL": [
        "dut.inst_xpl32f4_core.pipe_if_stall",
        "dut.inst_xpl32f4_core.pipe_id_stall",
        "dut.inst_xpl32f4_core.pipe_of_stall",
        "dut.inst_xpl32f4_core.pipe_ex_stall",
        "dut.inst_xpl32f4_core.pipe_wb_stall",
        "dut.inst_xpl32f4_core.pipe_flush",
        "dut.inst_xpl32f4_core.pipe_flush_pc",
        "dut.inst_xpl32f4_core.pipe_flush_target",
    ],
}

# 验证检查点定义
CHECKPOINTS = [
    {
        "name": "启动阶段",
        "time_start": "0ns",
        "time_end": "100ns",
        "description": "复位后PC从0x00000000开始取指",
        "signals": ["IF", "PIPE_CTRL"],
        "expected": {
            "o_fetch_addr": "0x00000000",
            "o_fetch_req": "1",
        }
    },
    {
        "name": "正常流水线执行",
        "time_start": "100ns",
        "time_end": "500ns",
        "description": "观察指令在流水线中正确流动",
        "signals": ["IF", "ID", "OF", "EX", "WB"],
        "expected": {
            "instr_vld": "周期性为1",
            "stall": "大部分时间为0"
        }
    },
    {
        "name": "数据冒险处理",
        "time_start": "自动检测",
        "time_end": "-",
        "description": "观察RAW冒险时的暂停",
        "signals": ["OF", "PIPE_CTRL"],
        "expected": {
            "o_of_stall_req": "冒险时为1",
            "pipe_of_stall": "跟随为1"
        }
    },
    {
        "name": "分支跳转",
        "time_start": "自动检测",
        "time_end": "-",
        "description": "观察分支指令执行",
        "signals": ["WB", "PIPE_CTRL"],
        "expected": {
            "wb_bjp_req": "分支时为1",
            "pipe_flush": "为1",
            "pipe_flush_pc": "为1"
        }
    },
    {
        "name": "程序结束",
        "time_start": "仿真结束前",
        "time_end": "-",
        "description": "检查测试结果",
        "signals": ["GPR"],
        "expected": {
            "gpr_r[26]": "0x00000001",
            "gpr_r[27]": "0x00000001"
        }
    },
]


class PipelineVerifier:
    def __init__(self):
        self.results = {
            "project": "RISC-V CPU Pipeline Verification",
            "date": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            "testcases": [],
            "summary": {
                "total": 0,
                "passed": 0,
                "failed": 0
            }
        }
        self.vcd_file = os.path.join(TEST_DIR, "xpl32f4_minsys_tb.vcd")

    def setup(self):
        """创建结果目录"""
        print("=" * 60)
        print("RISC-V CPU Pipeline Verification")
        print("=" * 60)
        print()

        # 创建结果目录
        if os.path.exists(RESULTS_DIR):
            shutil.rmtree(RESULTS_DIR)
        os.makedirs(RESULTS_DIR)
        os.makedirs(os.path.join(RESULTS_DIR, "screenshots"))
        os.makedirs(os.path.join(RESULTS_DIR, "waveforms"))
        os.makedirs(os.path.join(RESULTS_DIR, "logs"))

        print(f"[INFO] 结果目录: {RESULTS_DIR}")

    def compile_rtl(self):
        """编译RTL代码"""
        print("\n[STEP 1] 编译RTL...")

        # 调用现有的编译脚本
        compile_script = os.path.join(TEST_DIR, "run_compile.py")
        if os.path.exists(compile_script):
            result = subprocess.run(
                ["python3", compile_script, PROJECT_ROOT],
                capture_output=True,
                text=True,
                timeout=120
            )
            if result.returncode != 0:
                print(f"[ERROR] 编译失败: {result.stderr}")
                return False
            print("[INFO] 编译成功")
            return True
        else:
            print("[ERROR] 找不到编译脚本")
            return False

    def run_simulation(self, bin_file):
        """运行仿真"""
        print(f"\n[STEP 2] 运行仿真: {os.path.basename(bin_file)}...")

        # 转换bin到data
        data_file = os.path.join(TEST_DIR, "testcase.data")
        bin2data_script = os.path.join(TEST_DIR, "bin2data.py")
        if os.path.exists(bin2data_script):
            subprocess.run(
                ["python3", bin2data_script, bin_file, data_file],
                capture_output=True
            )

        # 运行仿真
        vvp_file = os.path.join(TEST_DIR, "out.vvp")
        result = subprocess.run(
            ["vvp", vvp_file],
            capture_output=True,
            text=True,
            timeout=120,
            cwd=TEST_DIR
        )

        # 保存日志
        log_file = os.path.join(RESULTS_DIR, "logs", "simulation.log")
        with open(log_file, "w") as f:
            f.write("=== STDOUT ===\n")
            f.write(result.stdout)
            f.write("\n=== STDERR ===\n")
            f.write(result.stderr)

        # 检查结果
        if "TEST_PASS" in result.stdout:
            print("[INFO] 仿真通过!")
            status = "PASS"
        elif "TEST_FAIL" in result.stdout:
            print("[INFO] 仿真失败!")
            status = "FAIL"
        else:
            print("[INFO] 仿真完成 (未知状态)")
            status = "UNKNOWN"

        # 检查VCD文件
        if os.path.exists(self.vcd_file):
            # 复制VCD到结果目录
            shutil.copy(self.vcd_file,
                       os.path.join(RESULTS_DIR, "waveforms", "pipeline.vcd"))
            print(f"[INFO] 波形文件已保存")

        return status, result.stdout

    def generate_gtkwave_script(self):
        """生成GTKWave脚本"""
        print("\n[STEP 3] 生成GTKWave配置...")

        save_file = os.path.join(RESULTS_DIR, "waveforms", "pipeline_view.gtkw")

        with open(save_file, "w") as f:
            f.write("[*]\n")
            f.write("[toplevel] dut\n")
            f.write("\n")

            for group_name, signals in SIGNAL_GROUPS.items():
                f.write(f"[*] {group_name} Stage\n")
                for sig in signals:
                    # 转换信号路径格式
                    sig_path = sig.replace("dut.", "")
                    f.write(f"[{sig_path}]\n")
                f.write("\n")

        print(f"[INFO] GTKWave配置已生成: {save_file}")

        # 生成TCL脚本用于自动截图
        tcl_file = os.path.join(RESULTS_DIR, "waveforms", "auto_screenshot.tcl")
        with open(tcl_file, "w") as f:
            f.write("# GTKWave TCL Script for Auto Screenshot\n")
            f.write("set nfacs [ gtkwave::getNumFacs ]\n")
            f.write("for {set i 0} {$i < $nfacs} {incr i} {\n")
            f.write("    set facname [ gtkwave::getFacName $i ]\n")
            f.write("    gtkwave::addSignalsFromList $facname\n")
            f.write("}\n")
            f.write("gtkwave::/Time/Zoom/Zoom_Full\n")
            f.write("gtkwave::setZoomFactor -50\n")

        return save_file

    def generate_verification_checklist(self):
        """生成验证检查清单"""
        print("\n[STEP 4] 生成验证检查清单...")

        checklist_file = os.path.join(RESULTS_DIR, "verification_checklist.md")

        with open(checklist_file, "w", encoding="utf-8") as f:
            f.write("# RISC-V CPU 流水线验证检查清单\n\n")
            f.write(f"**验证日期:** {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n\n")
            f.write("---\n\n")

            # 验证环境
            f.write("## 1. 验证环境\n\n")
            f.write("| 项目 | 信息 |\n")
            f.write("|------|------|\n")
            f.write(f"| 项目路径 | {PROJECT_ROOT} |\n")
            f.write(f"| 测试程序 | helloworld.bin |\n")
            f.write(f("| 仿真工具 | Icarus Verilog + GTKWave |\n")
            f.write("\n")

            # 信号列表
            f.write("## 2. 信号列表\n\n")
            for stage, signals in SIGNAL_GROUPS.items():
                f.write(f"### 2.{list(SIGNAL_GROUPS.keys()).index(stage)+1} {stage}阶段信号\n\n")
                f.write("| 信号名称 | 波形路径 |\n")
                f.write("|----------|----------|\n")
                for sig in signals:
                    f.write(f"| {sig.split('.')[-1]} | `{sig}` |\n")
                f.write("\n")

            # 检查点
            f.write("## 3. 验证检查点\n\n")
            f.write("| 检查项 | 时间范围 | 预期行为 | 截图 | 是否通过 |\n")
            f.write("|--------|----------|----------|------|----------|\n")

            for i, cp in enumerate(CHECKPOINTS):
                f.write(f"| {cp['name']} | {cp['time_start']}~{cp['time_end']} | {cp['description']} | [截图] | □ |\n")
            f.write("\n")

            # 手动验证步骤
            f.write("## 4. 手动验证步骤\n\n")
            f.write("### 4.1 打开波形文件\n\n")
            f.write("```bash\n")
            f.write(f"cd {TEST_DIR}\n")
            f.write("gtkwave xpl32f4_minsys_tb.vcd\n")
            f.write("```\n\n")

            f.write("### 4.2 添加信号\n\n")
            f.write("1. 在GTKWave左侧信号列表中展开 `dut`\n")
            f.write("2. 展开 `inst_xpl32f4_core`\n")
            f.write("3. 按照下表添加各阶段信号\n\n")

            for stage, signals in SIGNAL_GROUPS.items():
                f.write(f"**{stage}阶段:**\n")
                for sig in signals:
                    short_name = sig.split('.')[-1]
                    f.write(f"- {short_name}\n")
                f.write("\n")

            f.write("### 4.3 截图保存\n\n")
            f.write("1. 调整时间范围到需要观察的区域\n")
            f.write("2. File -> Print To File -> PNG\n")
            f.write(f"3. 保存到 `{RESULTS_DIR}/screenshots/` 目录\n\n")

            # 结果判断
            f.write("## 5. 结果判断标准\n\n")
            f.write("### 5.1 仿真通过标志\n\n")
            f.write("控制台输出包含:\n")
            f.write("```\n")
            f.write("~~~~~~~~~~~~~~~~~~~ TEST_PASS ~~~~~~~~~~~~~~~~~~~\n")
            f.write("```\n\n")

            f.write("### 5.2 波形检查标准\n\n")
            f.write("| 寄存器 | 预期值 | 说明 |\n")
            f.write("|--------|--------|------|\n")
            f.write("| x26 (gpr_r[26]) | 0x00000001 | 测试结束标志 |\n")
            f.write("| x27 (gpr_r[27]) | 0x00000001 | 测试通过标志 |\n")
            f.write("| x3 (gpr_r[3]) | - | 失败时显示测试号 |\n\n")

            # 问题记录
            f.write("## 6. 问题记录\n\n")
            f.write("| 编号 | 问题描述 | 发现时间 | 状态 |\n")
            f.write("|------|----------|----------|------|\n")
            f.write("| 1 | | | |\n")
            f.write("| 2 | | | |\n")
            f.write("| 3 | | | |\n\n")

            # 签名
            f.write("## 7. 验证签收\n\n")
            f.write("- 验证人员: ________________\n")
            f.write("- 验证日期: ________________\n")
            f.write("- 审核人员: ________________\n")
            f.write("- 审核日期: ________________\n")

        print(f"[INFO] 检查清单已生成: {checklist_file}")
        return checklist_file

    def generate_html_report(self, sim_status, sim_output):
        """生成HTML验证报告"""
        print("\n[STEP 5] 生成验证报告...")

        report_file = os.path.join(RESULTS_DIR, "verification_report.html")

        # 解析仿真输出
        passed = "TEST_PASS" in sim_output
        failed = "TEST_FAIL" in sim_output

        html_content = f"""<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <title>RISC-V CPU Pipeline Verification Report</title>
    <style>
        body {{
            font-family: 'Segoe UI', Arial, sans-serif;
            margin: 40px;
            background-color: #f5f5f5;
        }}
        .container {{
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }}
        h1 {{
            color: #2c3e50;
            border-bottom: 3px solid #3498db;
            padding-bottom: 10px;
        }}
        h2 {{
            color: #2980b9;
            margin-top: 30px;
        }}
        .status-pass {{
            background-color: #27ae60;
            color: white;
            padding: 10px 20px;
            border-radius: 5px;
            font-size: 18px;
            font-weight: bold;
        }}
        .status-fail {{
            background-color: #e74c3c;
            color: white;
            padding: 10px 20px;
            border-radius: 5px;
            font-size: 18px;
            font-weight: bold;
        }}
        .status-unknown {{
            background-color: #f39c12;
            color: white;
            padding: 10px 20px;
            border-radius: 5px;
            font-size: 18px;
            font-weight: bold;
        }}
        table {{
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
        }}
        th, td {{
            border: 1px solid #ddd;
            padding: 12px;
            text-align: left;
        }}
        th {{
            background-color: #3498db;
            color: white;
        }}
        tr:nth-child(even) {{
            background-color: #f9f9f9;
        }}
        .code {{
            background-color: #2c3e50;
            color: #ecf0f1;
            padding: 15px;
            border-radius: 5px;
            font-family: 'Courier New', monospace;
            white-space: pre-wrap;
            overflow-x: auto;
        }}
        .screenshot-placeholder {{
            border: 2px dashed #bdc3c7;
            padding: 40px;
            text-align: center;
            color: #7f8c8d;
            margin: 10px 0;
            background-color: #ecf0f1;
        }}
        .info-box {{
            background-color: #e8f4f8;
            border-left: 4px solid #3498db;
            padding: 15px;
            margin: 20px 0;
        }}
        .checkpoint {{
            margin: 20px 0;
            padding: 15px;
            border-left: 4px solid #27ae60;
            background-color: #f8fff8;
        }}
    </style>
</head>
<body>
    <div class="container">
        <h1>🔧 RISC-V CPU 流水线验证报告</h1>

        <div class="info-box">
            <strong>项目:</strong> Limber XPLOR 32F4 Core<br>
            <strong>验证日期:</strong> {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}<br>
            <strong>验证类型:</strong> Pipeline Functional Verification
        </div>

        <h2>📊 验证结果摘要</h2>
        <div style="margin: 20px 0;">
            <span class="{'status-pass' if passed else ('status-fail' if failed else 'status-unknown')}">
                {'✓ TEST PASS' if passed else ('✗ TEST FAIL' if failed else '? UNKNOWN')}
            </span>
        </div>

        <h2>📋 验证环境</h2>
        <table>
            <tr><th>项目</th><th>信息</th></tr>
            <tr><td>项目路径</td><td><code>{PROJECT_ROOT}</code></td></tr>
            <tr><td>测试程序</td><td><code>helloworld.bin</code></td></tr>
            <tr><td>仿真工具</td><td>Icarus Verilog (iverilog) + VVP</td></tr>
            <tr><td>波形查看</td><td>GTKWave</td></tr>
            <tr><td>流水线结构</td><td>5级流水线 (IF → ID → OF → EX → WB)</td></tr>
        </table>

        <h2>🔍 仿真输出</h2>
        <div class="code">{sim_output if sim_output else '(无输出)'}</div>

        <h2>📁 验证文件</h2>
        <table>
            <tr><th>文件类型</th><th>路径</th><th>说明</th></tr>
            <tr><td>波形文件</td><td><code>waveforms/pipeline.vcd</code></td><td>VCD波形数据</td></tr>
            <tr><td>GTKWave配置</td><td><code>waveforms/pipeline_view.gtkw</code></td><td>GTKWave保存文件</td></tr>
            <tr><td>仿真日志</td><td><code>logs/simulation.log</code></td><td>仿真输出日志</td></tr>
            <tr><td>检查清单</td><td><code>verification_checklist.md</code></td><td>详细检查清单</td></tr>
        </table>

        <h2>🖼️ 流水线波形截图</h2>
        <p>请在GTKWave中查看波形并截图保存到 <code>screenshots/</code> 目录</p>

        <h3>IF (取指) 阶段</h3>
        <div class="screenshot-placeholder">
            【请在此处插入IF阶段波形截图】<br>
            观察信号: fetch_addr, fetch_req, if_instr, if_instr_pc, if_instr_vld
        </div>

        <h3>ID (译码) 阶段</h3>
        <div class="screenshot-placeholder">
            【请在此处插入ID阶段波形截图】<br>
            观察信号: id_alu_req, id_lsu_req, id_bjp_req, id_imm, id_rd_addr
        </div>

        <h3>OF (操作数获取) 阶段</h3>
        <div class="screenshot-placeholder">
            【请在此处插入OF阶段波形截图】<br>
            观察信号: of_rs1, of_rs2, of_instr_vld, o_of_stall_req
        </div>

        <h3>EX (执行) 阶段</h3>
        <div class="screenshot-placeholder">
            【请在此处插入EX阶段波形截图】<br>
            观察信号: ex_alu_res, ex_alu_cmp_res, ex_instr_vld
        </div>

        <h3>WB (写回) 阶段</h3>
        <div class="screenshot-placeholder">
            【请在此处插入WB阶段波形截图】<br>
            观察信号: wb_wrbk_req, wb_wrbk_addr, wb_wrbk_data, wb_bjp_req
        </div>

        <h3>流水线控制信号</h3>
        <div class="screenshot-placeholder">
            【请在此处插入流水线控制信号截图】<br>
            观察信号: pipe_*_stall, pipe_flush, pipe_flush_target
        </div>

        <h3>通用寄存器状态</h3>
        <div class="screenshot-placeholder">
            【请在此处插入GPR截图】<br>
            关键寄存器: gpr_r[26] (结束标志), gpr_r[27] (通过标志)
        </div>

        <h2>✅ 验证检查点</h2>
        <table>
            <tr>
                <th>检查项</th>
                <th>预期结果</th>
                <th>实际结果</th>
                <th>状态</th>
            </tr>
            <tr>
                <td>PC从0x00000000启动</td>
                <td>fetch_addr = 0x00000000</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>指令正确取指</td>
                <td>if_instr为有效指令</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>译码信号正确</td>
                <td>控制信号与指令匹配</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>寄存器读取正确</td>
                <td>of_rs1/of_rs2正确</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>ALU计算正确</td>
                <td>ex_alu_res正确</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>写回正确</td>
                <td>wb_wrbk_data正确</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>分支跳转正确</td>
                <td>wb_bjp_req正确触发</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>冒险处理正确</td>
                <td>stall信号正确产生</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>测试结束标志</td>
                <td>x26 = 0x00000001</td>
                <td></td>
                <td>□</td>
            </tr>
            <tr>
                <td>测试通过标志</td>
                <td>x27 = 0x00000001</td>
                <td></td>
                <td>□</td>
            </tr>
        </table>

        <h2>📝 问题记录</h2>
        <table>
            <tr><th>编号</th><th>问题描述</th><th>发现时间</th><th>状态</th><th>备注</th></tr>
            <tr><td>1</td><td></td><td></td><td></td><td></td></tr>
            <tr><td>2</td><td></td><td></td><td></td><td></td></tr>
            <tr><td>3</td><td></td><td></td><td></td><td></td></tr>
        </table>

        <h2>✍️ 验证签收</h2>
        <table>
            <tr><td>验证人员</td><td>________________</td></tr>
            <tr><td>验证日期</td><td>________________</td></tr>
            <tr><td>审核人员</td><td>________________</td></tr>
            <tr><td>审核日期</td><td>________________</td></tr>
        </table>

        <hr>
        <p style="text-align: center; color: #7f8c8d;">
            Generated by Pipeline Verification Script
        </p>
    </div>
</body>
</html>
"""

        with open(report_file, "w", encoding="utf-8") as f:
            f.write(html_content)

        print(f"[INFO] HTML报告已生成: {report_file}")
        return report_file

    def run(self):
        """执行完整验证流程"""
        try:
            # 设置环境
            self.setup()

            # 检查测试程序是否存在
            if not os.path.exists(HELLOWORLD_BIN):
                print(f"[ERROR] 测试程序不存在: {HELLOWORLD_BIN}")
                print("[INFO] 请先编译helloworld程序:")
                print("  cd example/helloworld && make")
                return False

            # 编译RTL
            if not self.compile_rtl():
                return False

            # 运行仿真
            status, output = self.run_simulation(HELLOWORLD_BIN)

            # 生成GTKWave配置
            self.generate_gtkwave_script()

            # 生成检查清单
            self.generate_verification_checklist()

            # 生成HTML报告
            self.generate_html_report(status, output)

            print("\n" + "=" * 60)
            print("验证完成!")
            print("=" * 60)
            print(f"\n结果目录: {RESULTS_DIR}")
            print("\n下一步操作:")
            print("  1. 打开 HTML 报告查看验证结果")
            print(f"     {os.path.join(RESULTS_DIR, 'verification_report.html')}")
            print("  2. 使用 GTKWave 查看波形:")
            print(f"     gtkwave {os.path.join(RESULTS_DIR, 'waveforms', 'pipeline.vcd')}")
            print("  3. 截图保存到 screenshots 目录")
            print("  4. 填写检查清单")

            return True

        except Exception as e:
            print(f"[ERROR] 验证过程出错: {e}")
            import traceback
            traceback.print_exc()
            return False


def main():
    verifier = PipelineVerifier()
    success = verifier.run()
    sys.exit(0 if success else 1)


if __name__ == "__main__":
    main()
