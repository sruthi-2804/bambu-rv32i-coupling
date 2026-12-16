// 
// Politecnico di Milano
// Code created using PandA - Version: PandA 2024.10 - Revision c2ba6936ca2ed63137095fea0b630a1c66e20e63-main - Date 2026-12-16T21:05:05
// Bambu executed with: /tmp/.mount_bambuI1VJB9/usr/bin/bambu -I/home/sruthia/bambu_rv32i/src --top-fname=dot_product --channels-type=MEM_ACC_11 -O3 --clock-period=5 --speculative-sdc-scheduling --generate-tb=/home/sruthia/bambu_rv32i/src/main_n.c --tb-param-size=a:32,b:32 --simulate --simulator=VERILATOR --no-clean /home/sruthia/bambu_rv32i/src/dot_product_n.c 
// 
// Send any bug to: panda-info@polimi.it
// ************************************************************************
// The following text holds for all the components tagged with PANDA_LGPLv3.
// They are all part of the BAMBU/PANDA IP LIBRARY.
// This library is free software; you can redistribute it and/or
// modify it under the terms of the GNU Lesser General Public
// License as published by the Free Software Foundation; either
// version 3 of the License, or (at your option) any later version.
// 
// This library is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
// Lesser General Public License for more details.
// 
// You should have received a copy of the GNU Lesser General Public
// License along with the PandA framework; see the files COPYING.LIB
// If not, see <http://www.gnu.org/licenses/>.
// ************************************************************************


`ifdef __ICARUS__
  `define _SIM_HAVE_CLOG2
`endif
`ifdef VERILATOR
  `define _SIM_HAVE_CLOG2
`endif
`ifdef MODEL_TECH
  `define _SIM_HAVE_CLOG2
`endif
`ifdef VCS
  `define _SIM_HAVE_CLOG2
`endif
`ifdef NCVERILOG
  `define _SIM_HAVE_CLOG2
`endif
`ifdef XILINX_SIMULATOR
  `define _SIM_HAVE_CLOG2
`endif
`ifdef XILINX_ISIM
  `define _SIM_HAVE_CLOG2
