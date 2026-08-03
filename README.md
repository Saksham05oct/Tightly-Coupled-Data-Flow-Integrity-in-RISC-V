# Implementation of Tightly-Coupled Data-Flow Integrity in RISC-V

This repository contains the solution for the **LFX Mentorship Coding Challenge** (*Implementation of Tightly-Coupled Data-Flow Integrity in RISC-V*), organized into **Hardware** and **Software** subdirectories.

---

## Repository Structure

```
├── hardware/
│   ├── cam.sv          # 4-entry, 32-bit Content Addressable Memory SystemVerilog RTL
│   ├── tb_cam.sv       # Comprehensive self-checking testbench
│   └── waveform.png    # Simulation waveform GTKWave / GTK output snippet
│
├── software/
│   ├── MemOpCounter.cpp # LLVM Pass (C++) counting load and store instructions
│   ├── test_program.c   # Sample C program with memory operations
│   ├── run_pass.sh      # Shell script to build and execute the LLVM pass
│   └── CMakeLists.txt   # CMake configuration file to build the LLVM pass shared library
│
└── README.md            # Project documentation
```

---

## 1. Hardware Challenge (`hardware/`)

### Architecture Overview
A **4-Entry, 32-Bit Content Addressable Memory (CAM)** implemented in SystemVerilog for high-speed single-cycle associative searches.

* **Parallel Equality Comparators**: Evaluates all 4 memory slots concurrently in a single clock cycle.
* **Valid Bit Tracking**: Maintains a `valid_bits` mask to distinguish programmed slots from uninitialized/invalid slots.
* **Priority Encoder**: Resolves multi-match conditions by prioritizing the lowest matching entry index.
* **Outputs**: Produces `match` (`1` on hit), `miss` (`1` on miss), `match_index` (2-bit index), and `hit_vector` (4-bit bitmask).

### Files
* **`hardware/cam.sv`**: SystemVerilog CAM module implementation.
* **`hardware/tb_cam.sv`**: Self-checking testbench executing 7 test phases (Reset, Single Hits, Misses, Invalidation, Priority Encoding, Overwrites).

---

## 2. Software Challenge (`software/`)

### Overview
An **LLVM Pass** written in C++ using the modern LLVM New Pass Manager framework. It iterates over all functions in an LLVM module, counts memory load (`LoadInst`) and store (`StoreInst`) instructions, and prints per-function and module-level summary metrics to `errs()`.

### Files
* **`software/MemOpCounter.cpp`**: LLVM C++ Pass implementation (`PassInfoMixin<MemOpCounter>`).
* **`software/test_program.c`**: Sample C application performing memory writes and reads via pointer/array operations.
* **`software/run_pass.sh`**: Shell script that compiles the pass into `libMemOpCounter.so`, compiles `test_program.c` to LLVM IR (`.ll`), and runs the pass via `opt`.
* **`software/CMakeLists.txt`**: Build script to generate the pass plugin library.

---

## Running the Challenges

### Hardware Simulation (Verilator / Icarus Verilator)
```bash
cd hardware
verilator --timing --binary --top tb_cam cam.sv tb_cam.sv
./obj_dir/Vtb_cam
```

### Software Pass Execution
```bash
cd software
chmod +x run_pass.sh
./run_pass.sh
```
