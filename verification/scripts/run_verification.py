#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
RISC-V CPU Core Hierarchical Verification Script
"""

import os
import sys
import subprocess
import shutil
import json
from datetime import datetime
from pathlib import Path

# Configuration
SCRIPT_DIR = Path(__file__).parent
VERIF_DIR = SCRIPT_DIR.parent
PROJECT_ROOT = VERIF_DIR.parent
RTL_DIR = PROJECT_ROOT / "rtl"
TB_DIR = VERIF_DIR / "tb"
REPORTS_DIR = VERIF_DIR / "reports"

UNIT_TESTS = {
    "ALU": {
        "tb": TB_DIR / "unit" / "tb_alu.v",
        "deps": [RTL_DIR / "core" / "xpl_ex_alu.v"],
        "desc": "ALU运算单元测试"
    },
    "REGF": {
        "tb": TB_DIR / "unit" / "tb_regf.v",
        "deps": [RTL_DIR / "core" / "xpl_of_regf.v", RTL_DIR / "general" / "limber_gnrl_dfflr.v"],
        "desc": "寄存器堆测试"
    },
    "DEC": {
        "tb": TB_DIR / "unit" / "tb_dec.v",
        "deps": [RTL_DIR / "core" / "xpl_id_dec.v"],
        "desc": "指令译码器测试"
    }
}

def setup():
    REPORTS_DIR.mkdir(parents=True, exist_ok=True)
    (REPORTS_DIR / "logs").mkdir(exist_ok=True)
    (REPORTS_DIR / "waveforms").mkdir(exist_ok=True)
    print("=" * 60)
    print("  RISC-V CPU Core Hierarchical Verification")
    print("=" * 60)

def compile_test(name, config):
    print(f"\n[COMPILE] {name}: {config['desc']}")
    vvp_file = REPORTS_DIR / f"{name.lower()}.vvp"
    cmd = ["iverilog", "-o", str(vvp_file), "-I", str(RTL_DIR / "include"),
           "-D", "SIM_SOURCE", "-D", "IVERILOG", str(config["tb"])]
    for dep in config["deps"]:
        if dep.exists():
            cmd.append(str(dep))
    result = subprocess.run(cmd, capture_output=True, text=True)
    return vvp_file if result.returncode == 0 else None

def run_test(name, vvp_file):
    print(f"[RUN] {name}...")
    result = subprocess.run(["vvp", str(vvp_file)], capture_output=True, text=True, timeout=60)

    # Save log
    log_file = REPORTS_DIR / "logs" / f"{name.lower()}.log"
    with open(log_file, "w") as f:
        f.write(result.stdout)

    # Parse results
    passed = result.stdout.count("[PASS]")
    failed = result.stdout.count("[FAIL]")
    total = passed + failed
    status = "PASS" if failed == 0 and total > 0 else "FAIL" if failed > 0 else "UNKNOWN"

    print(f"    {status}: {passed}/{total} passed")
    return status, passed, failed, total

def run_helloworld():
    print("\n[SYSTEM] Hello World Test")
    test_dir = PROJECT_ROOT / "test"
    bin_file = PROJECT_ROOT / "example" / "helloworld" / "helloworld.bin"
    run_script = test_dir / "run_simulation.py"

    if not bin_file.exists():
        print("    SKIP: helloworld.bin not found")
        return "SKIP"

    result = subprocess.run(
        ["python3", str(run_script), str(bin_file), "testcase.data"],
        capture_output=True, text=True, timeout=300, cwd=str(test_dir)
    )

    status = "PASS" if "TEST_PASS" in result.stdout else "FAIL"
    print(f"    {status}")
    return status

def generate_report(results):
    html_file = REPORTS_DIR / "verification_report.html"

    unit_rows = ""
    for name, data in results["unit"].items():
        css = "status-pass" if data["status"] == "PASS" else "status-fail"
        unit_rows += f"<tr><td>{name}</td><td>{UNIT_TESTS[name]['desc']}</td>"
        unit_rows += f"<td>{data['total']}</td><td>{data['passed']}</td><td>{data['failed']}</td>"
        unit_rows += f"<td><span class='{css}'>{data['status']}</span></td></tr>\n"

    html = f'''<!DOCTYPE html>
<html><head><meta charset="UTF-8"><title>Verification Report</title>
<style>
body {{ font-family: Arial; margin: 40px; background: #f5f5f5; }}
.container {{ max-width: 1000px; margin: 0 auto; background: white; padding: 30px; border-radius: 10px; }}
h1 {{ color: #2c3e50; border-bottom: 3px solid #3498db; padding-bottom: 10px; }}
table {{ width: 100%; border-collapse: collapse; margin: 20px 0; }}
th, td {{ border: 1px solid #ddd; padding: 10px; text-align: left; }}
th {{ background: #3498db; color: white; }}
.status-pass {{ background: #27ae60; color: white; padding: 3px 10px; border-radius: 3px; }}
.status-fail {{ background: #e74c3c; color: white; padding: 3px 10px; border-radius: 3px; }}
.status-skip {{ background: #95a5a6; color: white; padding: 3px 10px; border-radius: 3px; }}
</style></head>
<body><div class="container">
<h1>RISC-V CPU Core 验证报告</h1>
<p><strong>验证时间:</strong> {datetime.now().strftime("%Y-%m-%d %H:%M:%S")}</p>

<h2>模块级验证</h2>
<table><tr><th>模块</th><th>描述</th><th>总数</th><th>通过</th><th>失败</th><th>状态</th></tr>
{unit_rows}</table>

<h2>系统级验证</h2>
<table><tr><th>测试</th><th>状态</th></tr>
<tr><td>Hello World</td><td><span class="status-{'pass' if results['system']['helloworld']=='PASS' else 'fail' if results['system']['helloworld']=='FAIL' else 'skip'}">{results['system']['helloworld']}</span></td></tr>
</table>

<h2>文件位置</h2>
<ul>
<li>日志: reports/logs/</li>
<li>波形: reports/waveforms/</li>
</ul>
</div></body></html>'''

    with open(html_file, "w", encoding="utf-8") as f:
        f.write(html)

    print(f"\n[REPORT] {html_file}")

def main():
    setup()

    results = {"unit": {}, "system": {}}
    pass_count = 0
    fail_count = 0

    print("\n--- 模块级验证 ---")
    for name, config in UNIT_TESTS.items():
        vvp = compile_test(name, config)
        if vvp:
            status, passed, failed, total = run_test(name, vvp)
            results["unit"][name] = {"status": status, "passed": passed, "failed": failed, "total": total}
            if status == "PASS":
                pass_count += 1
            else:
                fail_count += 1
        else:
            results["unit"][name] = {"status": "COMPILE_FAIL", "passed": 0, "failed": 0, "total": 0}
            fail_count += 1

    print("\n--- 系统级验证 ---")
    results["system"]["helloworld"] = run_helloworld()

    generate_report(results)

    print("\n" + "=" * 60)
    print(f"  验证完成: 模块级通过 {pass_count}/{len(UNIT_TESTS)}")
    print("=" * 60)

if __name__ == "__main__":
    main()
