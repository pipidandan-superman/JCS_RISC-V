# RISC-V CPU Core 分层验证指南

## 一、验证层次架构

```
┌─────────────────────────────────────────────────────────────┐
│                      验证目标                                │
│  功能正确性 + 流水线行为正确 + 性能符合预期                    │
└─────────────────────────────────────────────────────────────┘
                              │
        ┌─────────────────────┼─────────────────────┐
        ▼                     ▼                     ▼
┌───────────────┐    ┌───────────────┐    ┌───────────────┐
│   模块级验证   │    │   集成级验证   │    │   系统级验证   │
│  (Unit Level) │    │(Integration)  │    │(System Level) │
├───────────────┤    ├───────────────┤    ├───────────────┤
│ • ALU         │    │ • IF+ID       │    │ • riscv-tests │
│ • REGF        │ -> │ • OF+EX+WB    │ -> │ • helloworld  │
│ • DEC         │    │ • PIPE_CTRL   │    │ • benchmarks  │
│ • BPU         │    │ • 完整流水线   │    │               │
└───────────────┘    └───────────────┘    └───────────────┘
```

## 二、目录结构

```
verification/
├── tb/                         # TestBench目录
│   ├── modelsim/               # ModelSim模块级TestBench
│   │   ├── tb_alu_modelsim.v   # ALU测试 (ModelSim版)
│   │   ├── tb_regf_modelsim.v  # 寄存器堆测试 (ModelSim版)
│   │   ├── tb_dec_modelsim.v   # 译码器测试 (ModelSim版)
│   │   ├── tb_bpu_modelsim.v   # BPU测试 (ModelSim版)
│   │   ├── run_alu.do          # ALU运行脚本
│   │   ├── run_regf.do         # REGF运行脚本
│   │   ├── run_dec.do          # DEC运行脚本
│   │   ├── run_bpu.do          # BPU运行脚本
│   │   └── run_all.do          # 批量运行脚本
│   ├── unit/                   # 模块级TestBench (其他工具)
│   ├── integration/            # 集成级TestBench
│   └── system/                 # 系统级TestBench
├── scripts/                    # 验证脚本
│   └── run_modelsim_verification.py  # ModelSim自动化脚本
└── reports/                    # 验证报告
    ├── waveforms/              # 波形文件
    ├── logs/                   # 日志文件
    ├── verification_report.html
    └── verification_results.json
```

## 三、ModelSim 快速验证 (推荐)

### 3.1 环境要求

- ModelSim PE/SE/DE (vlog, vsim 在 PATH 中)
- Python 3.x (可选，用于自动化)

### 3.2 运行方式

#### 方式一：ModelSim GUI 运行单个模块

1. 打开 ModelSim
2. 切换到 `verification/tb/modelsim` 目录
3. 执行对应的 DO 脚本：

```tcl
# ALU 测试
do run_alu.do

# Register File 测试
do run_regf.do

# Decoder 测试
do run_dec.do

# BPU 测试
do run_bpu.do
```

#### 方式二：命令行批量运行

在 ModelSim 命令行中执行：

```tcl
do run_all.do
```

#### 方式三：Python 自动化脚本

```bash
cd verification/scripts
python run_modelsim_verification.py
```

### 3.3 验证模块覆盖

| 模块 | 文件 | 测试类型 | 边界条件 |
|------|------|----------|----------|
| ALU | `tb_alu_modelsim.v` | ADD/SUB/XOR/OR/AND/SLL/SRL/SRA/SLT/SLTU | 溢出、下溢、边界值 |
| REGF | `tb_regf_modelsim.v` | x0只读、双端口、旁路 | 全0、全1、复位 |
| DEC | `tb_dec_modelsim.v` | R/I/S/B/U/J/CSR类型指令 | 立即数扩展 |
| BPU | `tb_bpu_modelsim.v` | 静态分支预测、跳转目标 | 连续分支、Stall/Flush |

## 四、模块级测试详情

### 4.1 ALU测试 (tb_alu_modelsim.v)

| 操作类型 | 测试用例 | 边界条件 |
|---------|---------|---------|
| ADD | 正常加法、溢出 | 0xFFFFFFFF+1, 0x7FFFFFFF+1 |
| SUB | 正常减法、下溢 | 1-2, 相同值相减 |
| XOR | 模式测试、NOT操作 | 全0、全1 |
| OR | 掩码操作 | 互补模式 |
| AND | 位提取 | 全1掩码 |
| SLL | 左移操作 | 1<<4, 1<<31 |
| SRL | 逻辑右移 | 符号扩展验证 |
| SRA | 算术右移 | 负数右移 |
| SLT/SLTU | 有符号/无符号比较 | -1<1, 0xFFFFFFFF<1 |

### 4.2 寄存器堆测试 (tb_regf_modelsim.v)

| 测试项 | 测试内容 |
|-------|---------|
| x0只读 | 写入DEADBEEF后仍为0 |
| 基本读写 | 写入后读取验证所有32个寄存器 |
| 双端口 | 同时读取两个不同/相同寄存器 |
| 旁路 | 写后立即读同一寄存器 |
| 边界值 | 0x00000000, 0xFFFFFFFF, 0x55555555, 0xAAAAAAAA |
| 复位 | 复位后寄存器状态验证 |

