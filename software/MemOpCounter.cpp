#include "llvm/IR/PassManager.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/Function.h"
#include "llvm/IR/Instructions.h"
#include "llvm/Passes/PassPlugin.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Support/raw_ostream.h"

using namespace llvm;

namespace {

/**
 * @brief LLVM Pass that iterates over all functions in a module,
 *        counts memory load and store instructions, and prints the result.
 */
struct MemOpCounter : public PassInfoMixin<MemOpCounter> {
    PreservedAnalyses run(Module &M, ModuleAnalysisManager &MAM) {
        unsigned totalLoads = 0;
        unsigned totalStores = 0;

        errs() << "====================================================\n";
        errs() << " LLVM Memory Operation Counter Pass Output\n";
        errs() << " Module: " << M.getName() << "\n";
        errs() << "====================================================\n";

        for (Function &F : M) {
            // Skip external function declarations (functions without a body)
            if (F.isDeclaration())
                continue;

            unsigned funcLoads = 0;
            unsigned funcStores = 0;

            for (BasicBlock &BB : F) {
                for (Instruction &I : BB) {
                    if (isa<LoadInst>(I)) {
                        funcLoads++;
                    } else if (isa<StoreInst>(I)) {
                        funcStores++;
                    }
                }
            }

            errs() << "Function: " << F.getName()
                   << " -> Loads: " << funcLoads
                   << ", Stores: " << funcStores << "\n";

            totalLoads += funcLoads;
            totalStores += funcStores;
        }

        errs() << "----------------------------------------------------\n";
        errs() << "TOTAL MODULE SUMMARY:\n";
        errs() << "  Total Load Instructions : " << totalLoads << "\n";
        errs() << "  Total Store Instructions: " << totalStores << "\n";
        errs() << "  Total Memory Operations : " << (totalLoads + totalStores) << "\n";
        errs() << "====================================================\n";

        return PreservedAnalyses::all();
    }
};

} // anonymous namespace

// Register pass for modern LLVM New Pass Manager plugin pipeline
extern "C" LLVM_ATTRIBUTE_WEAK ::llvm::PassPluginLibraryInfo llvmGetPassPluginInfo() {
    return {
        LLVM_PLUGIN_API_VERSION,
        "MemOpCounter",
        LLVM_VERSION_STRING,
        [](PassBuilder &PB) {
            PB.registerPipelineParsingCallback(
                [](StringRef Name, ModulePassManager &MPM,
                   ArrayRef<PassBuilder::PipelineElement>) {
                    if (Name == "mem-op-counter") {
                        MPM.addPass(MemOpCounter());
                        return true;
                    }
                    return false;
                });
        }
    };
}
