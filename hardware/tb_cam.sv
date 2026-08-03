`timescale 1ns / 1ps

module tb_cam;

    // Parameters
    localparam int DATA_WIDTH  = 32;
    localparam int DEPTH  = 4;
    localparam int ADDR_WIDTH  = $clog2(DEPTH);
    // Testbench Signals
    logic clk;
    logic rst_n;
    logic we;
    logic [ADDR_WIDTH-1:0] write_addr;
    logic [DATA_WIDTH-1:0] write_data;
    logic write_valid;
    logic [DATA_WIDTH-1:0] compare_data;
    logic match;
    logic miss;
    logic [ADDR_WIDTH-1:0] match_index;
    logic [DEPTH-1:0] hit_vector;


    // Variables to track test progress and errors
    int error_count = 0;
    int test_count  = 0;

    // DUT
    cam#(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    )dut(
        .clk(clk),
        .rst_n(rst_n),
        .we(we),
        .write_addr(write_addr),
        .write_data(write_data),
        .write_valid(write_valid),
        .compare_data(compare_data),
        .match(match),
        .miss(miss),
        .match_index(match_index),
        .hit_vector(hit_vector)
    );

    // clk
    always #5 clk = ~clk;

    // Helper task to write an entry into CAM
    task automatic write_entry(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] data,
        input logic valid = 1'b1
    );
        @(posedge clk);
        we          = 1'b1;
        write_addr  = addr;
        write_data  = data;
        write_valid = valid;
        @(posedge clk);
        we          = 1'b0;
    endtask

    // Helper task to verify search output
    task automatic check_search(
        input logic [DATA_WIDTH-1:0] query_data,
        input logic                  expected_match,
        input logic [ADDR_WIDTH-1:0] expected_index = '0,
        input logic [DEPTH-1:0]      expected_hits  = '0
    );
        test_count++;
        compare_data = query_data;
        #1; // Wait for combinational logic settling

        if (match !== expected_match) begin
            $error("[FAIL] Test %0d: Query 0x%8h -> Match mismatch! Expected: %b, Got: %b", 
                   test_count, query_data, expected_match, match);
            error_count++;
        end else if (miss !== ~expected_match) begin
            $error("[FAIL] Test %0d: Query 0x%8h -> Miss mismatch! Expected: %b, Got: %b", 
                   test_count, query_data, ~expected_match, miss);
            error_count++;
        end else if (expected_match && (match_index !== expected_index)) begin
            $error("[FAIL] Test %0d: Query 0x%8h -> Match Index mismatch! Expected: %0d, Got: %0d", 
                   test_count, query_data, expected_index, match_index);
            error_count++;
        end else if (expected_match && (hit_vector !== expected_hits)) begin
            $error("[FAIL] Test %0d: Query 0x%8h -> Hit Vector mismatch! Expected: 4'b%04b, Got: 4'b%04b", 
                   test_count, query_data, expected_hits, hit_vector);
            error_count++;
        end else begin
            $display("[PASS] Test %0d: Query 0x%8h -> Match: %b, Miss: %b, Index: %0d, Hit Vector: 4'b%04b", 
                     test_count, query_data, match, miss, match_index, hit_vector);
        end
    endtask

    initial begin
        // Initialize Signals
        clk = 0;
        rst_n = 0;
        we = 0;
        write_addr = 0;
        write_data = 0;
        write_valid = 0;
        compare_data = 0;

        $display("CAM (Content Addressable Memory) Testbench    ");

        // Step 1: Reset Sequence
        #20;
        rst_n = 1;
        #10;

        $display("\nTest Phase 1: Search on Reset State ");
        check_search(32'hDEADBEEF, 1'b0); // Expect Miss
        check_search(32'h12345678, 1'b0); // Expect Miss

        $display("\nTest Phase 2: Writing Unique Entries");
        write_entry(2'd0, 32'hAAAA_BBBB);
        write_entry(2'd1, 32'h1122_3344);
        write_entry(2'd2, 32'hCAFE_BABE);
        write_entry(2'd3, 32'h9988_7766);

        $display("\nTest Phase 3: Verifying Hits on Written Entries");
        check_search(32'hAAAA_BBBB, 1'b1, 2'd0, 4'b0001);
        check_search(32'h1122_3344, 1'b1, 2'd1, 4'b0010);
        check_search(32'hCAFE_BABE, 1'b1, 2'd2, 4'b0100);
        check_search(32'h9988_7766, 1'b1, 2'd3, 4'b1000);

        $display("\nTest Phase 4: Verifying Misses for Unstored Data");
        check_search(32'hFFFF_FFFF, 1'b0);
        check_search(32'h0000_0000, 1'b0);
        check_search(32'hAAAA_CCCC, 1'b0);

        $display("\nTest Phase 5: Invalidating an Entry");
        // Invalidate Entry 1
        write_entry(2'd1, 32'h1122_3344, 1'b0);
        check_search(32'h1122_3344, 1'b0); // Expect Miss since valid=0
        check_search(32'hAAAA_BBBB, 1'b1, 2'd0, 4'b0001);  // Other entry still valid

        $display("\nTest Phase 6: Multiple Matching Entries (Priority Encoding)");
        // Write identical data 0xCAFE_BABE into entry 0 and entry 2
        write_entry(2'd0, 32'hCAFE_BABE, 1'b1);
        // Entry 0 and Entry 2 both have 0xCAFE_BABE -> lowest index (0) prioritized
        check_search(32'hCAFE_BABE, 1'b1, 2'd0, 4'b0101);

        $display("\nTest Phase 7: Overwriting Entry");
        write_entry(2'd2, 32'h5555_5555, 1'b1);
        check_search(32'hCAFE_BABE, 1'b1, 2'd0, 4'b0001);  // Only entry 0 matches now
        check_search(32'h5555_5555, 1'b1, 2'd2, 4'b0100);

        if (error_count == 0) begin
            $display("   TEST PASSED SUCCESSFULLY (%0d/%0d tests passed)", test_count, test_count);
        end else begin
            $display("   TEST FAILED with %0d errors out of %0d tests", error_count, test_count);
        end

        $finish;
    end

    // Waveform
    initial begin
        $dumpfile("tb_cam.vcd");
        $dumpvars(0, tb_cam);
    end

endmodule
