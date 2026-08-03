# 4-Entry, 32-Bit Content Addressable Memory (CAM)

This repository contains a SystemVerilog implementation of a 4-entry, 32-bit Content Addressable Memory (CAM) and a testbench, developed as part of the LFX Mentorship coding challenge (*Implementation of Tightly-Coupled Data-Flow Integrity in RISC-V*).

---

## Architecture Overview

A Content Addressable Memory (CAM) is a specialized hardware memory structure designed for high-speed, parallel search operations. Unlike conventional random-access memory (RAM), which retrieves stored data given a specific address, a CAM takes a data pattern (`compare_data`) and searches all stored entries simultaneously in a single clock cycle.

Key Architectural Components:
- **Parallel Equality Comparators**: Evaluates every memory slot concurrently using dedicated equality comparison logic.
- **Valid Bit Tracking**: Maintains a single valid bit per entry to differentiate programmed data from uninitialized or invalidated memory slots, preventing false positive matches.
- **Priority Encoder**: Resolves multi-match scenarios when identical data is stored across multiple entries by prioritizing the lowest matching entry index.
- **Hit Mask Generation**: Produces a full-width bitmask (`hit_vector`) indicating the exact match status of each individual entry alongside global `match` and `miss` indicators.

---

## Summary of `cam.sv`

The `cam.sv` file defines the hardware implementation of the Content Addressable Memory module using standard SystemVerilog constructs.

Key Features & Implementation Details:
- **Parameters**: `DATA_WIDTH` (default 32) defines the bit width per entry, `DEPTH` (default 4) defines the number of storage locations, and `ADDR_WIDTH` is computed automatically as `$clog2(DEPTH)`.
- **Memory & State Storage**: Implements a 2D logic array `cam_mem` for data storage and a logic vector `valid_bits` for entry status tracking.
- **Sequential Write & Reset**: A single `always_ff` block handles active-low reset (`rst_n`) to clear valid bits and synchronous write operations (`we`, `write_addr`, `write_data`, `write_valid`).
- **Combinational Search Logic**: An `always_comb` block computes `hit_vector[i] = valid_bits[i] && (cam_mem[i] == compare_data)`. Global signals are assigned as `match = |hit_vector` and `miss = ~match`.
- **Index Priority Encoder**: A second `always_comb` block iterates from the highest entry index down to index 0, guaranteeing that the lowest matching index is assigned to `match_index`.

---

## Testbench Verification (`tb_cam.sv`)

The `tb_cam.sv` file provides a self-checking testbench to verify the functionality of the `cam.sv` module across all operational states.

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

## Simulation Waveform

![Simulation Waveform](waveform.png)
