# Module Interface Specification Tables

## 1. Top-Level Entity (`simple_risc8`)

| Port | Direction | Width / Type | Description |
| :--- | :--- | :--- | :--- |
| `clk` | `in` | 1-bit (`std_logic`) | Rising-edge system clock |
| `rst_n` | `in` | 1-bit (`std_logic`) | Active-low asynchronous reset |
| `halted` | `out` | 1-bit (`std_logic`) | High (`'1'`) after `HLT` enters `S_HALT` |
| `pc_out` | `out` | 8-bit (`std_logic_vector`) | Current `PC` value |
| `ac_out` | `out` | 8-bit (`std_logic_vector`) | Current `AC` value |
| `z_out` | `out` | 1-bit (`std_logic`) | Current zero flag `Z` |

## 2. Unified Memory (`memory`)

| Port | Direction | Width / Type | Description |
| :--- | :--- | :--- | :--- |
| `clk` | `in` | 1-bit | System clock for synchronous writes |
| `we` | `in` | 1-bit | Write enable (`'1'` in `S_EXECUTE` during `STA`) |
| `addr` | `in` | 8-bit | Word address (`PC` in `S_FETCH`, `IR[7:0]` otherwise) |
| `wdata_byte` | `in` | 8-bit | `AC` byte written as `x"00" & wdata_byte` |
| `rdata_word` | `out` | 16-bit | Combinational 16-bit word read `M[addr]` |
| `rdata_byte` | `out` | 8-bit | Combinational lower-byte slice `M[addr][7:0]` |

## 3. 8-bit Unsigned ALU (`alu`)

| Port | Direction | Width / Type | Description |
| :--- | :--- | :--- | :--- |
| `a_in` | `in` | 8-bit | `AC` input |
| `b_in` | `in` | 8-bit | `MDR` byte or 8-bit immediate (`IR[7:0]`) |
| `alu_op` | `in` | `alu_op_t` | Operation select (`ALU_PASS_B`, `ALU_ADD`, `ALU_SUB`, `ALU_AND`, `ALU_OR`) |
| `result_out` | `out` | 8-bit | 8-bit unsigned result (wraps modulo 256) |
| `zero_flag` | `out` | 1-bit | `'1'` when `result_out = x"00"`, else `'0'` |

## 4. Instruction Decoder (`decoder`)

| Port | Direction | Width / Type | Description |
| :--- | :--- | :--- | :--- |
| `instr_in` | `in` | 16-bit | Current instruction word from `IR` |
| `opcode_out` | `out` | 4-bit | `IR[15:12]` |
| `reserved_out` | `out` | 4-bit | `IR[11:8]` (`reserved_ok_out = '1'` when `"0000"`) |
| `operand_out` | `out` | 8-bit | `IR[7:0]` direct address or immediate |
| `alu_op_out` | `out` | `alu_op_t` | Selected ALU function |
| `use_imm_out` | `out` | 1-bit | `'1'` for `LDI` |
| `mem_read_out` | `out` | 1-bit | `'1'` for `LDA, ADD, SUB, AND, OR` |
| `mem_write_out` | `out` | 1-bit | `'1'` for `STA` |
| `ac_write_out` | `out` | 1-bit | `'1'` for `LDI, LDA, ADD, SUB, AND, OR` |
| `z_write_out` | `out` | 1-bit | `'1'` only for `LDI, LDA, ADD, SUB, AND, OR` |
| `is_jmp_out`, `is_jz_out`, `is_hlt_out` | `out` | 1-bit each | Control flow flags for `JMP`, `JZ`, and `HLT` |
| `reserved_ok_out` | `out` | 1-bit | `'1'` when `IR[11:8] = "0000"` |

## 5. Datapath Registers (`datapath_regs`)

| Port | Direction | Width / Type | Description |
| :--- | :--- | :--- | :--- |
| `clk`, `rst_n` | `in` | 1-bit each | Rising-edge clock and active-low reset |
| `ir_we`, `mdr_we` | `in` | 1-bit each | Register write enables for `IR` (`S_FETCH`) and `MDR` (`S_DECODE`) |
| `pc_we`, `pc_load_sel` | `in` | 1-bit each | `PC` write enable and source mux (`0`: `PC+1`, `1`: `operand_in`) |
| `ac_we`, `z_we` | `in` | 1-bit each | Independent write enables for `AC` and `Z` (`S_EXECUTE`) |
| `mem_addr_sel`, `use_imm_sel` | `in` | 1-bit each | Mux selects for memory address and ALU B input |
| `mem_rdata_word`, `mem_rdata_byte` | `in` | 16-bit, 8-bit | Read data buses from `memory` |
| `operand_in`, `alu_result_in`, `alu_zero_in` | `in` | 8-bit, 8-bit, 1-bit | Decoded operand and ALU outputs |
| `ir_out`, `alu_a_out`, `alu_b_out` | `out` | 16-bit, 8-bit, 8-bit | Internal datapath outputs to `decoder` and `alu` |
| `mem_addr_out`, `mem_wdata_out` | `out` | 8-bit each | Address and write data buses to `memory` |
| `pc_out`, `ac_out`, `z_out` | `out` | 8-bit, 8-bit, 1-bit | Architectural observation outputs |

## 6. Control FSM (`control_fsm`)

| Port | Direction | Width / Type | Description |
| :--- | :--- | :--- | :--- |
| `clk`, `rst_n` | `in` | 1-bit each | System clock and active-low reset (resets to `S_FETCH`) |
| `z_flag_in` | `in` | 1-bit | Current `Z` flag used to evaluate `JZ` |
| `mem_read_dec`, `mem_write_dec` | `in` | 1-bit each | Memory read/write flags from `decoder` |
| `ac_write_dec`, `z_write_dec` | `in` | 1-bit each | Register/flag write requests from `decoder` |
| `is_jmp_dec`, `is_jz_dec`, `is_hlt_dec` | `in` | 1-bit each | Branch/halt flags from `decoder` |
| `mem_addr_sel`, `mem_we` | `out` | 1-bit each | Memory address mux select and write enable |
| `ir_we`, `mdr_we`, `pc_we`, `pc_load_sel`, `ac_we`, `z_we` | `out` | 1-bit each | Datapath register enables and `PC` mux select |
| `halted_out` | `out` | 1-bit | High in `S_HALT` |
