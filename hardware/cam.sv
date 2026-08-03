`timescale 1ns / 1ps

module cam #(
    parameter int DATA_WIDTH = 32,
    parameter int DEPTH = 4,
    localparam int ADDR_WIDTH = $clog2(DEPTH)
)(
    input  logic                  clk,
    input  logic                  rst_n,          // Active-low asynchronous reset
    input  logic                  we,             // Write enable
    input  logic [ADDR_WIDTH-1:0] write_addr,     // Entry index to write/update
    input  logic [DATA_WIDTH-1:0] write_data,     // Data pattern to store
    input  logic                  write_valid,    // Valid flag for written entry
    input  logic [DATA_WIDTH-1:0] compare_data,   // Target data pattern to search
    output logic                  match,          // Asserted if compare_data matches any valid entry
    output logic                  miss,           // Asserted if no valid entry matches
    output logic [ADDR_WIDTH-1:0] match_index,    // Lowest matching entry index (priority encoded)
    output logic [DEPTH-1:0]      hit_vector      // Bitmask indicating match per entry
);
    // Internal Memory Storage and Valid Bits
    logic [DATA_WIDTH-1:0] cam_mem [DEPTH-1:0];
    logic [DEPTH-1:0]      valid_bits;
    // Synchronous Write & Reset
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_bits <= '0;
            for (int i = 0; i < DEPTH; i++) begin
                cam_mem[i] <= '0;
            end
        end else if (we) begin
            cam_mem[write_addr]    <= write_data;
            valid_bits[write_addr] <= write_valid;
        end
    end
    // Combinational Parallel Compare
    always_comb begin
        for (int i = 0; i < DEPTH; i++) begin
            hit_vector[i] = valid_bits[i] && (cam_mem[i] == compare_data);
        end
    end
    // Match & Miss
    assign match = |hit_vector;
    assign miss  = ~match;
    // Priority Encoder for Match Index 
    // Lowest entry index takes priority
    always_comb begin
        match_index = '0; // Default output
        for (int i = DEPTH - 1; i >= 0; i--) begin
            if (hit_vector[i]) begin
                match_index = ADDR_WIDTH'(i);
            end
        end
    end
endmodule
