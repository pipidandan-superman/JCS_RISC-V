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

<golden> RISC-V provide some test case to validate your ISA. Remember to compile it firstly.

<run_golden.py> Run all test case in 'golden/generated/'.
example: 
	python run_golden.py

<run_simulation.py> Run simulation with given testcase and dump the .vcd waveform file
example:
	python run_simulation.py ../example/helloworld/helloworld.bin testcase.data
	gtkwave xpl32f4_minsys_tb.vcd

<run_compile.py> This script use 'iverilog' to compile your rtl code. List your modules in it.

<bin2data.py> change form from .bin to .data
example:
	python bin2data.py ../example/helloworld/helloworld.bin helloworld.data



