#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
RISC-V CPU 模块验证完整流程
============================
执行 ModelSim 仿真并生成 Word 报告

使用方法:
    python run_full_verification.py              # 运行所有模块验证
    python run_full_verification.py --module alu # 运行指定模块验证
    python run_full_verification.py --report     # 仅生成报告（不运行仿真）
"""

import os
import sys
import subprocess
import argparse
import shutil
from datetime import datetime
from pathlib import Path

# 目录配置
SCRIPT_DIR = Path(__file__).parent
VERIF_DIR = SCRIPT_DIR.parent
TB_DIR = VERIF_DIR / "tb" / "modelsim"
REPORTS_DIR = VERIF_DIR / "reports"
LOGS_DIR = REPORTS_DIR / "logs"
WAVEFORMS_DIR = REPORTS_DIR / "waveforms"
WORD_REPORTS_DIR = REPORTS_DIR / "word_reports"
PROJECT_ROOT = VERIF_DIR.parent
RTL_DIR = PROJECT_ROOT / "rtl"

# 模块定义 - 包含详细的测试用例信息
MODULES = {
    "alu": {
        "name": "ALU (算术逻辑单元)",
        "dut_files": ["core/xpl_ex_alu.v"],
        "description": "执行算术运算、逻辑运算、移位操作和比较操作，是 CPU 执行阶段的核心组件。",
        "boundary_tests": [
            {
                "name": "ADD 溢出测试",
                "desc": "验证 32 位加法溢出时的回绕行为",
                "pseudocode": "op1 = 0xFFFFFFFF; op2 = 0x00000001;\nresult = op1 + op2; // 期望 result = 0x00000000",
                "test_data": "0xFFFFFFFF + 1 = 0x00000000",
            },
            {
                "name": "ADD 边界值",
                "desc": "验证最大正数加 1 的行为",
                "pseudocode": "op1 = 0x7FFFFFFF; op2 = 0x00000001;\nresult = op1 + op2; // 期望 result = 0x80000000",
                "test_data": "0x7FFFFFFF + 1 = 0x80000000",
            },
            {
                "name": "SUB 下溢测试",
                "desc": "验证减法下溢时的行为",
                "pseudocode": "op1 = 0x00000001; op2 = 0x00000002;\nresult = op1 - op2; // 期望 result = 0xFFFFFFFF",
                "test_data": "1 - 2 = 0xFFFFFFFF",
            },
            {
                "name": "SLL 最大移位",
                "desc": "验证左移 31 位的边界行为",
                "pseudocode": "op1 = 0x00000001; shamt = 31;\nresult = op1 << shamt; // 期望 result = 0x80000000",
                "test_data": "1 << 31 = 0x80000000",
            },
            {
                "name": "SRA 符号扩展",
                "desc": "验证算术右移的符号位扩展",
                "pseudocode": "op1 = 0x80000000; shamt = 4;\nresult = op1 >>> shamt; // 期望 result = 0xF8000000",
                "test_data": "0x80000000 >> 4 = 0xF8000000 (符号扩展)",
            },
            {
                "name": "SLT 有符号比较",
                "desc": "验证有符号数比较 (-1 < 1)",
                "pseudocode": "op1 = 0xFFFFFFFF; op2 = 0x00000001;\nresult = (signed)op1 < (signed)op2; // 期望 result = 1",
                "test_data": "-1 < 1 = true (有符号)",
            },
        ],
        "exception_tests": [
            {
                "name": "零值操作",
                "desc": "验证操作数为零时的行为",
                "pseudocode": "// 加零\nresult = op1 + 0; // 期望 result = op1\n// 与零\nresult = op1 & 0; // 期望 result = 0",
                "test_data": "X + 0 = X, X & 0 = 0",
            },
            {
                "name": "全1操作",
                "desc": "验证操作数为全1时的行为",
                "pseudocode": "// XOR 全1 (NOT操作)\nresult = op1 ^ 0xFFFFFFFF; // 期望 result = ~op1\n// OR 全1\nresult = op1 | 0xFFFFFFFF; // 期望 result = 0xFFFFFFFF",
                "test_data": "X ^ 0xFFFFFFFF = ~X, X | 0xFFFFFFFF = 0xFFFFFFFF",
            },
            {
                "name": "相同值操作",
                "desc": "验证相同值运算的边界行为",
                "pseudocode": "// XOR 相同值\nresult = op1 ^ op1; // 期望 result = 0\n// SUB 相同值\nresult = op1 - op1; // 期望 result = 0",
                "test_data": "X ^ X = 0, X - X = 0",
            },
        ],
    },
    "regf": {
        "name": "REGF (寄存器堆)",
        "dut_files": ["core/xpl_of_regf.v", "general/limber_gnrl_dfflr.v"],
        "description": "32 个通用寄存器，支持双端口读取和写后读旁路。",
        "boundary_tests": [
            {
                "name": "x0 只读测试",
                "desc": "验证 x0 寄存器始终为 0",
                "pseudocode": "write(x0, 0xDEADBEEF);\nvalue = read(x0); // 期望 value = 0x00000000",
                "test_data": "写入 x0 任意值，读取仍为 0",
            },
            {
                "name": "边界值写入",
                "desc": "验证写入边界值",
                "pseudocode": "write(x1, 0x00000000);\nwrite(x2, 0xFFFFFFFF);\nwrite(x3, 0x55555555);\nwrite(x4, 0xAAAAAAAA);",
                "test_data": "0x00000000, 0xFFFFFFFF, 0x55555555, 0xAAAAAAAA",
            },
        ],
        "exception_tests": [
            {
                "name": "复位测试",
                "desc": "验证复位后寄存器状态",
                "pseudocode": "reset();\nfor (i = 0; i < 32; i++) {\n    value = read(xi); // 验证初始状态\n}",
                "test_data": "复位后所有寄存器应为确定状态",
            },
            {
                "name": "旁路测试",
                "desc": "验证写后立即读同一寄存器的旁路功能",
                "pseudocode": "write(x5, 0xFEEDFACE);\nvalue = read(x5); // 旁路应返回 0xFEEDFACE",
                "test_data": "写后立即读应通过旁路返回写入值",
            },
        ],
    },
    "dec": {
        "name": "DEC (指令译码器)",
        "dut_files": ["core/xpl_id_dec.v"],
        "description": "RV32I/RV32M 指令译码，生成各阶段控制信号。",
        "boundary_tests": [
            {
                "name": "立即数扩展",
                "desc": "验证各类立即数的符号扩展",
                "pseudocode": "// I-type 立即数\ninstr = ADDI x1, x2, -1;\nimm = sign_extend(instr[31:20]); // 期望 0xFFFFFFFF",
                "test_data": "立即数符号扩展正确性",
            },
            {
                "name": "跳转偏移量",
                "desc": "验证 JAL/JALR 偏移量计算",
                "pseudocode": "// JAL 偏移量\noffset = {instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};",
                "test_data": "20 位有符号偏移量扩展",
            },
        ],
        "exception_tests": [
            {
                "name": "无效指令测试",
                "desc": "验证指令有效信号的控制",
                "pseudocode": "instr_valid = 0;\n// 验证 rd_wen = 0, 无写寄存器操作",
                "test_data": "无效指令不应触发寄存器写入",
            },
        ],
    },
    "bpu": {
        "name": "BPU (分支预测单元)",
        "dut_files": ["core/xpl_if_bpu.v"],
        "description": "静态分支预测，计算跳转目标地址。",
        "boundary_tests": [
            {
                "name": "最大偏移量",
                "desc": "验证最大跳转偏移量的目标计算",
                "pseudocode": "// JAL 最大偏移\noffset = 0x000FFFFF; // 20 位最大值\ntarget = PC + (offset << 1);",
                "test_data": "偏移量边界值计算正确性",
            },
            {
                "name": "连续分支测试",
                "desc": "验证 too_many_bjp 状态机",
                "pseudocode": "// 连续分支检测\nbranch_count > MAX_BRANCHES ? stall = 1 : stall = 0;",
                "test_data": "连续分支应触发暂停",
            },
        ],
        "exception_tests": [
            {
                "name": "JALR 预测",
                "desc": "间接跳转不预测（需寄存器值）",
                "pseudocode": "// JALR 不预测跳转\ntaken = 0; // JALR 无法预测目标",
                "test_data": "JALR 不进行分支预测",
            },
            {
                "name": "复位测试",
                "desc": "验证复位后预测状态",
                "pseudocode": "reset();\ntoo_many_bjp = 0; // 状态清零",
                "test_data": "复位后预测状态应为初始值",
            },
        ],
    },
}


def setup_dirs():
    """创建必要目录"""
    LOGS_DIR.mkdir(parents=True, exist_ok=True)
    WAVEFORMS_DIR.mkdir(parents=True, exist_ok=True)
    WORD_REPORTS_DIR.mkdir(parents=True, exist_ok=True)


def check_modelsim():
    """检查 ModelSim 是否可用"""
    try:
        result = subprocess.run(
            ["vlog", "-version"],
            capture_output=True,
            text=True,
            timeout=10
        )
        if result.returncode == 0:
            version = result.stdout.split('\n')[0] if result.stdout else "Unknown"
            print(f"[INFO] ModelSim 版本: {version}")
            return True
    except FileNotFoundError:
        pass

    print("[ERROR] ModelSim 未找到，请确保 vsim/vlog 在 PATH 中")
    return False


def create_do_script(module_key, module_info):
    """创建 DO 脚本"""
    # 使用正斜杠路径 (ModelSim 兼容)
    dut_paths = [str(RTL_DIR / f).replace('\\', '/') for f in module_info["dut_files"]]

    script = f"""# 自动生成的 ModelSim 仿真脚本
