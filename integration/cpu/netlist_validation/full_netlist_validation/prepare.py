#!/usr/bin/env python3
from pathlib import Path
import re, shutil, sys

root = Path(sys.argv[1]).resolve()
out = Path(__file__).resolve().parent
src = root / 'integration/cpu/riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv'
imem = root / 'integration/cpu/riscv/riscv.srcs/sources_1/new/instruction_memory.sv'
oldtb = root / 'integration/cpu/tb_cpu_bambu.sv'
assert src.exists() and imem.exists() and oldtb.exists()

# Copy the CPU into our test directory and add read-only monitor ports.
s = src.read_text()
old = '''module riscv_cpu (
    input logic clk,
    input logic reset
);'''
new = '''module riscv_cpu (
    input logic clk,
    input logic reset,
    output logic [31:0] obs_wb_data,
    output logic [4:0]  obs_wb_rd,
    output logic        obs_wb_en,
    output logic        obs_spad_we,
    output logic        obs_dmem_we,
    output logic [31:0] obs_store_addr,
    output logic [31:0] obs_store_data,
    output logic        obs_accel_start,
    output logic        obs_accel_commit,
    output logic        obs_hold,
    output logic [1:0]  obs_bambu_oe,
    output logic [1:0]  obs_bambu_we,
    output logic [31:0] obs_pc
);'''
assert s.count(old)==1, 'CPU module header changed'
s=s.replace(old,new)
assert s.count('endmodule')==1
s=s.replace('endmodule', '''    // Read-only observation ports for post-synthesis comparison.
    assign obs_wb_data     = accel_commit_valid ? accel_commit_data : write_data;
    assign obs_wb_rd       = accel_commit_valid ? accel_commit_rd : mem_wb_rd;
    assign obs_wb_en       = regfile_write_enable;
    assign obs_spad_we     = scratchpad_cpu_write_enable;
    assign obs_dmem_we     = normal_data_mem_write_enable;
    assign obs_store_addr  = ex_mem_alu_result;
    assign obs_store_data  = store_write_data;
    assign obs_accel_start = accel_start;
    assign obs_accel_commit= accel_commit_valid;
    assign obs_hold        = accel_cpu_hold;
    assign obs_bambu_oe    = bambu_mem_oe;
    assign obs_bambu_we    = bambu_mem_we;
    assign obs_pc          = pc_value;
endmodule''')
(out/'riscv_cpu_observed.sv').write_text(s)

# Replace instruction-memory test program with the exact program image
# produced by the original integration testbench.
s=imem.read_text()
a=s.index('initial begin')
b=s.index('      assign instruction',a)
s=s[:a] + 'initial $readmemh("program.hex", memory);\n' + s[b:]
(out/'instruction_memory_program.sv').write_text(s)

# An instrumentation-only copy of the original RTL testbench generates
# program.hex, without modifying its program or assertions.
s=oldtb.read_text()
anchor = '$display("Program loaded: %0d instructions", pc_index);'
assert s.count(anchor)==1
s=s.replace(anchor,anchor+'\n        $writememh("program.hex", dut.imem_inst.memory);')
s=re.sub(r'^\s*\$dumpfile\([^;]+;\s*$', '', s, flags=re.M)
s=re.sub(r'^\s*\$dumpvars\([^;]+;\s*$', '', s, flags=re.M)
(out/'tb_dump_program.sv').write_text(s)

sources=sorted((root/'integration/cpu/riscv/riscv.srcs/sources_1/new').glob('*.sv'))
sources=[str(p) for p in sources if p.name not in ('instruction_memory.sv','riscv_cpu_synth_top.sv')]
sources += [str(root/'integration/cpu/accel_blocking_controller.sv'),
            str(root/'integration/scratchpad/scratchpad.sv'),
            str(root/'hls_out/dot_product.v')]
(out/'sources.txt').write_text('\n'.join(sources)+'\n')
print('Prepared comparison sources:',len(sources),'supporting files')
