# Implementation of Tightly-Coupled Data-Flow Integrity in RISC-V

This repository contains the full solution for the **LFX Mentorship Coding Challenge** (*Implementation of Tightly-Coupled Data-Flow Integrity in RISC-V*), organized into **Hardware** (`hardware/`) and **Software** (`software/`) components.

---

## Part 1: Hardware Challenge (4-Entry, 32-Bit CAM)

### Architecture Overview

A Content Addressable Memory (CAM) is a specialized hardware memory structure designed for high-speed, parallel search operations. Unlike conventional random-access memory (RAM), which retrieves stored data given a specific address, a CAM takes a data pattern (`compare_data`) and searches all stored entries simultaneously in a single clock cycle.

Key Architectural Components:
- **Parallel Equality Comparators**: Evaluates every memory slot concurrently using dedicated equality comparison logic.
- **Valid Bit Tracking**: Maintains a single valid bit per entry to differentiate programmed data from uninitialized or invalidated memory slots, preventing false positive matches.
- **Priority Encoder**: Resolves multi-match scenarios when identical data is stored across multiple entries by prioritizing the lowest matching entry index.
- **Hit Mask Generation**: Produces a full-width bitmask (`hit_vector`) indicating the exact match status of each individual entry alongside global `match` and `miss` indicators.

---

### Summary of `hardware/cam.sv`

The `hardware/cam.sv` file defines the hardware implementation of the Content Addressable Memory module using standard SystemVerilog constructs.

Key Features & Implementation Details:
- **Parameters**: `DATA_WIDTH` (default 32) defines the bit width per entry, `DEPTH` (default 4) defines the number of storage locations, and `ADDR_WIDTH` is computed automatically as `$clog2(DEPTH)`.
- **Memory & State Storage**: Implements a 2D logic array `cam_mem` for data storage and a logic vector `valid_bits` for entry status tracking.
- **Sequential Write & Reset**: A single `always_ff` block handles active-low reset (`rst_n`) to clear valid bits and synchronous write operations (`we`, `write_addr`, `write_data`, `write_valid`).
- **Combinational Search Logic**: An `always_comb` block computes `hit_vector[i] = valid_bits[i] && (cam_mem[i] == compare_data)`. Global signals are assigned as `match = |hit_vector` and `miss = ~match`.
- **Index Priority Encoder**: A second `always_comb` block iterates from the highest entry index down to index 0, guaranteeing that the lowest matching index is assigned to `match_index`.

---

### Testbench Verification (`hardware/tb_cam.sv`)

The `hardware/tb_cam.sv` file provides a self-checking testbench to verify the functionality of the `cam.sv` module across all operational states.

Summary of Testbench Design & Coverage:
- **Clock & Timing Control**: Generates a 100 MHz clock signal (`always #5 clk = ~clk;`) and uses explicit delays (`#1` settling time) to sample combinational match outputs cleanly.
- **Helper Tasks**: Utilizes modular tasks (`write_entry` and `check_search`) to drive write transactions and automatically compare actual outputs (`match`, `miss`, `match_index`, `hit_vector`) against expected values.
- **Verification Phases**:
  1. **Reset Phase**: Asserts `rst_n` and verifies that searches on uninitialized memory return a `miss`.
  2. **Write Phase**: Populates all 4 entries with unique 32-bit values (`0xAAAA_BBBB`, `0x1122_3344`, `0xCAFE_BABE`, `0x9988_7766`).
  3. **Single Hit Verification**: Queries each stored pattern and confirms correct `match=1`, `match_index`, and single-bit `hit_vector` masks.
  4. **Miss Verification**: Queries unstored data patterns (`0xFFFFFFFF`, `0x00000000`, `0xAAAA_CCCC`) and confirms `miss=1`.
  5. **Invalidation Verification**: Clears the valid bit of an entry (`write_valid=0`) and confirms subsequent searches result in a `miss`.
  6. **Priority Encoding Verification**: Writes duplicate data across entries 0 and 2, verifying that `match_index` correctly defaults to the lowest index (0).
  7. **Overwrite Verification**: Overwrites an existing entry with new data and verifies immediate state updates.

---

### Simulation Waveform

![Simulation Waveform](hardware/waveform.png)

---

## Part 2: Software Challenge (LLVM Pass for Memory Operation Counting)

### Architecture Overview

An LLVM Pass is a core component of the LLVM compiler infrastructure used to analyze, transform, or optimize Intermediate Representation (IR) code. In memory safety and Data-Flow Integrity (DFI) implementations, counting memory operations (loads and stores) is essential for profiling data access patterns, instrumenting checks, and evaluating memory traffic.

Key Architectural Components:
- **Instruction Traversal**: Recursively traverses the LLVM IR hierarchy: `Module` -> `Function` -> `BasicBlock` -> `Instruction`.
- **Instruction Classification**: Inspects each IR instruction using LLVM RTTI `isa<LoadInst>()` and `isa<StoreInst>()` to identify memory read and write operations.
- **External Function Skipping**: Automatically filters out external function declarations (`isDeclaration()`) that lack basic blocks to avoid runtime analysis overhead.
- **Per-Function & Module Statistics**: Maintains function-level memory access counters alongside cumulative module-level totals, reporting formatted results to `llvm::errs()`.

---

### Summary of `software/MemOpCounter.cpp`

The `software/MemOpCounter.cpp` file implements the LLVM Pass in C++ using the modern LLVM New Pass Manager framework (`PassInfoMixin<MemOpCounter>`).

Key Features & Implementation Details:
- **New Pass Manager API**: Inherits from `llvm::PassInfoMixin<MemOpCounter>` and implements `PreservedAnalyses run(Module &M, ModuleAnalysisManager &MAM)`.
- **Function & Instruction Iteration**: Uses range-based `for` loops to iterate over all functions in the module and instructions in each basic block.
- **Opcode Inspection**: Identifies memory loads using `isa<LoadInst>(I)` and memory stores using `isa<StoreInst>(I)`.
- **Formatted Output**: Prints function names, individual load/store counts, and overall module summary statistics to standard error stream (`llvm::errs()`).
- **Pass Plugin Registration**: Implements `llvmGetPassPluginInfo()` to register `mem-op-counter` with LLVM `opt` via `-load-pass-plugin`.

---

### Test Program & Execution (`software/test_program.c` & `software/run_pass.sh`)

The software directory includes a sample C application and an automated execution script to compile and run the LLVM pass.

Summary of Software Components & Workflow:
- **Sample C Program (`test_program.c`)**: Contains representative C functions with array reads, pointer modifications, local computations, and stack operations to generate non-trivial load/store IR instructions.
- **CMake Build Configuration (`CMakeLists.txt`)**: Configures and compiles the C++ pass into a dynamic shared plugin library (`libMemOpCounter.so`).
- **Automated Execution Script (`run_pass.sh`)**:
  1. Compiles `MemOpCounter.cpp` via `cmake` and `make`.
  2. Compiles `test_program.c` into LLVM IR bitcode (`test_program.ll`) using `clang -S -emit-llvm`.
  3. Executes the pass via `opt -disable-output -load-pass-plugin=build/libMemOpCounter.so -passes="mem-op-counter" test_program.ll`.
