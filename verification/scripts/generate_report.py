#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
RISC-V CPU 模块验证报告生成器
==============================
为每个模块生成独立的 Word 格式验证报告

依赖:
    pip install python-docx

使用:
    python generate_report.py --module alu
    python generate_report.py --all
"""

import os
import re
import json
import argparse
from datetime import datetime
from pathlib import Path

# 尝试导入 python-docx
try:
    from docx import Document
    from docx.shared import Inches, Pt, Cm, RGBColor
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.enum.table import WD_TABLE_ALIGNMENT
    from docx.oxml.ns import qn
    HAS_DOCX = True
except ImportError:
    HAS_DOCX = False
    print("[WARN] python-docx not installed. Run: pip install python-docx")

# 目录配置
SCRIPT_DIR = Path(__file__).parent
VERIF_DIR = SCRIPT_DIR.parent
TB_DIR = VERIF_DIR / "tb" / "modelsim"
REPORTS_DIR = VERIF_DIR / "reports"
LOGS_DIR = REPORTS_DIR / "logs"
WAVEFORMS_DIR = REPORTS_DIR / "waveforms"
WORD_REPORTS_DIR = REPORTS_DIR / "word_reports"

# 模块定义 - 包含测试用例分类信息
MODULES = {
    "alu": {
        "name": "ALU (算术逻辑单元)",
        "module_file": "xpl_ex_alu.v",
        "testbench": "tb_alu_modelsim.v",
        "description": "执行算术运算、逻辑运算、移位操作和比较操作",
        "test_categories": {
            "boundary": [
                {"name": "ADD溢出测试", "desc": "0xFFFFFFFF + 1，验证溢出回绕行为"},
                {"name": "ADD边界值", "desc": "0x7FFFFFFF + 1，验证最大正数加1"},
                {"name": "SUB下溢测试", "desc": "1 - 2，验证下溢行为"},
                {"name": "SLL最大移位", "desc": "1 << 31，验证最大左移"},
                {"name": "SRL最大移位", "desc": "0xFFFFFFFF >> 31，验证最大右移"},
                {"name": "SRA符号扩展", "desc": "负数右移验证符号扩展"},
                {"name": "SLT符号比较", "desc": "-1 < 1 有符号比较"},
                {"name": "SLTU无符号比较", "desc": "0xFFFFFFFF vs 1 无符号比较"},
            ],
            "exception": [
                {"name": "零值操作", "desc": "ADD/SUB/XOR/OR/AND 与零的操作"},
                {"name": "全1操作", "desc": "与 0xFFFFFFFF 的逻辑操作"},
                {"name": "相同值操作", "desc": "XOR/SUB 相同值的边界行为"},
            ],
            "normal": [
                {"name": "ADD常规加法", "desc": "正常加法运算"},
                {"name": "SUB常规减法", "desc": "正常减法运算"},
                {"name": "XOR异或操作", "desc": "模式测试和NOT操作"},
                {"name": "OR或操作", "desc": "掩码操作"},
                {"name": "AND与操作", "desc": "位提取操作"},
                {"name": "SLL左移", "desc": "正常左移操作"},
                {"name": "SRL逻辑右移", "desc": "正常逻辑右移"},
                {"name": "SRA算术右移", "desc": "带符号右移"},
                {"name": "SLT/SLTU比较", "desc": "有符号/无符号比较"},
            ]
        },
        "operations": ["ADD", "SUB", "XOR", "OR", "AND", "SLL", "SRL", "SRA", "SLT/SLTU"],
    },
    "regf": {
        "name": "REGF (寄存器堆)",
        "module_file": "xpl_of_regf.v",
        "testbench": "tb_regf_modelsim.v",
        "description": "32个通用寄存器，支持双端口读取和旁路",
        "test_categories": {
            "boundary": [
                {"name": "x0只读测试", "desc": "验证x0寄存器始终为0"},
                {"name": "全0写入", "desc": "写入0x00000000"},
                {"name": "全1写入", "desc": "写入0xFFFFFFFF"},
                {"name": "边界值写入", "desc": "写入0x55555555, 0xAAAAAAAA"},
            ],
            "exception": [
                {"name": "复位后状态", "desc": "验证复位后寄存器状态"},
                {"name": "写后立即读", "desc": "旁路测试，写后立即读取同一寄存器"},
            ],
            "normal": [
                {"name": "基本读写", "desc": "对所有32个寄存器进行读写测试"},
                {"name": "双端口读取", "desc": "同时读取两个不同/相同寄存器"},
            ]
        },
        "operations": ["x0只读", "基本读写", "双端口", "旁路", "边界值", "复位"],
    },
    "dec": {
        "name": "DEC (指令译码器)",
        "module_file": "xpl_id_dec.v",
        "testbench": "tb_dec_modelsim.v",
        "description": "RV32I/RV32M指令译码，生成控制信号",
        "test_categories": {
            "boundary": [
                {"name": "立即数扩展", "desc": "验证各类立即数的符号扩展"},
                {"name": "跳转偏移量", "desc": "最大/最小跳转偏移量"},
            ],
            "exception": [
                {"name": "非法指令", "desc": "未定义操作码的处理"},
            ],
            "normal": [
                {"name": "R-Type指令", "desc": "ADD/SUB/SLL/SRL/SRA/SLT/SLTU/XOR/OR/AND"},
                {"name": "I-Type指令", "desc": "ADDI/SLTI/XORI/ORI/ANDI/SLLI/SRLI/SRAI"},
                {"name": "Load指令", "desc": "LB/LH/LW/LBU/LHU"},
                {"name": "Store指令", "desc": "SB/SH/SW"},
                {"name": "Branch指令", "desc": "BEQ/BNE/BLT/BGE/BLTU/BGEU"},
                {"name": "Jump指令", "desc": "JAL/JALR"},
                {"name": "U-Type指令", "desc": "LUI/AUIPC"},
            ]
        },
        "operations": ["R-Type", "I-Type", "Load", "Store", "Branch", "Jump", "U-Type", "CSR"],
    },
    "bpu": {
        "name": "BPU (分支预测单元)",
        "module_file": "xpl_if_bpu.v",
        "testbench": "tb_bpu_modelsim.v",
        "description": "静态分支预测，计算跳转目标",
        "test_categories": {
            "boundary": [
                {"name": "最大偏移量", "desc": "最大正向/负向跳转偏移"},
                {"name": "连续分支", "desc": "too_many_bjp状态机测试"},
            ],
            "exception": [
                {"name": "JALR预测", "desc": "间接跳转不预测（需寄存器值）"},
            ],
            "normal": [
                {"name": "JAL预测", "desc": "始终预测跳转，目标=PC+offset"},
                {"name": "向后分支", "desc": "负偏移 → 预测跳转"},
                {"name": "向前分支", "desc": "正偏移 → 预测不跳转"},
            ]
        },
        "operations": ["JAL", "Branch向后", "Branch向前", "JALR", "连续分支"],
    },
}


class SimulationLogParser:
    """解析 ModelSim 仿真日志"""

    def __init__(self, log_content):
        self.content = log_content
        self.results = {
            "passed": [],
            "failed": [],
            "total": 0,
            "pass_count": 0,
            "fail_count": 0,
            "operations": {},
        }

    def parse(self):
        """解析日志内容"""
        # 匹配 PASS 行
        pass_pattern = r'\[(\d+)\]\s+PASS:\s+(.+)'
        for match in re.finditer(pass_pattern, self.content):
            time = match.group(1)
            test_name = match.group(2).strip()
            self.results["passed"].append({"time": time, "name": test_name})
            self.results["pass_count"] += 1

        # 匹配 FAIL 行
        fail_pattern = r'\[(\d+)\]\s+FAIL:\s+(.+?)\s+-\s+Expected\s+(.+?),\s+Got\s+(.+)'
        for match in re.finditer(fail_pattern, self.content):
            time = match.group(1)
            test_name = match.group(2).strip()
            expected = match.group(3).strip()
            actual = match.group(4).strip()
            self.results["failed"].append({
                "time": time,
                "name": test_name,
                "expected": expected,
                "actual": actual
            })
            self.results["fail_count"] += 1

        # 匹配操作统计
        op_pattern = r'(\w+(?:/\w+)?)\s*\|\s*(\d+)\s*\|\s*(\d+)'
        for match in re.finditer(op_pattern, self.content):
            op_name = match.group(1).strip()
            pass_cnt = int(match.group(2))
            fail_cnt = int(match.group(3))
            if op_name not in ["Operation", "Operation    ", "-------------", "TOTAL"]:
                self.results["operations"][op_name] = {
                    "pass": pass_cnt,
                    "fail": fail_cnt
                }

        # 匹配总数
        total_pattern = r'TOTAL\s*\|\s*(\d+)\s*\|\s*(\d+)'
        match = re.search(total_pattern, self.content)
        if match:
            self.results["total"] = int(match.group(1)) + int(match.group(2))

        self.results["total"] = self.results["pass_count"] + self.results["fail_count"]

        return self.results


class WordReportGenerator:
    """生成 Word 格式验证报告"""

    def __init__(self, module_key):
        self.module_key = module_key
        self.module_info = MODULES.get(module_key, {})
        self.doc = Document()

    def set_chinese_font(self, run, font_name='宋体', size=12):
        """设置中文字体"""
        run.font.size = Pt(size)
        run.font.name = font_name
        run._element.rPr.rFonts.set(qn('w:eastAsia'), font_name)

    def add_title(self, text):
        """添加标题"""
        title = self.doc.add_heading(text, level=0)
        title.alignment = WD_ALIGN_PARAGRAPH.CENTER
        for run in title.runs:
            self.set_chinese_font(run, '黑体', 18)

    def add_heading(self, text, level=1):
        """添加章节标题"""
        heading = self.doc.add_heading(text, level=level)
        for run in heading.runs:
            self.set_chinese_font(run, '黑体', 14 if level == 1 else 12)

    def add_paragraph(self, text):
        """添加段落"""
        para = self.doc.add_paragraph(text)
        for run in para.runs:
            self.set_chinese_font(run)
        return para

    def add_table(self, headers, rows):
        """添加表格"""
        table = self.doc.add_table(rows=len(rows)+1, cols=len(headers))
        table.style = 'Table Grid'

        # 表头
        for i, header in enumerate(headers):
            cell = table.rows[0].cells[i]
            cell.text = header
            for para in cell.paragraphs:
                for run in para.runs:
                    run.bold = True
                    self.set_chinese_font(run, '黑体', 10)

        # 数据行
        for i, row in enumerate(rows):
            for j, cell_text in enumerate(row):
                cell = table.rows[i+1].cells[j]
                cell.text = str(cell_text)
                for para in cell.paragraphs:
                    for run in para.runs:
                        self.set_chinese_font(run, '宋体', 10)

        return table

    def generate(self, sim_results):
        """生成完整报告"""
        # 标题页
        self.add_title(f"{self.module_info.get('name', self.module_key.upper())} 模块验证报告")

        # 基本信息
        self.add_heading("一、模块概述", level=1)
        self.add_paragraph(f"模块名称: {self.module_info.get('name', 'N/A')}")
        self.add_paragraph(f"源文件: {self.module_info.get('module_file', 'N/A')}")
        self.add_paragraph(f"测试平台: {self.module_info.get('testbench', 'N/A')}")
        self.add_paragraph(f"功能描述: {self.module_info.get('description', 'N/A')}")
        self.add_paragraph(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")

        # 验证环境
        self.add_heading("二、验证环境", level=1)
        self.add_paragraph("仿真工具: ModelSim SE-64 10.1c")
        self.add_paragraph("仿真精度: 1ns/1ps")

        # 测试用例分类
        self.add_heading("三、测试用例设计", level=1)

        categories = self.module_info.get("test_categories", {})

        # 边界情况测试
        self.add_heading("3.1 边界情况测试", level=2)
        boundary_tests = categories.get("boundary", [])
        if boundary_tests:
            self.add_table(
                ["序号", "测试名称", "测试目的"],
                [[i+1, t["name"], t["desc"]] for i, t in enumerate(boundary_tests)]
            )
        else:
            self.add_paragraph("无边界情况测试")

        # 异常场景测试
        self.add_heading("3.2 异常场景测试", level=2)
        exception_tests = categories.get("exception", [])
        if exception_tests:
            self.add_table(
                ["序号", "测试名称", "测试目的"],
                [[i+1, t["name"], t["desc"]] for i, t in enumerate(exception_tests)]
            )
        else:
            self.add_paragraph("无异常场景测试")

        # 正常功能测试
        self.add_heading("3.3 正常功能测试", level=2)
        normal_tests = categories.get("normal", [])
        if normal_tests:
            self.add_table(
                ["序号", "测试名称", "测试目的"],
                [[i+1, t["name"], t["desc"]] for i, t in enumerate(normal_tests)]
            )
        else:
            self.add_paragraph("无正常功能测试")

        # 仿真结果
        self.add_heading("四、仿真结果", level=1)

        # 结果摘要
        self.add_heading("4.1 测试结果摘要", level=2)
        pass_count = sim_results.get("pass_count", 0)
        fail_count = sim_results.get("fail_count", 0)
        total = sim_results.get("total", pass_count + fail_count)
        pass_rate = (pass_count / total * 100) if total > 0 else 0

        self.add_table(
            ["指标", "数值"],
            [
                ["总测试用例数", str(total)],
                ["通过用例数", str(pass_count)],
                ["失败用例数", str(fail_count)],
                ["通过率", f"{pass_rate:.1f}%"],
            ]
        )

        # 各操作结果
        self.add_heading("4.2 各操作测试结果", level=2)
        operations = sim_results.get("operations", {})
        if operations:
            rows = []
            for op, data in operations.items():
                total_op = data["pass"] + data["fail"]
                rate = (data["pass"] / total_op * 100) if total_op > 0 else 0
                status = "通过" if data["fail"] == 0 else "失败"
                rows.append([op, str(data["pass"]), str(data["fail"]), f"{rate:.1f}%", status])
            self.add_table(["操作类型", "通过数", "失败数", "通过率", "状态"], rows)

        # 失败详情
        if sim_results.get("failed"):
            self.add_heading("4.3 失败用例详情", level=2)
            rows = []
            for fail in sim_results["failed"][:10]:  # 最多显示10个
                rows.append([fail["name"], fail["expected"], fail["actual"]])
            self.add_table(["测试用例", "期望值", "实际值"], rows)

        # 波形截图
        self.add_heading("五、波形截图", level=1)
        vcd_file = WAVEFORMS_DIR / f"{self.module_key}.vcd"
        png_file = WAVEFORMS_DIR / f"{self.module_key}.png"

        if png_file.exists():
            self.add_paragraph(f"波形文件: {png_file.name}")
            try:
                self.doc.add_picture(str(png_file), width=Inches(6))
            except:
                self.add_paragraph("[波形截图插入失败]")
        elif vcd_file.exists():
            self.add_paragraph(f"波形文件已生成: {vcd_file.name}")
            self.add_paragraph("请使用 GTKWave 或 ModelSim 打开波形文件查看详细波形")
        else:
            self.add_paragraph("波形文件未生成")

        # 结论
        self.add_heading("六、验证结论", level=1)
        if fail_count == 0:
            self.add_paragraph("验证结果: 所有测试用例通过，模块功能正常。")
        else:
            self.add_paragraph(f"验证结果: 存在 {fail_count} 个失败用例，需要进一步排查。")

        # 签名区
        self.add_heading("七、签收", level=1)
        self.add_paragraph("验证工程师: ________________")
        self.add_paragraph("日期: ________________")
        self.add_paragraph("审核: ________________")

    def save(self, output_path):
        """保存文档"""
        self.doc.save(output_path)


def parse_log_file(log_path):
    """解析日志文件"""
    if not log_path.exists():
        return None

    with open(log_path, 'r', encoding='utf-8', errors='ignore') as f:
        content = f.read()

    parser = SimulationLogParser(content)
    return parser.parse()


def generate_module_report(module_key):
    """为单个模块生成报告"""
    print(f"\n[INFO] 生成 {module_key.upper()} 模块报告...")

    # 确保输出目录存在
    WORD_REPORTS_DIR.mkdir(parents=True, exist_ok=True)
    LOGS_DIR.mkdir(parents=True, exist_ok=True)
    WAVEFORMS_DIR.mkdir(parents=True, exist_ok=True)

    # 查找日志文件
    log_file = LOGS_DIR / f"{module_key}_sim.log"
    if not log_file.exists():
        log_file = LOGS_DIR / f"{module_key}.log"

    if not log_file.exists():
        print(f"[WARN] 日志文件不存在: {log_file}")
        sim_results = {"pass_count": 0, "fail_count": 0, "operations": {}}
    else:
        sim_results = parse_log_file(log_file)
        if sim_results is None:
            sim_results = {"pass_count": 0, "fail_count": 0, "operations": {}}

    # 生成 Word 报告
    if not HAS_DOCX:
        print("[ERROR] python-docx 未安装，无法生成 Word 报告")
        print("[INFO] 请运行: pip install python-docx")
        return None

    generator = WordReportGenerator(module_key)
    generator.generate(sim_results)

    output_file = WORD_REPORTS_DIR / f"{module_key.upper()}_验证报告_{datetime.now().strftime('%Y%m%d')}.docx"
    generator.save(output_file)

    print(f"[OK] 报告已生成: {output_file}")
    return output_file


def main():
    parser = argparse.ArgumentParser(description='RISC-V CPU 模块验证报告生成器')
    parser.add_argument('--module', '-m', choices=['alu', 'regf', 'dec', 'bpu'],
                        help='指定要生成报告的模块')
    parser.add_argument('--all', '-a', action='store_true',
                        help='生成所有模块的报告')

    args = parser.parse_args()

    if args.all:
        for module_key in MODULES.keys():
            generate_module_report(module_key)
    elif args.module:
        generate_module_report(args.module)
    else:
        parser.print_help()


if __name__ == "__main__":
    main()
