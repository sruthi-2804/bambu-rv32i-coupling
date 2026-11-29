// 
// Politecnico di Milano
// Code created using PandA - Version: PandA 2024.10 - Revision c2ba6936ca2ed63137095fea0b630a1c66e20e63-main - Date 2026-11-08T22:03:00
// Bambu executed with: /tmp/.mount_bambuHaMuZF/usr/bin/bambu -I../src --top-fname=dot_product --clock-period=10 --generate-tb=../src/main.c --tb-param-size=a:32,b:32 --simulate --simulator=VERILATOR -v2 --no-clean ../src/dot_product.c 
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
module BMEMORY_CTRLN(clock,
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
  parameter BITSIZE_in1=1, PORTSIZE_in1=2,
    BITSIZE_in2=1, PORTSIZE_in2=2,
    BITSIZE_in3=1, PORTSIZE_in3=2,
    BITSIZE_in4=1, PORTSIZE_in4=2,
    BITSIZE_sel_LOAD=1, PORTSIZE_sel_LOAD=2,
    BITSIZE_sel_STORE=1, PORTSIZE_sel_STORE=2,
    BITSIZE_out1=1, PORTSIZE_out1=2,
    BITSIZE_Min_oe_ram=1, PORTSIZE_Min_oe_ram=2,
    BITSIZE_Min_we_ram=1, PORTSIZE_Min_we_ram=2,
    BITSIZE_Mout_oe_ram=1, PORTSIZE_Mout_oe_ram=2,
    BITSIZE_Mout_we_ram=1, PORTSIZE_Mout_we_ram=2,
    BITSIZE_M_DataRdy=1, PORTSIZE_M_DataRdy=2,
    BITSIZE_Min_addr_ram=1, PORTSIZE_Min_addr_ram=2,
    BITSIZE_Mout_addr_ram=1, PORTSIZE_Mout_addr_ram=2,
    BITSIZE_M_Rdata_ram=8, PORTSIZE_M_Rdata_ram=2,
    BITSIZE_Min_Wdata_ram=8, PORTSIZE_Min_Wdata_ram=2,
    BITSIZE_Mout_Wdata_ram=8, PORTSIZE_Mout_Wdata_ram=2,
    BITSIZE_Min_data_ram_size=1, PORTSIZE_Min_data_ram_size=2,
    BITSIZE_Mout_data_ram_size=1, PORTSIZE_Mout_data_ram_size=2;
  // IN
  input clock;
  input [(PORTSIZE_in1*BITSIZE_in1)+(-1):0] in1;
  input [(PORTSIZE_in2*BITSIZE_in2)+(-1):0] in2;
  input [(PORTSIZE_in3*BITSIZE_in3)+(-1):0] in3;
  input [PORTSIZE_in4-1:0] in4;
  input [PORTSIZE_sel_LOAD-1:0] sel_LOAD;
  input [PORTSIZE_sel_STORE-1:0] sel_STORE;
  input [PORTSIZE_Min_oe_ram-1:0] Min_oe_ram;
  input [PORTSIZE_Min_we_ram-1:0] Min_we_ram;
  input [(PORTSIZE_Min_addr_ram*BITSIZE_Min_addr_ram)+(-1):0] Min_addr_ram;
  input [(PORTSIZE_M_Rdata_ram*BITSIZE_M_Rdata_ram)+(-1):0] M_Rdata_ram;
  input [(PORTSIZE_Min_Wdata_ram*BITSIZE_Min_Wdata_ram)+(-1):0] Min_Wdata_ram;
  input [(PORTSIZE_Min_data_ram_size*BITSIZE_Min_data_ram_size)+(-1):0] Min_data_ram_size;
  input [PORTSIZE_M_DataRdy-1:0] M_DataRdy;
  // OUT
  output [(PORTSIZE_out1*BITSIZE_out1)+(-1):0] out1;
  output [PORTSIZE_Mout_oe_ram-1:0] Mout_oe_ram;
  output [PORTSIZE_Mout_we_ram-1:0] Mout_we_ram;
  output [(PORTSIZE_Mout_addr_ram*BITSIZE_Mout_addr_ram)+(-1):0] Mout_addr_ram;
  output [(PORTSIZE_Mout_Wdata_ram*BITSIZE_Mout_Wdata_ram)+(-1):0] Mout_Wdata_ram;
  output [(PORTSIZE_Mout_data_ram_size*BITSIZE_Mout_data_ram_size)+(-1):0] Mout_data_ram_size;
  
  parameter max_n_writes = PORTSIZE_sel_STORE > PORTSIZE_Mout_we_ram ? PORTSIZE_sel_STORE : PORTSIZE_Mout_we_ram;
  parameter max_n_reads = PORTSIZE_sel_LOAD > PORTSIZE_Mout_oe_ram ? PORTSIZE_sel_STORE : PORTSIZE_Mout_oe_ram;
  parameter max_n_rw = max_n_writes > max_n_reads ? max_n_writes : max_n_reads;
  wire  [(PORTSIZE_in2*BITSIZE_in2)-1:0] tmp_addr;
  wire [PORTSIZE_sel_LOAD-1:0] int_sel_LOAD;
  wire [PORTSIZE_sel_STORE-1:0] int_sel_STORE;
  assign int_sel_LOAD = sel_LOAD & in4;
  assign int_sel_STORE = sel_STORE & in4;
  assign tmp_addr = in2;
  generate
  genvar i;
    for (i=0; i<max_n_rw; i=i+1)
    begin : L0
      assign Mout_addr_ram[(i+1)*BITSIZE_Mout_addr_ram-1:i*BITSIZE_Mout_addr_ram] = ((i < PORTSIZE_sel_LOAD && int_sel_LOAD[i]) || (i < PORTSIZE_sel_STORE && int_sel_STORE[i])) ? (tmp_addr[(i+1)*BITSIZE_in2-1:i*BITSIZE_in2]) : Min_addr_ram[(i+1)*BITSIZE_Min_addr_ram-1:i*BITSIZE_Min_addr_ram];
    end
    endgenerate
  assign Mout_oe_ram = int_sel_LOAD | Min_oe_ram;
  assign Mout_we_ram = int_sel_STORE | Min_we_ram;
  generate
    for (i=0; i<max_n_reads; i=i+1)
    begin : L1
      assign out1[(i+1)*BITSIZE_out1-1:i*BITSIZE_out1] = M_Rdata_ram[i*BITSIZE_M_Rdata_ram+BITSIZE_out1-1:i*BITSIZE_M_Rdata_ram];
  end
  endgenerate
  generate
    for (i=0; i<max_n_rw; i=i+1)
    begin : L2
      assign Mout_Wdata_ram[(i+1)*BITSIZE_Mout_Wdata_ram-1:i*BITSIZE_Mout_Wdata_ram] = int_sel_STORE[i] ? in1[(i+1)*BITSIZE_in1-1:i*BITSIZE_in1] : Min_Wdata_ram[(i+1)*BITSIZE_Min_Wdata_ram-1:i*BITSIZE_Min_Wdata_ram];
  end
  endgenerate
  generate
    for (i=0; i<max_n_rw; i=i+1)
    begin : L3
      assign Mout_data_ram_size[(i+1)*BITSIZE_Mout_data_ram_size-1:i*BITSIZE_Mout_data_ram_size] = ((i < PORTSIZE_sel_LOAD && int_sel_LOAD[i]) || (i < PORTSIZE_sel_STORE && int_sel_STORE[i])) ? (in3[(i+1)*BITSIZE_in3-1:i*BITSIZE_in3]) : Min_data_ram_size[(i+1)*BITSIZE_Min_data_ram_size-1:i*BITSIZE_Min_data_ram_size];
    end
    endgenerate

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
  fuselector_BMEMORY_CTRLN_3_i0_LOAD,
  fuselector_BMEMORY_CTRLN_3_i0_STORE,
  fuselector_BMEMORY_CTRLN_3_i1_LOAD,
  fuselector_BMEMORY_CTRLN_3_i1_STORE,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0,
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
  wrenable_reg_3,
  wrenable_reg_4,
  wrenable_reg_5,
  wrenable_reg_6,
  wrenable_reg_7,
  wrenable_reg_8,
  wrenable_reg_9);
  // IN
  input clock;
  input reset;
  input [31:0] in_port_a;
  input [31:0] in_port_b;
  input [63:0] M_Rdata_ram;
  input [1:0] M_DataRdy;
  input [1:0] Min_oe_ram;
  input [1:0] Min_we_ram;
  input [63:0] Min_addr_ram;
  input [63:0] Min_Wdata_ram;
  input [11:0] Min_data_ram_size;
  input fuselector_BMEMORY_CTRLN_3_i0_LOAD;
  input fuselector_BMEMORY_CTRLN_3_i0_STORE;
  input fuselector_BMEMORY_CTRLN_3_i1_LOAD;
  input fuselector_BMEMORY_CTRLN_3_i1_STORE;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1;
  input selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1;
  input selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0;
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
  input wrenable_reg_3;
  input wrenable_reg_4;
  input wrenable_reg_5;
  input wrenable_reg_6;
  input wrenable_reg_7;
  input wrenable_reg_8;
  input wrenable_reg_9;
  // OUT
  output [31:0] return_port;
  output [1:0] Mout_oe_ram;
  output [1:0] Mout_we_ram;
  output [63:0] Mout_addr_ram;
  output [63:0] Mout_Wdata_ram;
  output [11:0] Mout_data_ram_size;
  // Component and signal declarations
  wire [31:0] out_BMEMORY_CTRLN_3_i0_BMEMORY_CTRLN_3_i0;
  wire [31:0] out_BMEMORY_CTRLN_3_i1_BMEMORY_CTRLN_3_i0;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1;
  wire [31:0] out_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1;
  wire [31:0] out_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0;
  wire [6:0] out_const_0;
  wire out_const_1;
  wire [2:0] out_const_2;
  wire [3:0] out_const_3;
  wire [4:0] out_const_4;
  wire [4:0] out_const_5;
  wire [3:0] out_const_6;
  wire [4:0] out_const_7;
  wire [4:0] out_const_8;
  wire [5:0] out_conv_out_const_0_7_6;
  wire [31:0] out_reg_0_reg_0;
  wire [31:0] out_reg_10_reg_10;
  wire [31:0] out_reg_11_reg_11;
  wire [31:0] out_reg_12_reg_12;
  wire [31:0] out_reg_13_reg_13;
  wire [31:0] out_reg_14_reg_14;
  wire [31:0] out_reg_15_reg_15;
  wire [31:0] out_reg_16_reg_16;
  wire [31:0] out_reg_17_reg_17;
  wire [31:0] out_reg_18_reg_18;
  wire [31:0] out_reg_19_reg_19;
  wire [31:0] out_reg_1_reg_1;
  wire [31:0] out_reg_20_reg_20;
  wire [31:0] out_reg_21_reg_21;
  wire [31:0] out_reg_22_reg_22;
  wire [31:0] out_reg_23_reg_23;
  wire [31:0] out_reg_24_reg_24;
  wire [31:0] out_reg_2_reg_2;
  wire [31:0] out_reg_3_reg_3;
  wire [31:0] out_reg_4_reg_4;
  wire [31:0] out_reg_5_reg_5;
  wire [31:0] out_reg_6_reg_6;
  wire [31:0] out_reg_7_reg_7;
  wire [31:0] out_reg_8_reg_8;
  wire [31:0] out_reg_9_reg_9;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i0_fu_dot_product_428532_428582;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i1_fu_dot_product_428532_428583;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i2_fu_dot_product_428532_428584;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i3_fu_dot_product_428532_428585;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i4_fu_dot_product_428532_428586;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i5_fu_dot_product_428532_428587;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i6_fu_dot_product_428532_428588;
  wire [31:0] out_ui_mult_expr_FU_32_32_32_0_4_i7_fu_dot_product_428532_428589;
  wire [31:0] out_ui_plus_expr_FU_32_32_32_5_i0_fu_dot_product_428532_428591;
  wire [31:0] out_ui_plus_expr_FU_32_32_32_5_i1_fu_dot_product_428532_428593;
  wire [31:0] out_ui_plus_expr_FU_32_32_32_5_i2_fu_dot_product_428532_428596;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_10_i0_fu_dot_product_428532_428570;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_10_i1_fu_dot_product_428532_428572;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_11_i0_fu_dot_product_428532_428574;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_11_i1_fu_dot_product_428532_428576;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_12_i0_fu_dot_product_428532_428578;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_12_i1_fu_dot_product_428532_428580;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_6_i0_fu_dot_product_428532_428554;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_6_i1_fu_dot_product_428532_428556;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_7_i0_fu_dot_product_428532_428558;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_7_i1_fu_dot_product_428532_428560;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_8_i0_fu_dot_product_428532_428562;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_8_i1_fu_dot_product_428532_428564;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_9_i0_fu_dot_product_428532_428566;
  wire [31:0] out_ui_pointer_plus_expr_FU_32_0_32_9_i1_fu_dot_product_428532_428568;
  wire [31:0] out_ui_ternary_plus_expr_FU_32_32_32_32_13_i0_fu_dot_product_428532_428594;
  wire [31:0] out_ui_ternary_plus_expr_FU_32_32_32_32_13_i1_fu_dot_product_428532_428595;
  
  BMEMORY_CTRLN #(.BITSIZE_in1(1),
    .PORTSIZE_in1(2),
    .BITSIZE_in2(32),
    .PORTSIZE_in2(2),
    .BITSIZE_in3(6),
    .PORTSIZE_in3(2),
    .BITSIZE_in4(1),
    .PORTSIZE_in4(2),
    .BITSIZE_sel_LOAD(1),
    .PORTSIZE_sel_LOAD(2),
    .BITSIZE_sel_STORE(1),
    .PORTSIZE_sel_STORE(2),
    .BITSIZE_out1(32),
    .PORTSIZE_out1(2),
    .BITSIZE_Min_oe_ram(1),
    .PORTSIZE_Min_oe_ram(2),
    .BITSIZE_Min_we_ram(1),
    .PORTSIZE_Min_we_ram(2),
    .BITSIZE_Mout_oe_ram(1),
    .PORTSIZE_Mout_oe_ram(2),
    .BITSIZE_Mout_we_ram(1),
    .PORTSIZE_Mout_we_ram(2),
    .BITSIZE_M_DataRdy(1),
    .PORTSIZE_M_DataRdy(2),
    .BITSIZE_Min_addr_ram(32),
    .PORTSIZE_Min_addr_ram(2),
    .BITSIZE_Mout_addr_ram(32),
    .PORTSIZE_Mout_addr_ram(2),
    .BITSIZE_M_Rdata_ram(32),
    .PORTSIZE_M_Rdata_ram(2),
    .BITSIZE_Min_Wdata_ram(32),
    .PORTSIZE_Min_Wdata_ram(2),
    .BITSIZE_Mout_Wdata_ram(32),
    .PORTSIZE_Mout_Wdata_ram(2),
    .BITSIZE_Min_data_ram_size(6),
    .PORTSIZE_Min_data_ram_size(2),
    .BITSIZE_Mout_data_ram_size(6),
    .PORTSIZE_Mout_data_ram_size(2)) BMEMORY_CTRLN_3_i0 (.out1({out_BMEMORY_CTRLN_3_i1_BMEMORY_CTRLN_3_i0,
      out_BMEMORY_CTRLN_3_i0_BMEMORY_CTRLN_3_i0}),
    .Mout_oe_ram(Mout_oe_ram),
    .Mout_we_ram(Mout_we_ram),
    .Mout_addr_ram(Mout_addr_ram),
    .Mout_Wdata_ram(Mout_Wdata_ram),
    .Mout_data_ram_size(Mout_data_ram_size),
    .clock(clock),
    .in1({1'b0,
      1'b0}),
    .in2({out_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0,
      out_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0}),
    .in3({out_conv_out_const_0_7_6,
      out_conv_out_const_0_7_6}),
    .in4({out_const_1,
      out_const_1}),
    .sel_LOAD({fuselector_BMEMORY_CTRLN_3_i1_LOAD,
      fuselector_BMEMORY_CTRLN_3_i0_LOAD}),
    .sel_STORE({fuselector_BMEMORY_CTRLN_3_i1_STORE,
      fuselector_BMEMORY_CTRLN_3_i0_STORE}),
    .Min_oe_ram(Min_oe_ram),
    .Min_we_ram(Min_we_ram),
    .Min_addr_ram(Min_addr_ram),
    .M_Rdata_ram(M_Rdata_ram),
    .Min_Wdata_ram(Min_Wdata_ram),
    .Min_data_ram_size(Min_data_ram_size),
    .M_DataRdy(M_DataRdy));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_0_0 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0),
    .in1(out_reg_8_reg_8),
    .in2(out_reg_6_reg_6));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_0_1 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1),
    .in1(out_reg_4_reg_4),
    .in2(out_reg_2_reg_2));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_0_2 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2),
    .in1(out_reg_12_reg_12),
    .in2(out_reg_10_reg_10));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_0_3 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3),
    .in1(out_reg_0_reg_0),
    .in2(in_port_a));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_1_0 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0),
    .in1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0),
    .in2(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_1_1 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1),
    .in1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2),
    .in2(out_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_0_BMEMORY_CTRLN_3_i0_1_2_0 (.out1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0),
    .sel(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0),
    .in1(out_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0),
    .in2(out_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_0_0 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0),
    .in1(out_reg_9_reg_9),
    .in2(out_reg_7_reg_7));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_0_1 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1),
    .in1(out_reg_5_reg_5),
    .in2(out_reg_3_reg_3));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_0_2 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2),
    .in1(out_reg_13_reg_13),
    .in2(out_reg_11_reg_11));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_0_3 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3),
    .in1(out_reg_1_reg_1),
    .in2(in_port_b));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_1_0 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0),
    .in1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0),
    .in2(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_1_1 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1),
    .in1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2),
    .in2(out_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3));
  MUX_GATE #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) MUX_3_BMEMORY_CTRLN_3_i1_1_2_0 (.out1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0),
    .sel(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0),
    .in1(out_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0),
    .in2(out_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1));
  constant_value #(.BITSIZE_out1(7),
    .value(7'b0100000)) const_0 (.out1(out_const_0));
  constant_value #(.BITSIZE_out1(1),
    .value(1'b1)) const_1 (.out1(out_const_1));
  constant_value #(.BITSIZE_out1(3),
    .value(3'b100)) const_2 (.out1(out_const_2));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1000)) const_3 (.out1(out_const_3));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10000)) const_4 (.out1(out_const_4));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b10100)) const_5 (.out1(out_const_5));
  constant_value #(.BITSIZE_out1(4),
    .value(4'b1100)) const_6 (.out1(out_const_6));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11000)) const_7 (.out1(out_const_7));
  constant_value #(.BITSIZE_out1(5),
    .value(5'b11100)) const_8 (.out1(out_const_8));
  UUdata_converter_FU #(.BITSIZE_in1(7),
    .BITSIZE_out1(6)) conv_out_const_0_7_6 (.out1(out_conv_out_const_0_7_6),
    .in1(out_const_0));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428554 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_6_i0_fu_dot_product_428532_428554),
    .in1(in_port_a),
    .in2(out_const_2));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(3),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428556 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_6_i1_fu_dot_product_428532_428556),
    .in1(in_port_b),
    .in2(out_const_2));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428558 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_7_i0_fu_dot_product_428532_428558),
    .in1(in_port_a),
    .in2(out_const_3));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428560 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_7_i1_fu_dot_product_428532_428560),
    .in1(in_port_b),
    .in2(out_const_3));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428562 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_8_i0_fu_dot_product_428532_428562),
    .in1(in_port_a),
    .in2(out_const_6));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(4),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428564 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_8_i1_fu_dot_product_428532_428564),
    .in1(in_port_b),
    .in2(out_const_6));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428566 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_9_i0_fu_dot_product_428532_428566),
    .in1(in_port_a),
    .in2(out_const_4));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428568 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_9_i1_fu_dot_product_428532_428568),
    .in1(in_port_b),
    .in2(out_const_4));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428570 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_10_i0_fu_dot_product_428532_428570),
    .in1(in_port_a),
    .in2(out_const_5));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428572 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_10_i1_fu_dot_product_428532_428572),
    .in1(in_port_b),
    .in2(out_const_5));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428574 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_11_i0_fu_dot_product_428532_428574),
    .in1(in_port_a),
    .in2(out_const_7));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428576 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_11_i1_fu_dot_product_428532_428576),
    .in1(in_port_b),
    .in2(out_const_7));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428578 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_12_i0_fu_dot_product_428532_428578),
    .in1(in_port_a),
    .in2(out_const_8));
  ui_pointer_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(5),
    .BITSIZE_out1(32),
    .LSB_PARAMETER(0)) fu_dot_product_428532_428580 (.out1(out_ui_pointer_plus_expr_FU_32_0_32_12_i1_fu_dot_product_428532_428580),
    .in1(in_port_b),
    .in2(out_const_8));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428582 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i0_fu_dot_product_428532_428582),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428583 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i1_fu_dot_product_428532_428583),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428584 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i2_fu_dot_product_428532_428584),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428585 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i3_fu_dot_product_428532_428585),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428586 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i4_fu_dot_product_428532_428586),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428587 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i5_fu_dot_product_428532_428587),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428588 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i6_fu_dot_product_428532_428588),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_mult_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32),
    .PIPE_PARAMETER(0)) fu_dot_product_428532_428589 (.out1(out_ui_mult_expr_FU_32_32_32_0_4_i7_fu_dot_product_428532_428589),
    .clock(clock),
    .in1(out_reg_15_reg_15),
    .in2(out_reg_14_reg_14));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428591 (.out1(out_ui_plus_expr_FU_32_32_32_5_i0_fu_dot_product_428532_428591),
    .in1(out_reg_21_reg_21),
    .in2(out_reg_19_reg_19));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428593 (.out1(out_ui_plus_expr_FU_32_32_32_5_i1_fu_dot_product_428532_428593),
    .in1(out_reg_17_reg_17),
    .in2(out_reg_24_reg_24));
  ui_ternary_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_in3(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428594 (.out1(out_ui_ternary_plus_expr_FU_32_32_32_32_13_i0_fu_dot_product_428532_428594),
    .in1(out_reg_18_reg_18),
    .in2(out_reg_16_reg_16),
    .in3(out_ui_plus_expr_FU_32_32_32_5_i0_fu_dot_product_428532_428591));
  ui_ternary_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_in3(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428595 (.out1(out_ui_ternary_plus_expr_FU_32_32_32_32_13_i1_fu_dot_product_428532_428595),
    .in1(out_reg_20_reg_20),
    .in2(out_reg_22_reg_22),
    .in3(out_ui_plus_expr_FU_32_32_32_5_i1_fu_dot_product_428532_428593));
  ui_plus_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_in2(32),
    .BITSIZE_out1(32)) fu_dot_product_428532_428596 (.out1(out_ui_plus_expr_FU_32_32_32_5_i2_fu_dot_product_428532_428596),
    .in1(out_reg_23_reg_23),
    .in2(out_ui_ternary_plus_expr_FU_32_32_32_32_13_i1_fu_dot_product_428532_428595));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_0 (.out1(out_reg_0_reg_0),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_6_i0_fu_dot_product_428532_428554),
    .wenable(wrenable_reg_0));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_1 (.out1(out_reg_1_reg_1),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_6_i1_fu_dot_product_428532_428556),
    .wenable(wrenable_reg_1));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_10 (.out1(out_reg_10_reg_10),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_11_i0_fu_dot_product_428532_428574),
    .wenable(wrenable_reg_10));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_11 (.out1(out_reg_11_reg_11),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_11_i1_fu_dot_product_428532_428576),
    .wenable(wrenable_reg_11));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_12 (.out1(out_reg_12_reg_12),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_12_i0_fu_dot_product_428532_428578),
    .wenable(wrenable_reg_12));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_13 (.out1(out_reg_13_reg_13),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_12_i1_fu_dot_product_428532_428580),
    .wenable(wrenable_reg_13));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_14 (.out1(out_reg_14_reg_14),
    .clock(clock),
    .reset(reset),
    .in1(out_BMEMORY_CTRLN_3_i0_BMEMORY_CTRLN_3_i0),
    .wenable(wrenable_reg_14));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_15 (.out1(out_reg_15_reg_15),
    .clock(clock),
    .reset(reset),
    .in1(out_BMEMORY_CTRLN_3_i1_BMEMORY_CTRLN_3_i0),
    .wenable(wrenable_reg_15));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_16 (.out1(out_reg_16_reg_16),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i1_fu_dot_product_428532_428583),
    .wenable(wrenable_reg_16));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_17 (.out1(out_reg_17_reg_17),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i6_fu_dot_product_428532_428588),
    .wenable(wrenable_reg_17));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_18 (.out1(out_reg_18_reg_18),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i0_fu_dot_product_428532_428582),
    .wenable(wrenable_reg_18));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_19 (.out1(out_reg_19_reg_19),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i3_fu_dot_product_428532_428585),
    .wenable(wrenable_reg_19));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_2 (.out1(out_reg_2_reg_2),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_7_i0_fu_dot_product_428532_428558),
    .wenable(wrenable_reg_2));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_20 (.out1(out_reg_20_reg_20),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i4_fu_dot_product_428532_428586),
    .wenable(wrenable_reg_20));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_21 (.out1(out_reg_21_reg_21),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i2_fu_dot_product_428532_428584),
    .wenable(wrenable_reg_21));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_22 (.out1(out_reg_22_reg_22),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i5_fu_dot_product_428532_428587),
    .wenable(wrenable_reg_22));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_23 (.out1(out_reg_23_reg_23),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_ternary_plus_expr_FU_32_32_32_32_13_i0_fu_dot_product_428532_428594),
    .wenable(wrenable_reg_23));
  register_STD #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_24 (.out1(out_reg_24_reg_24),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_mult_expr_FU_32_32_32_0_4_i7_fu_dot_product_428532_428589),
    .wenable(wrenable_reg_24));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_3 (.out1(out_reg_3_reg_3),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_7_i1_fu_dot_product_428532_428560),
    .wenable(wrenable_reg_3));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_4 (.out1(out_reg_4_reg_4),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_8_i0_fu_dot_product_428532_428562),
    .wenable(wrenable_reg_4));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_5 (.out1(out_reg_5_reg_5),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_8_i1_fu_dot_product_428532_428564),
    .wenable(wrenable_reg_5));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_6 (.out1(out_reg_6_reg_6),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_9_i0_fu_dot_product_428532_428566),
    .wenable(wrenable_reg_6));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_7 (.out1(out_reg_7_reg_7),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_9_i1_fu_dot_product_428532_428568),
    .wenable(wrenable_reg_7));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_8 (.out1(out_reg_8_reg_8),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_10_i0_fu_dot_product_428532_428570),
    .wenable(wrenable_reg_8));
  register_SE #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) reg_9 (.out1(out_reg_9_reg_9),
    .clock(clock),
    .reset(reset),
    .in1(out_ui_pointer_plus_expr_FU_32_0_32_10_i1_fu_dot_product_428532_428572),
    .wenable(wrenable_reg_9));
  // io-signal post fix
  assign return_port = out_ui_plus_expr_FU_32_32_32_5_i2_fu_dot_product_428532_428596;