# 模块: {module_info['name']}
# 时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}

# 设置工作库
vlib work

# 编译参数文件
vlog -work work "xpl_xparams.v"

# 编译 DUT
"""
    for dut in dut_paths:
        script += f'vlog -work work "{dut}"\n'

    script += f"""
# 编译 TestBench
vlog -work work "tb_{module_key}_modelsim.v"

# 启动仿真 (命令行模式)
vsim -c work.tb_{module_key}_modelsim

# 运行仿真
run -all

# 退出
quit -f
"""
    return script


def run_simulation(module_key):
    """运行指定模块的仿真"""
    module_info = MODULES.get(module_key)
    if not module_info:
        print(f"[ERROR] 未知模块: {module_key}")
        return False

    print(f"\n{'='*60}")
    print(f"  开始验证模块: {module_info['name']}")
    print(f"{'='*60}")

    # 创建 DO 脚本
    do_script = create_do_script(module_key, module_info)
    do_file = TB_DIR / f"run_{module_key}_auto.do"

    with open(do_file, 'w', encoding='utf-8') as f:
        f.write(do_script)

    print(f"[INFO] DO 脚本: {do_file}")

    # 运行 ModelSim
    log_file = LOGS_DIR / f"{module_key}_sim.log"

    # 使用正斜杠路径
    do_file_str = str(do_file).replace('\\', '/')

    print(f"[INFO] 运行仿真...")
    try:
        with open(log_file, 'w', encoding='utf-8') as f:
            result = subprocess.run(
                ["vsim", "-c", "-do", f"do {do_file_str}"],
                capture_output=True,
                text=True,
                timeout=300,
                cwd=str(TB_DIR)
            )
            f.write(result.stdout)
            f.write(result.stderr)

        print(f"[INFO] 日志文件: {log_file}")

        # 复制 VCD 文件
        vcd_src = TB_DIR / f"tb_{module_key}.vcd"
        vcd_dst = WAVEFORMS_DIR / f"{module_key}.vcd"
        if vcd_src.exists():
            shutil.copy(vcd_src, vcd_dst)
            print(f"[INFO] 波形文件: {vcd_dst}")

        return True

    except subprocess.TimeoutExpired:
        print("[ERROR] 仿真超时")
        return False
    except Exception as e:
        print(f"[ERROR] 仿真失败: {e}")
        return False


def parse_log_file(log_path):
    """解析日志文件，提取测试结果"""
    if not log_path.exists():
        return None

    with open(log_path, 'r', encoding='utf-8', errors='ignore') as f:
        content = f.read()

    import re

    results = {
        "passed": [],
        "failed": [],
        "pass_count": 0,
        "fail_count": 0,
        "operations": {},
    }

    # 匹配 PASS 行 - 格式1: [时间] PASS: 测试名 (ALU格式)
    pass_pattern1 = r'\[(\d+)\]\s+PASS:\s+(.+)'
    for match in re.finditer(pass_pattern1, content):
        results["passed"].append({"time": match.group(1), "name": match.group(2).strip()})
        results["pass_count"] += 1

    # 匹配 PASS 行 - 格式2: [PASS] 测试名 (DEC/BPU格式)
    pass_pattern2 = r'\[PASS\]\s+(.+)'
    for match in re.finditer(pass_pattern2, content):
        results["passed"].append({"time": "N/A", "name": match.group(1).strip()})
        results["pass_count"] += 1

    # 匹配 FAIL 行 - 格式1: [时间] FAIL: 测试名 - Expected xxx, Got xxx
    fail_pattern1 = r'\[(\d+)\]\s+FAIL:\s+(.+?)\s+-\s+Expected\s+(.+?),\s+Got\s+(.+)'
    for match in re.finditer(fail_pattern1, content):
        results["failed"].append({
            "time": match.group(1),
            "name": match.group(2).strip(),
            "expected": match.group(3).strip(),
            "actual": match.group(4).strip()
        })
        results["fail_count"] += 1

    # 匹配 FAIL 行 - 格式2: [FAIL] 测试名
    fail_pattern2 = r'\[FAIL\]\s+(.+)'
    for match in re.finditer(fail_pattern2, content):
        results["failed"].append({
            "time": "N/A",
            "name": match.group(1).strip(),
            "expected": "N/A",
            "actual": "N/A"
        })
        results["fail_count"] += 1

    # 匹配操作统计
    op_pattern = r'(\w+(?:/\w+)?)\s*\|\s*(\d+)\s*\|\s*(\d+)'
    for match in re.finditer(op_pattern, content):
        op_name = match.group(1).strip()
        if op_name not in ["Operation", "Category", "-------------", "TOTAL"]:
            results["operations"][op_name] = {
                "pass": int(match.group(2)),
                "fail": int(match.group(3))
            }

    results["total"] = results["pass_count"] + results["fail_count"]
    return results


def generate_word_report(module_key, sim_results):
    """生成 Word 格式验证报告"""
    try:
        from docx import Document
        from docx.shared import Inches, Pt, Cm
        from docx.enum.text import WD_ALIGN_PARAGRAPH
        from docx.oxml.ns import qn
    except ImportError:
        print("[ERROR] python-docx 未安装")
        print("[INFO] 请运行: pip install python-docx")
        return None

    module_info = MODULES.get(module_key, {})
    doc = Document()

    # 辅助函数
    def set_chinese_font(run, font_name='宋体', size=12):
        run.font.size = Pt(size)
        run.font.name = font_name
        run._element.rPr.rFonts.set(qn('w:eastAsia'), font_name)

    def add_title(text):
        title = doc.add_heading(text, level=0)
        title.alignment = WD_ALIGN_PARAGRAPH.CENTER
        for run in title.runs:
            set_chinese_font(run, '黑体', 18)

    def add_heading(text, level=1):
        heading = doc.add_heading(text, level=level)
        for run in heading.runs:
            set_chinese_font(run, '黑体', 14 if level == 1 else 12)

    def add_para(text):
        para = doc.add_paragraph(text)
        for run in para.runs:
            set_chinese_font(run)
        return para

    def add_code_block(text):
        """添加代码块（伪代码展示）"""
        para = doc.add_paragraph()
        run = para.add_run(text)
        run.font.name = 'Courier New'
        run.font.size = Pt(9)
        # 设置段落背景色效果（通过添加边框模拟）
        para.paragraph_format.left_indent = Cm(0.5)
        return para

    def add_table(headers, rows):
        table = doc.add_table(rows=len(rows)+1, cols=len(headers))
        table.style = 'Table Grid'
        for i, h in enumerate(headers):
            table.rows[0].cells[i].text = h
        for i, row in enumerate(rows):
            for j, cell in enumerate(row):
                table.rows[i+1].cells[j].text = str(cell)
        return table

    # ========== 生成报告内容 ==========
    add_title(f"{module_info.get('name', module_key.upper())} 模块验证报告")

    # 一、模块概述
    add_heading("一、模块概述", level=1)
    add_para(f"模块名称: {module_info.get('name', module_key.upper())}")
    add_para(f"源文件: {', '.join(module_info.get('dut_files', []))}")
    add_para(f"功能描述: {module_info.get('description', 'N/A')}")
    add_para(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    add_para("仿真工具: ModelSim SE-64 10.1c")
    add_para("仿真精度: 1ns/1ps")

    # 二、边界情况测试
    add_heading("二、边界情况测试", level=1)
    add_para("边界情况测试用于验证模块在极限输入条件下的行为是否符合预期。")

    boundary_tests = module_info.get("boundary_tests", [])
    if boundary_tests:
        for i, test in enumerate(boundary_tests, 1):
            add_heading(f"2.{i} {test['name']}", level=2)
            add_para(f"【测试目的】{test['desc']}")
            add_para("【伪代码实现】")
            add_code_block(test['pseudocode'])
            add_para(f"【测试数据】{test['test_data']}")
            add_para("")  # 空行分隔
    else:
        add_para("本模块无边界情况测试用例。")

    # 三、异常场景测试
    add_heading("三、异常场景测试", level=1)
    add_para("异常场景测试用于验证模块在非正常输入或特殊情况下的处理能力。")

    exception_tests = module_info.get("exception_tests", [])
    if exception_tests:
        for i, test in enumerate(exception_tests, 1):
            add_heading(f"3.{i} {test['name']}", level=2)
            add_para(f"【测试目的】{test['desc']}")
            add_para("【伪代码实现】")
            add_code_block(test['pseudocode'])
            add_para(f"【测试数据】{test['test_data']}")
            add_para("")  # 空行分隔
    else:
        add_para("本模块无异常场景测试用例。")

    # 四、测试结果摘要
    add_heading("四、测试结果摘要", level=1)
    pass_count = sim_results.get("pass_count", 0)
    fail_count = sim_results.get("fail_count", 0)
    total = sim_results.get("total", pass_count + fail_count)
    pass_rate = (pass_count / total * 100) if total > 0 else 0

    add_table(
        ["指标", "数值"],
        [
            ["总测试用例数", str(total)],
            ["通过用例数", str(pass_count)],
            ["失败用例数", str(fail_count)],
            ["通过率", f"{pass_rate:.1f}%"],
        ]
    )

    # 五、各操作测试结果
    add_heading("五、各操作测试结果", level=1)
    operations = sim_results.get("operations", {})
    if operations:
        rows = []
        for op, data in operations.items():
            total_op = data["pass"] + data["fail"]
            rate = (data["pass"] / total_op * 100) if total_op > 0 else 0
            status = "通过" if data["fail"] == 0 else "失败"
            rows.append([op, str(data["pass"]), str(data["fail"]), f"{rate:.1f}%", status])
        add_table(["操作类型", "通过数", "失败数", "通过率", "状态"], rows)
    else:
        add_para("无操作统计数据")

    # 六、失败用例详情
    if sim_results.get("failed"):
        add_heading("六、失败用例详情", level=1)
        rows = []
        for fail in sim_results["failed"][:10]:
            rows.append([fail["name"], fail.get("expected", "N/A"), fail.get("actual", "N/A")])
        add_table(["测试用例", "期望值", "实际值"], rows)

        add_para("")
        add_para("【分析建议】请检查失败用例的具体情况，确认是设计问题还是测试用例问题。")

    # 七、波形文件
    add_heading("七、波形文件", level=1)
    vcd_file = WAVEFORMS_DIR / f"{module_key}.vcd"
    if vcd_file.exists():
        add_para(f"波形文件: {vcd_file.name}")
        add_para(f"文件大小: {vcd_file.stat().st_size} 字节")
        add_para("")
        add_para("【查看方式】请使用 GTKWave 或 ModelSim 打开波形文件查看详细波形：")
        add_code_block(f"gtkwave {vcd_file.name}")
    else:
        add_para("波形文件未生成")

    # 八、验证结论
    add_heading("八、验证结论", level=1)
    if fail_count == 0:
        add_para("【验证结果】所有测试用例通过，模块功能正常。")
        add_para("")
        add_para("【结论】本模块验证完成，可以进入下一阶段验证。")
    else:
        add_para(f"【验证结果】存在 {fail_count} 个失败用例，需要进一步排查。")
        add_para("")
        add_para("【建议】")
        add_para("1. 检查失败用例的测试条件是否正确")
        add_para("2. 分析波形文件，定位问题发生的时间点")
        add_para("3. 确认是设计问题还是测试用例问题")

    # 九、签收
    add_heading("九、签收", level=1)
    add_para("验证工程师: ________________")
    add_para("日期: ________________")
    add_para("审核: ________________")

    # 保存文档
    output_file = WORD_REPORTS_DIR / f"{module_key.upper()}_验证报告_{datetime.now().strftime('%Y%m%d')}.docx"
    doc.save(output_file)
    print(f"[OK] Word 报告已生成: {output_file}")
    return output_file


def run_module_verification(module_key, report_only=False):
    """运行单个模块的验证流程"""
    if report_only:
        log_file = LOGS_DIR / f"{module_key}_sim.log"
        sim_results = parse_log_file(log_file)
        if sim_results is None:
            print(f"[ERROR] 找不到日志文件: {log_file}")
            return False
    else:
        if not run_simulation(module_key):
            return False
        log_file = LOGS_DIR / f"{module_key}_sim.log"
        sim_results = parse_log_file(log_file)

    generate_word_report(module_key, sim_results)
    return True


def main():
    parser = argparse.ArgumentParser(description='RISC-V CPU 模块验证流程')
    parser.add_argument('--module', '-m', choices=['alu', 'regf', 'dec', 'bpu'],
                        help='指定验证模块')
    parser.add_argument('--report', '-r', action='store_true',
                        help='仅生成报告，不运行仿真')

    args = parser.parse_args()

    print("=" * 60)
    print("    RISC-V CPU 模块验证系统")
    print("=" * 60)
    print(f"    时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("=" * 60)

    setup_dirs()

    if not args.report and not check_modelsim():
        return

    if args.module:
        run_module_verification(args.module, args.report)
    else:
        for key in MODULES.keys():
            run_module_verification(key, args.report)


if __name__ == "__main__":
    main()
