#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
RISC-V CPU Core Module-Level Verification Script (ModelSim Version)
====================================================================

Usage:
    python run_modelsim_verification.py

Requirements:
    - ModelSim (vlog, vsim in PATH)
    - Python 3.x
"""

import os
import sys
import subprocess
import re
from datetime import datetime
from pathlib import Path

# Configuration
SCRIPT_DIR = Path(__file__).parent
VERIF_DIR = SCRIPT_DIR.parent
PROJECT_ROOT = VERIF_DIR.parent
RTL_DIR = PROJECT_ROOT / "rtl"
TB_DIR = VERIF_DIR / "tb" / "modelsim"
REPORTS_DIR = VERIF_DIR / "reports"

# Module definitions
MODULES = {
    "ALU": {
        "tb": "tb_alu_modelsim.v",
        "dut": [
            "core/xpl_ex_alu.v"
        ],
        "desc": "ALU运算单元 - 加减乘除、逻辑运算、移位操作",
        "test_count": 40
    },
    "REGF": {
        "tb": "tb_regf_modelsim.v",
        "dut": [
            "core/xpl_of_regf.v",
            "general/limber_gnrl_dfflr.v"
        ],
        "desc": "寄存器堆 - 32个通用寄存器、双端口读取、旁路支持",
        "test_count": 50
    },
    "DEC": {
        "tb": "tb_dec_modelsim.v",
        "dut": [
            "core/xpl_id_dec.v"
        ],
        "desc": "指令译码器 - RV32I/RV32M指令解码、控制信号生成",
        "test_count": 60
    },
    "BPU": {
        "tb": "tb_bpu_modelsim.v",
        "dut": [
            "core/xpl_if_bpu.v"
        ],
        "desc": "分支预测器 - 静态分支预测、跳转目标计算",
        "test_count": 20
    }
}


class ModelSimVerifier:
    def __init__(self):
        self.results = {
            "start_time": datetime.now().isoformat(),
            "modules": {},
            "summary": {
                "total_tests": 0,
                "passed_tests": 0,
                "failed_tests": 0
            }
        }

    def setup(self):
        """Create necessary directories"""
        print("=" * 70)
        print("    RISC-V CPU Core Module-Level Verification (ModelSim)")
        print("=" * 70)
        print()

        REPORTS_DIR.mkdir(parents=True, exist_ok=True)
        (REPORTS_DIR / "waveforms").mkdir(exist_ok=True)
        (REPORTS_DIR / "logs").mkdir(exist_ok=True)

        print(f"[INFO] Project Root: {PROJECT_ROOT}")
        print(f"[INFO] RTL Directory: {RTL_DIR}")
        print(f"[INFO] TestBench Directory: {TB_DIR}")
        print(f"[INFO] Reports Directory: {REPORTS_DIR}")

    def check_modelsim(self):
        """Check if ModelSim is available"""
        print("\n[CHECK] ModelSim Installation...")

        try:
            result = subprocess.run(
                ["vlog", "-version"],
                capture_output=True,
                text=True,
                timeout=10
            )
            if result.returncode == 0:
                version = result.stdout.split('\n')[0] if result.stdout else "Unknown"
                print(f"[INFO] ModelSim Version: {version}")
                return True
        except FileNotFoundError:
            pass

        print("[ERROR] ModelSim not found in PATH")
        print("[INFO] Please add ModelSim bin directory to PATH")
        print("[INFO] Example: set PATH=%PATH%;C:\\modeltech_64\\win64")
        return False

    def compile_module(self, name, config):
        """Compile a single module test"""
        print(f"\n[COMPILE] {name}: {config['desc']}")

        # Build vlog command
        cmd = [
            "vlog",
            "-work", "work",
            f"-I{RTL_DIR / 'include'}",
            "-D", "SIM_SOURCE"
        ]

        # Add parameter file
        cmd.append(str(RTL_DIR / "include" / "xpl_xparams.v"))

        # Add DUT files
        for dut in config["dut"]:
            dut_path = RTL_DIR / dut
            if dut_path.exists():
                cmd.append(str(dut_path))
            else:
                print(f"[WARN] DUT file not found: {dut_path}")

        # Add testbench
        tb_path = TB_DIR / config["tb"]
        if not tb_path.exists():
            print(f"[ERROR] TestBench not found: {tb_path}")
            return None
        cmd.append(str(tb_path))

        # Execute compilation
        log_file = REPORTS_DIR / "logs" / f"{name.lower()}_compile.log"
        with open(log_file, "w") as f:
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
            f.write("=== STDOUT ===\n")
            f.write(result.stdout)
            f.write("\n=== STDERR ===\n")
            f.write(result.stderr)

        if result.returncode != 0:
            print(f"[FAIL] Compilation failed - see {log_file}")
            return None

        print(f"[OK] Compilation successful")
        return True

    def run_module_test(self, name, config):
        """Run simulation for a compiled module"""
        print(f"[RUN] {name} Simulation...")

        log_file = REPORTS_DIR / "logs" / f"{name.lower()}_sim.log"
        vcd_file = REPORTS_DIR / "waveforms" / f"{name.lower()}.vcd"

        # Build vsim command
        cmd = [
            "vsim",
            "-c",  # Command line mode
            "-do", "run -all; quit",
            f"work.tb_{name.lower()}_modelsim"
        ]

        # Run simulation
        with open(log_file, "w") as f:
            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                timeout=120,
                cwd=str(REPORTS_DIR)
            )
            f.write(result.stdout)

        # Parse results
        passed = result.stdout.count("[PASS]")
        failed = result.stdout.count("[FAIL]")
        total = passed + failed

        # Determine overall status
        if failed == 0 and total > 0:
            status = "PASS"
        elif failed > 0:
            status = "FAIL"
        else:
            status = "UNKNOWN"

        print(f"    Status: {status}")
        print(f"    Passed: {passed}/{total}")

        return {
            "status": status,
            "passed": passed,
            "failed": failed,
            "total": total,
            "log_file": str(log_file)
        }

    def run_all_tests(self):
        """Run all module tests"""
        print("\n" + "=" * 70)
        print("    Module-Level Tests")
        print("=" * 70)

        for name, config in MODULES.items():
            # Check if testbench exists
            tb_path = TB_DIR / config["tb"]
            if not tb_path.exists():
                print(f"\n[SKIP] {name}: TestBench not found")
                self.results["modules"][name] = {
                    "status": "SKIP",
                    "reason": "TestBench not found"
                }
                continue

            # Compile
            if not self.compile_module(name, config):
                self.results["modules"][name] = {
                    "status": "COMPILE_FAIL"
                }
                continue

            # Run
            result = self.run_module_test(name, config)
            self.results["modules"][name] = result

            # Update summary
            self.results["summary"]["total_tests"] += result["total"]
            self.results["summary"]["passed_tests"] += result["passed"]
            self.results["summary"]["failed_tests"] += result["failed"]

    def generate_report(self):
        """Generate HTML verification report"""
        print("\n[REPORT] Generating Verification Report...")

        self.results["end_time"] = datetime.now().isoformat()

        html_file = REPORTS_DIR / "verification_report.html"
        html_content = self._build_html_report()

        with open(html_file, "w", encoding="utf-8") as f:
            f.write(html_content)

        print(f"[OK] Report generated: {html_file}")

        # Also save JSON
        import json
        json_file = REPORTS_DIR / "verification_results.json"
        with open(json_file, "w") as f:
            json.dump(self.results, f, indent=2)

    def _build_html_report(self):
        """Build HTML report content"""
        rows = ""
        for name, data in self.results["modules"].items():
            status_class = {
                "PASS": "status-pass",
                "FAIL": "status-fail",
                "SKIP": "status-skip",
                "COMPILE_FAIL": "status-fail"
            }.get(data["status"], "status-unknown")

            if data["status"] in ["PASS", "FAIL"]:
                rows += f"""
                <tr>
                    <td>{name}</td>
                    <td>{MODULES[name]['desc']}</td>
                    <td>{data['total']}</td>
                    <td>{data['passed']}</td>
                    <td>{data['failed']}</td>
                    <td><span class="{status_class}">{data['status']}</span></td>
                </tr>
                """
            else:
                rows += f"""
                <tr>
                    <td>{name}</td>
                    <td>{MODULES.get(name, {}).get('desc', 'N/A')}</td>
                    <td>-</td>
                    <td>-</td>
                    <td>-</td>
                    <td><span class="{status_class}">{data['status']}</span></td>
                </tr>
                """

        html = f"""<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <title>RISC-V CPU Module Verification Report (ModelSim)</title>
    <style>
        body {{ font-family: 'Segoe UI', Arial, sans-serif; margin: 40px; background: #f5f5f5; }}
        .container {{ max-width: 1200px; margin: 0 auto; background: white; padding: 30px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }}
        h1 {{ color: #2c3e50; border-bottom: 3px solid #3498db; padding-bottom: 10px; }}
        h2 {{ color: #2980b9; margin-top: 30px; }}
        table {{ width: 100%; border-collapse: collapse; margin: 20px 0; }}
        th, td {{ border: 1px solid #ddd; padding: 12px; text-align: left; }}
        th {{ background: #3498db; color: white; }}
        tr:nth-child(even) {{ background-color: #f9f9f9; }}
        .status-pass {{ background: #27ae60; color: white; padding: 5px 15px; border-radius: 3px; }}
        .status-fail {{ background: #e74c3c; color: white; padding: 5px 15px; border-radius: 3px; }}
        .status-skip {{ background: #95a5a6; color: white; padding: 5px 15px; border-radius: 3px; }}
        .status-unknown {{ background: #f39c12; color: white; padding: 5px 15px; border-radius: 3px; }}
        .info-box {{ background: #e8f4f8; border-left: 4px solid #3498db; padding: 15px; margin: 20px 0; }}
        .summary-grid {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 20px; margin: 20px 0; }}
        .summary-card {{ background: #f8f9fa; padding: 20px; border-radius: 8px; text-align: center; }}
        .summary-card h3 {{ margin: 0; color: #7f8c8d; font-size: 14px; }}
        .summary-card .value {{ font-size: 36px; font-weight: bold; color: #2c3e50; }}
    </style>
</head>
<body>
    <div class="container">
        <h1>RISC-V CPU Core 模块级验证报告</h1>
        <h2 style="color: #8e44ad;">ModelSim 仿真环境</h2>

        <div class="info-box">
            <strong>项目:</strong> Limber XPLOR 32F4 Core<br>
            <strong>验证时间:</strong> {datetime.now().strftime("%Y-%m-%d %H:%M:%S")}<br>
            <strong>验证类型:</strong> 模块级功能验证
        </div>

        <h2>验证结果摘要</h2>
        <div class="summary-grid">
            <div class="summary-card">
                <h3>总测试数</h3>
                <div class="value">{self.results['summary']['total_tests']}</div>
            </div>
            <div class="summary-card">
                <h3>通过数</h3>
                <div class="value" style="color: #27ae60;">{self.results['summary']['passed_tests']}</div>
            </div>
            <div class="summary-card">
                <h3>失败数</h3>
                <div class="value" style="color: #e74c3c;">{self.results['summary']['failed_tests']}</div>
            </div>
            <div class="summary-card">
                <h3>通过率</h3>
                <div class="value">{(self.results['summary']['passed_tests'] * 100 // max(1, self.results['summary']['total_tests']))}%</div>
            </div>
        </div>

        <h2>模块验证结果</h2>
        <table>
            <tr>
                <th>模块名称</th>
                <th>描述</th>
                <th>测试数</th>
                <th>通过</th>
                <th>失败</th>
                <th>状态</th>
            </tr>
            {rows}
        </table>

        <h2>验证文件</h2>
        <table>
            <tr><th>文件类型</th><th>路径</th></tr>
            <tr><td>日志文件</td><td>reports/logs/</td></tr>
            <tr><td>波形文件</td><td>reports/waveforms/</td></tr>
            <tr><td>JSON结果</td><td>reports/verification_results.json</td></tr>
        </table>

        <h2>测试覆盖范围</h2>
        <table>
            <tr><th>模块</th><th>测试类型</th><th>边界条件</th></tr>
            <tr><td>ALU</td><td>加减乘除、逻辑运算、移位、比较</td><td>溢出、下溢、边界值</td></tr>
            <tr><td>REGF</td><td>读写、双端口、旁路</td><td>x0只读、边界值、复位</td></tr>
            <tr><td>DEC</td><td>所有RV32I/RV32M指令译码</td><td>非法指令、立即数扩展</td></tr>
            <tr><td>BPU</td><td>分支预测逻辑</td><td>连续分支、预测错误</td></tr>
        </table>

        <hr>
        <p style="text-align: center; color: #7f8c8d;">
            Generated by ModelSim Verification Script
        </p>
    </div>
</body>
</html>
"""
        return html

    def run(self):
        """Main execution flow"""
        self.setup()

        if not self.check_modelsim():
            return False

        self.run_all_tests()
        self.generate_report()

        print("\n" + "=" * 70)
        print("    Verification Complete")
        print("=" * 70)

        if self.results["summary"]["failed_tests"] == 0:
            print("\n[SUCCESS] All tests passed!")
            return True
        else:
            print(f"\n[WARNING] {self.results['summary']['failed_tests']} tests failed")
            return False


def main():
    verifier = ModelSimVerifier()
    success = verifier.run()
    sys.exit(0 if success else 1)


if __name__ == "__main__":
    main()
