#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "===================================================="
echo " 1. Building LLVM Pass (MemOpCounter)"
echo "===================================================="
mkdir -p build
cd build
cmake ..
make -j$(nproc 2>/dev/null || echo 2)
cd ..

PASS_LIB="$SCRIPT_DIR/build/libMemOpCounter.so"

if [ ! -f "$PASS_LIB" ]; then
    echo "Error: Pass library $PASS_LIB was not found!"
    exit 1
fi

echo ""
echo "===================================================="
echo " 2. Compiling test_program.c to LLVM IR (.ll)"
echo "===================================================="
clang -S -emit-llvm test_program.c -o test_program.ll -O0

echo ""
echo "===================================================="
echo " 3. Running LLVM Pass on test_program.ll"
echo "===================================================="
opt -disable-output -load-pass-plugin="$PASS_LIB" -passes="mem-op-counter" test_program.ll

echo ""
echo "Execution finished successfully."