`endif

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>, Christian Pilato <christian.pilato@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module constant_value(out1);
  parameter BITSIZE_out1=1,
    value=1'b0;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = value;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module register_SE(clock,
  reset,
  in1,
  wenable,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_out1=1;
  // IN
  input clock;
  input reset;
  input [BITSIZE_in1-1:0] in1;
  input wenable;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  
  reg [BITSIZE_out1-1:0] reg_out1 =0;
  assign out1 = reg_out1;
  always @(posedge clock)
    if (wenable)
      reg_out1 <= in1;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module register_STD(clock,
  reset,
  in1,
  wenable,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_out1=1;
  // IN
  input clock;
  input reset;
  input [BITSIZE_in1-1:0] in1;
  input wenable;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  reg [BITSIZE_out1-1:0] reg_out1 =0;
  assign out1 = reg_out1;
  always @(posedge clock)
    reg_out1 <= in1;

endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2020-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_extract_bit_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output out1;
  assign out1 = (in1 >> in2)&1;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2016-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module lut_expr_FU(in1,
  in2,
  in3,
  in4,
  in5,
  in6,
  in7,
  in8,
  in9,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input in2;
  input in3;
  input in4;
  input in5;
  input in6;
  input in7;
  input in8;
  input in9;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  reg[7:0] cleaned_in0;
  wire [7:0] in0;
  wire[BITSIZE_in1-1:0] shifted_s;
  assign in0 = {in9, in8, in7, in6, in5, in4, in3, in2};
  generate
    genvar i0;
    for (i0=0; i0<8; i0=i0+1)
    begin : L0
          always @(*)
          begin
             if (in0[i0] == 1'b1)
                cleaned_in0[i0] = 1'b1;
             else
                cleaned_in0[i0] = 1'b0;
          end
    end
  endgenerate
  assign shifted_s = in1 >> cleaned_in0;
  assign out1[0] = shifted_s[0];
  generate
     if(BITSIZE_out1 > 1)
       assign out1[BITSIZE_out1-1:1] = 0;
  endgenerate

endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module UUdata_converter_FU(in1,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  generate
  if (BITSIZE_out1 <= BITSIZE_in1)
  begin
    assign out1 = in1[BITSIZE_out1-1:0];
  end
  else
  begin
    assign out1 = {{(BITSIZE_out1-BITSIZE_in1){1'b0}},in1};
  end
  endgenerate
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module multi_read_cond_FU(in1,
  out1);
  parameter BITSIZE_in1=1, PORTSIZE_in1=2,
    BITSIZE_out1=1;
  // IN
  input [(PORTSIZE_in1*BITSIZE_in1)+(-1):0] in1;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module read_cond_FU(in1,
  out1);
  parameter BITSIZE_in1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  // OUT
  output out1;
  assign out1 = in1 != {BITSIZE_in1{1'b0}};
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module BMEMORY_CTRL(clock,
  in1,
  in2,
  in3,
  in4,
  sel_LOAD,
  sel_STORE,
  out1,
  Min_oe_ram,
  Mout_oe_ram,
  Min_we_ram,
  Mout_we_ram,
  Min_addr_ram,
  Mout_addr_ram,
  M_Rdata_ram,
  Min_Wdata_ram,
  Mout_Wdata_ram,
  Min_data_ram_size,
  Mout_data_ram_size,
  M_DataRdy);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_in3=1,
    BITSIZE_out1=1,
    BITSIZE_Min_addr_ram=1,
    BITSIZE_Mout_addr_ram=1,
    BITSIZE_M_Rdata_ram=8,
    BITSIZE_Min_Wdata_ram=8,
    BITSIZE_Mout_Wdata_ram=8,
    BITSIZE_Min_data_ram_size=1,
    BITSIZE_Mout_data_ram_size=1;
  // IN
  input clock;
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  input [BITSIZE_in3-1:0] in3;
  input in4;
  input sel_LOAD;
  input sel_STORE;
  input Min_oe_ram;
  input Min_we_ram;
  input [BITSIZE_Min_addr_ram-1:0] Min_addr_ram;
  input [BITSIZE_M_Rdata_ram-1:0] M_Rdata_ram;
  input [BITSIZE_Min_Wdata_ram-1:0] Min_Wdata_ram;
  input [BITSIZE_Min_data_ram_size-1:0] Min_data_ram_size;
  input M_DataRdy;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  output Mout_oe_ram;
  output Mout_we_ram;
  output [BITSIZE_Mout_addr_ram-1:0] Mout_addr_ram;
  output [BITSIZE_Mout_Wdata_ram-1:0] Mout_Wdata_ram;
  output [BITSIZE_Mout_data_ram_size-1:0] Mout_data_ram_size;
  
  wire  [BITSIZE_in2-1:0] tmp_addr;
  wire int_sel_LOAD;
  wire int_sel_STORE;
  assign tmp_addr = in2;
  assign Mout_addr_ram = (int_sel_LOAD || int_sel_STORE) ? tmp_addr : Min_addr_ram;
  assign Mout_oe_ram = int_sel_LOAD ? 1'b1 : Min_oe_ram;
  assign Mout_we_ram = int_sel_STORE ? 1'b1 : Min_we_ram;
  assign out1 = M_Rdata_ram[BITSIZE_out1-1:0];
  assign Mout_Wdata_ram = int_sel_STORE ? in1 : Min_Wdata_ram;
  assign Mout_data_ram_size = int_sel_STORE || int_sel_LOAD ? in3[BITSIZE_in3-1:0] : Min_data_ram_size;
  assign int_sel_LOAD = sel_LOAD & in4;
  assign int_sel_STORE = sel_STORE & in4;
  // Add assertion here
  // psl default clock = (posedge clock);
  // psl ERROR_LOAD_Min_oe_ram: assert never {sel_LOAD && Min_oe_ram};
  // psl ERROR_STORE_Min_we_ram: assert never {sel_STORE && Min_we_ram};
  // psl ERROR_STORE_LOAD: assert never {sel_STORE && sel_LOAD};
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_bit_and_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1 & in2;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_bit_ior_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1 | in2;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_eq_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1 == in2;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_lshift_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1,
    PRECISION=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  `ifndef _SIM_HAVE_CLOG2
    function integer log2;
       input integer value;
       integer temp_value;
      begin
        temp_value = value-1;
        for (log2=0; temp_value>0; log2=log2+1)
          temp_value = temp_value>>1;
      end
    endfunction
  `endif
  `ifdef _SIM_HAVE_CLOG2
    localparam arg2_bitsize = $clog2(PRECISION);
  `else
    localparam arg2_bitsize = log2(PRECISION);
  `endif
  generate
    if(BITSIZE_in2 > arg2_bitsize)
      assign out1 = in1 << in2[arg2_bitsize-1:0];
    else
      assign out1 = in1 << in2;
  endgenerate
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_lt_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1 < in2;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_mult_expr_FU(clock,
  in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1,
    PIPE_PARAMETER=0;
  // IN
  input clock;
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  
  generate
    if(PIPE_PARAMETER==1)
    begin
      reg [BITSIZE_out1-1:0] out1_reg;
      assign out1 = out1_reg;
      always @(posedge clock)
      begin
        out1_reg <= in1 * in2;
      end
    end
    else if(PIPE_PARAMETER>1)
    begin
      reg [BITSIZE_in1-1:0] in1_in;
      reg [BITSIZE_in2-1:0] in2_in;
      wire [BITSIZE_out1-1:0] mult_res;
      reg [BITSIZE_out1-1:0] mul [PIPE_PARAMETER-2:0];
      integer i;
      assign mult_res = in1_in * in2_in;
      always @(posedge clock)
      begin
        in1_in <= in1;
        in2_in <= in2;
        mul[PIPE_PARAMETER-2] <= mult_res;
        for (i=0; i<PIPE_PARAMETER-2; i=i+1)
          mul[i] <= mul[i+1];
      end
      assign out1 = mul[0];
    end
    else
    begin
      assign out1 = in1 * in2;
    end
  endgenerate

endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_plus_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1 + in2;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_pointer_plus_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1,
    LSB_PARAMETER=-1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  wire [BITSIZE_out1-1:0] in1_tmp;
  wire [BITSIZE_out1-1:0] in2_tmp;
  assign in1_tmp = in1;
  assign in2_tmp = in2;generate if (BITSIZE_out1 > LSB_PARAMETER) assign out1[BITSIZE_out1-1:LSB_PARAMETER] = (in1_tmp[BITSIZE_out1-1:LSB_PARAMETER] + in2_tmp[BITSIZE_out1-1:LSB_PARAMETER]); else assign out1 = 0; endgenerate
  generate if (LSB_PARAMETER != 0 && BITSIZE_out1 > LSB_PARAMETER) assign out1[LSB_PARAMETER-1:0] = 0; endgenerate
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_rshift_expr_FU(in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1,
    PRECISION=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  `ifndef _SIM_HAVE_CLOG2
    function integer log2;
       input integer value;
       integer temp_value;
      begin
        temp_value = value-1;
        for (log2=0; temp_value>0; log2=log2+1)
          temp_value = temp_value>>1;
      end
    endfunction
  `endif
  `ifdef _SIM_HAVE_CLOG2
    localparam arg2_bitsize = $clog2(PRECISION);
  `else
    localparam arg2_bitsize = log2(PRECISION);
  `endif
  generate
    if(BITSIZE_in2 > arg2_bitsize)
      assign out1 = in1 >> (in2[arg2_bitsize-1:0]);
    else
      assign out1 = in1 >> in2;
  endgenerate

endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_ternary_plus_expr_FU(in1,
  in2,
  in3,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_in3=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  input [BITSIZE_in3-1:0] in3;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1 + in2 + in3;
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>, Christian Pilato <christian.pilato@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module MUX_GATE(sel,
  in1,
  in2,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_in2=1,
    BITSIZE_out1=1;
  // IN
  input sel;
  input [BITSIZE_in1-1:0] in1;
  input [BITSIZE_in2-1:0] in2;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = sel ? in1 : in2;
endmodule

// Datapath RTL description for dot_product
// This component has been derived from the input source code and so it does not fall under the copyright of PandA framework, but it follows the input source code copyright, and may be aggregated with components of the BAMBU/PANDA IP LIBRARY.
// Author(s): Component automatically generated by bambu
// License: THIS COMPONENT IS PROVIDED "AS IS" AND WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTIES OF MERCHANTIBILITY AND FITNESS FOR A PARTICULAR PURPOSE.
`timescale 1ns / 1ps
module datapath_dot_product(clock,
  reset,
  in_port_a,
  in_port_b,
  in_port_n,
  return_port,
  M_Rdata_ram,
  M_DataRdy,
  Min_oe_ram,
  Min_we_ram,
  Min_addr_ram,
  Min_Wdata_ram,
  Min_data_ram_size,
  Mout_oe_ram,
  Mout_we_ram,
  Mout_addr_ram,
  Mout_Wdata_ram,
  Mout_data_ram_size,
  fuselector_BMEMORY_CTRL_60_i0_LOAD,
  fuselector_BMEMORY_CTRL_60_i0_STORE,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0,
  selector_MUX_100_reg_7_0_0_0,
  selector_MUX_10_gimple_return_FU_46_i0_0_0_0,
  selector_MUX_10_gimple_return_FU_46_i0_0_0_1,
  selector_MUX_88_reg_25_0_0_0,
  selector_MUX_89_reg_26_0_0_0,
  selector_MUX_89_reg_26_0_0_1,
  selector_MUX_90_reg_27_0_0_0,
  selector_MUX_91_reg_28_0_0_0,
  selector_MUX_93_reg_3_0_0_0,
  selector_MUX_99_reg_6_0_0_0,
  wrenable_reg_0,
  wrenable_reg_1,
  wrenable_reg_10,
  wrenable_reg_11,
  wrenable_reg_12,
  wrenable_reg_13,
  wrenable_reg_14,
  wrenable_reg_15,
  wrenable_reg_16,
  wrenable_reg_17,
  wrenable_reg_18,
  wrenable_reg_19,
  wrenable_reg_2,
  wrenable_reg_20,
  wrenable_reg_21,
  wrenable_reg_22,
  wrenable_reg_23,
  wrenable_reg_24,
  wrenable_reg_25,
  wrenable_reg_26,
  wrenable_reg_27,
  wrenable_reg_28,
  wrenable_reg_29,
  wrenable_reg_3,
  wrenable_reg_30,
  wrenable_reg_31,
  wrenable_reg_32,
  wrenable_reg_4,
  wrenable_reg_5,
  wrenable_reg_6,
  wrenable_reg_7,
  wrenable_reg_8,
  wrenable_reg_9,
  OUT_CONDITION_dot_product_428532_428738,
  OUT_CONDITION_dot_product_428532_428742,
  OUT_CONDITION_dot_product_428532_428748,
  OUT_MULTIIF_dot_product_428532_429204);
  // IN
  input clock;
  input reset;
  input [31:0] in_port_a;
  input [31:0] in_port_b;
  input [31:0] in_port_n;
  input [31:0] M_Rdata_ram;
  input M_DataRdy;
  input Min_oe_ram;
  input Min_we_ram;
  input [31:0] Min_addr_ram;
  input [31:0] Min_Wdata_ram;
  input [5:0] Min_data_ram_size;
  input fuselector_BMEMORY_CTRL_60_i0_LOAD;
  input fuselector_BMEMORY_CTRL_60_i0_STORE;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2;
  input selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0;
  input selector_MUX_100_reg_7_0_0_0;
  input selector_MUX_10_gimple_return_FU_46_i0_0_0_0;
  input selector_MUX_10_gimple_return_FU_46_i0_0_0_1;
  input selector_MUX_88_reg_25_0_0_0;
  input selector_MUX_89_reg_26_0_0_0;
  input selector_MUX_89_reg_26_0_0_1;
  input selector_MUX_90_reg_27_0_0_0;
  input selector_MUX_91_reg_28_0_0_0;
  input selector_MUX_93_reg_3_0_0_0;
  input selector_MUX_99_reg_6_0_0_0;
  input wrenable_reg_0;
  input wrenable_reg_1;
  input wrenable_reg_10;
  input wrenable_reg_11;
  input wrenable_reg_12;
  input wrenable_reg_13;
  input wrenable_reg_14;
  input wrenable_reg_15;
  input wrenable_reg_16;
  input wrenable_reg_17;
  input wrenable_reg_18;
  input wrenable_reg_19;
  input wrenable_reg_2;
  input wrenable_reg_20;
  input wrenable_reg_21;
  input wrenable_reg_22;
  input wrenable_reg_23;
  input wrenable_reg_24;
  input wrenable_reg_25;
  input wrenable_reg_26;
  input wrenable_reg_27;
  input wrenable_reg_28;
  input wrenable_reg_29;
  input wrenable_reg_3;
  input wrenable_reg_30;
  input wrenable_reg_31;
  input wrenable_reg_32;
  input wrenable_reg_4;
  input wrenable_reg_5;
  input wrenable_reg_6;
  input wrenable_reg_7;
  input wrenable_reg_8;
  input wrenable_reg_9;
  // OUT
  output [31:0] return_port;
  output Mout_oe_ram;
  output Mout_we_ram;
  output [31:0] Mout_addr_ram;
  output [31:0] Mout_Wdata_ram;
  output [5:0] Mout_data_ram_size;
  output OUT_CONDITION_dot_product_428532_428738;
  output OUT_CONDITION_dot_product_428532_428742;
  output OUT_CONDITION_dot_product_428532_428748;
  output [1:0] OUT_MULTIIF_dot_product_428532_429204;
  // Component and signal declarations
  wire [31:0] out_BMEMORY_CTRL_60_i0_BMEMORY_CTRL_60_i0;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_0_0;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_0_1;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_0_2;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_0_3;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_0_4;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_1_0;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_1_1;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_1_2;
  wire [31:0] out_MUX_0_BMEMORY_CTRL_60_i0_1_2_0;
  wire [31:0] out_MUX_100_reg_7_0_0_0;
  wire [31:0] out_MUX_10_gimple_return_FU_46_i0_0_0_0;
  wire [31:0] out_MUX_10_gimple_return_FU_46_i0_0_0_1;
  wire [31:0] out_MUX_88_reg_25_0_0_0;
  wire [31:0] out_MUX_89_reg_26_0_0_0;
  wire [31:0] out_MUX_89_reg_26_0_0_1;
  wire [31:0] out_MUX_90_reg_27_0_0_0;
  wire [31:0] out_MUX_91_reg_28_0_0_0;
  wire [31:0] out_MUX_93_reg_3_0_0_0;
  wire [31:0] out_MUX_99_reg_6_0_0_0;
  wire out_UUdata_converter_FU_35_i0_fu_dot_product_428532_428737;
  wire out_UUdata_converter_FU_54_i0_fu_dot_product_428532_428741;
  wire out_UUdata_converter_FU_58_i0_fu_dot_product_428532_428747;
  wire out_const_0;
  wire [6:0] out_const_1;
  wire [4:0] out_const_10;
  wire [4:0] out_const_11;
  wire [2:0] out_const_12;
  wire [3:0] out_const_13;
  wire [4:0] out_const_14;
  wire [4:0] out_const_15;
  wire [3:0] out_const_16;
  wire [4:0] out_const_17;
  wire [4:0] out_const_18;
  wire [1:0] out_const_19;
  wire out_const_2;
  wire [2:0] out_const_20;
  wire [3:0] out_const_21;
  wire [4:0] out_const_22;
  wire [4:0] out_const_23;
  wire [3:0] out_const_24;
  wire [4:0] out_const_25;
  wire [4:0] out_const_26;
  wire [2:0] out_const_27;
  wire [3:0] out_const_28;
  wire [4:0] out_const_29;
  wire [1:0] out_const_3;
  wire [4:0] out_const_30;
  wire [3:0] out_const_31;
  wire [4:0] out_const_32;
  wire [4:0] out_const_33;
  wire [29:0] out_const_34;
  wire [2:0] out_const_4;
  wire [3:0] out_const_5;
  wire [4:0] out_const_6;
  wire [32:0] out_const_7;
  wire [4:0] out_const_8;
  wire [3:0] out_const_9;
  wire [31:0] out_conv_out_const_0_1_32;
  wire [5:0] out_conv_out_const_1_7_6;
  wire out_lut_expr_FU_34_i0_fu_dot_product_428532_428781;
  wire out_lut_expr_FU_36_i0_fu_dot_product_428532_429248;
  wire out_lut_expr_FU_37_i0_fu_dot_product_428532_429251;
  wire out_lut_expr_FU_38_i0_fu_dot_product_428532_429254;
  wire out_lut_expr_FU_39_i0_fu_dot_product_428532_429257;
  wire out_lut_expr_FU_40_i0_fu_dot_product_428532_429260;
  wire out_lut_expr_FU_41_i0_fu_dot_product_428532_429263;
  wire out_lut_expr_FU_42_i0_fu_dot_product_428532_429207;
  wire out_lut_expr_FU_43_i0_fu_dot_product_428532_429267;
  wire out_lut_expr_FU_44_i0_fu_dot_product_428532_429210;
  wire [1:0] out_multi_read_cond_FU_45_i0_fu_dot_product_428532_429204;
  wire out_read_cond_FU_51_i0_fu_dot_product_428532_428738;
  wire out_read_cond_FU_55_i0_fu_dot_product_428532_428742;
  wire out_read_cond_FU_59_i0_fu_dot_product_428532_428748;
  wire [1:0] out_reg_0_reg_0;
  wire [31:0] out_reg_10_reg_10;
  wire [31:0] out_reg_11_reg_11;
  wire [31:0] out_reg_12_reg_12;
  wire [31:0] out_reg_13_reg_13;
  wire [31:0] out_reg_14_reg_14;
  wire [31:0] out_reg_15_reg_15;
  wire out_reg_16_reg_16;
  wire [31:0] out_reg_17_reg_17;
  wire [31:0] out_reg_18_reg_18;
  wire [31:0] out_reg_19_reg_19;
  wire out_reg_1_reg_1;
  wire [31:0] out_reg_20_reg_20;
  wire [31:0] out_reg_21_reg_21;
  wire [31:0] out_reg_22_reg_22;
  wire [31:0] out_reg_23_reg_23;
  wire [31:0] out_reg_24_reg_24;
  wire [31:0] out_reg_25_reg_25;
  wire [31:0] out_reg_26_reg_26;
  wire [31:0] out_reg_27_reg_27;
  wire [31:0] out_reg_28_reg_28;
  wire [31:0] out_reg_29_reg_29;
  wire [29:0] out_reg_2_reg_2;
  wire [31:0] out_reg_30_reg_30;
  wire out_reg_31_reg_31;
  wire [31:0] out_reg_32_reg_32;
  wire [31:0] out_reg_3_reg_3;
  wire out_reg_4_reg_4;
  wire out_reg_5_reg_5;
  wire [31:0] out_reg_6_reg_6;
  wire [31:0] out_reg_7_reg_7;
  wire [31:0] out_reg_8_reg_8;
  wire [31:0] out_reg_9_reg_9;
  wire [29:0] out_ui_bit_and_expr_FU_32_0_32_61_i0_fu_dot_product_428532_428728;
  wire [1:0] out_ui_bit_and_expr_FU_8_0_8_62_i0_fu_dot_product_428532_428568;
  wire [29:0] out_ui_bit_ior_expr_FU_32_0_32_63_i0_fu_dot_product_428532_428613;
  wire [29:0] out_ui_bit_ior_expr_FU_32_0_32_64_i0_fu_dot_product_428532_428640;
  wire [29:0] out_ui_bit_ior_expr_FU_32_0_32_65_i0_fu_dot_product_428532_428680;
  wire out_ui_eq_expr_FU_32_32_32_66_i0_fu_dot_product_428532_428800;
  wire out_ui_eq_expr_FU_32_32_32_66_i1_fu_dot_product_428532_428816;
  wire out_ui_extract_bit_expr_FU_10_i0_fu_dot_product_428532_429073;
  wire out_ui_extract_bit_expr_FU_11_i0_fu_dot_product_428532_429077;
  wire out_ui_extract_bit_expr_FU_12_i0_fu_dot_product_428532_429081;
  wire out_ui_extract_bit_expr_FU_13_i0_fu_dot_product_428532_429085;
  wire out_ui_extract_bit_expr_FU_14_i0_fu_dot_product_428532_429089;
  wire out_ui_extract_bit_expr_FU_15_i0_fu_dot_product_428532_429093;
  wire out_ui_extract_bit_expr_FU_16_i0_fu_dot_product_428532_429097;
  wire out_ui_extract_bit_expr_FU_17_i0_fu_dot_product_428532_429101;
  wire out_ui_extract_bit_expr_FU_18_i0_fu_dot_product_428532_429105;
  wire out_ui_extract_bit_expr_FU_19_i0_fu_dot_product_428532_429109;
  wire out_ui_extract_bit_expr_FU_20_i0_fu_dot_product_428532_429113;
  wire out_ui_extract_bit_expr_FU_21_i0_fu_dot_product_428532_429117;
  wire out_ui_extract_bit_expr_FU_22_i0_fu_dot_product_428532_429121;
  wire out_ui_extract_bit_expr_FU_23_i0_fu_dot_product_428532_429125;
  wire out_ui_extract_bit_expr_FU_24_i0_fu_dot_product_428532_429129;
  wire out_ui_extract_bit_expr_FU_25_i0_fu_dot_product_428532_429133;
  wire out_ui_extract_bit_expr_FU_26_i0_fu_dot_product_428532_429137;
  wire out_ui_extract_bit_expr_FU_27_i0_fu_dot_product_428532_429141;
  wire out_ui_extract_bit_expr_FU_28_i0_fu_dot_product_428532_429145;
  wire out_ui_extract_bit_expr_FU_29_i0_fu_dot_product_428532_429149;
  wire out_ui_extract_bit_expr_FU_2_i0_fu_dot_product_428532_429041;
  wire out_ui_extract_bit_expr_FU_30_i0_fu_dot_product_428532_429153;
  wire out_ui_extract_bit_expr_FU_31_i0_fu_dot_product_428532_429157;
  wire out_ui_extract_bit_expr_FU_32_i0_fu_dot_product_428532_429161;
  wire out_ui_extract_bit_expr_FU_33_i0_fu_dot_product_428532_429165;
  wire out_ui_extract_bit_expr_FU_3_i0_fu_dot_product_428532_429045;
  wire out_ui_extract_bit_expr_FU_4_i0_fu_dot_product_428532_429049;
  wire out_ui_extract_bit_expr_FU_5_i0_fu_dot_product_428532_429053;
  wire out_ui_extract_bit_expr_FU_6_i0_fu_dot_product_428532_429057;
  wire out_ui_extract_bit_expr_FU_7_i0_fu_dot_product_428532_429061;
  wire out_ui_extract_bit_expr_FU_8_i0_fu_dot_product_428532_429065;
  wire out_ui_extract_bit_expr_FU_9_i0_fu_dot_product_428532_429069;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_67_i0_fu_dot_product_428532_428717;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i0_fu_dot_product_428532_428784;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i1_fu_dot_product_428532_428788;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i2_fu_dot_product_428532_428792;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i3_fu_dot_product_428532_428796;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i4_fu_dot_product_428532_428812;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i5_fu_dot_product_428532_428846;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i6_fu_dot_product_428532_428854;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i7_fu_dot_product_428532_428863;
  wire [31:0] out_ui_lshift_expr_FU_32_0_32_68_i8_fu_dot_product_428532_428877;
  wire out_ui_lt_expr_FU_32_0_32_69_i0_fu_dot_product_428532_428778;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_2_70_i0_ui_mult_expr_FU_32_32_32_2_70_i0;
  wire [31:0] out_ui_plus_expr_FU_32_0_32_71_i0_fu_dot_product_428532_428710;
  wire [31:0] out_ui_plus_expr_FU_32_0_32_71_i1_fu_dot_product_428532_428746;
  wire [29:0] out_ui_plus_expr_FU_32_0_32_72_i0_fu_dot_product_428532_428851;
  wire [29:0] out_ui_plus_expr_FU_32_0_32_73_i0_fu_dot_product_428532_428860;
  wire [29:0] out_ui_plus_expr_FU_32_0_32_73_i1_fu_dot_product_428532_428874;
  wire [31:0] out_ui_plus_expr_FU_32_32_32_74_i0_fu_dot_product_428532_428586;
  wire [31:0] out_ui_plus_expr_FU_32_32_32_74_i1_fu_dot_product_428532_428649;
  wire [31:0] out_ui_plus_expr_FU_32_32_32_74_i2_fu_dot_product_428532_428689;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i0_fu_dot_product_428532_428607;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i1_fu_dot_product_428532_428624;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i2_fu_dot_product_428532_428636;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i3_fu_dot_product_428532_428646;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i4_fu_dot_product_428532_428660;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i5_fu_dot_product_428532_428666;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i6_fu_dot_product_428532_428676;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i7_fu_dot_product_428532_428685;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i8_fu_dot_product_428532_428703;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_32_32_75_i9_fu_dot_product_428532_428734;
  wire [29:0] out_ui_rshift_expr_FU_32_0_32_76_i0_fu_dot_product_428532_428721;
  wire [29:0] out_ui_rshift_expr_FU_32_0_32_77_i0_fu_dot_product_428532_428840;
  wire [29:0] out_ui_rshift_expr_FU_32_0_32_77_i1_fu_dot_product_428532_428849;
  wire [29:0] out_ui_rshift_expr_FU_32_0_32_77_i2_fu_dot_product_428532_428857;
  wire [29:0] out_ui_rshift_expr_FU_32_0_32_77_i3_fu_dot_product_428532_428866;
  wire [29:0] out_ui_rshift_expr_FU_32_0_32_77_i4_fu_dot_product_428532_428872;
  wire [31:0] out_ui_ternary_plus_expr_FU_32_32_32_32_78_i0_fu_dot_product_428532_428590;
  wire [31:0] out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0;
  wire [31:0] sig_out_bus_mergerMout_Wdata_ram0_;
  wire [31:0] sig_out_bus_mergerMout_addr_ram1_;
  wire [5:0] sig_out_bus_mergerMout_data_ram_size2_;
  wire sig_out_bus_mergerMout_oe_ram3_;
  wire sig_out_bus_mergerMout_we_ram4_;
  
  BMEMORY_CTRL #(.BITSIZE_in1(1),
    .BITSIZE_in2(32),
    .BITSIZE_in3(6),
    .BITSIZE_out1(32),
    .BITSIZE_Min_addr_ram(32),
    .BITSIZE_Mout_addr_ram(32),
    .BITSIZE_M_Rdata_ram(32),
    .BITSIZE_Min_Wdata_ram(32),
    .BITSIZE_Mout_Wdata_ram(32),
    .BITSIZE_Min_data_ram_size(6),
    .BITSIZE_Mout_data_ram_size(6)) BMEMORY_CTRL_60_i0 (.out1(out_BMEMORY_CTRL_60_i0_BMEMORY_CTRL_60_i0),
    .Mout_oe_ram(sig_out_bus_mergerMout_oe_ram3_),
    .Mout_we_ram(sig_out_bus_mergerMout_we_ram4_),
    .Mout_addr_ram(sig_out_bus_mergerMout_addr_ram1_),
    .Mout_Wdata_ram(sig_out_bus_mergerMout_Wdata_ram0_),
    .Mout_data_ram_size(sig_out_bus_mergerMout_data_ram_size2_),
    .clock(clock),
    .in1(1'b0),
    .in2(out_MUX_0_BMEMORY_CTRL_60_i0_1_2_0),
    .in3(out_conv_out_const_1_7_6),
    .in4(out_const_2),
    .sel_LOAD(fuselector_BMEMORY_CTRL_60_i0_LOAD),
    .sel_STORE(fuselector_BMEMORY_CTRL_60_i0_STORE),
    .Min_oe_ram(Min_oe_ram),
    .Min_we_ram(Min_we_ram),
    .Min_addr_ram(Min_addr_ram),
    .M_Rdata_ram(M_Rdata_ram),
    .Min_Wdata_ram(Min_Wdata_ram),
    .Min_data_ram_size(Min_data_ram_size),
    .M_DataRdy(M_DataRdy));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_0_0 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_0),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0),
    .in1(out_reg_9_reg_9),
    .in2(out_reg_8_reg_8));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_0_1 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_1),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1),
    .in1(out_reg_30_reg_30),
    .in2(out_reg_29_reg_29));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_0_2 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_2),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_0_3 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_3),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3),
    .in1(out_reg_13_reg_13),
    .in2(out_reg_12_reg_12));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_0_4 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_4),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4),
    .in1(out_reg_11_reg_11),
    .in2(out_reg_10_reg_10));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_1_0 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_1_0),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0),
    .in1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_0),
    .in2(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_1));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_1_1 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_1_1),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1),
    .in1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_2),
    .in2(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_3));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_1_2 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_1_2),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2),
    .in1(out_MUX_0_BMEMORY_CTRL_60_i0_1_0_4),
    .in2(out_MUX_0_BMEMORY_CTRL_60_i0_1_1_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRL_60_i0_1_2_0 (.out1(out_MUX_0_BMEMORY_CTRL_60_i0_1_2_0),
    .sel(selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0),
    .in1(out_MUX_0_BMEMORY_CTRL_60_i0_1_1_1),
    .in2(out_MUX_0_BMEMORY_CTRL_60_i0_1_1_2));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_100_reg_7_0_0_0 (.out1(out_MUX_100_reg_7_0_0_0),
    .sel(selector_MUX_100_reg_7_0_0_0),
    .in1(out_ui_lshift_expr_FU_32_0_32_68_i7_fu_dot_product_428532_428863),
    .in2(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_10_gimple_return_FU_46_i0_0_0_0 (.out1(out_MUX_10_gimple_return_FU_46_i0_0_0_0),
    .sel(selector_MUX_10_gimple_return_FU_46_i0_0_0_0),
    .in1(out_reg_32_reg_32),
    .in2(out_reg_25_reg_25));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_10_gimple_return_FU_46_i0_0_0_1 (.out1(out_MUX_10_gimple_return_FU_46_i0_0_0_1),
    .sel(selector_MUX_10_gimple_return_FU_46_i0_0_0_1),
    .in1(out_conv_out_const_0_1_32),
    .in2(out_MUX_10_gimple_return_FU_46_i0_0_0_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_88_reg_25_0_0_0 (.out1(out_MUX_88_reg_25_0_0_0),
    .sel(selector_MUX_88_reg_25_0_0_0),
    .in1(out_ui_plus_expr_FU_32_32_32_74_i0_fu_dot_product_428532_428586),
    .in2(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_89_reg_26_0_0_0 (.out1(out_MUX_89_reg_26_0_0_0),
    .sel(selector_MUX_89_reg_26_0_0_0),
    .in1(out_ui_plus_expr_FU_32_32_32_74_i0_fu_dot_product_428532_428586),
    .in2(out_ui_plus_expr_FU_32_32_32_74_i2_fu_dot_product_428532_428689));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_89_reg_26_0_0_1 (.out1(out_MUX_89_reg_26_0_0_1),
    .sel(selector_MUX_89_reg_26_0_0_1),
    .in1(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0),
    .in2(out_MUX_89_reg_26_0_0_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_90_reg_27_0_0_0 (.out1(out_MUX_90_reg_27_0_0_0),
    .sel(selector_MUX_90_reg_27_0_0_0),
    .in1(out_reg_3_reg_3),
    .in2(out_ui_plus_expr_FU_32_0_32_71_i0_fu_dot_product_428532_428710));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_91_reg_28_0_0_0 (.out1(out_MUX_91_reg_28_0_0_0),
    .sel(selector_MUX_91_reg_28_0_0_0),
    .in1(out_ui_plus_expr_FU_32_0_32_71_i1_fu_dot_product_428532_428746),
    .in2(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_93_reg_3_0_0_0 (.out1(out_MUX_93_reg_3_0_0_0),
    .sel(selector_MUX_93_reg_3_0_0_0),
    .in1(out_ui_lshift_expr_FU_32_0_32_68_i8_fu_dot_product_428532_428877),
    .in2(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_99_reg_6_0_0_0 (.out1(out_MUX_99_reg_6_0_0_0),
    .sel(selector_MUX_99_reg_6_0_0_0),
    .in1(out_ui_plus_expr_FU_32_32_32_74_i0_fu_dot_product_428532_428586),
    .in2(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0));
  UUdata_converter_FU #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) UUdata_converter_FU_uu_conv_0 (.out1(out_uu_conv_conn_obj_0_UUdata_converter_FU_uu_conv_0),
    .in1(out_conv_out_const_0_1_32));
  constant_value #(.BITSIZE_out1(1),
    .value(1'b0)) const_0 (.out1(out_const_0));
  constant_value #(.BITSIZE_out1(7),
    .value(7'b0100000)) const_1 (.out1(out_const_1));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10010)) const_10 (.out1(out_const_10));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10011)) const_11 (.out1(out_const_11));
  constant_value #(.BITSIZE_out1(3),
    .value(3'b101)) const_12 (.out1(out_const_12));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1010)) const_13 (.out1(out_const_13));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10100)) const_14 (.out1(out_const_14));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10101)) const_15 (.out1(out_const_15));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1011)) const_16 (.out1(out_const_16));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10110)) const_17 (.out1(out_const_17));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10111)) const_18 (.out1(out_const_18));
  constant_value #(.BITSIZE_out1(2),
    .value(2'b11)) const_19 (.out1(out_const_19));
  constant_value #(.BITSIZE_out1(1),
    .value(1'b1)) const_2 (.out1(out_const_2));
  constant_value #(.BITSIZE_out1(3),
    .value(3'b110)) const_20 (.out1(out_const_20));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1100)) const_21 (.out1(out_const_21));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11000)) const_22 (.out1(out_const_22));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11001)) const_23 (.out1(out_const_23));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1101)) const_24 (.out1(out_const_24));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11010)) const_25 (.out1(out_const_25));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11011)) const_26 (.out1(out_const_26));
  constant_value #(.BITSIZE_out1(3),
    .value(3'b111)) const_27 (.out1(out_const_27));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1110)) const_28 (.out1(out_const_28));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11100)) const_29 (.out1(out_const_29));
  constant_value #(.BITSIZE_out1(2),
    .value(2'b10)) const_3 (.out1(out_const_3));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11101)) const_30 (.out1(out_const_30));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1111)) const_31 (.out1(out_const_31));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11110)) const_32 (.out1(out_const_32));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11111)) const_33 (.out1(out_const_33));
  constant_value #(.BITSIZE_out1(30),
    .value(30'b111111111111111111111111111111)) const_34 (.out1(out_const_34));
  constant_value #(.BITSIZE_out1(3),
    .value(3'b100)) const_4 (.out1(out_const_4));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1000)) const_5 (.out1(out_const_5));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10000)) const_6 (.out1(out_const_6));
  constant_value #(.BITSIZE_out1(33),
    .value(33'b100000000000000000000000000000000)) const_7 (.out1(out_const_7));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10001)) const_8 (.out1(out_const_8));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1001)) const_9 (.out1(out_const_9));
  UUdata_converter_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(32)) conv_out_const_0_1_32 (.out1(out_conv_out_const_0_1_32),
    .in1(out_const_0));
  UUdata_converter_FU #(.BITSIZE_in1(7),
    .BITSIZE_out1(6)) conv_out_const_1_7_6 (.out1(out_conv_out_const_1_7_6),
    .in1(out_const_1));
  ui_bit_and_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(2)) fu_dot_product_428532_428568 (.out1(out_ui_bit_and_expr_FU_8_0_8_62_i0_fu_dot_product_428532_428568),
    .in1(in_port_n),
    .in2(out_const_19));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428586 (.out1(out_ui_plus_expr_FU_32_32_32_74_i0_fu_dot_product_428532_428586),
    .in1(out_reg_24_reg_24),
    .in2(out_reg_6_reg_6));
  ui_ternary_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_in3(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428590 (.out1(out_ui_ternary_plus_expr_FU_32_32_32_32_78_i0_fu_dot_product_428532_428590),
    .in1(out_reg_19_reg_19),
    .in2(out_reg_20_reg_20),
    .in3(out_reg_23_reg_23));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428607 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i0_fu_dot_product_428532_428607),
    .in1(in_port_b),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i1_fu_dot_product_428532_428788));
  ui_bit_ior_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(1),
    .BITSIZE_out1(30)) fu_dot_product_428532_428613 (.out1(out_ui_bit_ior_expr_FU_32_0_32_63_i0_fu_dot_product_428532_428613),
    .in1(out_reg_7_reg_7),
    .in2(out_const_2));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428624 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i1_fu_dot_product_428532_428624),
    .in1(in_port_a),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i1_fu_dot_product_428532_428788));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428636 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i2_fu_dot_product_428532_428636),
    .in1(in_port_b),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i2_fu_dot_product_428532_428792));
  ui_bit_ior_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30)) fu_dot_product_428532_428640 (.out1(out_ui_bit_ior_expr_FU_32_0_32_64_i0_fu_dot_product_428532_428640),
    .in1(out_reg_7_reg_7),
    .in2(out_const_3));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428646 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i3_fu_dot_product_428532_428646),
    .in1(in_port_a),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i2_fu_dot_product_428532_428792));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428649 (.out1(out_ui_plus_expr_FU_32_32_32_74_i1_fu_dot_product_428532_428649),
    .in1(out_reg_21_reg_21),
    .in2(out_reg_22_reg_22));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428660 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i4_fu_dot_product_428532_428660),
    .in1(in_port_b),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i0_fu_dot_product_428532_428784));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428666 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i5_fu_dot_product_428532_428666),
    .in1(in_port_a),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i0_fu_dot_product_428532_428784));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428676 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i6_fu_dot_product_428532_428676),
    .in1(in_port_b),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i3_fu_dot_product_428532_428796));
  ui_bit_ior_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30)) fu_dot_product_428532_428680 (.out1(out_ui_bit_ior_expr_FU_32_0_32_65_i0_fu_dot_product_428532_428680),
    .in1(out_reg_7_reg_7),
    .in2(out_const_19));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428685 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i7_fu_dot_product_428532_428685),
    .in1(in_port_a),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i3_fu_dot_product_428532_428796));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428689 (.out1(out_ui_plus_expr_FU_32_32_32_74_i2_fu_dot_product_428532_428689),
    .in1(out_reg_26_reg_26),
    .in2(out_reg_19_reg_19));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428703 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i8_fu_dot_product_428532_428703),
    .in1(in_port_b),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i4_fu_dot_product_428532_428812));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(1),
    .BITSIZE_out1(32)) fu_dot_product_428532_428710 (.out1(out_ui_plus_expr_FU_32_0_32_71_i0_fu_dot_product_428532_428710),
    .in1(out_reg_27_reg_27),
    .in2(out_const_2));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428717 (.out1(out_ui_lshift_expr_FU_32_0_32_67_i0_fu_dot_product_428532_428717),
    .in1(out_ui_rshift_expr_FU_32_0_32_76_i0_fu_dot_product_428532_428721),
    .in2(out_const_3));
  ui_rshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30),
    .PRECISION(32)) fu_dot_product_428532_428721 (.out1(out_ui_rshift_expr_FU_32_0_32_76_i0_fu_dot_product_428532_428721),
    .in1(out_ui_lshift_expr_FU_32_0_32_68_i6_fu_dot_product_428532_428854),
    .in2(out_const_3));
  ui_bit_and_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(30),
    .BITSIZE_out1(30)) fu_dot_product_428532_428728 (.out1(out_ui_bit_and_expr_FU_32_0_32_61_i0_fu_dot_product_428532_428728),
    .in1(out_ui_rshift_expr_FU_32_0_32_77_i0_fu_dot_product_428532_428840),
    .in2(out_const_34));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428734 (.out1(out_ui_pointer_plus_expr_FU_32_32_32_75_i9_fu_dot_product_428532_428734),
    .in1(in_port_a),
    .in2(out_ui_lshift_expr_FU_32_0_32_68_i4_fu_dot_product_428532_428812));
  UUdata_converter_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) fu_dot_product_428532_428737 (.out1(out_UUdata_converter_FU_35_i0_fu_dot_product_428532_428737),
    .in1(out_lut_expr_FU_34_i0_fu_dot_product_428532_428781));
  read_cond_FU #(.BITSIZE_in1(1)) fu_dot_product_428532_428738 (.out1(out_read_cond_FU_51_i0_fu_dot_product_428532_428738),
    .in1(out_reg_1_reg_1));
  UUdata_converter_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) fu_dot_product_428532_428741 (.out1(out_UUdata_converter_FU_54_i0_fu_dot_product_428532_428741),
    .in1(out_ui_eq_expr_FU_32_32_32_66_i0_fu_dot_product_428532_428800));
  read_cond_FU #(.BITSIZE_in1(1)) fu_dot_product_428532_428742 (.out1(out_read_cond_FU_55_i0_fu_dot_product_428532_428742),
    .in1(out_reg_16_reg_16));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(1),
    .BITSIZE_out1(32)) fu_dot_product_428532_428746 (.out1(out_ui_plus_expr_FU_32_0_32_71_i1_fu_dot_product_428532_428746),
    .in1(out_reg_28_reg_28),
    .in2(out_const_2));
  UUdata_converter_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) fu_dot_product_428532_428747 (.out1(out_UUdata_converter_FU_58_i0_fu_dot_product_428532_428747),
    .in1(out_ui_eq_expr_FU_32_32_32_66_i1_fu_dot_product_428532_428816));
  read_cond_FU #(.BITSIZE_in1(1)) fu_dot_product_428532_428748 (.out1(out_read_cond_FU_59_i0_fu_dot_product_428532_428748),
    .in1(out_reg_31_reg_31));
  ui_lt_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3),
    .BITSIZE_out1(1)) fu_dot_product_428532_428778 (.out1(out_ui_lt_expr_FU_32_0_32_69_i0_fu_dot_product_428532_428778),
    .in1(in_port_n),
    .in2(out_const_4));
  lut_expr_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) fu_dot_product_428532_428781 (.out1(out_lut_expr_FU_34_i0_fu_dot_product_428532_428781),
    .in1(out_const_2),
    .in2(out_ui_extract_bit_expr_FU_2_i0_fu_dot_product_428532_429041),
    .in3(out_ui_extract_bit_expr_FU_3_i0_fu_dot_product_428532_429045),
    .in4(1'b0),
    .in5(1'b0),
    .in6(1'b0),
    .in7(1'b0),
    .in8(1'b0),
    .in9(1'b0));
  ui_lshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428784 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i0_fu_dot_product_428532_428784),
    .in1(out_reg_7_reg_7),
    .in2(out_const_3));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428788 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i1_fu_dot_product_428532_428788),
    .in1(out_ui_bit_ior_expr_FU_32_0_32_63_i0_fu_dot_product_428532_428613),
    .in2(out_const_3));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428792 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i2_fu_dot_product_428532_428792),
    .in1(out_ui_bit_ior_expr_FU_32_0_32_64_i0_fu_dot_product_428532_428640),
    .in2(out_const_3));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428796 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i3_fu_dot_product_428532_428796),
    .in1(out_ui_bit_ior_expr_FU_32_0_32_65_i0_fu_dot_product_428532_428680),
    .in2(out_const_3));
  ui_eq_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(30),
    .BITSIZE_out1(1)) fu_dot_product_428532_428800 (.out1(out_ui_eq_expr_FU_32_32_32_66_i0_fu_dot_product_428532_428800),
    .in1(out_ui_rshift_expr_FU_32_0_32_77_i3_fu_dot_product_428532_428866),
    .in2(out_reg_2_reg_2));
  ui_lshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428812 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i4_fu_dot_product_428532_428812),
    .in1(out_reg_27_reg_27),
    .in2(out_const_3));
  ui_eq_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(1)) fu_dot_product_428532_428816 (.out1(out_ui_eq_expr_FU_32_32_32_66_i1_fu_dot_product_428532_428816),
    .in1(out_ui_plus_expr_FU_32_0_32_71_i1_fu_dot_product_428532_428746),
    .in2(out_reg_0_reg_0));
  ui_rshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30),
    .PRECISION(32)) fu_dot_product_428532_428840 (.out1(out_ui_rshift_expr_FU_32_0_32_77_i0_fu_dot_product_428532_428840),
    .in1(in_port_n),
    .in2(out_const_3));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428846 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i5_fu_dot_product_428532_428846),
    .in1(out_ui_bit_and_expr_FU_32_0_32_61_i0_fu_dot_product_428532_428728),
    .in2(out_const_3));
  ui_rshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30),
    .PRECISION(32)) fu_dot_product_428532_428849 (.out1(out_ui_rshift_expr_FU_32_0_32_77_i1_fu_dot_product_428532_428849),
    .in1(out_ui_lshift_expr_FU_32_0_32_68_i5_fu_dot_product_428532_428846),
    .in2(out_const_3));
  ui_plus_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(30),
    .BITSIZE_out1(30)) fu_dot_product_428532_428851 (.out1(out_ui_plus_expr_FU_32_0_32_72_i0_fu_dot_product_428532_428851),
    .in1(out_ui_rshift_expr_FU_32_0_32_77_i1_fu_dot_product_428532_428849),
    .in2(out_const_34));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428854 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i6_fu_dot_product_428532_428854),
    .in1(out_ui_plus_expr_FU_32_0_32_72_i0_fu_dot_product_428532_428851),
    .in2(out_const_3));
  ui_rshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30),
    .PRECISION(32)) fu_dot_product_428532_428857 (.out1(out_ui_rshift_expr_FU_32_0_32_77_i2_fu_dot_product_428532_428857),
    .in1(out_reg_7_reg_7),
    .in2(out_const_3));
  ui_plus_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(1),
    .BITSIZE_out1(30)) fu_dot_product_428532_428860 (.out1(out_ui_plus_expr_FU_32_0_32_73_i0_fu_dot_product_428532_428860),
    .in1(out_ui_rshift_expr_FU_32_0_32_77_i2_fu_dot_product_428532_428857),
    .in2(out_const_2));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428863 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i7_fu_dot_product_428532_428863),
    .in1(out_ui_plus_expr_FU_32_0_32_73_i0_fu_dot_product_428532_428860),
    .in2(out_const_3));
  ui_rshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30),
    .PRECISION(32)) fu_dot_product_428532_428866 (.out1(out_ui_rshift_expr_FU_32_0_32_77_i3_fu_dot_product_428532_428866),
    .in1(out_ui_lshift_expr_FU_32_0_32_68_i7_fu_dot_product_428532_428863),
    .in2(out_const_3));
  ui_rshift_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2),
    .BITSIZE_out1(30),
    .PRECISION(32)) fu_dot_product_428532_428872 (.out1(out_ui_rshift_expr_FU_32_0_32_77_i4_fu_dot_product_428532_428872),
    .in1(out_ui_lshift_expr_FU_32_0_32_67_i0_fu_dot_product_428532_428717),
    .in2(out_const_3));
  ui_plus_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(1),
    .BITSIZE_out1(30)) fu_dot_product_428532_428874 (.out1(out_ui_plus_expr_FU_32_0_32_73_i1_fu_dot_product_428532_428874),
    .in1(out_ui_rshift_expr_FU_32_0_32_77_i4_fu_dot_product_428532_428872),
    .in2(out_const_2));
  ui_lshift_expr_FU #(.BITSIZE_in1(30),
    .BITSIZE_in2(2),
    .BITSIZE_out1(32),
    .PRECISION(32)) fu_dot_product_428532_428877 (.out1(out_ui_lshift_expr_FU_32_0_32_68_i8_fu_dot_product_428532_428877),
    .in1(out_ui_plus_expr_FU_32_0_32_73_i1_fu_dot_product_428532_428874),
    .in2(out_const_3));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(1)) fu_dot_product_428532_429041 (.out1(out_ui_extract_bit_expr_FU_2_i0_fu_dot_product_428532_429041),
    .in1(in_port_n),
    .in2(out_const_0));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(1)) fu_dot_product_428532_429045 (.out1(out_ui_extract_bit_expr_FU_3_i0_fu_dot_product_428532_429045),
    .in1(in_port_n),
    .in2(out_const_2));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2)) fu_dot_product_428532_429049 (.out1(out_ui_extract_bit_expr_FU_4_i0_fu_dot_product_428532_429049),
    .in1(in_port_n),
    .in2(out_const_3));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(2)) fu_dot_product_428532_429053 (.out1(out_ui_extract_bit_expr_FU_5_i0_fu_dot_product_428532_429053),
    .in1(in_port_n),
    .in2(out_const_19));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3)) fu_dot_product_428532_429057 (.out1(out_ui_extract_bit_expr_FU_6_i0_fu_dot_product_428532_429057),
    .in1(in_port_n),
    .in2(out_const_4));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3)) fu_dot_product_428532_429061 (.out1(out_ui_extract_bit_expr_FU_7_i0_fu_dot_product_428532_429061),
    .in1(in_port_n),
    .in2(out_const_12));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3)) fu_dot_product_428532_429065 (.out1(out_ui_extract_bit_expr_FU_8_i0_fu_dot_product_428532_429065),
    .in1(in_port_n),
    .in2(out_const_20));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3)) fu_dot_product_428532_429069 (.out1(out_ui_extract_bit_expr_FU_9_i0_fu_dot_product_428532_429069),
    .in1(in_port_n),
    .in2(out_const_27));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429073 (.out1(out_ui_extract_bit_expr_FU_10_i0_fu_dot_product_428532_429073),
    .in1(in_port_n),
    .in2(out_const_5));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429077 (.out1(out_ui_extract_bit_expr_FU_11_i0_fu_dot_product_428532_429077),
    .in1(in_port_n),
    .in2(out_const_9));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429081 (.out1(out_ui_extract_bit_expr_FU_12_i0_fu_dot_product_428532_429081),
    .in1(in_port_n),
    .in2(out_const_13));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429085 (.out1(out_ui_extract_bit_expr_FU_13_i0_fu_dot_product_428532_429085),
    .in1(in_port_n),
    .in2(out_const_16));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429089 (.out1(out_ui_extract_bit_expr_FU_14_i0_fu_dot_product_428532_429089),
    .in1(in_port_n),
    .in2(out_const_21));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429093 (.out1(out_ui_extract_bit_expr_FU_15_i0_fu_dot_product_428532_429093),
    .in1(in_port_n),
    .in2(out_const_24));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429097 (.out1(out_ui_extract_bit_expr_FU_16_i0_fu_dot_product_428532_429097),
    .in1(in_port_n),
    .in2(out_const_28));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4)) fu_dot_product_428532_429101 (.out1(out_ui_extract_bit_expr_FU_17_i0_fu_dot_product_428532_429101),
    .in1(in_port_n),
    .in2(out_const_31));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429105 (.out1(out_ui_extract_bit_expr_FU_18_i0_fu_dot_product_428532_429105),
    .in1(in_port_n),
    .in2(out_const_6));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429109 (.out1(out_ui_extract_bit_expr_FU_19_i0_fu_dot_product_428532_429109),
    .in1(in_port_n),
    .in2(out_const_8));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429113 (.out1(out_ui_extract_bit_expr_FU_20_i0_fu_dot_product_428532_429113),
    .in1(in_port_n),
    .in2(out_const_10));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429117 (.out1(out_ui_extract_bit_expr_FU_21_i0_fu_dot_product_428532_429117),
    .in1(in_port_n),
    .in2(out_const_11));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429121 (.out1(out_ui_extract_bit_expr_FU_22_i0_fu_dot_product_428532_429121),
    .in1(in_port_n),
    .in2(out_const_14));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429125 (.out1(out_ui_extract_bit_expr_FU_23_i0_fu_dot_product_428532_429125),
    .in1(in_port_n),
    .in2(out_const_15));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429129 (.out1(out_ui_extract_bit_expr_FU_24_i0_fu_dot_product_428532_429129),
    .in1(in_port_n),
    .in2(out_const_17));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429133 (.out1(out_ui_extract_bit_expr_FU_25_i0_fu_dot_product_428532_429133),
    .in1(in_port_n),
    .in2(out_const_18));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429137 (.out1(out_ui_extract_bit_expr_FU_26_i0_fu_dot_product_428532_429137),
    .in1(in_port_n),
    .in2(out_const_22));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429141 (.out1(out_ui_extract_bit_expr_FU_27_i0_fu_dot_product_428532_429141),
    .in1(in_port_n),
    .in2(out_const_23));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429145 (.out1(out_ui_extract_bit_expr_FU_28_i0_fu_dot_product_428532_429145),
    .in1(in_port_n),
    .in2(out_const_25));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429149 (.out1(out_ui_extract_bit_expr_FU_29_i0_fu_dot_product_428532_429149),
    .in1(in_port_n),
    .in2(out_const_26));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429153 (.out1(out_ui_extract_bit_expr_FU_30_i0_fu_dot_product_428532_429153),
    .in1(in_port_n),
    .in2(out_const_29));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429157 (.out1(out_ui_extract_bit_expr_FU_31_i0_fu_dot_product_428532_429157),
    .in1(in_port_n),
    .in2(out_const_30));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429161 (.out1(out_ui_extract_bit_expr_FU_32_i0_fu_dot_product_428532_429161),
    .in1(in_port_n),
    .in2(out_const_32));
  ui_extract_bit_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5)) fu_dot_product_428532_429165 (.out1(out_ui_extract_bit_expr_FU_33_i0_fu_dot_product_428532_429165),
    .in1(in_port_n),
    .in2(out_const_33));
  multi_read_cond_FU #(.BITSIZE_in1(1),
    .PORTSIZE_in1(2),
    .BITSIZE_out1(2)) fu_dot_product_428532_429204 (.out1(out_multi_read_cond_FU_45_i0_fu_dot_product_428532_429204),
    .in1({out_reg_5_reg_5,
      out_reg_4_reg_4}));
  lut_expr_FU #(.BITSIZE_in1(4),
    .BITSIZE_out1(1)) fu_dot_product_428532_429207 (.out1(out_lut_expr_FU_42_i0_fu_dot_product_428532_429207),
    .in1(out_const_28),
    .in2(out_ui_extract_bit_expr_FU_33_i0_fu_dot_product_428532_429165),
    .in3(out_lut_expr_FU_41_i0_fu_dot_product_428532_429263),
    .in4(1'b0),
    .in5(1'b0),
    .in6(1'b0),
    .in7(1'b0),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(4),
    .BITSIZE_out1(1)) fu_dot_product_428532_429210 (.out1(out_lut_expr_FU_44_i0_fu_dot_product_428532_429210),
    .in1(out_const_5),
    .in2(out_ui_lt_expr_FU_32_0_32_69_i0_fu_dot_product_428532_428778),
    .in3(out_lut_expr_FU_43_i0_fu_dot_product_428532_429267),
    .in4(1'b0),
    .in5(1'b0),
    .in6(1'b0),
    .in7(1'b0),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) fu_dot_product_428532_429248 (.out1(out_lut_expr_FU_36_i0_fu_dot_product_428532_429248),
    .in1(out_const_2),
    .in2(out_ui_extract_bit_expr_FU_2_i0_fu_dot_product_428532_429041),
    .in3(out_ui_extract_bit_expr_FU_3_i0_fu_dot_product_428532_429045),
    .in4(out_ui_extract_bit_expr_FU_4_i0_fu_dot_product_428532_429049),
    .in5(out_ui_extract_bit_expr_FU_5_i0_fu_dot_product_428532_429053),
    .in6(out_ui_extract_bit_expr_FU_6_i0_fu_dot_product_428532_429057),
    .in7(out_ui_extract_bit_expr_FU_7_i0_fu_dot_product_428532_429061),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(33),
    .BITSIZE_out1(1)) fu_dot_product_428532_429251 (.out1(out_lut_expr_FU_37_i0_fu_dot_product_428532_429251),
    .in1(out_const_7),
    .in2(out_ui_extract_bit_expr_FU_8_i0_fu_dot_product_428532_429065),
    .in3(out_ui_extract_bit_expr_FU_9_i0_fu_dot_product_428532_429069),
    .in4(out_ui_extract_bit_expr_FU_10_i0_fu_dot_product_428532_429073),
    .in5(out_ui_extract_bit_expr_FU_11_i0_fu_dot_product_428532_429077),
    .in6(out_ui_extract_bit_expr_FU_12_i0_fu_dot_product_428532_429081),
    .in7(out_lut_expr_FU_36_i0_fu_dot_product_428532_429248),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(33),
    .BITSIZE_out1(1)) fu_dot_product_428532_429254 (.out1(out_lut_expr_FU_38_i0_fu_dot_product_428532_429254),
    .in1(out_const_7),
    .in2(out_ui_extract_bit_expr_FU_13_i0_fu_dot_product_428532_429085),
    .in3(out_ui_extract_bit_expr_FU_14_i0_fu_dot_product_428532_429089),
    .in4(out_ui_extract_bit_expr_FU_15_i0_fu_dot_product_428532_429093),
    .in5(out_ui_extract_bit_expr_FU_16_i0_fu_dot_product_428532_429097),
    .in6(out_ui_extract_bit_expr_FU_17_i0_fu_dot_product_428532_429101),
    .in7(out_lut_expr_FU_37_i0_fu_dot_product_428532_429251),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(33),
    .BITSIZE_out1(1)) fu_dot_product_428532_429257 (.out1(out_lut_expr_FU_39_i0_fu_dot_product_428532_429257),
    .in1(out_const_7),
    .in2(out_ui_extract_bit_expr_FU_18_i0_fu_dot_product_428532_429105),
    .in3(out_ui_extract_bit_expr_FU_19_i0_fu_dot_product_428532_429109),
    .in4(out_ui_extract_bit_expr_FU_20_i0_fu_dot_product_428532_429113),
    .in5(out_ui_extract_bit_expr_FU_21_i0_fu_dot_product_428532_429117),
    .in6(out_ui_extract_bit_expr_FU_22_i0_fu_dot_product_428532_429121),
    .in7(out_lut_expr_FU_38_i0_fu_dot_product_428532_429254),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(33),
    .BITSIZE_out1(1)) fu_dot_product_428532_429260 (.out1(out_lut_expr_FU_40_i0_fu_dot_product_428532_429260),
    .in1(out_const_7),
    .in2(out_ui_extract_bit_expr_FU_23_i0_fu_dot_product_428532_429125),
    .in3(out_ui_extract_bit_expr_FU_24_i0_fu_dot_product_428532_429129),
    .in4(out_ui_extract_bit_expr_FU_25_i0_fu_dot_product_428532_429133),
    .in5(out_ui_extract_bit_expr_FU_26_i0_fu_dot_product_428532_429137),
    .in6(out_ui_extract_bit_expr_FU_27_i0_fu_dot_product_428532_429141),
    .in7(out_lut_expr_FU_39_i0_fu_dot_product_428532_429257),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(33),
    .BITSIZE_out1(1)) fu_dot_product_428532_429263 (.out1(out_lut_expr_FU_41_i0_fu_dot_product_428532_429263),
    .in1(out_const_7),
    .in2(out_ui_extract_bit_expr_FU_28_i0_fu_dot_product_428532_429145),
    .in3(out_ui_extract_bit_expr_FU_29_i0_fu_dot_product_428532_429149),
    .in4(out_ui_extract_bit_expr_FU_30_i0_fu_dot_product_428532_429153),
    .in5(out_ui_extract_bit_expr_FU_31_i0_fu_dot_product_428532_429157),
    .in6(out_ui_extract_bit_expr_FU_32_i0_fu_dot_product_428532_429161),
    .in7(out_lut_expr_FU_40_i0_fu_dot_product_428532_429260),
    .in8(1'b0),
    .in9(1'b0));
  lut_expr_FU #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) fu_dot_product_428532_429267 (.out1(out_lut_expr_FU_43_i0_fu_dot_product_428532_429267),
    .in1(out_const_2),
    .in2(out_ui_extract_bit_expr_FU_33_i0_fu_dot_product_428532_429165),
    .in3(out_lut_expr_FU_41_i0_fu_dot_product_428532_429263),
    .in4(1'b0),
    .in5(1'b0),
    .in6(1'b0),
    .in7(1'b0),
    .in8(1'b0),
    .in9(1'b0));
  register_SE #(.BITSIZE_in1(2),
    .BITSIZE_out1(2)) reg_0 (.out1(out_reg_0_reg_0),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_bit_and_expr_FU_8_0_8_62_i0_fu_dot_product_428532_428568),
    .wenable(wrenable_reg_0));
  register_SE #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) reg_1 (.out1(out_reg_1_reg_1),
    .clock(clock),
    .reset(reset),
    .in1(out_UUdata_converter_FU_35_i0_fu_dot_product_428532_428737),
    .wenable(wrenable_reg_1));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_10 (.out1(out_reg_10_reg_10),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i2_fu_dot_product_428532_428636),
    .wenable(wrenable_reg_10));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_11 (.out1(out_reg_11_reg_11),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i3_fu_dot_product_428532_428646),
    .wenable(wrenable_reg_11));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_12 (.out1(out_reg_12_reg_12),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i4_fu_dot_product_428532_428660),
    .wenable(wrenable_reg_12));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_13 (.out1(out_reg_13_reg_13),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i5_fu_dot_product_428532_428666),
    .wenable(wrenable_reg_13));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_14 (.out1(out_reg_14_reg_14),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i6_fu_dot_product_428532_428676),
    .wenable(wrenable_reg_14));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_15 (.out1(out_reg_15_reg_15),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i7_fu_dot_product_428532_428685),
    .wenable(wrenable_reg_15));
  register_SE #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) reg_16 (.out1(out_reg_16_reg_16),
    .clock(clock),
    .reset(reset),
    .in1(out_UUdata_converter_FU_54_i0_fu_dot_product_428532_428741),
    .wenable(wrenable_reg_16));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_17 (.out1(out_reg_17_reg_17),
    .clock(clock),
    .reset(reset),
    .in1(out_BMEMORY_CTRL_60_i0_BMEMORY_CTRL_60_i0),
    .wenable(wrenable_reg_17));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_18 (.out1(out_reg_18_reg_18),
    .clock(clock),
    .reset(reset),
    .in1(out_BMEMORY_CTRL_60_i0_BMEMORY_CTRL_60_i0),
    .wenable(wrenable_reg_18));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_19 (.out1(out_reg_19_reg_19),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_2_70_i0_ui_mult_expr_FU_32_32_32_2_70_i0),
    .wenable(wrenable_reg_19));
  register_SE #(.BITSIZE_in1(30),
    .BITSIZE_out1(30)) reg_2 (.out1(out_reg_2_reg_2),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_rshift_expr_FU_32_0_32_77_i1_fu_dot_product_428532_428849),
    .wenable(wrenable_reg_2));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_20 (.out1(out_reg_20_reg_20),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_2_70_i0_ui_mult_expr_FU_32_32_32_2_70_i0),
    .wenable(wrenable_reg_20));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_21 (.out1(out_reg_21_reg_21),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_2_70_i0_ui_mult_expr_FU_32_32_32_2_70_i0),
    .wenable(wrenable_reg_21));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_22 (.out1(out_reg_22_reg_22),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_2_70_i0_ui_mult_expr_FU_32_32_32_2_70_i0),
    .wenable(wrenable_reg_22));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_23 (.out1(out_reg_23_reg_23),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_plus_expr_FU_32_32_32_74_i1_fu_dot_product_428532_428649),
    .wenable(wrenable_reg_23));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_24 (.out1(out_reg_24_reg_24),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_ternary_plus_expr_FU_32_32_32_32_78_i0_fu_dot_product_428532_428590),
    .wenable(wrenable_reg_24));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_25 (.out1(out_reg_25_reg_25),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_88_reg_25_0_0_0),
    .wenable(wrenable_reg_25));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_26 (.out1(out_reg_26_reg_26),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_89_reg_26_0_0_1),
    .wenable(wrenable_reg_26));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_27 (.out1(out_reg_27_reg_27),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_90_reg_27_0_0_0),
    .wenable(wrenable_reg_27));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_28 (.out1(out_reg_28_reg_28),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_91_reg_28_0_0_0),
    .wenable(wrenable_reg_28));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_29 (.out1(out_reg_29_reg_29),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i8_fu_dot_product_428532_428703),
    .wenable(wrenable_reg_29));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_3 (.out1(out_reg_3_reg_3),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_93_reg_3_0_0_0),
    .wenable(wrenable_reg_3));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_30 (.out1(out_reg_30_reg_30),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i9_fu_dot_product_428532_428734),
    .wenable(wrenable_reg_30));
  register_SE #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) reg_31 (.out1(out_reg_31_reg_31),
    .clock(clock),
    .reset(reset),
    .in1(out_UUdata_converter_FU_58_i0_fu_dot_product_428532_428747),
    .wenable(wrenable_reg_31));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_32 (.out1(out_reg_32_reg_32),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_plus_expr_FU_32_32_32_74_i2_fu_dot_product_428532_428689),
    .wenable(wrenable_reg_32));
  register_STD #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) reg_4 (.out1(out_reg_4_reg_4),
    .clock(clock),
    .reset(reset),
    .in1(out_lut_expr_FU_42_i0_fu_dot_product_428532_429207),
    .wenable(wrenable_reg_4));
  register_STD #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) reg_5 (.out1(out_reg_5_reg_5),
    .clock(clock),
    .reset(reset),
    .in1(out_lut_expr_FU_44_i0_fu_dot_product_428532_429210),
    .wenable(wrenable_reg_5));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_6 (.out1(out_reg_6_reg_6),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_99_reg_6_0_0_0),
    .wenable(wrenable_reg_6));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_7 (.out1(out_reg_7_reg_7),
    .clock(clock),
    .reset(reset),
    .in1(out_MUX_100_reg_7_0_0_0),
    .wenable(wrenable_reg_7));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_8 (.out1(out_reg_8_reg_8),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i0_fu_dot_product_428532_428607),
    .wenable(wrenable_reg_8));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_9 (.out1(out_reg_9_reg_9),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_32_32_75_i1_fu_dot_product_428532_428624),
    .wenable(wrenable_reg_9));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(2)) ui_mult_expr_FU_32_32_32_2_70_i0 (.out1(out_ui_mult_expr_FU_32_32_32_2_70_i0_ui_mult_expr_FU_32_32_32_2_70_i0),
    .clock(clock),
    .in1(out_reg_17_reg_17),
    .in2(out_reg_18_reg_18));
  // io-signal post fix
  assign return_port = out_MUX_10_gimple_return_FU_46_i0_0_0_1;
  assign Mout_oe_ram = sig_out_bus_mergerMout_oe_ram3_;
  assign Mout_we_ram = sig_out_bus_mergerMout_we_ram4_;
  assign Mout_addr_ram = sig_out_bus_mergerMout_addr_ram1_;
  assign Mout_Wdata_ram = sig_out_bus_mergerMout_Wdata_ram0_;
  assign Mout_data_ram_size = sig_out_bus_mergerMout_data_ram_size2_;
  assign OUT_CONDITION_dot_product_428532_428738 = out_read_cond_FU_51_i0_fu_dot_product_428532_428738;
  assign OUT_CONDITION_dot_product_428532_428742 = out_read_cond_FU_55_i0_fu_dot_product_428532_428742;
  assign OUT_CONDITION_dot_product_428532_428748 = out_read_cond_FU_59_i0_fu_dot_product_428532_428748;
  assign OUT_MULTIIF_dot_product_428532_429204 = out_multi_read_cond_FU_45_i0_fu_dot_product_428532_429204;

