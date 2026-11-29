
module cpu(
    input wire clk,
    input wire rst,
    input wire tst,
    input wire nmi, // non maskable interrupt
    input wire irq, // interrupt

    inout wire [7:0] data,
    
    output wire [17:0] address,
    output wire ad1, // pulse wave audio pin
    output wire ad2, // triangle, noise and DPCM pin
    output wire [2:0] out, // wacky pins apparently used by the controller/expansion port
    output wire oe1, // Enable controller 1
    output wire oe2, // Enable controller 2
    output wire rw, // readwritepin, 1 for write, 0 for read
    output wire m2 // no clue

);
    // Flags: Carry (C), Zero (Z), Overflow (V), Negative (N)



    wire [7:0] opcode;

    wire alu_enable;
    wire t0_fetch_enable;
    wire load_accumulator;
    wire pc_increment;
    wire [3:0] step;
    wire instruction_done;
    wire enable_memory_controller;
    wire update_memory_controller_address;

    instruction_register ir (
        .clk (clk),
        .rst (rst),
        .load_ir(t0_fetch_enable),
        .force_brk (interrupt_pending),
        .data (data),
        .ir_out (opcode)
    );

    sc step_counter (
        .clk (clk),
        .rst (instruction_done), // on new instruction recieved
        .en (), // enable
        .count (step)
    );

    memory_controller mem_ctrl (
        .clk (clk),
        .rst (rst),
        .update_address (update_memory_controller_address),
        .en (enable_memory_controller),
        .read_write (rw),
        .data_bus (data)
    );


    // LDA immediate must operate in 4 cycles

    always @(posedge clk) begin
        if(opcode[1:0] == 2'b01) begin
            // fetch value using memory controller, then run operation with data bus in
            if (step == 4'b0000) begin
                pc_increment <= 1'b1;
            end
            else if (step <= 4'b1000) begin
                // fetch value from memory
                case( opcode[4:2])
                    3'b000: begin
                        case (step)
                            4'b0001: begin
                                load_accumulator <= 1'b1;
                            end
                            4'b0010: begin
                                pc_increment <= 1'b1;
                                
                            end
                            4'b0011: begin
                                instruction_done <= 1'b1;
                                t0_fetch_enable <= 1'b1;
                                
                            end
                            
                        
                        endcase

                    end // Immediate
                    3'b001: begin
                        // if (step[1] ^ step[0]) begin
                        //     update_memory_controller_address <= 1'b1;
                        //     pc_increment <= 1'b1;
                        // end 
                        // else begin
                        //     rw <= 1'b0; // read
                        //     load_accumulator <= 1'b1;
                        //end
                        //
                    end // Zero Page
                    3'b010: begin

                    end // Indexed-X
                    3'b011: begin

                    end // Absolute
                    3'b100: begin

                    end // Indexed-Y
                    3'b101: begin

                    end // Absolute-Y
                    3'b110: begin

                    end // Indirect-X
                    3'b111: begin

                    end // Indirect-Y
                endcase
            end
        end
    end

    // NOTE: to avoid the satanic dual-cycle architecture of the NES, every instruction will take 2x cycles to operate
    // To account for this, the processor will run at twice the refresh rate

    // #region Instruction Set
    // No Operation
    
    localparam OP_NOP = 8'hEA; // 1 Byte, 2 Cycles


    //#################################################################
    // #region                  ACCESS
    //#################################################################

    // pattern appears to be such:
    //  - In cases where 8 adressing modes are possible, bit 1 is 0 and bit0 is 1 (pattern is XXX###01)


    // LDA, A <- M, modifies: N, Z
    localparam OP_LDA_IMM  = 8'hA9; // 2 Byte, 2 Cycles
    localparam OP_LDA_ZP   = 8'hA5; // 2 Byte, 3 Cycles
    localparam OP_LDA_ZPX  = 8'hB5; // 2 Byte, 4 Cycles
    localparam OP_LDA_ABS  = 8'hAD; // 3 Byte, 4 Cycles
    localparam OP_LDA_ABSX = 8'hBD; // 3 Byte, 4+ Cycles (5 if page cross)
    localparam OP_LDA_ABSY = 8'hB9; // 3 Byte, 4+ Cycles
    localparam OP_LDA_INDX = 8'hA1; // 2 Byte, 6 Cycles
    localparam OP_LDA_INDY = 8'hB1; // 2 Byte, 5+ Cycles

    // LDX, X <- M, modifies: N, Z
    localparam OP_LDX_IMM  = 8'hA2; // 2 Byte, 2 Cycles
    localparam OP_LDX_ZP   = 8'hA6; // 2 Byte, 3 Cycles
    localparam OP_LDX_ZPY  = 8'hB6; // 2 Byte, 4 Cycles
    localparam OP_LDX_ABS  = 8'hAE; // 3 Byte, 4 Cycles
    localparam OP_LDX_ABSY = 8'hBE; // 3 Byte, 4+ Cycles

    // LDY, Y <- M, modifies: N, Z
    localparam OP_LDY_IMM  = 8'hA0; // 2 Byte, 2 Cycles
    localparam OP_LDY_ZP   = 8'hA4; // 2 Byte, 3 Cycles
    localparam OP_LDY_ZPX  = 8'hB4; // 2 Byte, 4 Cycles
    localparam OP_LDY_ABS  = 8'hAC; // 3 Byte, 4 Cycles
    localparam OP_LDY_ABSX = 8'hBC; // 3 Byte, 4+ Cycles

    // STA, M <- A, modifies: None
    localparam OP_STA_IMM  = 8'h89; // 2 Byte, 2 Cycles, does nothing
    localparam OP_STA_ZP   = 8'h85; // 2 Byte, 3 Cycles
    localparam OP_STA_ZPX  = 8'h95; // 2 Byte, 4 Cycles
    localparam OP_STA_ABS  = 8'h8D; // 3 Byte, 4 Cycles
    localparam OP_STA_ABSX = 8'h9D; // 3 Byte, 5 Cycles
    localparam OP_STA_ABSY = 8'h99; // 3 Byte, 5 Cycles
    localparam OP_STA_INDX = 8'h81; // 2 Byte, 6 Cycles
    localparam OP_STA_INDY = 8'h91; // 2 Byte, 6 Cycles

    // STX, M <- X, modifies: None
    localparam OP_STX_ZP  = 8'h86; // 2 Byte, 3 Cycles
    localparam OP_STX_ZPY = 8'h96; // 2 Byte, 4 Cycles
    localparam OP_STX_ABS = 8'h8E; // 3 Byte, 4 Cycles

    // STY, M <- Y, modifies: None
    localparam OP_STY_ZP  = 8'h84; // 2 Byte, 3 Cycles
    localparam OP_STY_ZPX = 8'h94; // 2 Byte, 4 Cycles
    localparam OP_STY_ABS = 8'h8C; // 3 Byte, 4 Cycles
    //#endregion
    //#################################################################
    // #region                  TRANSFER
    //#################################################################

    // TAX, X <- A, modifies: N, Z
    localparam OP_TAX = 8'hAA; // 1 Byte, 2 Cycles

    // TAY, Y <- A, modifies: N, Z
    localparam OP_TAY = 8'hA8; // 1 Byte, 2 Cycles

    // TXA, A <- X, modifies: N, Z
    localparam OP_TXA = 8'h8A; // 1 Byte, 2 Cycles

    // TYA, A <- Y, modifies: N, Z
    localparam OP_TYA = 8'h98; // 1 Byte, 2 Cycles

    // #endregion
    //#################################################################
    // #region                  ARITHMETIC
    //#################################################################

    // ADC, A = A + value + C. modifies: C, Z, V, N
    localparam OP_ADC_I = 8'h69;     // Immediate, 2 Bytes, 2 Cycles
    localparam OP_ADC_ZP = 8'h65;    // Zero Page ($00XX), 2 Bytes, 3 Cycles
    localparam OP_ADC_ZPX = 8'h75;   // ($00XX + X), 2 Bytes, 4 Cycles
    localparam OP_ADC_ABS = 8'h6D;   // 3 Bytes, 4 Cycles
    localparam OP_ADC_ABSX = 8'h7D;  // 3 Bytes, 4 Cycles, 5 Cycles if page crossed
    localparam OP_ADC_ABSY = 8'h79;  // 3 Bytes, 4 Cycles, 5 Cycles if page crossed
    localparam OP_ADC_INDRX = 8'h61; // Indirect & Fucked up, address is given by the value at $00XX, where XX is the value of X. Little-endian. 2 Bytes, 6 Cycles
    localparam OP_ADC_INDRY = 8'h71; // Address is given by the value at $00YY and $00YY + 1, where YY is the value of Y. Little-endian. 2 Bytes, unlike its brother can be 5 cycles, is 6 if page crossed

    // SBC, A = A - value + ~C. modifies: C, Z, V, N
    localparam OP_SBC_I = 8'hE9;     // 2 Bytes, 2 Cycles
    localparam OP_SBC_ZP = 8'hE5;    // 2 Bytes, 3 Cycles
    localparam OP_SBC_ZPX = 8'hF5;   // 2 Bytes, 4 Cycles
    localparam OP_SBC_ABS = 8'hED;   // 2 Bytes, 4 Cycles
    localparam OP_SBC_ABSX = 8'hFD;  // 3 Bytes, 4 Cycles, 5 if page cross
    localparam OP_SBC_ABSY = 8'hF9;  // 3 Bytes, 4 Cycles, 5 if page cross
    localparam OP_SBC_INDRX = 8'hE1; // 2 Bytes, 6 Cycles
    localparam OP_SBC_INDRY = 8'hF1; // 2 Bytes, 5 Cycles, 6 if page cross

    // INC, memory = memory + 1, modifies Z, N
    localparam OP_INC_ZP = 8'hE6;   // 2 Bytes, 5 Cycles
    localparam OP_INC_ZPX = 8'hF6;  // 2 Bytes, 6 Cycles
    localparam OP_INC_ABS = 8'hEE;  // 2 Bytes, 6 Cycles
    localparam OP_INC_ABSX = 8'hFE; // 3 Bytes, 7 Cycles

    // DEC, memory = memory - 1, modifies Z, N
    localparam OP_DEC_ZP = 8'hC6;   // 2 Bytes, 5 Cycles
    localparam OP_DEC_ZPX = 8'hD6;  // 2 Bytes, 6 Cycles
    localparam OP_DEC_ABS = 8'hCE;  // 2 Bytes, 6 Cycles
    localparam OP_DEC_ABSX = 8'hDE; // 3 Bytes, 7 Cycles

    // INX, X = X + 1, modifies Z, N
    localparam OP_INX = 8'hE8; // 1 Bytes, 2 Cycles
    
    // INY, Y = Y + 1, modifies Z, N
    localparam OP_INY = 8'hC8; // 1 Bytes, 2 Cycles

    // DEX, X = X - 1, modifies Z, N
    localparam OP_DEX = 8'hCA; // 1 Bytes, 2 Cycles
    
    // DEY, Y = Y - 1, modifies Z, N
    localparam OP_DEY = 8'h88; // 1 Bytes, 2 Cycles

    // #endregion
    //#################################################################
    // #region                  SHIFT
    //#################################################################
    
    // ASL, [carry value [7:0] 0] << 1, modifies: C, N, Z
    localparam OP_ASL_A = 8'h0A;    // Accumulator, 1 Byte, 2 Cycles
    localparam OP_ASL_ZP = 8'h06;   // 2 Byte, 2 Cycles
    localparam OP_ASL_ZPX = 8'h16;  // 2 Byte, 2 Cycles
    localparam OP_ASL_ABS = 8'h0E;  // 3 Byte, 2 Cycles
    localparam OP_ASL_ABSX = 8'h1E; // 3 Byte, 2 Cycles

    // LSR, [0 [7:0] carry value] >> 1, modifies: C, N, Z
    localparam OP_LSR_A = 8'h4A;    // Accumulator, 1 Byte, 2 Cycles
    localparam OP_LSR_ZP = 8'h46;   // 2 Byte, 5 Cycles
    localparam OP_LSR_ZPX = 8'h56;  // 2 Byte, 6 Cycles
    localparam OP_LSR_ABS = 8'h4E;  // 3 Byte, 6 Cycles
    localparam OP_LSR_ABSX = 8'h5E; // 3 Byte, 7 Cycles

    // ROL, [new carry value [7:0] old carry value ] << 1, modifies: C, Z, N
    localparam OP_ROL_A = 8'h2A;    // 1 Byte, 2 Cycles
    localparam OP_ROL_ZP = 8'h26;   // 2 Byte, 5 Cycles
    localparam OP_ROL_ZPX = 8'h36;  // 2 Byte, 6 Cycles
    localparam OP_ROL_ABS = 8'h2E;  // 3 Byte, 6 Cycles
    localparam OP_ROL_ABSX = 8'h3E; // 3 Byte, 7 Cycles

    // ROR, [new carry value [7:0] old carry value ] >> 1, modifies: C, Z, N
    localparam OP_ROR_A = 8'h6A;    // 1 Byte, 2 Cycles
    localparam OP_ROR_ZP = 8'h66;   // 2 Byte, 5 Cycles
    localparam OP_ROR_ZPX = 8'h76;  // 2 Byte, 6 Cycles
    localparam OP_ROR_ABS = 8'h6E;  // 3 Byte, 6 Cycles
    localparam OP_ROR_ABSX = 8'h7E; // 3 Byte, 7 Cycles

    // #endregion
    //#################################################################
    // #region                BITWISE LOGIC
    //#################################################################
    
    // AND, A = A & value, modifies Z, N
    localparam OP_AND_I = 8'h29;     // 2 Bytes, 2 Cycles
    localparam OP_AND_ZP = 8'h25;    // 2 Bytes, 3 Cycles
    localparam OP_AND_ZPX = 8'h35;   // 2 Bytes, 4 Cycles
    localparam OP_AND_ABS = 8'h2D;   // 3 Bytes, 4 Cycles
    localparam OP_AND_ABSX = 8'h3D;  // 3 Bytes 4 Cycles, 5 if page cross
    localparam OP_AND_ABSY = 8'h39;  // 3 Bytes, 4 Cycles, 5 if page cross
    localparam OP_AND_INDRX = 8'h21; // 2 Bytes, 6 Cycles
    localparam OP_AND_INDRY = 8'h31; // 2 Bytes, 5 Cycles, 6 if page cross

    // ORA, A = A | value, modifies Z, N
    localparam OP_ORA_I = 8'h09;     // 2 Bytes, 2 Cycles
    localparam OP_ORA_ZP = 8'h05;    // 2 Bytes, 3 Cycles
    localparam OP_ORA_ZPX = 8'h15;   // 2 Bytes, 4 Cycles
    localparam OP_ORA_ABS = 8'h0D;   // 3 Bytes, 4 Cycles
    localparam OP_ORA_ABSX = 8'h1D;  // 3 Bytes 4 Cycles, 5 if page cross
    localparam OP_ORA_ABSY = 8'h19;  // 3 Bytes, 4 Cycles, 5 if page cross
    localparam OP_ORA_INDRX = 8'h01; // 2 Bytes, 6 Cycles
    localparam OP_ORA_INDRY = 8'h11; // 2 Bytes, 5 Cycles, 6 if page cross

    // EOR, A = A XOR value, modifies Z, N
    localparam OP_EOR_I = 8'h49;     // 2 Bytes, 2 Cycles
    localparam OP_EOR_ZP = 8'h45;    // 2 Bytes, 3 Cycles
    localparam OP_EOR_ZPX = 8'h55;   // 2 Bytes, 4 Cycles
    localparam OP_EOR_ABS = 8'h4D;   // 3 Bytes, 4 Cycles
    localparam OP_EOR_ABSX = 8'h5D;  // 3 Bytes 4 Cycles, 5 if page cross
    localparam OP_EOR_ABSY = 8'h59;  // 3 Bytes, 4 Cycles, 5 if page cross
    localparam OP_EOR_INDRX = 8'h41; // 2 Bytes, 6 Cycles
    localparam OP_EOR_INDRY = 8'h51; // 2 Bytes, 5 Cycles, 6 if page cross

    // BIT, A & memory, modifies Z, V, N || V = memory[6], N = memory[7]
    localparam OP_BIT_ZP = 8'h24;  // 2 Bytes, 3 Cycles
    localparam OP_BIT_ABS = 8'h24; // 3 Bytes, 4 Cycles


    //#################################################################
    //                           COMPARE
    //#################################################################

    // CMP, A - value, modifies: C, N, Z
    localparam OP_CMP_IMM  = 8'hC9; // 2 Byte, 2 Cycles
    localparam OP_CMP_ZP   = 8'hC5; // 2 Byte, 3 Cycles
    localparam OP_CMP_ZPX  = 8'hD5; // 2 Byte, 4 Cycles
    localparam OP_CMP_ABS  = 8'hCD; // 3 Byte, 4 Cycles
    localparam OP_CMP_ABSX = 8'hDD; // 3 Byte, 4+ Cycles (5 if page cross)
    localparam OP_CMP_ABSY = 8'hD9; // 3 Byte, 4+ Cycles
    localparam OP_CMP_INDX = 8'hC1; // 2 Byte, 6 Cycles
    localparam OP_CMP_INDY = 8'hD1; // 2 Byte, 5+ Cycles

    // CPX, X - value, modifies: C, N, Z
    localparam OP_CPX_IMM = 8'hE0; // 2 Byte, 2 Cycles
    localparam OP_CPX_ZP  = 8'hE4; // 2 Byte, 3 Cycles
    localparam OP_CPX_ABS = 8'hEC; // 3 Byte, 4 Cycles

    // CPY, Y - value, modifies: C, N, Z
    localparam OP_CPY_IMM = 8'hC0; // 2 Byte, 2 Cycles
    localparam OP_CPY_ZP  = 8'hC4; // 2 Byte, 3 Cycles
    localparam OP_CPY_ABS = 8'hCC; // 3 Byte, 4 Cycles

    // #endregion
    //#################################################################
    // #region                   BRANCH
    //#################################################################

    // PC = PC + 2 + memory
    // BCC, Branch if Carry Clear (C = 0), modifies: None
    localparam OP_BCC = 8'h90; // 2 Byte, 2+ Cycles (3 if taken, 4 on page cross)

    // BCS, Branch if Carry Set (C = 1), modifies: None
    localparam OP_BCS = 8'hB0; // 2 Byte, 2+ Cycles

    // BEQ, Branch if Equal (Z = 1), modifies: None
    localparam OP_BEQ = 8'hF0; // 2 Byte, 2+ Cycles

    // BNE, Branch if Not Equal (Z = 0), modifies: None
    localparam OP_BNE = 8'hD0; // 2 Byte, 2+ Cycles

    // BPL, Branch if Plus (N = 0), modifies: None
    localparam OP_BPL = 8'h10; // 2 Byte, 2+ Cycles

    // BMI, Branch if Minus (N = 1), modifies: None
    localparam OP_BMI = 8'h30; // 2 Byte, 2+ Cycles

    // BVC, Branch if Overflow Clear (V = 0), modifies: None
    localparam OP_BVC = 8'h50; // 2 Byte, 2+ Cycles

    // BVS, Branch if Overflow Set (V = 1), modifies: None
    localparam OP_BVS = 8'h70; // 2 Byte, 2+ Cycles

   // #endregion
    //#################################################################
    //  #region                  JUMP
    //#################################################################

    // JMP, Jump to Address (PC = address), modifies: None
    localparam OP_JMP_ABS = 8'h4C; // 3 Bytes, 3 Cycles (Absolute)
    localparam OP_JMP_IND = 8'h6C; // 3 Bytes, 5 Cycles (Indirect)

    // JSR, Jump to Subroutine (Push return address, PC = address), modifies: None
    localparam OP_JSR = 8'h20; // 3 Bytes, 6 Cycles

    // RTS, Return from Subroutine (PC = popped address + 1), modifies: None
    localparam OP_RTS = 8'h60; // 1 Byte, 6 Cycles

    // BRK, Force Interrupt (Push PC and P, PC = IRQ vector), modifies: I
    localparam OP_BRK = 8'h00; // 2 Bytes (1 opcode + 1 padding), 7 Cycles

    // RTI, Return from Interrupt (Pull P and PC), modifies: P (processor status)
    localparam OP_RTI = 8'h40; // 1 Byte, 6 Cycles

    //#endregion
    //#################################################################
    // #region                   STACK
    //#################################################################

    // PHA, Push Accumulator onto Stack, modifies: None
    localparam OP_PHA = 8'h48; // 1 Byte, 3 Cycles

    // PLA, Pull Accumulator from Stack, modifies: N, Z
    localparam OP_PLA = 8'h68; // 1 Byte, 4 Cycles

    // PHP, Push Processor Status onto Stack, modifies: None
    localparam OP_PHP = 8'h08; // 1 Byte, 3 Cycles

    // PLP, Pull Processor Status from Stack, modifies: P (processor status)
    localparam OP_PLP = 8'h28; // 1 Byte, 4 Cycles

    // TXS, Transfer X Register to Stack Pointer (SP = X), modifies: None
    localparam OP_TXS = 8'h9A; // 1 Byte, 2 Cycles

    // TSX, Transfer Stack Pointer to X Register (X = SP), modifies: N, Z
    localparam OP_TSX = 8'hBA; // 1 Byte, 2 Cycles

    // #endregion
    //#################################################################
    // #region                    FLAGS
    //#################################################################

    // CLC, Clear Carry Flag (C = 0), modifies: C
    localparam OP_CLC = 8'h18; // 1 Byte, 2 Cycles

    // SEC, Set Carry Flag (C = 1), modifies: C
    localparam OP_SEC = 8'h38; // 1 Byte, 2 Cycles

    // CLI, Clear Interrupt Disable Flag (I = 0), modifies: I
    localparam OP_CLI = 8'h58; // 1 Byte, 2 Cycles

    // SEI, Set Interrupt Disable Flag (I = 1), modifies: I
    localparam OP_SEI = 8'h78; // 1 Byte, 2 Cycles

    // CLD, Clear Decimal Mode Flag (D = 0), modifies: D
    localparam OP_CLD = 8'hD8; // 1 Byte, 2 Cycles

    // SED, Set Decimal Mode Flag (D = 1), modifies: D
    localparam OP_SED = 8'hF8; // 1 Byte, 2 Cycles

    // CLV, Clear Overflow Flag (V = 0), modifies: V
    localparam OP_CLV = 8'hB8; // 1 Byte, 2 Cycles
    // #endregion
    //#endregion

    

endmodule

module step_counter (
    parameter STEP = 1  // A step counter of width 4 as a result of using twice the cycles
)(                       // For each instruction
    input wire clk,
    input wire rst,
    input wire en, // Enable
    output reg [3:0] counter
);

    always @(posedge clk) begin
        if (rst) begin
            counter <= {4{1'b0}};
        end else if (en) begin
            counter <= counter + STEP[3:0];
        end
    end

endmodule

module memory_controller (
    input wire clk,
    input wire rst,
    input wire update_address,
    input wire en,
    input wire read_write, // 0 for read, 1 for write
    inout wire [7:0] data_bus,

);
    reg [15:0] address_reg;
    reg [0] step_counter; // 0 

    always @(posedge clk) begin
        if (rst) begin
            step_counter <= 2'b00;
        end 
        else if (en) begin
            if (update_address) begin
                if (step_counter == 1'b0) begin
                    // Update address on first step
                    address_reg[7:0] <= data_bus;
                    step_counter <= 1'b1;
                end else if (step_counter == 1'b1) begin
                    address_reg[15:8] <= data_bus;
                end
                
            end else begin
                step_counter <= 0;
                if (read_write == 1'b0) begin
                    //data_bus <= mem(address);
                end else begin
                    //mem(address) <= data_bus;
                end
            end
            
        end
    end

endmodule



module instruction_register (
    input wire clk,
    input wire rst,
    input wire load_ir,
    input wire force_brk,
    input wire [7:0] data,
    output reg [7:0] ir_out
);
    always @(posedge clk) begin
        if (rst) begin  // Force BRK
            ir_out <= 8'h00;
        end
        else if (load_ir) begin
            if (force_brk) begin
                // Force BRK
                ir_out <= 8'h00;
            end else begin
                ir_out <= data;
            end
        end
    end
endmodule