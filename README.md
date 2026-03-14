## Overview

This repository implements a simple 5-stage pipelined RISC-V processor in Verilog (single-issue, in-order). The design focuses on a clear pipeline separation (IF, ID, EX, MEM, WB), a small set of control & datapath modules (ALU, register file, instruction/data memories), and a hazard mitigation subsystem that uses forwarding and controlled stalling/flushes to preserve correctness while keeping performance reasonable.

Key design goals:

* Functional RISC-V instruction flow for a basic instruction subset (arithmetic, logical, loads, stores, branches).
* Pipeline performance via forwarding and minimal stalls.
* Clear, modular Verilog so students can read and experiment.

---

## Pipeline stages (what happens in each stage)

1. **IF — Instruction Fetch**

   * Read the instruction memory at the current `PC`.
   * Compute `PC + 4` for the sequential next-address.
   * If a branch was taken (detected later), IF may be flushed or PC overwritten.

2. **ID — Instruction Decode / Register Fetch**

   * Decode the instruction fields (opcode, funct3/7, rd, rs1, rs2, immediate).
   * Read register file operands `rs1` and `rs2`.
   * Generate control signals (ALU op, branch flag, MemRead, MemWrite, RegWrite, MemToReg).
   * Sign-extend or generate the immediate value.
   * Hazard detection logic examines ID vs EX/MEM stage to decide stalls or flushes.

3. **EX — Execute**

   * ALU performs arithmetic/logic using forwarded or decoded operands.
   * Branch decision/comparison usually happens here (for classic 5-stage).
   * ALU output becomes input to memory stage or write-back.

4. **MEM — Memory Access**

   * Perform data memory read (loads) or write (stores).
   * For loads, read data is prepared for the WB stage.
   * Some control signals may be resolved here.

5. **WB — Write Back**

   * Write results back to the register file (from ALU or memory).
   * Final stage that makes the result visible for later instructions.

---

## Main modules (what each one does)

### `top` / `cpu.v`

Top-level that wires all stages together and instantiates memory and I/O. Coordinates clock, reset, and pulls the overall datapath and control modules into a single unit for simulation.

### `pc.v`

Program counter:

* Holds the current PC.
* Updates PC on each clock unless `stall` asserted.
* Accepts branch/jump target to update PC on taken branches.
* Outputs `PC` to instruction memory and to IF/ID pipeline register.

### `instr_memory.v` (Instruction Memory)

* Read-only memory that supplies instructions to the IF stage given the PC.
* Usually implemented as a ROM initialized from an assembly/test file.

### `register_file.v`

* 32 32-bit registers (or fewer if you implemented a smaller subset).
* Two read ports (`rs1`, `rs2`) and one write port (`rd`, `write_data`).
* Reads are combinational (available in the same cycle), writes happen on rising clock edge when `RegWrite` asserted.
* `x0` is hardwired to zero.

### `if_id.v`, `id_ex.v`, `ex_mem.v`, `mem_wb.v`

Pipeline register modules — they latch stage results and control signals so each stage works on its own copy of instruction information. Example contents:

* `IF/ID`: PC + fetched instruction.
* `ID/EX`: Decoded control signals, `rs1/rs2` data, immediate, rd/rs indices.
* `EX/MEM`: ALU result, second operand (for store), control signals.
* `MEM/WB`: Read data from memory, ALU result forwarded for write-back.

### `control_unit.v`

* Generates control signals from opcode / instruction type.
* Signals: `ALUSrc`, `RegWrite`, `MemRead`, `MemWrite`, `MemToReg`, `Branch`, `ALUOp` etc.

### `imm_gen.v` / `sign_extender.v`

* Extracts immediates from RISC-V instruction encodings (I-type, S-type, B-type, U-type, J-type).
* Produces properly sign-extended 32-bit immediates for ALU inputs.

### `alu_control.v`

* Given `ALUOp` and instruction funct fields produces the ALU operation code.

### `alu.v`

* Performs arithmetic and logic (add, sub, AND, OR, XOR, shifts, compares for branch).
* Outputs `zero`/`cmp` flags for branch decisions.

### `data_memory.v`

* Synchronous data memory with read/write ports.
* For load/store instructions, provides read or writes the data at `ALU_result` address.
* If your design has separate instruction and data memories, structural hazards are avoided.

### `forwarding_unit.v`

* Detects when a following instruction needs a value produced by an earlier instruction that has not yet reached WB.
* Produces `forwardA` and `forwardB` signals (like your `forwardA_out` / `forwardB_out`) to multiplex the ALU operands between:

  * value coming from register file,
  * value from EX/MEM ALU result,
  * value from MEM/WB stage (ALU result or memory data).
* Eliminates many RAW (read-after-write) hazards without stalling.

### `hazard_detection_unit.v`

* Detects load-use hazards (when EX stage is performing a load and ID stage instruction needs the loaded register).
* Generates `stall` (pipeline_stall_out in your waveform) to freeze IF/ID and PC for one cycle and insert a bubble in EX.
* Also coordinates with control logic to flush instructions when needed (e.g., after branch taken).

### `branch_logic.v` / `branch_unit.v`

* Performs branch condition check and computes branch target (usually in EX).
* Signals to top-level to flush or update PC as needed.

### `muxes.v`

* Small multiplexers used across datapath:

  * Select ALU operand (register data vs immediate).
  * Choose writeback source (ALU result vs memory data).
  * Forwarding selection.

---

## Hazard types and how this design handles them

### 1. Data hazards (RAW — Read After Write)

**Handled by: Forwarding (bypassing) + Hazard detection/stall for load-use.**

