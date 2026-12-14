module async_fifo #(
  parameter DATA_WIDTH = 32,
  parameter ADDR_WIDTH = 3
)(
  input wire rst_n,
  // Write Interface
  input wire wr_clk,
  input wire wr_en,
  input wire [DATA_WIDTH-1:0] wr_data,
  output reg wr_full,
  // Read Interface
  input wire rd_clk,
  input wire rd_en,
  output reg [DATA_WIDTH-1:0] rd_data,
  output reg rd_empty
);
// ========================================================
// 1. Local Parameters
// ========================================================
localparam DEPTH = 2 ** ADDR_WIDTH;
localparam PTR_WIDTH = ADDR_WIDTH + 1;
localparam [PTR_WIDTH-1:0] FULL_MASK = {2'b11, {(PTR_WIDTH-2){1'b0}}};

// ========================================================
// 2. Reset Synchronizers
// Asynchronous Assertion, Synchronous Deassertion
// ========================================================
(* ASYNC_REG = "TRUE" *) reg [1:0] wr_rst_sync;
(* ASYNC_REG = "TRUE" *) reg [1:0] rd_rst_sync;
wire wr_rst_n;
wire rd_rst_n;
always @(posedge wr_clk or negedge rst_n) begin
    if (!rst_n) wr_rst_sync <= 2'b00;
    else wr_rst_sync <= {wr_rst_sync[0], 1'b1};
end
always @(posedge rd_clk or negedge rst_n) begin
    if (!rst_n) rd_rst_sync <= 2'b00;
    else rd_rst_sync <= {rd_rst_sync[0], 1'b1};
end
assign wr_rst_n = wr_rst_sync[1];
assign rd_rst_n = rd_rst_sync[1];
// ========================================================
// 3. Internal Signal Definitions
// ========================================================
wire wr_fire, rd_fire;
wire [ADDR_WIDTH-1:0] wr_addr, rd_addr;
wire wr_full_next, rd_empty_next;
reg [PTR_WIDTH-1:0] wr_ptr_bin, wr_ptr_gray;
wire [PTR_WIDTH-1:0] wr_ptr_bin_next, wr_ptr_gray_next;
(* ASYNC_REG = "TRUE" *) reg [PTR_WIDTH-1:0] wr_gray_sync1;
(* ASYNC_REG = "TRUE" *) reg [PTR_WIDTH-1:0] wr_gray_sync2;
reg [PTR_WIDTH-1:0] rd_ptr_bin, rd_ptr_gray;
wire [PTR_WIDTH-1:0] rd_ptr_bin_next, rd_ptr_gray_next;
(* ASYNC_REG = "TRUE" *) reg [PTR_WIDTH-1:0] rd_gray_sync1;
(* ASYNC_REG = "TRUE" *) reg [PTR_WIDTH-1:0] rd_gray_sync2;

// 4. Fire and address logic
assign wr_fire = wr_rst_n && wr_en && !wr_full;
assign rd_fire = rd_rst_n && rd_en && !rd_empty;
assign wr_addr = wr_ptr_bin[ADDR_WIDTH-1:0];
assign rd_addr = rd_ptr_bin[ADDR_WIDTH-1:0];

// 5. Dual-clock memory
reg [DATA_WIDTH-1:0] fifo_mem [0:DEPTH-1];
always @(posedge wr_clk) begin
    if (wr_fire) fifo_mem[wr_addr] <= wr_data;
end
always @(posedge rd_clk) begin
    if (rd_fire) rd_data <= fifo_mem[rd_addr];
end

// ========================================================
// 6. Write Pointer Logic
// ========================================================
assign wr_ptr_bin_next = wr_fire ? wr_ptr_bin + 1'b1 : wr_ptr_bin;
assign wr_ptr_gray_next = wr_ptr_bin_next ^ (wr_ptr_bin_next >> 1);

// Write Binary Register
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) wr_ptr_bin <= {PTR_WIDTH{1'b0}};
    else wr_ptr_bin <= wr_ptr_bin_next;
end

// Write Gray Register
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) wr_ptr_gray <= {PTR_WIDTH{1'b0}};
    else wr_ptr_gray <= wr_ptr_gray_next;
end

// ========================================================
// 7. Read Pointer Logic
// ========================================================
assign rd_ptr_bin_next = rd_fire ? rd_ptr_bin + 1'b1 : rd_ptr_bin;
assign rd_ptr_gray_next = rd_ptr_bin_next ^ (rd_ptr_bin_next >> 1);

// Read Binary Register
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) rd_ptr_bin <= {PTR_WIDTH{1'b0}};
    else rd_ptr_bin <= rd_ptr_bin_next;
end

// Read Gray Register
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) rd_ptr_gray <= {PTR_WIDTH{1'b0}};
    else rd_ptr_gray <= rd_ptr_gray_next;
end

// ========================================================
// 8. Write Pointer CDC Synchronizer
// Write Domain -> Read Domain
// ========================================================
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
        wr_gray_sync1 <= {PTR_WIDTH{1'b0}};
        wr_gray_sync2 <= {PTR_WIDTH{1'b0}};
    end else begin
        wr_gray_sync1 <= wr_ptr_gray;
        wr_gray_sync2 <= wr_gray_sync1;
    end
end
// ========================================================
// 9. Read Pointer CDC Synchronizer
// Read Pointer -> Write Domain
// ========================================================
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
        rd_gray_sync1 <= {PTR_WIDTH{1'b0}};
        rd_gray_sync2 <= {PTR_WIDTH{1'b0}};
    end else begin
        rd_gray_sync1 <= rd_ptr_gray;
        rd_gray_sync2 <= rd_gray_sync1;
    end
end
// ========================================================
// 10. Full / Empty Next-State Logic
// ========================================================
assign wr_full_next = (wr_ptr_gray_next == (rd_gray_sync2 ^ FULL_MASK));
assign rd_empty_next = (rd_ptr_gray_next == wr_gray_sync2);
// ========================================================
// 11. Full / Empty Registers
// ========================================================
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) wr_full <= 1'b0;
    else wr_full <= wr_full_next;
end
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) rd_empty <= 1'b1;
    else rd_empty <= rd_empty_next;
end
endmodule