### 4.3 译码器测试 (tb_dec_modelsim.v)

| 指令类型 | 测试内容 |
|---------|---------|
| R-Type | ADD/SUB/SLL/SRL/SRA/SLT/SLTU/XOR/OR/AND |
| I-Type | ADDI/SLTI/SLTIU/XORI/ORI/ANDI/SLLI/SRLI/SRAI |
| Load | LB/LH/LW/LBU/LHU (符号/零扩展) |
| Store | SB/SH/SW (偏移量计算) |
| Branch | BEQ/BNE/BLT/BGE/BLTU/BGEU |
| Jump | JAL/JALR |
| U-Type | LUI/AUIPC (立即数扩展) |
| CSR | CSRRW/CSRRS/CSRRC |

### 4.4 BPU测试 (tb_bpu_modelsim.v)

| 测试项 | 测试内容 |
|-------|---------|
| JAL预测 | 始终预测跳转，目标=PC+offset |
| Branch向后 | 负偏移 → 预测跳转 |
| Branch向前 | 正偏移 → 预测不跳转 |
| JALR预测 | 不预测跳转（需寄存器值） |
| 连续分支 | too_many_bjp状态机测试 |
| 目标计算 | PC+offset精度验证 |

## 五、系统级测试

### 5.1 Hello World测试

```bash
# 编译测试程序
cd example/helloworld
make

# 运行仿真
cd ../../test
python run_simulation.py ../example/helloworld/helloworld.bin testcase.data
```

**验证标准:**
- 控制台输出 `TEST_PASS`
- x26 = 0x00000001 (测试结束)
- x27 = 0x00000001 (测试通过)

### 5.2 RISC-V ISA测试

```bash
cd test/golden
python run_golden.py
```

## 六、流水线专项验证

### 6.1 数据冒险 (RAW)

```
测试场景:
  ADD x1, x2, x3    # 写入x1
  ADD x4, x1, x5    # 读取x1 (冒险!)

验证信号:
  - o_of_stall_req = 1
  - pipe_of_stall = 1
```

### 6.2 控制冒险 (分支跳转)

```
测试场景:
  BEQ x1, x2, target  # 条件分支
  ADD x3, x4, x5      # 可能被冲刷

验证信号:
  - wb_bjp_req = 1
  - pipe_flush = 1
  - pipe_flush_target = 目标地址
```

### 6.3 Load-Use冒险

```
测试场景:
  LW x1, 0(x2)    # 加载到x1
  ADD x3, x1, x4  # 使用x1 (冒险!)

验证: 流水线暂停直至Load完成
```

## 七、波形查看

### 7.1 波形文件位置

运行测试后，波形文件保存在 `reports/waveforms/` 目录：

- `tb_alu.vcd`
- `tb_regf.vcd`
- `tb_dec.vcd`
- `tb_bpu.vcd`

### 7.2 关键信号列表

```
# IF阶段
dut.inst_xpl32f4_core.o_fetch_addr
dut.inst_xpl32f4_core.inst_xpl_if.o_if_instr_pc
dut.inst_xpl32f4_core.inst_xpl_if.o_if_instr

# OF阶段 - 关键寄存器
dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[26]
dut.inst_xpl32f4_core.inst_xpl_of.inst_xpl_of_regf.gpr_r[27]

# 流水线控制
dut.inst_xpl32f4_core.pipe_flush
dut.inst_xpl32f4_core.pipe_of_stall

# WB写回
dut.inst_xpl32f4_core.wb_wrbk_req
dut.inst_xpl32f4_core.wb_wrbk_data
```

## 八、验证报告

### 8.1 报告文件

- **HTML 报告**: `reports/verification_report.html`
- **JSON 结果**: `reports/verification_results.json`

### 8.2 报告内容

1. 验证环境信息
2. 模块级测试结果
3. 通过/失败统计
4. 日志文件路径
5. 波形文件路径
6. 测试覆盖范围说明

## 九、常见问题

### Q1: ModelSim 找不到

确保 ModelSim bin 目录在 PATH 中：

```bash
# Windows
set PATH=%PATH%;C:\modeltech_64\win64

# Linux
export PATH=$PATH:/opt/modeltech/bin
```

### Q2: 编译失败

检查 RTL 文件路径是否正确，确保参数文件 `xpl_xparams.v` 存在。

### Q3: 测试超时

调整 Python 脚本中的 timeout 参数，或检查 TestBench 是否正确结束。

### Q4: 波形文件未生成

确保 TestBench 中包含：

```verilog
initial begin
    $dumpfile("xxx.vcd");
    $dumpvars(0, tb_xxx);
end
```

## 十、验证签收清单

- [ ] ALU 模块测试通过
- [ ] 寄存器堆测试通过
- [ ] 译码器测试通过
- [ ] BPU 测试通过
- [ ] Hello World 程序运行通过
- [ ] 波形截图已保存
- [ ] 验证报告已生成

## 十一、版本历史

- v1.1 - 添加 ModelSim 模块级验证 (ALU/REGF/DEC/BPU)
- v1.0 - 初始版本，基础验证框架