endmodule

// FSM based controller description for dot_product
// This component has been derived from the input source code and so it does not fall under the copyright of PandA framework, but it follows the input source code copyright, and may be aggregated with components of the BAMBU/PANDA IP LIBRARY.
// Author(s): Component automatically generated by bambu
// License: THIS COMPONENT IS PROVIDED "AS IS" AND WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTIES OF MERCHANTIBILITY AND FITNESS FOR A PARTICULAR PURPOSE.
`timescale 1ns / 1ps
module controller_dot_product(done_port,
  fuselector_BMEMORY_CTRL_60_i0_LOAD,
  fuselector_BMEMORY_CTRL_60_i0_STORE,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2,
  selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0,
  selector_MUX_100_reg_7_0_0_0,
  selector_MUX_10_gimple_return_FU_46_i0_0_0_0,
  selector_MUX_10_gimple_return_FU_46_i0_0_0_1,
  selector_MUX_88_reg_25_0_0_0,
  selector_MUX_89_reg_26_0_0_0,
  selector_MUX_89_reg_26_0_0_1,
  selector_MUX_90_reg_27_0_0_0,
  selector_MUX_91_reg_28_0_0_0,
  selector_MUX_93_reg_3_0_0_0,
  selector_MUX_99_reg_6_0_0_0,
  wrenable_reg_0,
  wrenable_reg_1,
  wrenable_reg_10,
  wrenable_reg_11,
  wrenable_reg_12,
  wrenable_reg_13,
  wrenable_reg_14,
  wrenable_reg_15,
  wrenable_reg_16,
  wrenable_reg_17,
  wrenable_reg_18,
  wrenable_reg_19,
  wrenable_reg_2,
  wrenable_reg_20,
  wrenable_reg_21,
  wrenable_reg_22,
  wrenable_reg_23,
  wrenable_reg_24,
  wrenable_reg_25,
  wrenable_reg_26,
  wrenable_reg_27,
  wrenable_reg_28,
  wrenable_reg_29,
  wrenable_reg_3,
  wrenable_reg_30,
  wrenable_reg_31,
  wrenable_reg_32,
  wrenable_reg_4,
  wrenable_reg_5,
  wrenable_reg_6,
  wrenable_reg_7,
  wrenable_reg_8,
  wrenable_reg_9,
  OUT_CONDITION_dot_product_428532_428738,
  OUT_CONDITION_dot_product_428532_428742,
  OUT_CONDITION_dot_product_428532_428748,
  OUT_MULTIIF_dot_product_428532_429204,
  clock,
  reset,
  start_port);
  // IN
  input OUT_CONDITION_dot_product_428532_428738;
  input OUT_CONDITION_dot_product_428532_428742;
  input OUT_CONDITION_dot_product_428532_428748;
  input [1:0] OUT_MULTIIF_dot_product_428532_429204;
  input clock;
  input reset;
  input start_port;
  // OUT
  output done_port;
  output fuselector_BMEMORY_CTRL_60_i0_LOAD;
  output fuselector_BMEMORY_CTRL_60_i0_STORE;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2;
  output selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0;
  output selector_MUX_100_reg_7_0_0_0;
  output selector_MUX_10_gimple_return_FU_46_i0_0_0_0;
  output selector_MUX_10_gimple_return_FU_46_i0_0_0_1;
  output selector_MUX_88_reg_25_0_0_0;
  output selector_MUX_89_reg_26_0_0_0;
  output selector_MUX_89_reg_26_0_0_1;
  output selector_MUX_90_reg_27_0_0_0;
  output selector_MUX_91_reg_28_0_0_0;
  output selector_MUX_93_reg_3_0_0_0;
  output selector_MUX_99_reg_6_0_0_0;
  output wrenable_reg_0;
  output wrenable_reg_1;
  output wrenable_reg_10;
  output wrenable_reg_11;
  output wrenable_reg_12;
  output wrenable_reg_13;
  output wrenable_reg_14;
  output wrenable_reg_15;
  output wrenable_reg_16;
  output wrenable_reg_17;
  output wrenable_reg_18;
  output wrenable_reg_19;
  output wrenable_reg_2;
  output wrenable_reg_20;
  output wrenable_reg_21;
  output wrenable_reg_22;
  output wrenable_reg_23;
  output wrenable_reg_24;
  output wrenable_reg_25;
  output wrenable_reg_26;
  output wrenable_reg_27;
  output wrenable_reg_28;
  output wrenable_reg_29;
  output wrenable_reg_3;
  output wrenable_reg_30;
  output wrenable_reg_31;
  output wrenable_reg_32;
  output wrenable_reg_4;
  output wrenable_reg_5;
  output wrenable_reg_6;
  output wrenable_reg_7;
  output wrenable_reg_8;
  output wrenable_reg_9;
  parameter [29:0] S_0 = 30'b000000000000000000000000000001,
    S_1 = 30'b000000000000000000000000000010,
    S_3 = 30'b000000000000000000000000001000,
    S_4 = 30'b000000000000000000000000010000,
    S_5 = 30'b000000000000000000000000100000,
    S_6 = 30'b000000000000000000000001000000,
    S_7 = 30'b000000000000000000000010000000,
    S_8 = 30'b000000000000000000000100000000,
    S_9 = 30'b000000000000000000001000000000,
    S_10 = 30'b000000000000000000010000000000,
    S_11 = 30'b000000000000000000100000000000,
    S_12 = 30'b000000000000000001000000000000,
    S_13 = 30'b000000000000000010000000000000,
    S_14 = 30'b000000000000000100000000000000,
    S_15 = 30'b000000000000001000000000000000,
    S_16 = 30'b000000000000010000000000000000,
    S_17 = 30'b000000000000100000000000000000,
    S_18 = 30'b000000000001000000000000000000,
    S_2 = 30'b000000000000000000000000000100,
    S_28 = 30'b010000000000000000000000000000,
    S_19 = 30'b000000000010000000000000000000,
    S_20 = 30'b000000000100000000000000000000,
    S_21 = 30'b000000001000000000000000000000,
    S_22 = 30'b000000010000000000000000000000,
    S_23 = 30'b000000100000000000000000000000,
    S_24 = 30'b000001000000000000000000000000,
    S_25 = 30'b000010000000000000000000000000,
    S_26 = 30'b000100000000000000000000000000,
    S_29 = 30'b100000000000000000000000000000,
    S_27 = 30'b001000000000000000000000000000;
  reg [29:0] _present_state=S_0, _next_state;
  reg done_port;
  reg fuselector_BMEMORY_CTRL_60_i0_LOAD;
  reg fuselector_BMEMORY_CTRL_60_i0_STORE;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2;
  reg selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0;
  reg selector_MUX_100_reg_7_0_0_0;
  reg selector_MUX_10_gimple_return_FU_46_i0_0_0_0;
  reg selector_MUX_10_gimple_return_FU_46_i0_0_0_1;
  reg selector_MUX_88_reg_25_0_0_0;
  reg selector_MUX_89_reg_26_0_0_0;
  reg selector_MUX_89_reg_26_0_0_1;
  reg selector_MUX_90_reg_27_0_0_0;
  reg selector_MUX_91_reg_28_0_0_0;
  reg selector_MUX_93_reg_3_0_0_0;
  reg selector_MUX_99_reg_6_0_0_0;
  reg wrenable_reg_0;
  reg wrenable_reg_1;
  reg wrenable_reg_10;
  reg wrenable_reg_11;
  reg wrenable_reg_12;
  reg wrenable_reg_13;
  reg wrenable_reg_14;
  reg wrenable_reg_15;
  reg wrenable_reg_16;
  reg wrenable_reg_17;
  reg wrenable_reg_18;
  reg wrenable_reg_19;
  reg wrenable_reg_2;
  reg wrenable_reg_20;
  reg wrenable_reg_21;
  reg wrenable_reg_22;
  reg wrenable_reg_23;
  reg wrenable_reg_24;
  reg wrenable_reg_25;
  reg wrenable_reg_26;
  reg wrenable_reg_27;
  reg wrenable_reg_28;
  reg wrenable_reg_29;
  reg wrenable_reg_3;
  reg wrenable_reg_30;
  reg wrenable_reg_31;
  reg wrenable_reg_32;
  reg wrenable_reg_4;
  reg wrenable_reg_5;
  reg wrenable_reg_6;
  reg wrenable_reg_7;
  reg wrenable_reg_8;
  reg wrenable_reg_9;
  
  always @(posedge clock)
    if (reset == 1'b0) _present_state <= S_0;
    else _present_state <= _next_state;
  
  always @(*)
  begin
    done_port = 1'b0;
    fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b0;
    fuselector_BMEMORY_CTRL_60_i0_STORE = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2 = 1'b0;
    selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0 = 1'b0;
    selector_MUX_100_reg_7_0_0_0 = 1'b0;
    selector_MUX_10_gimple_return_FU_46_i0_0_0_0 = 1'b0;
    selector_MUX_10_gimple_return_FU_46_i0_0_0_1 = 1'b0;
    selector_MUX_88_reg_25_0_0_0 = 1'b0;
    selector_MUX_89_reg_26_0_0_0 = 1'b0;
    selector_MUX_89_reg_26_0_0_1 = 1'b0;
    selector_MUX_90_reg_27_0_0_0 = 1'b0;
    selector_MUX_91_reg_28_0_0_0 = 1'b0;
    selector_MUX_93_reg_3_0_0_0 = 1'b0;
    selector_MUX_99_reg_6_0_0_0 = 1'b0;
    wrenable_reg_0 = 1'b0;
    wrenable_reg_1 = 1'b0;
    wrenable_reg_10 = 1'b0;
    wrenable_reg_11 = 1'b0;
    wrenable_reg_12 = 1'b0;
    wrenable_reg_13 = 1'b0;
    wrenable_reg_14 = 1'b0;
    wrenable_reg_15 = 1'b0;
    wrenable_reg_16 = 1'b0;
    wrenable_reg_17 = 1'b0;
    wrenable_reg_18 = 1'b0;
    wrenable_reg_19 = 1'b0;
    wrenable_reg_2 = 1'b0;
    wrenable_reg_20 = 1'b0;
    wrenable_reg_21 = 1'b0;
    wrenable_reg_22 = 1'b0;
    wrenable_reg_23 = 1'b0;
    wrenable_reg_24 = 1'b0;
    wrenable_reg_25 = 1'b0;
    wrenable_reg_26 = 1'b0;
    wrenable_reg_27 = 1'b0;
    wrenable_reg_28 = 1'b0;
    wrenable_reg_29 = 1'b0;
    wrenable_reg_3 = 1'b0;
    wrenable_reg_30 = 1'b0;
    wrenable_reg_31 = 1'b0;
    wrenable_reg_32 = 1'b0;
    wrenable_reg_4 = 1'b0;
    wrenable_reg_5 = 1'b0;
    wrenable_reg_6 = 1'b0;
    wrenable_reg_7 = 1'b0;
    wrenable_reg_8 = 1'b0;
    wrenable_reg_9 = 1'b0;
    case (_present_state)
      S_0 :
        if(start_port == 1'b1)
        begin
          selector_MUX_93_reg_3_0_0_0 = 1'b1;
          wrenable_reg_0 = 1'b1;
          wrenable_reg_1 = 1'b1;
          wrenable_reg_2 = 1'b1;
          wrenable_reg_3 = 1'b1;
          wrenable_reg_4 = 1'b1;
          wrenable_reg_5 = 1'b1;
          _next_state = S_1;
        end
        else
        begin
          _next_state = S_0;
        end
      S_1 :
        begin
          selector_MUX_89_reg_26_0_0_1 = 1'b1;
          wrenable_reg_25 = 1'b1;
          wrenable_reg_26 = 1'b1;
          wrenable_reg_3 = 1'b1;
          wrenable_reg_6 = 1'b1;
          wrenable_reg_7 = 1'b1;
          casez (OUT_MULTIIF_dot_product_428532_429204)
            2'b?1 :
              begin
                _next_state = S_27;
                done_port = 1'b1;
                selector_MUX_89_reg_26_0_0_1 = 1'b0;
                wrenable_reg_25 = 1'b0;
                wrenable_reg_26 = 1'b0;
                wrenable_reg_3 = 1'b0;
                wrenable_reg_6 = 1'b0;
                wrenable_reg_7 = 1'b0;
              end
            2'b10 :
              begin
                _next_state = S_2;
                wrenable_reg_6 = 1'b0;
                wrenable_reg_7 = 1'b0;
              end
            default:
              begin
                _next_state = S_3;
                selector_MUX_89_reg_26_0_0_1 = 1'b0;
                wrenable_reg_25 = 1'b0;
                wrenable_reg_26 = 1'b0;
                wrenable_reg_3 = 1'b0;
              end
          endcase
        end
      S_3 :
        begin
          selector_MUX_100_reg_7_0_0_0 = 1'b1;
          wrenable_reg_10 = 1'b1;
          wrenable_reg_11 = 1'b1;
          wrenable_reg_12 = 1'b1;
          wrenable_reg_13 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_16 = 1'b1;
          wrenable_reg_7 = 1'b1;
          wrenable_reg_8 = 1'b1;
          wrenable_reg_9 = 1'b1;
          _next_state = S_4;
        end
      S_4 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0 = 1'b1;
          _next_state = S_5;
        end
      S_5 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0 = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0 = 1'b1;
          wrenable_reg_17 = 1'b1;
          _next_state = S_6;
        end
      S_6 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2 = 1'b1;
          wrenable_reg_18 = 1'b1;
          _next_state = S_7;
        end
      S_7 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4 = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2 = 1'b1;
          wrenable_reg_17 = 1'b1;
          _next_state = S_8;
        end
      S_8 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0 = 1'b1;
          wrenable_reg_18 = 1'b1;
          _next_state = S_9;
        end
      S_9 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3 = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0 = 1'b1;
          wrenable_reg_17 = 1'b1;
          wrenable_reg_19 = 1'b1;
          _next_state = S_10;
        end
      S_10 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1 = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0 = 1'b1;
          wrenable_reg_18 = 1'b1;
          _next_state = S_11;
        end
      S_11 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2 = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1 = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0 = 1'b1;
          wrenable_reg_17 = 1'b1;
          wrenable_reg_20 = 1'b1;
          _next_state = S_12;
        end
      S_12 :
        begin
          wrenable_reg_18 = 1'b1;
          _next_state = S_13;
        end
      S_13 :
        begin
          wrenable_reg_21 = 1'b1;
          _next_state = S_14;
        end
      S_14 :
        begin
          _next_state = S_15;
        end
      S_15 :
        begin
          wrenable_reg_22 = 1'b1;
          _next_state = S_16;
        end
      S_16 :
        begin
          wrenable_reg_23 = 1'b1;
          _next_state = S_17;
        end
      S_17 :
        begin
          wrenable_reg_24 = 1'b1;
          _next_state = S_18;
        end
      S_18 :
        begin
          selector_MUX_88_reg_25_0_0_0 = 1'b1;
          selector_MUX_89_reg_26_0_0_0 = 1'b1;
          selector_MUX_99_reg_6_0_0_0 = 1'b1;
          wrenable_reg_25 = 1'b1;
          wrenable_reg_26 = 1'b1;
          wrenable_reg_6 = 1'b1;
          if (OUT_CONDITION_dot_product_428532_428742 == 1'b1)
            begin
              _next_state = S_2;
              selector_MUX_99_reg_6_0_0_0 = 1'b0;
              wrenable_reg_6 = 1'b0;
            end
          else
            begin
              _next_state = S_3;
              selector_MUX_88_reg_25_0_0_0 = 1'b0;
              selector_MUX_89_reg_26_0_0_0 = 1'b0;
              wrenable_reg_25 = 1'b0;
              wrenable_reg_26 = 1'b0;
            end
        end
      S_2 :
        begin
          selector_MUX_90_reg_27_0_0_0 = 1'b1;
          wrenable_reg_27 = 1'b1;
          wrenable_reg_28 = 1'b1;
          if (OUT_CONDITION_dot_product_428532_428738 == 1'b0)
            begin
              _next_state = S_19;
            end
          else
            begin
              _next_state = S_28;
              done_port = 1'b1;
              selector_MUX_90_reg_27_0_0_0 = 1'b0;
              wrenable_reg_27 = 1'b0;
              wrenable_reg_28 = 1'b0;
            end
        end
      S_28 :
        begin
          _next_state = S_0;
        end
      S_19 :
        begin
          selector_MUX_91_reg_28_0_0_0 = 1'b1;
          wrenable_reg_27 = 1'b1;
          wrenable_reg_28 = 1'b1;
          wrenable_reg_29 = 1'b1;
          wrenable_reg_30 = 1'b1;
          wrenable_reg_31 = 1'b1;
          _next_state = S_20;
        end
      S_20 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          _next_state = S_21;
        end
      S_21 :
        begin
          fuselector_BMEMORY_CTRL_60_i0_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1 = 1'b1;
          wrenable_reg_17 = 1'b1;
          _next_state = S_22;
        end
      S_22 :
        begin
          wrenable_reg_18 = 1'b1;
          _next_state = S_23;
        end
      S_23 :
        begin
          _next_state = S_24;
        end
      S_24 :
        begin
          _next_state = S_25;
        end
      S_25 :
        begin
          wrenable_reg_19 = 1'b1;
          _next_state = S_26;
        end
      S_26 :
        begin
          wrenable_reg_26 = 1'b1;
          wrenable_reg_32 = 1'b1;
          if (OUT_CONDITION_dot_product_428532_428748 == 1'b0)
            begin
              _next_state = S_19;
              wrenable_reg_32 = 1'b0;
            end
          else
            begin
              _next_state = S_29;
              done_port = 1'b1;
              wrenable_reg_26 = 1'b0;
            end
        end
      S_29 :
        begin
          selector_MUX_10_gimple_return_FU_46_i0_0_0_0 = 1'b1;
          _next_state = S_0;
        end
      S_27 :
        begin
          selector_MUX_10_gimple_return_FU_46_i0_0_0_1 = 1'b1;
          _next_state = S_0;
        end
      default :
        begin
          _next_state = S_0;
        end
    endcase
  end
endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Marco Lattuada <marco.lattuada@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module flipflop_AR(clock,
  reset,
  in1,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_out1=1;
  // IN
  input clock;
  input reset;
  input in1;
  // OUT
  output out1;
  
  reg reg_out1 =0;
  assign out1 = reg_out1;
  always @(posedge clock or negedge reset)
    if (reset == 1'b0)
      reg_out1 <= {BITSIZE_out1{1'b0}};
    else
      reg_out1 <= in1;
endmodule

// Top component for dot_product
// This component has been derived from the input source code and so it does not fall under the copyright of PandA framework, but it follows the input source code copyright, and may be aggregated with components of the BAMBU/PANDA IP LIBRARY.
// Author(s): Component automatically generated by bambu
// License: THIS COMPONENT IS PROVIDED "AS IS" AND WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTIES OF MERCHANTIBILITY AND FITNESS FOR A PARTICULAR PURPOSE.
`timescale 1ns / 1ps
module _dot_product(clock,
  reset,
  start_port,
  done_port,
  a,
  b,
  n,
  return_port,
  M_Rdata_ram,
  M_DataRdy,
  Min_oe_ram,
  Min_we_ram,
  Min_addr_ram,
  Min_Wdata_ram,
  Min_data_ram_size,
  Mout_oe_ram,
  Mout_we_ram,
  Mout_addr_ram,
  Mout_Wdata_ram,
  Mout_data_ram_size);
  // IN
  input clock;
  input reset;
  input start_port;
  input [31:0] a;
  input [31:0] b;
  input [31:0] n;
  input [31:0] M_Rdata_ram;
  input M_DataRdy;
  input Min_oe_ram;
  input Min_we_ram;
  input [31:0] Min_addr_ram;
  input [31:0] Min_Wdata_ram;
  input [5:0] Min_data_ram_size;
  // OUT
  output done_port;
  output [31:0] return_port;
  output Mout_oe_ram;
  output Mout_we_ram;
  output [31:0] Mout_addr_ram;
  output [31:0] Mout_Wdata_ram;
  output [5:0] Mout_data_ram_size;
  // Component and signal declarations
  wire OUT_CONDITION_dot_product_428532_428738;
  wire OUT_CONDITION_dot_product_428532_428742;
  wire OUT_CONDITION_dot_product_428532_428748;
  wire [1:0] OUT_MULTIIF_dot_product_428532_429204;
  wire done_delayed_REG_signal_in;
  wire done_delayed_REG_signal_out;
  wire fuselector_BMEMORY_CTRL_60_i0_LOAD;
  wire fuselector_BMEMORY_CTRL_60_i0_STORE;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2;
  wire selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0;
  wire selector_MUX_100_reg_7_0_0_0;
  wire selector_MUX_10_gimple_return_FU_46_i0_0_0_0;
  wire selector_MUX_10_gimple_return_FU_46_i0_0_0_1;
  wire selector_MUX_88_reg_25_0_0_0;
  wire selector_MUX_89_reg_26_0_0_0;
  wire selector_MUX_89_reg_26_0_0_1;
  wire selector_MUX_90_reg_27_0_0_0;
  wire selector_MUX_91_reg_28_0_0_0;
  wire selector_MUX_93_reg_3_0_0_0;
  wire selector_MUX_99_reg_6_0_0_0;
  wire wrenable_reg_0;
  wire wrenable_reg_1;
  wire wrenable_reg_10;
  wire wrenable_reg_11;
  wire wrenable_reg_12;
  wire wrenable_reg_13;
  wire wrenable_reg_14;
  wire wrenable_reg_15;
  wire wrenable_reg_16;
  wire wrenable_reg_17;
  wire wrenable_reg_18;
  wire wrenable_reg_19;
  wire wrenable_reg_2;
  wire wrenable_reg_20;
  wire wrenable_reg_21;
  wire wrenable_reg_22;
  wire wrenable_reg_23;
  wire wrenable_reg_24;
  wire wrenable_reg_25;
  wire wrenable_reg_26;
  wire wrenable_reg_27;
  wire wrenable_reg_28;
  wire wrenable_reg_29;
  wire wrenable_reg_3;
  wire wrenable_reg_30;
  wire wrenable_reg_31;
  wire wrenable_reg_32;
  wire wrenable_reg_4;
  wire wrenable_reg_5;
  wire wrenable_reg_6;
  wire wrenable_reg_7;
  wire wrenable_reg_8;
  wire wrenable_reg_9;
  
  controller_dot_product Controller_i (.done_port(done_delayed_REG_signal_in),
    .fuselector_BMEMORY_CTRL_60_i0_LOAD(fuselector_BMEMORY_CTRL_60_i0_LOAD),
    .fuselector_BMEMORY_CTRL_60_i0_STORE(fuselector_BMEMORY_CTRL_60_i0_STORE),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0(selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0),
    .selector_MUX_100_reg_7_0_0_0(selector_MUX_100_reg_7_0_0_0),
    .selector_MUX_10_gimple_return_FU_46_i0_0_0_0(selector_MUX_10_gimple_return_FU_46_i0_0_0_0),
    .selector_MUX_10_gimple_return_FU_46_i0_0_0_1(selector_MUX_10_gimple_return_FU_46_i0_0_0_1),
    .selector_MUX_88_reg_25_0_0_0(selector_MUX_88_reg_25_0_0_0),
    .selector_MUX_89_reg_26_0_0_0(selector_MUX_89_reg_26_0_0_0),
    .selector_MUX_89_reg_26_0_0_1(selector_MUX_89_reg_26_0_0_1),
    .selector_MUX_90_reg_27_0_0_0(selector_MUX_90_reg_27_0_0_0),
    .selector_MUX_91_reg_28_0_0_0(selector_MUX_91_reg_28_0_0_0),
    .selector_MUX_93_reg_3_0_0_0(selector_MUX_93_reg_3_0_0_0),
    .selector_MUX_99_reg_6_0_0_0(selector_MUX_99_reg_6_0_0_0),
    .wrenable_reg_0(wrenable_reg_0),
    .wrenable_reg_1(wrenable_reg_1),
    .wrenable_reg_10(wrenable_reg_10),
    .wrenable_reg_11(wrenable_reg_11),
    .wrenable_reg_12(wrenable_reg_12),
    .wrenable_reg_13(wrenable_reg_13),
    .wrenable_reg_14(wrenable_reg_14),
    .wrenable_reg_15(wrenable_reg_15),
    .wrenable_reg_16(wrenable_reg_16),
    .wrenable_reg_17(wrenable_reg_17),
    .wrenable_reg_18(wrenable_reg_18),
    .wrenable_reg_19(wrenable_reg_19),
    .wrenable_reg_2(wrenable_reg_2),
    .wrenable_reg_20(wrenable_reg_20),
    .wrenable_reg_21(wrenable_reg_21),
    .wrenable_reg_22(wrenable_reg_22),
    .wrenable_reg_23(wrenable_reg_23),
    .wrenable_reg_24(wrenable_reg_24),
    .wrenable_reg_25(wrenable_reg_25),
    .wrenable_reg_26(wrenable_reg_26),
    .wrenable_reg_27(wrenable_reg_27),
    .wrenable_reg_28(wrenable_reg_28),
    .wrenable_reg_29(wrenable_reg_29),
    .wrenable_reg_3(wrenable_reg_3),
    .wrenable_reg_30(wrenable_reg_30),
    .wrenable_reg_31(wrenable_reg_31),
    .wrenable_reg_32(wrenable_reg_32),
    .wrenable_reg_4(wrenable_reg_4),
    .wrenable_reg_5(wrenable_reg_5),
    .wrenable_reg_6(wrenable_reg_6),
    .wrenable_reg_7(wrenable_reg_7),
    .wrenable_reg_8(wrenable_reg_8),
    .wrenable_reg_9(wrenable_reg_9),
    .OUT_CONDITION_dot_product_428532_428738(OUT_CONDITION_dot_product_428532_428738),
    .OUT_CONDITION_dot_product_428532_428742(OUT_CONDITION_dot_product_428532_428742),
    .OUT_CONDITION_dot_product_428532_428748(OUT_CONDITION_dot_product_428532_428748),
    .OUT_MULTIIF_dot_product_428532_429204(OUT_MULTIIF_dot_product_428532_429204),
    .clock(clock),
    .reset(reset),
    .start_port(start_port));
  datapath_dot_product Datapath_i (.return_port(return_port),
    .Mout_oe_ram(Mout_oe_ram),
    .Mout_we_ram(Mout_we_ram),
    .Mout_addr_ram(Mout_addr_ram),
    .Mout_Wdata_ram(Mout_Wdata_ram),
    .Mout_data_ram_size(Mout_data_ram_size),
    .OUT_CONDITION_dot_product_428532_428738(OUT_CONDITION_dot_product_428532_428738),
    .OUT_CONDITION_dot_product_428532_428742(OUT_CONDITION_dot_product_428532_428742),
    .OUT_CONDITION_dot_product_428532_428748(OUT_CONDITION_dot_product_428532_428748),
    .OUT_MULTIIF_dot_product_428532_429204(OUT_MULTIIF_dot_product_428532_429204),
    .clock(clock),
    .reset(reset),
    .in_port_a(a),
    .in_port_b(b),
    .in_port_n(n),
    .M_Rdata_ram(M_Rdata_ram),
    .M_DataRdy(M_DataRdy),
    .Min_oe_ram(Min_oe_ram),
    .Min_we_ram(Min_we_ram),
    .Min_addr_ram(Min_addr_ram),
    .Min_Wdata_ram(Min_Wdata_ram),
    .Min_data_ram_size(Min_data_ram_size),
    .fuselector_BMEMORY_CTRL_60_i0_LOAD(fuselector_BMEMORY_CTRL_60_i0_LOAD),
    .fuselector_BMEMORY_CTRL_60_i0_STORE(fuselector_BMEMORY_CTRL_60_i0_STORE),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_0),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_1),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_2),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_3),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4(selector_MUX_0_BMEMORY_CTRL_60_i0_1_0_4),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_0),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_1),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2(selector_MUX_0_BMEMORY_CTRL_60_i0_1_1_2),
    .selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0(selector_MUX_0_BMEMORY_CTRL_60_i0_1_2_0),
    .selector_MUX_100_reg_7_0_0_0(selector_MUX_100_reg_7_0_0_0),
    .selector_MUX_10_gimple_return_FU_46_i0_0_0_0(selector_MUX_10_gimple_return_FU_46_i0_0_0_0),
    .selector_MUX_10_gimple_return_FU_46_i0_0_0_1(selector_MUX_10_gimple_return_FU_46_i0_0_0_1),
    .selector_MUX_88_reg_25_0_0_0(selector_MUX_88_reg_25_0_0_0),
    .selector_MUX_89_reg_26_0_0_0(selector_MUX_89_reg_26_0_0_0),
    .selector_MUX_89_reg_26_0_0_1(selector_MUX_89_reg_26_0_0_1),
    .selector_MUX_90_reg_27_0_0_0(selector_MUX_90_reg_27_0_0_0),
    .selector_MUX_91_reg_28_0_0_0(selector_MUX_91_reg_28_0_0_0),
    .selector_MUX_93_reg_3_0_0_0(selector_MUX_93_reg_3_0_0_0),
    .selector_MUX_99_reg_6_0_0_0(selector_MUX_99_reg_6_0_0_0),
    .wrenable_reg_0(wrenable_reg_0),
    .wrenable_reg_1(wrenable_reg_1),
    .wrenable_reg_10(wrenable_reg_10),
    .wrenable_reg_11(wrenable_reg_11),
    .wrenable_reg_12(wrenable_reg_12),
    .wrenable_reg_13(wrenable_reg_13),
    .wrenable_reg_14(wrenable_reg_14),
    .wrenable_reg_15(wrenable_reg_15),
    .wrenable_reg_16(wrenable_reg_16),
    .wrenable_reg_17(wrenable_reg_17),
    .wrenable_reg_18(wrenable_reg_18),
    .wrenable_reg_19(wrenable_reg_19),
    .wrenable_reg_2(wrenable_reg_2),
    .wrenable_reg_20(wrenable_reg_20),
    .wrenable_reg_21(wrenable_reg_21),
    .wrenable_reg_22(wrenable_reg_22),
    .wrenable_reg_23(wrenable_reg_23),
    .wrenable_reg_24(wrenable_reg_24),
    .wrenable_reg_25(wrenable_reg_25),
    .wrenable_reg_26(wrenable_reg_26),
    .wrenable_reg_27(wrenable_reg_27),
    .wrenable_reg_28(wrenable_reg_28),
    .wrenable_reg_29(wrenable_reg_29),
    .wrenable_reg_3(wrenable_reg_3),
    .wrenable_reg_30(wrenable_reg_30),
    .wrenable_reg_31(wrenable_reg_31),
    .wrenable_reg_32(wrenable_reg_32),
    .wrenable_reg_4(wrenable_reg_4),
    .wrenable_reg_5(wrenable_reg_5),
    .wrenable_reg_6(wrenable_reg_6),
    .wrenable_reg_7(wrenable_reg_7),
    .wrenable_reg_8(wrenable_reg_8),
    .wrenable_reg_9(wrenable_reg_9));
  flipflop_AR #(.BITSIZE_in1(1),
    .BITSIZE_out1(1)) done_delayed_REG (.out1(done_delayed_REG_signal_out),
    .clock(clock),
    .reset(reset),
    .in1(done_delayed_REG_signal_in));
  // io-signal post fix
  assign done_port = done_delayed_REG_signal_out;