* **Forwarding / Bypassing:**
  When an ALU result that will be written to a register is needed by a following instruction in EX, the forwarding unit detects this and forwards the result from EX/MEM or MEM/WB pipeline register directly to the ALU input. This removes the need to wait for the WB stage in the common case.

  Evidence in your waveform: `forwardA_out` and `forwardB_out` signals and changing ALU inputs before the register-file write appear indicate forwarding is active.

* **Load-use hazard (special case):**
  If instruction N is a load (MemRead asserted in EX) and instruction N+1 reads the loaded register as an operand, the data is not available until MEM/WB. Forwarding cannot help because the data is returned from memory in MEM. The hazard unit detects this case and inserts a stall (bubble):

  * Freeze PC and IF/ID for one cycle.
  * Insert NOP (or zeroed control signals) into ID/EX so the EX stage executes a bubble.
  * After one cycle the loaded data will be in MEM/WB and the dependent instruction can proceed.

  Your waveform has `pipeline_stall_out` which indicates this mechanism exists.

### 2. Control hazards (branches)

**Handled by: branch decision in EX + flush of instructions after a taken branch (simple not-taken default).**

* Branch condition is usually evaluated in EX. When a branch is taken:

  * The PC is updated to the branch target.
  * The instruction(s) that were fetched speculatively after the branch are flushed (control signals zeroed) so they don't write incorrect state.
  * If you want to be fancier, you could resolve branch in ID or add branch prediction; this design uses the classic approach (predict not-taken, flush on taken).

Consequence: a taken branch typically costs 1 or more bubbles (one cycle penalty when branch resolution is in EX). The code comments in your assembly (e.g., `beq x18, x0, 5c`) indicate branch behavior.

### 3. Structural hazards

**Usually avoided.**
If instruction memory and data memory are separate (Harvard-like separation), structural hazards are avoided. If you used a single-port memory for both instructions and data, you would need arbitration; your design appears to separate the memories, so there are no structural hazards.

---

## What this processor CAN and CANNOT solve

**CAN solve:**

* Read-after-write (RAW) hazards through forwarding.
* Load-use RAW hazards via single-cycle stalls.
* Basic control hazards via flushing on branch resolution.
* Basic RISC-V RV32I instruction subset (arithmetic, logic, loads, stores, branches).

**CANNOT (or does not by default):**

* No dynamic branch prediction — taken branches impose pipeline penalty.
* WAW or WAR hazards are not a concern in single-issue in-order designs (they only appear in out-of-order or multi-writeport designs).
* No exceptions/interrupts handling (unless you added them).
* No multi-port memory/structural arbitration beyond the simple design.
* No advanced forwarding from memory if loads return late beyond the expected stage (unless additional mechanisms are added).

---

## How hazards are prevented — summary of mechanisms

* **Forwarding unit**: handles most RAW hazards by routing the result directly to ALU inputs.
* **Hazard detection unit**: detects load-use and stalls the pipeline (asserts `pipeline_stall_out`), freezes PC and IF/ID and injects bubble into ID/EX.
* **Flushes**: when branch taken, instructions fetched after the branch are flushed by zeroing control signals in IF/ID or ID/EX.
* **Separate instruction/data memories**: avoids structural memory conflicts.

---

## Simulation & testing (how to run)

Below are common steps (adjust to your simulator and file names):

### Using Icarus Verilog + GTKWave

1. Compile:

```bash
iverilog -o simv \
  top.v pc.v instr_memory.v register_file.v \
  if_id.v id_ex.v ex_mem.v mem_wb.v \
  control_unit.v imm_gen.v alu_control.v alu.v \
  data_memory.v forwarding_unit.v hazard_detection_unit.v \
  muxes.v
```

2. Run simulation and dump VCD:

```bash
vvp simv
# If your testbench writes out dump.vcd you can open it with
gtkwave dump.vcd
```

### Using ModelSim / Questa

1. Compile all `*.v` files in the correct order (or project file).
2. Run simulation and inspect waveforms.

### Tests and expected behavior

* Start with a tiny instruction sequence (addi, add, and, or, sw, lw, beq) and check register values in WB stage.
* Check load-use case: put a `lw x2, 0(x1)` followed immediately by `add x3, x2, x4`. You should see `pipeline_stall_out` asserted for one cycle and the result correct after stall.
* Check forwarding: use sequences where an ALU result is immediately used by next instruction (not a load). The forwarding mux should supply the correct operand without a stall.

---

## Tips for reading the waveform (what to look for)

* `PC` and `PC_EX_out` show instruction addresses; gaps or unexpected values can indicate a stall or branch.
* `forwardA_out` / `forwardB_out` show forwarding selection — when these are non-zero, operands are being bypassed.
* `pipeline_stall_out` indicates the hazard unit inserted a bubble (look for PC freeze and an inserted NOP).
* Check `Registers[rd]` and `MEM/WB` signals to verify correct write-back ordering.
* `ALU_OUT_EX_out` vs `DATA_MEMORY_MEM_out` helps verify load/store behavior.

---

## Common extensions you might add (ideas for future work)

* Branch prediction (static or 1-bit predictor) to reduce branch penalty.
* Early branch resolution (move branch compare into ID) to reduce latency for branches.
* Support for more RISC-V instructions (JALR, CSRs, multiply/divide).
* Add exception and interrupt support with a simple control coprocessor.
* Add performance counters and a small debug UART or memory-mapped I/O.

---

## Concluding notes

This project is an excellent, clear implementation of a pipelined RISC-V CPU suitable for learning and experimentation. The combination of forwarding plus targeted stalls for load-use strikes a good balance between simplicity and performance. If you want, I can:

* Produce a short diagram (SVG) of the datapath with the modules we described.
* Generate a testbench that stresses forwarding and load-use hazards.
* Convert these module explanations into brief docstrings to paste into each Verilog source file.

