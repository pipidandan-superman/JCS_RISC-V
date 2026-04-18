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

test file fork from https://github.com/riscv/riscv-tests
<rv32ui> instruction source code which copy from riscv(github).
<fence_i.S> is removed because Xplor is a single-thread, "fence" is no matter at all.
<riscv_test.h> and <link.ld> has been modified such that they can run in Limber Xplor.
<Makefile> you must change the GCC tool path before use it
Try this command in your console: 
	make clean
	make all