endmodule

// This component is part of the BAMBU/PANDA IP LIBRARY
// Copyright (C) 2004-2024 Politecnico di Milano
// Author(s): Fabrizio Ferrandi <fabrizio.ferrandi@polimi.it>
// License: PANDA_LGPLv3
`timescale 1ns / 1ps
module ui_view_convert_expr_FU(in1,
  out1);
  parameter BITSIZE_in1=1,
    BITSIZE_out1=1;
  // IN
  input [BITSIZE_in1-1:0] in1;
  // OUT
  output [BITSIZE_out1-1:0] out1;
  assign out1 = in1;
endmodule

// Minimal interface for function: dot_product
// This component has been derived from the input source code and so it does not fall under the copyright of PandA framework, but it follows the input source code copyright, and may be aggregated with components of the BAMBU/PANDA IP LIBRARY.
// Author(s): Component automatically generated by bambu
// License: THIS COMPONENT IS PROVIDED "AS IS" AND WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTIES OF MERCHANTIBILITY AND FITNESS FOR A PARTICULAR PURPOSE.
`timescale 1ns / 1ps
module dot_product(clock,
  reset,
  start_port,
  a,
  b,
  n,
  M_Rdata_ram,
  M_DataRdy,
  done_port,
  return_port,
  Mout_oe_ram,
  Mout_we_ram,
  Mout_addr_ram,
  Mout_Wdata_ram,
  Mout_data_ram_size);
  // IN
  input clock;
  input reset;
  input start_port;
  input [31:0] a;
  input [31:0] b;
  input [31:0] n;
  input [31:0] M_Rdata_ram;
  input M_DataRdy;
  // OUT
  output done_port;
  output [31:0] return_port;
  output Mout_oe_ram;
  output Mout_we_ram;
  output [31:0] Mout_addr_ram;
  output [31:0] Mout_Wdata_ram;
  output [5:0] Mout_data_ram_size;
  // Component and signal declarations
  wire [31:0] out_return_port_ui_view_convert_expr_FU;
  
  _dot_product _dot_product_i0 (.done_port(done_port),
    .return_port(out_return_port_ui_view_convert_expr_FU),
    .Mout_oe_ram(Mout_oe_ram),
    .Mout_we_ram(Mout_we_ram),
    .Mout_addr_ram(Mout_addr_ram),
    .Mout_Wdata_ram(Mout_Wdata_ram),
    .Mout_data_ram_size(Mout_data_ram_size),
    .clock(clock),
    .reset(reset),
    .start_port(start_port),
    .a(a),
    .b(b),
    .n(n),
    .M_Rdata_ram(M_Rdata_ram),
    .M_DataRdy(M_DataRdy),
    .Min_oe_ram(1'b0),
    .Min_we_ram(1'b0),
    .Min_addr_ram(32'b00000000000000000000000000000000),
    .Min_Wdata_ram(32'b00000000000000000000000000000000),
    .Min_data_ram_size(6'b000000));
  ui_view_convert_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) return_port_ui_view_convert_expr_FU (.out1(return_port),
    .in1(out_return_port_ui_view_convert_expr_FU));

endmodule