endmodule

// FSM based controller description for dot_product
// This component has been derived from the input source code and so it does not fall under the copyright of PandA framework, but it follows the input source code copyright, and may be aggregated with components of the BAMBU/PANDA IP LIBRARY.
// Author(s): Component automatically generated by bambu
// License: THIS COMPONENT IS PROVIDED "AS IS" AND WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTIES OF MERCHANTIBILITY AND FITNESS FOR A PARTICULAR PURPOSE.
`timescale 1ns / 1ps
module controller_dot_product(done_port,
  fuselector_BMEMORY_CTRLN_3_i0_LOAD,
  fuselector_BMEMORY_CTRLN_3_i0_STORE,
  fuselector_BMEMORY_CTRLN_3_i1_LOAD,
  fuselector_BMEMORY_CTRLN_3_i1_STORE,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1,
  selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1,
  selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0,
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
  wrenable_reg_3,
  wrenable_reg_4,
  wrenable_reg_5,
  wrenable_reg_6,
  wrenable_reg_7,
  wrenable_reg_8,
  wrenable_reg_9,
  clock,
  reset,
  start_port);
  // IN
  input clock;
  input reset;
  input start_port;
  // OUT
  output done_port;
  output fuselector_BMEMORY_CTRLN_3_i0_LOAD;
  output fuselector_BMEMORY_CTRLN_3_i0_STORE;
  output fuselector_BMEMORY_CTRLN_3_i1_LOAD;
  output fuselector_BMEMORY_CTRLN_3_i1_STORE;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1;
  output selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1;
  output selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0;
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
  output wrenable_reg_3;
  output wrenable_reg_4;
  output wrenable_reg_5;
  output wrenable_reg_6;
  output wrenable_reg_7;
  output wrenable_reg_8;
  output wrenable_reg_9;
  parameter [10:0] S_0 = 11'b00000000001,
    S_1 = 11'b00000000010,
    S_2 = 11'b00000000100,
    S_3 = 11'b00000001000,
    S_4 = 11'b00000010000,
    S_5 = 11'b00000100000,
    S_6 = 11'b00001000000,
    S_7 = 11'b00010000000,
    S_8 = 11'b00100000000,
    S_9 = 11'b01000000000,
    S_10 = 11'b10000000000;
  reg [10:0] _present_state=S_0, _next_state;
  reg done_port;
  reg fuselector_BMEMORY_CTRLN_3_i0_LOAD;
  reg fuselector_BMEMORY_CTRLN_3_i0_STORE;
  reg fuselector_BMEMORY_CTRLN_3_i1_LOAD;
  reg fuselector_BMEMORY_CTRLN_3_i1_STORE;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1;
  reg selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1;
  reg selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0;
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
  reg wrenable_reg_3;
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
    fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b0;
    fuselector_BMEMORY_CTRLN_3_i0_STORE = 1'b0;
    fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b0;
    fuselector_BMEMORY_CTRLN_3_i1_STORE = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0 = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1 = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2 = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3 = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0 = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1 = 1'b0;
    selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1 = 1'b0;
    selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0 = 1'b0;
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
    wrenable_reg_3 = 1'b0;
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
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          wrenable_reg_0 = 1'b1;
          wrenable_reg_1 = 1'b1;
          wrenable_reg_10 = 1'b1;
          wrenable_reg_11 = 1'b1;
          wrenable_reg_12 = 1'b1;
          wrenable_reg_13 = 1'b1;
          wrenable_reg_2 = 1'b1;
          wrenable_reg_3 = 1'b1;
          wrenable_reg_4 = 1'b1;
          wrenable_reg_5 = 1'b1;
          wrenable_reg_6 = 1'b1;
          wrenable_reg_7 = 1'b1;
          wrenable_reg_8 = 1'b1;
          wrenable_reg_9 = 1'b1;
          _next_state = S_1;
        end
        else
        begin
          _next_state = S_0;
        end
      S_1 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          _next_state = S_2;
        end
      S_2 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_16 = 1'b1;
          _next_state = S_3;
        end
      S_3 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1 = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_17 = 1'b1;
          _next_state = S_4;
        end
      S_4 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0 = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_18 = 1'b1;
          _next_state = S_5;
        end
      S_5 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0 = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0 = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_19 = 1'b1;
          _next_state = S_6;
        end
      S_6 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_20 = 1'b1;
          _next_state = S_7;
        end
      S_7 :
        begin
          fuselector_BMEMORY_CTRLN_3_i0_LOAD = 1'b1;
          fuselector_BMEMORY_CTRLN_3_i1_LOAD = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2 = 1'b1;
          selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2 = 1'b1;
          selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1 = 1'b1;
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_21 = 1'b1;
          _next_state = S_8;
        end
      S_8 :
        begin
          wrenable_reg_14 = 1'b1;
          wrenable_reg_15 = 1'b1;
          wrenable_reg_22 = 1'b1;
          wrenable_reg_23 = 1'b1;
          _next_state = S_9;
        end
      S_9 :
        begin
          wrenable_reg_24 = 1'b1;
          _next_state = S_10;
          done_port = 1'b1;
        end
      S_10 :
        begin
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
  input [63:0] M_Rdata_ram;
  input [1:0] M_DataRdy;
  input [1:0] Min_oe_ram;
  input [1:0] Min_we_ram;
  input [63:0] Min_addr_ram;
  input [63:0] Min_Wdata_ram;
  input [11:0] Min_data_ram_size;
  // OUT
  output done_port;
  output [31:0] return_port;
  output [1:0] Mout_oe_ram;
  output [1:0] Mout_we_ram;
  output [63:0] Mout_addr_ram;
  output [63:0] Mout_Wdata_ram;
  output [11:0] Mout_data_ram_size;
  // Component and signal declarations
  wire done_delayed_REG_signal_in;
  wire done_delayed_REG_signal_out;
  wire fuselector_BMEMORY_CTRLN_3_i0_LOAD;
  wire fuselector_BMEMORY_CTRLN_3_i0_STORE;
  wire fuselector_BMEMORY_CTRLN_3_i1_LOAD;
  wire fuselector_BMEMORY_CTRLN_3_i1_STORE;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1;
  wire selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1;
  wire selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0;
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
  wire wrenable_reg_3;
  wire wrenable_reg_4;
  wire wrenable_reg_5;
  wire wrenable_reg_6;
  wire wrenable_reg_7;
  wire wrenable_reg_8;
  wire wrenable_reg_9;
  
  controller_dot_product Controller_i (.done_port(done_delayed_REG_signal_in),
    .fuselector_BMEMORY_CTRLN_3_i0_LOAD(fuselector_BMEMORY_CTRLN_3_i0_LOAD),
    .fuselector_BMEMORY_CTRLN_3_i0_STORE(fuselector_BMEMORY_CTRLN_3_i0_STORE),
    .fuselector_BMEMORY_CTRLN_3_i1_LOAD(fuselector_BMEMORY_CTRLN_3_i1_LOAD),
    .fuselector_BMEMORY_CTRLN_3_i1_STORE(fuselector_BMEMORY_CTRLN_3_i1_STORE),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0),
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
    .wrenable_reg_3(wrenable_reg_3),
    .wrenable_reg_4(wrenable_reg_4),
    .wrenable_reg_5(wrenable_reg_5),
    .wrenable_reg_6(wrenable_reg_6),
    .wrenable_reg_7(wrenable_reg_7),
    .wrenable_reg_8(wrenable_reg_8),
    .wrenable_reg_9(wrenable_reg_9),
    .clock(clock),
    .reset(reset),
    .start_port(start_port));
  datapath_dot_product Datapath_i (.return_port(return_port),
    .Mout_oe_ram(Mout_oe_ram),
    .Mout_we_ram(Mout_we_ram),
    .Mout_addr_ram(Mout_addr_ram),
    .Mout_Wdata_ram(Mout_Wdata_ram),
    .Mout_data_ram_size(Mout_data_ram_size),
    .clock(clock),
    .reset(reset),
    .in_port_a(a),
    .in_port_b(b),
    .M_Rdata_ram(M_Rdata_ram),
    .M_DataRdy(M_DataRdy),
    .Min_oe_ram(Min_oe_ram),
    .Min_we_ram(Min_we_ram),
    .Min_addr_ram(Min_addr_ram),
    .Min_Wdata_ram(Min_Wdata_ram),
    .Min_data_ram_size(Min_data_ram_size),
    .fuselector_BMEMORY_CTRLN_3_i0_LOAD(fuselector_BMEMORY_CTRLN_3_i0_LOAD),
    .fuselector_BMEMORY_CTRLN_3_i0_STORE(fuselector_BMEMORY_CTRLN_3_i0_STORE),
    .fuselector_BMEMORY_CTRLN_3_i1_LOAD(fuselector_BMEMORY_CTRLN_3_i1_LOAD),
    .fuselector_BMEMORY_CTRLN_3_i1_STORE(fuselector_BMEMORY_CTRLN_3_i1_STORE),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_0),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_1),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_2),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_0_3),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_0),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_1_1),
    .selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0(selector_MUX_0_BMEMORY_CTRLN_3_i0_1_2_0),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_0),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_1),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_2),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_0_3),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_0),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_1_1),
    .selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0(selector_MUX_3_BMEMORY_CTRLN_3_i1_1_2_0),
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
    .wrenable_reg_3(wrenable_reg_3),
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
  input [63:0] M_Rdata_ram;
  input [1:0] M_DataRdy;
  // OUT
  output done_port;
  output [31:0] return_port;
  output [1:0] Mout_oe_ram;
  output [1:0] Mout_we_ram;
  output [63:0] Mout_addr_ram;
  output [63:0] Mout_Wdata_ram;
  output [11:0] Mout_data_ram_size;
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
    .M_Rdata_ram(M_Rdata_ram),
    .M_DataRdy(M_DataRdy),
    .Min_oe_ram({1'b0,
      1'b0}),
    .Min_we_ram({1'b0,
      1'b0}),
    .Min_addr_ram({32'b00000000000000000000000000000000,
      32'b00000000000000000000000000000000}),
    .Min_Wdata_ram({32'b00000000000000000000000000000000,
      32'b00000000000000000000000000000000}),
    .Min_data_ram_size({6'b000000,
      6'b000000}));
  ui_view_convert_expr_FU #(.BITSIZE_in1(32),
    .BITSIZE_out1(32)) return_port_ui_view_convert_expr_FU (.out1(return_port),
    .in1(out_return_port_ui_view_convert_expr_FU));

endmodule


