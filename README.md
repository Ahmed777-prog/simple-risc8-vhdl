<div align="center">

# Simple 8-bit RISC Processor (`simple_risc8`)

**Synthesizable VHDL RTL Implementation, Multicycle Control FSM & Self-Checking Verification**

*ELE 241 — Computer Architecture · Benha Faculty of Engineering · Benha University (2026/2027)*

![VHDL](https://img.shields.io/badge/HDL-IEEE%20VHDL%2093%2F2008-D4AF37?style=for-the-badge&labelColor=0C0E13)
![ModelSim](https://img.shields.io/badge/Simulator-ModelSim%20%2F%20QuestaSim-D4AF37?style=for-the-badge&labelColor=0C0E13)
![ISA](https://img.shields.io/badge/ISA-16--bit%20Fixed%20%7C%2010%20Ops-D4AF37?style=for-the-badge&labelColor=0C0E13)
![Memory](https://img.shields.io/badge/Memory-256x16%20Unified%20RAM-D4AF37?style=for-the-badge&labelColor=0C0E13)
![License](https://img.shields.io/badge/License-MIT-34D399?style=for-the-badge&labelColor=0C0E13)

</div>

---

## Overview

`simple_risc8` is a synthesizable, 8-bit accumulator-based, multicycle stored-program RISC processor built around a unified Von Neumann `256 × 16-bit` word-addressed memory. Every active instruction executes deterministically in **3 clock cycles** (`S_FETCH → S_DECODE → S_EXECUTE`), while `HLT` locks the processor in `S_HALT` with all architectural write enables disabled until active-low reset (`rst_n = '0'`).

### Key Specifications

| Parameter | Specification |
| :--- | :--- |
| **Architecture** | 8-bit accumulator-based, multicycle stored-program processor |
| **Data Path** | 8-bit unsigned `AC` & ALU; `ADD`/`SUB` wrap modulo 256 |
| **Instruction Word** | 16-bit fixed: `opcode [15:12]`, `reserved [11:8] = 0000`, `operand [7:0]` |
| **Memory** | Unified `256 × 16-bit` word-addressed RAM; 8-bit `PC` and addresses |
| **Data Access** | Loads slice `M[a][7:0]`; `STA` stores `{8'h00, AC}` |
| **Control** | Rising-edge `clk`, active-low `rst_n`, Fetch / Decode / Execute / Halt FSM |
| **Zero Flag (`Z`)** | Updated **only** by `LDI`, `LDA`, `ADD`, `SUB`, `AND`, `OR` |
| **Top-Level Entity** | `simple_risc8` with mandatory ports: `clk`, `rst_n`, `halted`, `pc_out`, `ac_out`, `z_out` |

---

## Architecture & Control FSM

The design is cleanly partitioned into five synthesizable submodules under `simple_risc8` (`u_memory`, `u_datapath_regs`, `u_alu`, `u_decoder`, `u_control_fsm`). A dedicated 8-bit `MDR` register latches operand bytes during `S_DECODE` to isolate memory read delay from ALU propagation during `S_EXECUTE`.

![simple_risc8 Microarchitecture Block Diagram](docs/figures/architecture_diagram.png)

### Multicycle FSM Sequence

![Multicycle Control FSM State Diagram](docs/figures/fsm_diagram.png)

- **`S_FETCH` (Cycle 1):** Routes `PC` to memory, latches the 16-bit instruction `M[PC]` into `IR`, and increments `PC <= PC + 1`.
- **`S_DECODE` (Cycle 2):** Decodes `IR[15:12]`, drives `IR[7:0]` onto `mem_addr`, and latches `M[a][7:0]` into `MDR` for memory-read instructions.
- **`S_EXECUTE` (Cycle 3):** Updates `AC` and `Z` (6 instructions only), writes `x"00" & AC` on `STA`, loads `PC <= IR[7:0]` on `JMP` or taken `JZ` (`Z = 1`), or enters `S_HALT` on `HLT`.
- **`S_HALT` (Locked):** Asserts `halted = '1'` and forces all register and memory write enables to `'0'` until `rst_n = '0'`. Because `HLT` at `0x17` increments `PC` during `S_FETCH`, `pc_out` freezes cleanly at `0x18`.

> Full port-by-port specifications (direction, width, connected modules, and timing) are documented in [`docs/module_interfaces.md`](docs/module_interfaces.md), and the 14-slide presentation is available at [`docs/ELE241_Simple_RISC8_Presentation.pptx`](docs/ELE241_Simple_RISC8_Presentation.pptx).

---

## Instruction Set Architecture (ISA)

| Opcode | Mnemonic | Addressing | RTL Operation | Updates `Z` |
| :---: | :---: | :--- | :--- | :---: |
| `0x0` | `LDI k` | Immediate (8-bit) | `AC ← k` | Yes |
| `0x1` | `LDA a` | Direct | `AC ← M[a][7:0]` | Yes |
| `0x2` | `STA a` | Direct | `M[a] ← {8'h00, AC}` | No |
| `0x3` | `ADD a` | Direct | `AC ← (AC + M[a][7:0]) mod 256` | Yes |
| `0x4` | `SUB a` | Direct | `AC ← (AC − M[a][7:0]) mod 256` | Yes |
| `0x5` | `AND a` | Direct | `AC ← AC AND M[a][7:0]` | Yes |
| `0x6` | `OR a` | Direct | `AC ← AC OR M[a][7:0]` | Yes |
| `0x7` | `JMP a` | Direct | `PC ← a` | No |
| `0x8` | `JZ a` | Direct (Conditional) | `if Z = 1 then PC ← a` | No |
| `0xF` | `HLT` | Control | `halted ← 1` (freeze state) | No |

### Unified Memory Map & Word/Byte Slicing

![16-bit Instruction Format, Memory Map and Width Adaptation](docs/figures/memory_map.png)

---

## Mandatory Demonstration Program & Verification

The common program at `0x00–0x17` sums five fixed inputs (`03, 07, 02, 09, 04` at `E0–E4`), masks the lower nibble with `000F` (`F7`), counts repeated subtractions of `5` (`F5`) down to zero, combines sum and masked value using `OR`, and halts at `0x17`.

| Location / Port | Purpose | Expected | Verified | Status |
| :--- | :--- | :---: | :---: | :---: |
| `M[0xF0]` | 8-bit sum (`3+7+2+9+4`) | `0x0019` | `0x0019` | PASS |
| `M[0xF1]` | Subtraction loop iterations | `0x0005` | `0x0005` | PASS |
| `M[0xF2]` | Lower-nibble mask (`0x19 AND 0x0F`) | `0x0009` | `0x0009` | PASS |
| `M[0xF3]` | Remaining value after loop | `0x0000` | `0x0000` | PASS |
| `M[0xF4]` | Combine (`F0 OR F2`) | `0x0019` | `0x0019` | PASS |
| `ac_out` / `z_out` | Final accumulator & zero flag | `0x19` / `0` | `0x19` / `0` | PASS |
| `pc_out` / `halted` | Frozen post-HLT state | `0x18` / `1` | `0x18` / `1` | PASS |
| `JZ` outcomes | Not-taken / Taken | `5` / `1` | `5` / `1` | PASS |

### Execution Trajectory & Cycle Distribution

![Execution Trajectory and Dynamic Cycle Distribution](docs/figures/execution_analytics.png)

### ModelSim Simulation Waveforms

**Full Mandatory Program Execution (0–1830 ns):**

![ModelSim Full Waveform](docs/figures/waveform_full.png)

**Zoomed Multicycle Sequence & Taken `JZ 14` Branch (1608–1728 ns):**

![ModelSim Zoomed Waveform](docs/figures/waveform_zoom.png)

### Independent Self-Checking Verification Matrix

| Testbench / Suite | Verification Scope | Key Assertions | Result |
| :--- | :--- | :--- | :---: |
| `tb_unit_modules` | Isolated `alu` & `decoder` | `FF+01=00 (Z=1)`, `00−01=FF`, `STA`/`JZ` `z_write=0`, reserved check, unused opcode NOP | PASS |
| `tb_common_prog` | Mandatory program (`0x00–0x17`) | RAM init, `F0..F4`, `PC=18`, `AC=19`, `Z=0`, `halted=1`, 5 loop passes, post-HLT freeze | PASS |
| `tb_selfcheck` — Suite 1 | Upper-byte masking & `Z` isolation | `LDA` ignores `[15:8]` (`0xAB3C → 0x3C`); `STA` zeroes upper byte & preserves `Z=1` | PASS |
| `tb_selfcheck` — Suite 2 | Modulo-256 wraparound | Unsigned overflow (`0xFF+0x01=0x00, Z=1`) & underflow (`0x00−0x01=0xFF, Z=0`) | PASS |
| `tb_selfcheck` — Suite 3 | Bitwise `AND` / `OR` coverage | `0xA0 OR 0x05 = 0xA5`, `0xA5 AND 0x5A = 0x00 (Z=1)`, mask retention | PASS |
| `tb_selfcheck` — Suite 4 | Control flow & halt lock | `JMP` forward skip, 3-iteration `JZ` loop (both outcomes), 10 cycles post-HLT freeze | PASS |
| `tb_selfcheck` — Suite 5 | Mid-execution reset recovery | Asynchronous `rst_n = '0'` mid-instruction clears state and restarts cleanly to `HLT` | PASS |

---

## Repository Structure

```text
simple-risc8-vhdl/
├── rtl/
│   ├── risc8_pkg.vhd          # Opcode constants, ALU/FSM types, default RAM image & TB hooks
│   ├── alu.vhd                # 8-bit unsigned ALU (mod 256) and zero flag generation
│   ├── decoder.vhd            # 16-bit instruction slicing and control flag decode
│   ├── memory.vhd             # Unified 256×16 word-addressed RAM ({8'h00, AC} store)
│   ├── datapath_regs.vhd      # PC, AC, IR, MDR, Z registers & datapath multiplexers
│   ├── control_fsm.vhd        # Multicycle Fetch / Decode / Execute / Halt FSM
│   └── simple_risc8.vhd       # Mandatory synthesizable top-level entity (exact 6 ports)
├── tb/
│   ├── tb_common_prog.vhd     # Self-checking TB for the mandatory demonstration program
│   ├── tb_selfcheck.vhd       # Independent self-checking TB (5 corner-case suites)
│   └── tb_unit_modules.vhd    # Direct unit-level tests for ALU and decoder
├── sim/
│   ├── compile.do             # Compiles all RTL & TB files in dependency order
│   ├── wave_common.do         # Configures waveform groups & hex radix
│   ├── run_common.do          # One-command compile + simulate + waveform (mandatory program)
│   └── run_selfcheck.do       # One-command compile + run (unit & self-checking testbenches)
├── docs/
│   ├── module_interfaces.md   # Complete port/interface tables for all 6 entities
│   ├── ELE241_Simple_RISC8_Presentation.pptx
│   └── figures/               # Architecture, FSM, memory map, analytics & ModelSim captures
├── .gitignore
├── LICENSE
└── README.md
```

---

## How to Run in ModelSim

1. Open **ModelSim** (or QuestaSim) and navigate to the repository root (`File → Change Directory...` or via the Transcript console):
   ```tcl
   cd {C:/path/to/simple-risc8-vhdl}
   ```
2. Run the **mandatory demonstration program** with pre-formatted hex waveforms:
   ```tcl
   do sim/run_common.do
   ```
3. Run the **unit tests and independent self-checking suites**:
   ```tcl
   do sim/run_selfcheck.do
   ```

*(Batch mode from a terminal, if `vsim` is in `PATH`:)*
```bash
vsim -c -do "do sim/run_common.do; quit -f"
vsim -c -do "do sim/run_selfcheck.do; quit -f"
```

---

## Contributors

| Team Member | GitHub | Focus Areas |
| :--- | :---: | :--- |
| **Ahmed Akram Abdelhamid** | [@Ahmed777-prog](https://github.com/Ahmed777-prog) | Unified memory (`memory`), datapath registers (`datapath_regs`), ALU (`alu`), memory initialization & ModelSim verification |
| **Alsaeed Hassan Alsaeed** | [@AlsaeedHasan](https://github.com/AlsaeedHasan) | Repository setup, ISA package (`risc8_pkg`), instruction decoder (`decoder`), control FSM (`control_fsm`) & top-level integration |

**Course Instructor:** Dr. Hatem Zakaria — Benha Faculty of Engineering, Benha University.

---

## License

This project is released under the [MIT License](LICENSE).
