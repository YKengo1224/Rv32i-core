`default_nettype none
module riscv_rv32i
    import riscv_pkg::*;
(

    input wire clk_i,
    input wire rst_n_i,

    // instruction memory
    interface.master instr_if,
    //data memory
    interface.master data_if
);


    typedef enum logic [3:0] {
        NOP_TYPE,
        R_TYPE,
        I_TYPE,
        S_TYPE,
        B_TYPE,
        U_TYPE,
        J_TYPE
    } InstrType;


    typedef enum logic [3:0] {
        NOT_LS_TYPE,
        LB_TYPE,
        LH_TYPE,
        LW_TYPE,
        LBU_TYPE,
        LHU_TYPE,
        SB_TYPE,
        SH_TYPE,
        SW_TYPE
    } LsType;
    //###############signal define################

    //reg file
    logic [4:0]   reg_file_raddr1;
    logic [4:0]   reg_file_raddr2;
    logic [31:0]    reg_file_rs1_data;
    logic [31:0]    reg_file_rs2_data;

    logic [31:0] reg_file_wdata;
    logic [4:0]   reg_file_waddr;
    logic reg_file_we;

    register_file #(
        .BITWIDTH(32),
        .REG_NUM (32)
    ) reg_file_inst (
        .i_clk(clk_i),
        .i_rst_n(rst_n_i),
        .i_raddr1(reg_file_raddr1),
        .i_raddr2(reg_file_raddr2),
        .o_rs1(reg_file_rs1_data),
        .o_rs2(reg_file_rs2_data),
        .i_wdata(reg_file_wdata),
        .i_waddr(reg_file_waddr),
        .i_we(reg_file_we)
    );


    //csr_file
    logic        csr_we;
    logic [11:0] csr_raddr;
    logic [11:0] csr_waddr;
    logic [31:0] csr_wdata;
    wire  [31:0] csr_rdata;
    logic        csr_exception_flag;
    logic [31:0] csr_exception_mepc;
    logic [31:0] csr_exception_mcause;
    logic        csr_mret_flag;
    logic        csr_sret_flag;
    logic        csr_uret_flag;

    csr_file #() csr_file_inst (
        .clk_i(clk_i),
        .rst_n_i(rst_n_i),
        .csr_we(csr_we),
        .csr_raddr(csr_raddr),
        .csr_waddr(csr_waddr),
        .csr_wdata(csr_wdata),
        .csr_rdata(csr_rdata),
        .csr_exception_flag(csr_exception_flag),
        .csr_exception_mepc(csr_exception_mepc),
        .csr_exception_mcause(csr_exception_mcause),
        .csr_mret_flag(csr_mret_flag),
        .csr_sret_flag(csr_sret_flag),
        .csr_uret_flag(csr_uret_flag)
    );

    //IF
    typedef enum {
        S_IDLE,
        S_THROUGH,
        S_SEND,
        S_WAIT_ACK
    } WbState;

    typedef enum {
        S_IIDLE,
        S_ISEND,
        S_IWAIT_ACK,
        S_IHOLD

    } IfState;


    IfState          if_state_next;
    IfState          if_state;

    logic            if_new_fetch_flag;

    logic     [31:0] pc;
    logic     [31:0] pc_next;
    logic            if_valid;
    logic     [31:0] if_ir;
    logic     [31:0] if_pc;
    logic            if_valid_reg;
    logic     [31:0] if_pc_reg;
    logic     [31:0] if_ir_reg;
    logic            id_ready_reg;


    //ID
    logic            id_ready;
    logic            id_en;

    logic     [31:0] id_pc;


    InstrType        instr_type;

    logic            load_use_hazard;


    logic            id_valid;
    InstrType        id_instr_type;
    logic     [ 4:0] id_rd;
    logic     [ 4:0] id_rs1;
    logic     [ 4:0] id_rs2;
    logic     [31:0] id_rs1_data;
    logic     [31:0] id_rs2_data;
    logic     [31:0] id_imm;

    logic     [ 6:0] id_opcode;
    logic     [ 2:0] id_funct3;
    logic     [ 6:0] id_funct7;
    LsType           id_ls_type;

    logic            id_csr_en;
    logic     [11:0] id_csr_addr;
    logic     [31:0] id_csr_rdata;
    logic            id_csr_exception_flag;
    logic     [11:0] id_csr_raddr;



    typedef enum logic [1:0] {
        NOT_RET_TYPE,
        URET,
        SRET,
        MRET
    } ret_type_t;

    logic             id_csr_ret_flag;
    ret_type_t        id_csr_ret_type;




    logic             branch_flag;
    logic      [31:0] branch_pc;

    //EX
    logic      [ 3:0] alu_op;
    logic      [31:0] alu_din1;
    logic      [31:0] alu_din2;
    logic      [31:0] alu_dout;

    logic      [31:0] fwd_rs1;
    logic      [31:0] fwd_rs2;
    logic      [31:0] fwd_csr;

    logic             ex_ready;
    logic             ex_en;
    logic             ex_valid;
    logic      [31:0] ex_pc;
    logic      [ 4:0] ex_rd;
    logic      [31:0] ex_rs2_data;
    logic      [31:0] ex_imm;
    logic      [31:0] ex_alu;
    logic      [ 6:0] ex_opcode;
    InstrType         ex_instr_type;
    LsType            ex_ls_type;
    logic             ex_wb_en;
    logic      [31:0] ex_wb_data;

    logic             ex_csr_en;
    logic      [11:0] ex_csr_addr;
    logic      [31:0] ex_csr_wdata;
    logic             ex_csr_exception_flag;
    logic             ex_csr_ret_flag;
    ret_type_t        ex_csr_ret_type;

    //mem
    WbState           mem_state_next;
    WbState           mem_state;

    logic      [ 4:0] ex_rd_reg;
    LsType            ex_ls_type_reg;

    logic             mem_valid;
    logic             mem_ready;
    logic      [31:0] mem_pc;
    logic      [ 4:0] mem_rd;
    logic             mem_wb_en;
    logic      [31:0] mem_wb_data;
    logic             mem_csr_en;
    logic      [11:0] mem_csr_addr;
    logic      [31:0] mem_csr_wdata;
    logic             mem_csr_exception_flag;
    logic             mem_csr_ret_flag;
    ret_type_t        mem_csr_ret_type;

    logic      [31:0] mem_csr_rdata;
    logic      [11:0] mem_csr_raddr;


    logic             exception_flag;
    logic      [31:0] exception_vec_pc;
    logic             exception_flag_reg;
    logic      [31:0] exception_vec_pc_reg;


    //############################################


    //##################################3
    //IF (Instraction Fetch)
    //##################################3

    always_comb begin
        if_state_next = if_state;
        case (if_state)
            S_IIDLE: if_state_next = S_ISEND;
            S_ISEND: if_state_next = S_IWAIT_ACK;
            S_IWAIT_ACK: begin
                if (instr_if.ack) begin
                    if (id_ready) begin
                        if_state_next = S_ISEND;
                    end else begin
                        if_state_next = S_IHOLD;
                    end
                end
            end
            S_IHOLD: if (id_ready) if_state_next = S_ISEND;
            default: if_state_next = S_IIDLE;
        endcase
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            if_state <= S_IIDLE;
        end else begin
            if_state <= if_state_next;
        end
    end



    // always_ff @(posedge clk_i or negedge rst_n_i) begin
    //     if (!rst_n_i) begin
    //         pc <= '0;
    //     end else if ((if_state != S_IIDLE) && (if_state_next == S_ISEND)) begin
    //         if (branch_flag) begin
    //             pc <= branch_pc;
    //         end else begin
    //             pc <= pc + 'd4;
    //         end
    //     end
    // end

    assign if_new_fetch_flag = (if_state != S_IIDLE) && (if_state_next == S_ISEND);


    always_comb begin
        pc_next = pc;
        if (if_new_fetch_flag) begin
            if (exception_flag) begin
                pc_next = exception_vec_pc;
            end else if (branch_flag) begin
                pc_next = branch_pc;
            end else begin
                pc_next = pc + 'd4;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            pc <= '0;
        end else begin
            pc <= pc_next;
        end
    end


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            instr_if.cyc  <= 1'b0;
            instr_if.stb  <= 1'b0;
            instr_if.we   <= 1'b0;
            instr_if.sel  <= '0;
            instr_if.addr <= '0;
        end else if ((if_state_next != S_IIDLE) && (if_state_next != S_IHOLD)) begin
            instr_if.cyc  <= 1'b1;
            instr_if.stb  <= 1'b1;
            instr_if.we   <= 1'b0;
            instr_if.sel  <= 4'hF;
            instr_if.addr <= pc_next;
        end else begin
            instr_if.cyc  <= 1'b0;
            instr_if.stb  <= 1'b0;
            instr_if.we   <= 1'b0;
            instr_if.sel  <= '0;
            instr_if.addr <= '0;
        end
    end

    assign if_ir = (!id_ready_reg) ? if_ir_reg : instr_if.rdata;
    assign if_pc = (!id_ready_reg) ? if_pc_reg : instr_if.addr;

    always_comb begin
        if (!id_ready_reg) begin
            if_valid = if_valid_reg;
        end else if (branch_flag || exception_flag) begin
            if_valid = 1'b0;
        end else begin
            if_valid = instr_if.ack;
        end
    end


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            if_ir_reg <= '0;
            if_pc_reg <= '0;
            if_valid_reg <= 1'b0;
        end else if ((if_state == S_IWAIT_ACK) && (if_state_next == S_IHOLD)) begin
            if_ir_reg <= instr_if.rdata;
            if_pc_reg <= instr_if.addr;
            if_valid_reg <= instr_if.ack;
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_ready_reg <= 1'b0;
        end else begin
            id_ready_reg <= id_ready;
        end
    end
    //###################################
    //END:IF 
    //###################################


    //###################################
    //ID (Instraction Decode)
    //###################################

    always_comb begin
        load_use_hazard = 1'b0;
        case (ex_ls_type)
            LB_TYPE, LH_TYPE, LW_TYPE, LBU_TYPE, LHU_TYPE: begin
                if ((ex_rd != 5'd0) && ((id_rs1 == ex_rd) || (id_rs2 == ex_rd))) begin
                    load_use_hazard = 1'b1;
                end
            end
        endcase
    end


    assign id_en = if_valid && ex_ready && !load_use_hazard;
    assign id_ready = ex_ready && !load_use_hazard;


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_valid <= 1'b0;
        end else if (ex_ready) begin
            if (branch_flag || exception_flag) begin  //if  !mem_readu hold ex valid
                id_valid <= 1'b0;
            end else if (!load_use_hazard) begin  //if load_use_hazard, hold valid signal
                id_valid <= if_valid;
            end
        end
    end


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_pc <= '0;
        end else if (id_en) begin
            id_pc <= if_pc;
        end
    end

    always_comb begin
        case (if_ir[6:0])
            7'b0110011: instr_type = R_TYPE;
            7'b0010011, 7'b0000011, 7'b1100111, 7'b1110011: instr_type = I_TYPE;
            7'b0100011: instr_type = S_TYPE;
            7'b1100011: instr_type = B_TYPE;
            7'b0110111, 7'b0010111: instr_type = U_TYPE;
            7'b1101111: instr_type = J_TYPE;
            default: instr_type = NOP_TYPE;
        endcase
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_rd <= '0;
            id_rs1 <= '0;
            id_rs2 <= '0;
            id_opcode <= '0;
            id_funct3 <= '0;
            id_funct7 <= '0;
            id_instr_type <= NOP_TYPE;
        end else if (id_en) begin
            id_rd <= if_ir[11:7];
            id_rs1 <= if_ir[19:15];
            id_rs2 <= if_ir[24:20];
            id_opcode <= if_ir[6:0];
            id_funct3 <= if_ir[14:12];
            id_funct7 <= if_ir[31:25];
            id_instr_type <= instr_type;
        end
    end

    assign reg_file_raddr1 = id_rs1;
    assign reg_file_raddr2 = id_rs2;
    assign id_rs1_data = reg_file_rs1_data;
    assign id_rs2_data = reg_file_rs2_data;



    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_imm <= '0;
        end else if (id_en) begin
            case (instr_type)
                R_TYPE: begin
                    id_imm <= 32'd0;
                end
                I_TYPE: begin
                    id_imm <= {{20{if_ir[31]}}, if_ir[31:20]};
                end
                S_TYPE: begin
                    id_imm <= {{20{if_ir[31]}}, if_ir[31:25], if_ir[11:7]};
                end
                B_TYPE: begin
                    id_imm <= {
                        {19{if_ir[31]}}, if_ir[31], if_ir[7], if_ir[30:25], if_ir[11:8], 1'b0
                    };
                end
                U_TYPE: begin
                    id_imm <= {if_ir[31:12], 12'b0};
                end
                J_TYPE: begin
                    id_imm <= {
                        {11{if_ir[31]}}, if_ir[31], if_ir[19:12], if_ir[20], if_ir[30:21], 1'b0
                    };
                end
                default: begin
                    id_imm <= 32'd0;
                end
            endcase
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_ls_type <= NOT_LS_TYPE;
        end else if (id_en) begin
            if (instr_type == I_TYPE) begin
                if (if_ir[6:0] == 7'b0000011) begin  //opcode == 
                    case (if_ir[14:12])  //funct3
                        3'b000:  id_ls_type <= LB_TYPE;
                        3'b001:  id_ls_type <= LH_TYPE;
                        3'b010:  id_ls_type <= LW_TYPE;
                        3'b100:  id_ls_type <= LBU_TYPE;
                        3'b101:  id_ls_type <= LHU_TYPE;
                        default: id_ls_type <= NOT_LS_TYPE;
                    endcase
                end else begin
                    id_ls_type <= NOT_LS_TYPE;
                end
            end else if (instr_type == S_TYPE) begin
                case (if_ir[14:12])  // funct3
                    3'b000:  id_ls_type <= SB_TYPE;
                    3'b001:  id_ls_type <= SH_TYPE;
                    3'b010:  id_ls_type <= SW_TYPE;
                    default: id_ls_type <= NOT_LS_TYPE;
                endcase
            end else begin
                id_ls_type <= NOT_LS_TYPE;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            id_csr_en <= 1'b0;
            id_csr_addr <= '0;
            id_csr_rdata <= '0;
            id_csr_exception_flag <= 1'b0;
            id_csr_ret_flag <= '0;
            id_csr_ret_type <= NOT_RET_TYPE;
        end else if (id_en) begin

            if (if_ir[6:0] == 7'b1110011) begin

                //
                if (if_ir[14:12] == 3'b000) begin

                    //ecall
                    if (if_ir[24:20] == 5'b00000) begin
                        id_csr_en <= 1'b0;
                        id_csr_addr <= '0;
                        id_csr_rdata <= '0;
                        id_csr_exception_flag <= 1'b1;
                        id_csr_ret_flag <= 1'b0;
                        id_csr_ret_type <= NOT_RET_TYPE;
                        //mret,uret,sret
                    end else if (if_ir[24:20] == 5'b00010) begin
                        id_csr_en <= 1'b0;
                        id_csr_addr <= 12'h305;  //mtvec
                        id_csr_rdata <= csr_rdata;
                        id_csr_exception_flag <= 1'b0;
                        id_csr_ret_flag <= 1'b1;
                        case (if_ir[31:27])
                            5'b00000: id_csr_ret_type <= URET;
                            5'b00010: id_csr_ret_type <= SRET;
                            5'b00110: id_csr_ret_type <= MRET;
                            default:  id_csr_ret_type <= NOT_RET_TYPE;
                        endcase
                    end

                    //csrrw(i),csrrs(i),csrrc(i)
                end else begin
                    id_csr_en <= 1'b1;
                    id_csr_addr <= if_ir[31:20];
                    id_csr_rdata <= csr_rdata;
                    id_csr_exception_flag <= 1'b0;
                    id_csr_ret_flag <= '0;
                    id_csr_ret_type <= NOT_RET_TYPE;
                end
            end else begin
                id_csr_en <= 1'b0;
                id_csr_addr <= '0;
                id_csr_rdata <= '0;
                id_csr_exception_flag <= 1'b0;
                id_csr_ret_flag <= '0;
                id_csr_ret_type <= NOT_RET_TYPE;
            end
        end
    end

    //assign id_csr_raddr = if_ir[31:20];
    always_comb begin
        id_csr_raddr = if_ir[31:20];
        if ((if_ir[6:0] == 7'b1110011) && (if_ir[24:20] == 5'b00010)) begin
            case (if_ir[31:27])
                5'b00000: id_csr_raddr = 12'h041;  //URET              
                5'b00010: id_csr_raddr = 12'h141;  //SRET
                5'b00110: id_csr_raddr = 12'h341;  //MRET
            endcase
        end
    end


    //###################################
    //END:ID
    //###################################



    //###################################
    //EX (EXecution)
    //###################################

    assign ex_ready = mem_ready;


    assign ex_en = id_valid && ex_ready;

    always_comb begin
        if (ex_valid && ex_wb_en) begin
            fwd_rs1 = ((ex_rd == id_rs1) && (id_rs1 != '0)) ? ex_wb_data : id_rs1_data;
            fwd_rs2 = ((ex_rd == id_rs2) && (id_rs2 != '0)) ? ex_wb_data : id_rs2_data;
        end else if (mem_valid && mem_wb_en) begin
            fwd_rs1 = ((mem_rd == id_rs1) && (id_rs1 != '0)) ? mem_wb_data : id_rs1_data;
            fwd_rs2 = ((mem_rd == id_rs2) && (id_rs2 != '0)) ? mem_wb_data : id_rs2_data;
        end else begin
            fwd_rs1 = id_rs1_data;
            fwd_rs2 = id_rs2_data;
        end
    end

    always_comb begin
        fwd_csr = id_csr_rdata;
        if (ex_valid && ex_csr_en) begin
            if (ex_csr_addr == id_csr_addr) begin
                fwd_csr = ex_csr_wdata;
            end
        end else if (mem_valid && mem_csr_en) begin
            if (mem_csr_addr == id_csr_addr) begin
                fwd_csr = mem_csr_wdata;
            end
        end
    end


    always_comb begin
        if (id_csr_en) begin  //csr instruction
            case (id_funct3[1:0])
                2'b01: alu_op = 4'b0000;  //csrrw(i)
                2'b10: alu_op = 4'b0110;  //csrrs(i)
                2'b11: alu_op = 4'b0111;  //csrrc(i)
            endcase
        end else begin
            case (id_instr_type)
                R_TYPE: alu_op = {id_funct7[5], id_funct3};
                I_TYPE: begin
                    case (id_opcode)
                        7'b00100_11:
                        alu_op = (id_funct3 == 3'b101)  ? {id_funct7[5], id_funct3} : {1'b0,id_funct3}; // id_funct3 = sra or srl
                        7'b00000_11, 7'b01000_11, 7'b1100111: alu_op = 4'b0000;
                        default: alu_op = 4'b1111;
                    endcase
                end
                S_TYPE, U_TYPE, J_TYPE, B_TYPE: alu_op = 4'b0000;

                default: alu_op = 4'b1111;
            endcase
        end
    end


    always_comb begin
        alu_din1 = fwd_rs1;
        if (id_csr_en) begin
            case (id_funct3)
                3'b001, 3'b101: alu_din1 = '0;  //csrrw(i)
                default: alu_din1 = fwd_csr;
            endcase
        end
        if ((id_instr_type == J_TYPE) || (id_instr_type == B_TYPE) || (id_instr_type == U_TYPE)) begin
            alu_din1 = id_pc;
        end
    end


    always_comb begin
        if (id_csr_en) begin  //csr
            case (id_funct3)
                3'b001, 3'b010: alu_din2 = fwd_rs1;  //csrrw,csrrs
                3'b011: alu_din2 = ~fwd_rs1;  //csrrc
                3'b101, 3'b110: alu_din2 = {27'd0, id_rs1};  //csrrwi,csrrsi
                3'b111: alu_din2 = ~{27'd0, id_rs1};  //csrrci
                default: alu_din2 = '0;
            endcase
        end else begin
            case (id_instr_type)
                R_TYPE: alu_din2 = fwd_rs2;
                I_TYPE, S_TYPE, U_TYPE, J_TYPE, B_TYPE: alu_din2 = id_imm;
                default: alu_din2 = 32'd0;
            endcase  // case (id_instr_type)
        end
    end


    always_comb begin
        case (alu_op)
            4'b0000: alu_dout = alu_din1 + alu_din2;
            4'b1000: alu_dout = alu_din1 - alu_din2;
            4'b0001: alu_dout = alu_din1 << alu_din2[4:0];  // 論理左シフト(下位5bit)
            4'b0010: alu_dout = $signed(alu_din1) < $signed(alu_din2);
            4'b0011: alu_dout = alu_din1 < alu_din2;  // 符号なし比較
            4'b0100: alu_dout = alu_din1 ^ alu_din2;
            4'b0101: alu_dout = alu_din1 >> alu_din2[4:0];  // 論理右シフト
            4'b1101: alu_dout = $signed(alu_din1) >>> alu_din2[4:0];  // 算術右シフト
            4'b0110: alu_dout = alu_din1 | alu_din2;
            4'b0111: alu_dout = alu_din1 & alu_din2;
            default: alu_dout = '0;
        endcase
    end


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_valid <= 1'b0;
        end else if (mem_ready) begin
            if (branch_flag  || exception_flag || load_use_hazard) begin  //if !mem_ready hold ex_valid 
                ex_valid <= 1'b0;
            end else begin
                ex_valid <= id_valid;
            end
        end
    end
    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_pc <= '0;
            ex_rd <= '0;
            ex_rs2_data <= '0;
            ex_imm <= '0;
            ex_opcode <= '0;
            ex_alu <= '0;
            ex_instr_type <= NOP_TYPE;
            ex_ls_type <= NOT_LS_TYPE;
        end else if (ex_en) begin
            ex_pc <= id_pc;
            ex_rd <= id_rd;
            ex_rs2_data <= fwd_rs2;
            ex_imm <= id_imm;
            ex_opcode <= id_opcode;
            ex_alu <= alu_dout;
            ex_instr_type <= id_instr_type;
            ex_ls_type <= id_ls_type;
        end else if (mem_ready) begin  // !id_valid && mem_ready
            ex_pc <= '0;
            ex_rd <= '0;
            ex_rs2_data <= '0;
            ex_imm <= '0;
            ex_opcode <= '0;
            ex_alu <= '0;
            ex_instr_type <= NOP_TYPE;
            ex_ls_type <= NOT_LS_TYPE;
        end
    end


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_wb_en <= 1'b0;
        end else if (ex_en) begin
            case (id_instr_type)
                R_TYPE, U_TYPE, J_TYPE: ex_wb_en <= 1'b1;
                I_TYPE: begin
                    if ((id_opcode == 7'b1110011) && (id_funct3 == 3'b000)) begin
                        ex_wb_en <= 1'b0;
                    end else begin
                        ex_wb_en <= (id_ls_type == NOT_LS_TYPE) ? 1'b1 : 1'b0;
                    end
                end
                default: ex_wb_en <= 1'b0;
            endcase
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_wb_data <= '0;
        end else if (ex_en) begin
            if (id_csr_en) begin
                ex_wb_data <= fwd_csr;
            end else begin
                case (id_instr_type)
                    U_TYPE: begin
                        if (id_opcode == 7'b0010111) begin
                            ex_wb_data <= alu_dout;
                        end else begin
                            ex_wb_data <= id_imm;
                        end
                    end
                    I_TYPE: begin
                        if (id_opcode == 7'b1100111) begin
                            ex_wb_data <= id_pc + 'd4;
                        end else begin
                            ex_wb_data <= (id_ls_type == NOT_LS_TYPE) ? alu_dout : '0;
                        end
                    end
                    J_TYPE: begin
                        ex_wb_data <= id_pc + 'd4;
                    end
                    default: begin
                        ex_wb_data <= alu_dout;
                    end
                endcase
            end
        end
    end


    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_csr_en <= 'd0;
            ex_csr_addr <= '0;
            ex_csr_wdata <= '0;
        end else if (ex_en) begin
            if (id_csr_en) begin
                ex_csr_en <= 1'b1;
                ex_csr_addr <= id_csr_addr;
                ex_csr_wdata <= alu_dout;
            end else begin
                ex_csr_en <= 'd0;
                ex_csr_addr <= '0;
                ex_csr_wdata <= '0;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_csr_exception_flag <= 1'b0;
            ex_csr_ret_flag <= 1'b0;
            ex_csr_ret_type <= NOT_RET_TYPE;
        end else if (ex_en) begin
            ex_csr_exception_flag <= id_csr_exception_flag;
            ex_csr_ret_flag <= id_csr_ret_flag;
            ex_csr_ret_type <= id_csr_ret_type;
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            branch_flag <= 1'b0;
            branch_pc   <= '0;
        end else if (branch_flag) begin
            if (if_new_fetch_flag) begin
                branch_flag <= 1'b0;
                branch_pc   <= '0;
            end
        end else if (ex_en) begin
            if (id_csr_ret_flag) begin
                branch_flag <= 1'b1;
                branch_pc   <= fwd_csr;
            end else begin
                case (id_instr_type)
                    I_TYPE: begin
                        if (id_opcode == 7'b1100111) begin
                            branch_flag <= 1'b1;
                            branch_pc   <= alu_dout & (~1);  //aligned                   
                        end else begin
                            branch_flag <= 1'b0;
                            branch_pc   <= '0;
                        end
                    end
                    J_TYPE: begin
                        branch_flag <= 1'b1;
                        branch_pc   <= alu_dout;
                    end
                    B_TYPE: begin
                        case (id_funct3)
                            3'b000: begin  //beq
                                if (fwd_rs1 == fwd_rs2) begin
                                    branch_flag <= 1'b1;
                                    branch_pc   <= alu_dout;
                                end else begin
                                    branch_flag <= 1'b0;
                                    branch_pc   <= '0;
                                end
                            end
                            3'b001: begin  //bne
                                if (fwd_rs1 != fwd_rs2) begin
                                    branch_flag <= 1'b1;
                                    branch_pc   <= alu_dout;
                                end else begin
                                    branch_flag <= 1'b0;
                                    branch_pc   <= '0;
                                end
                            end
                            3'b100: begin  //blt
                                if ($signed(fwd_rs1) < $signed(fwd_rs2)) begin
                                    branch_flag <= 1'b1;
                                    branch_pc   <= alu_dout;
                                end else begin
                                    branch_flag <= 1'b0;
                                    branch_pc   <= '0;
                                end
                            end
                            3'b101: begin  //bge
                                if ($signed(fwd_rs1) >= $signed(fwd_rs2)) begin
                                    branch_flag <= 1'b1;
                                    branch_pc   <= alu_dout;
                                end else begin
                                    branch_flag <= 1'b0;
                                    branch_pc   <= '0;
                                end
                            end
                            3'b110: begin  //bltu
                                if (fwd_rs1 < fwd_rs2) begin
                                    branch_flag <= 1'b1;
                                    branch_pc   <= alu_dout;
                                end else begin
                                    branch_flag <= 1'b0;
                                    branch_pc   <= '0;
                                end
                            end
                            3'b111: begin  //bgeu
                                if (fwd_rs1 >= fwd_rs2) begin
                                    branch_flag <= 1'b1;
                                    branch_pc   <= alu_dout;
                                end else begin
                                    branch_flag <= 1'b0;
                                    branch_pc   <= '0;
                                end
                            end
                            default: begin
                                branch_flag <= 1'b0;
                                branch_pc   <= '0;
                            end
                        endcase
                    end
                endcase
            end
        end
    end




    //###################################
    //END:EX
    //###################################


    //###################################
    //MEM(MEMory Access)
    //###################################



    always_comb begin
        mem_state_next = mem_state;
        if (exception_flag) begin
            mem_state_next = S_IDLE;
        end else begin
            case (mem_state)
                S_IDLE, S_THROUGH: begin
                    if (ex_valid) begin
                        if (ex_ls_type == NOT_LS_TYPE) begin
                            mem_state_next = S_THROUGH;
                        end else begin
                            mem_state_next = S_SEND;
                        end
                    end else begin
                        mem_state_next = S_IDLE;
                    end
                end
                // S_THROUGH: begin
                //     mem_state_next = S_IDLE;
                // end
                S_SEND: begin
                    mem_state_next = S_WAIT_ACK;
                end
                S_WAIT_ACK: begin
                    if (data_if.ack) begin
                        mem_state_next = S_IDLE;
                    end
                    // if (data_if.ack) begin
                    //     if (ex_valid) begin
                    //         mem_state_next = (ex_ls_type == NOT_LS_TYPE) ? S_THROUGH : S_SEND;
                    //     end else begin
                    //         mem_state_next = S_IDLE;
                    //     end
                    // end
                end
                default: begin
                    mem_state_next = S_IDLE;
                end
            endcase  // case (mem_state)
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            mem_state <= S_IDLE;
        end else begin
            mem_state <= mem_state_next;
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            mem_ready <= 1'b0;
        end else begin
            //mem_ready <=((mem_state != S_WAIT_ACK) && (mem_state_next == S_IDLE) ) || (mem_state_next == S_THROUGH);
            case (mem_state_next)
                S_IDLE: mem_ready <= 1'b1;
                S_THROUGH: mem_ready <= 1'b1;
                S_SEND: mem_ready <= 1'b0;
                S_WAIT_ACK: mem_ready <= 1'b0;
                default: mem_ready <= 1'b1;
            endcase

        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            data_if.addr <= '0;
            data_if.cyc  <= 1'b0;
            data_if.stb  <= 1'b0;
            data_if.we   <= 1'b0;
        end else begin
            if (mem_state_next == S_IDLE) begin
                data_if.addr <= '0;
                data_if.cyc  <= 1'b0;
                data_if.stb  <= 1'b0;
                data_if.we   <= 1'b0;
            end else if (mem_state_next == S_SEND) begin
                case (ex_ls_type)
                    LB_TYPE, LH_TYPE, LW_TYPE, LBU_TYPE, LHU_TYPE: begin
                        data_if.addr <= ex_alu;
                        data_if.cyc  <= 1'b1;
                        data_if.stb  <= 1'b1;
                        data_if.we   <= 1'b0;
                    end
                    SB_TYPE, SH_TYPE, SW_TYPE: begin
                        data_if.addr <= ex_alu;
                        data_if.cyc  <= 1'b1;
                        data_if.stb  <= 1'b1;
                        data_if.we   <= 1'b1;
                    end
                    default: begin
                        data_if.addr <= '0;
                        data_if.cyc  <= 1'b0;
                        data_if.stb  <= 1'b0;
                        data_if.we   <= 1'b0;
                    end
                endcase
            end
        end
    end

    //Write data
    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            data_if.wdata <= '0;
        end else begin
            if (mem_state_next == S_IDLE) begin
                data_if.wdata <= '0;
            end else if (mem_state_next != S_IDLE) begin
                case (ex_ls_type)
                    SB_TYPE: begin
                        data_if.wdata <= {24'h0, ex_rs2_data[7:0]};
                    end
                    SH_TYPE: begin
                        data_if.wdata <= {24'h0, ex_rs2_data[15:0]};
                    end
                    SW_TYPE: begin
                        data_if.wdata <= ex_rs2_data;

                    end
                    default: begin
                        data_if.wdata <= '0;
                    end
                endcase
            end
        end
    end


    //address select
    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            data_if.sel <= '0;
        end else begin
            if (mem_state_next == S_IDLE) begin
                data_if.sel <= '0;
            end else if (mem_state_next == S_SEND) begin
                case (ex_ls_type)
                    LB_TYPE, SB_TYPE, LBU_TYPE: data_if.sel <= 'b0001;
                    LH_TYPE, SH_TYPE, LHU_TYPE: data_if.sel <= 'b0011;
                    LW_TYPE, SW_TYPE: data_if.sel <= 'b1111;
                    default: data_if.sel <= 'b0000;
                endcase
            end
        end
    end



    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            ex_rd_reg <= '0;
            ex_ls_type_reg <= NOT_LS_TYPE;
        end else begin
            if (mem_state_next == S_IDLE) begin
                ex_rd_reg <= '0;
                ex_ls_type_reg <= NOT_LS_TYPE;
            end else if (mem_state_next == S_SEND) begin
                ex_rd_reg <= ex_rd;
                ex_ls_type_reg <= ex_ls_type;
            end
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            mem_valid <= '0;
            mem_pc <= '0;
            mem_rd <= '0;
            mem_wb_en <= 1'b0;
            mem_wb_data <= '0;
            mem_csr_en <= '0;
            mem_csr_addr <= '0;
            mem_csr_wdata <= '0;
            mem_csr_exception_flag <= 1'b0;
            mem_csr_ret_flag <= 1'b0;
            mem_csr_ret_type <= NOT_RET_TYPE;
        end else if (exception_flag) begin
            mem_valid <= '0;
            mem_pc <= '0;
            mem_rd <= '0;
            mem_wb_en <= 1'b0;
            mem_wb_data <= '0;
            mem_csr_en <= '0;
            mem_csr_addr <= '0;
            mem_csr_wdata <= '0;
            mem_csr_exception_flag <= 1'b0;
            mem_csr_ret_flag <= 1'b0;
            mem_csr_ret_type <= NOT_RET_TYPE;
        end else if (mem_state_next == S_THROUGH) begin  // if (!rst_n_i)
            mem_valid <= 1'b1;
            mem_rd <= ex_rd;
            mem_pc <= ex_pc;
            mem_wb_en <= ex_wb_en;
            mem_wb_data <= ex_wb_data;
            mem_csr_en <= ex_csr_en;
            mem_csr_addr <= ex_csr_addr;
            mem_csr_wdata <= ex_csr_wdata;
            mem_csr_exception_flag <= ex_csr_exception_flag;
            mem_csr_ret_flag <= ex_csr_ret_flag;
            mem_csr_ret_type <= ex_csr_ret_type;
        end else if (data_if.ack) begin  // if (!rst_n_i)
            mem_valid <= 1'b1;
            mem_pc <= '0;
            mem_rd <= ex_rd_reg;
            mem_csr_en <= '0;
            mem_csr_addr <= '0;
            mem_csr_wdata <= '0;
            mem_csr_exception_flag <= 1'b0;
            mem_csr_ret_flag <= 1'b0;
            mem_csr_ret_type <= NOT_RET_TYPE;
            //mem_rdata <= data_if.rdata;
            case (ex_ls_type_reg)
                LB_TYPE: begin
                    mem_wb_data <= {{24{data_if.rdata[7]}}, data_if.rdata[7:0]};
                    mem_wb_en   <= 1'b1;
                end
                LH_TYPE: begin
                    mem_wb_data <= {{16{data_if.rdata[15]}}, data_if.rdata[15:0]};
                    mem_wb_en   <= 1'b1;
                end
                LW_TYPE: begin
                    mem_wb_data <= data_if.rdata;
                    mem_wb_en <= 1'b1;
                    mem_csr_exception_flag <= 1'b0;
                end
                LBU_TYPE: begin
                    mem_wb_data <= {24'd0, data_if.rdata[7:0]};
                    mem_wb_en   <= 1'b1;
                end
                LHU_TYPE: begin
                    mem_wb_data <= {16'd0, data_if.rdata[15:0]};
                    mem_wb_en   <= 1'b1;
                end
                default: begin
                    mem_wb_data <= '0;
                    mem_wb_en   <= 1'b0;
                end
            endcase
        end else begin
            mem_valid <= '0;
            mem_pc <= '0;
            mem_rd <= '0;
            mem_wb_en <= 1'b0;
            mem_wb_data <= '0;
            mem_csr_en <= '0;
            mem_csr_addr <= '0;
            mem_csr_wdata <= '0;
            mem_csr_exception_flag <= 1'b0;
            mem_csr_ret_flag <= 1'b0;
            mem_csr_ret_type <= NOT_RET_TYPE;
        end
    end


    //###################################
    //END:MEM
    //###################################    


    //###################################
    //WB(Write Back)
    //###################################

    always_comb begin
        if (mem_valid) begin
            reg_file_we <= mem_wb_en;
            reg_file_wdata <= mem_wb_data;
            reg_file_waddr <= mem_rd;
        end else begin
            reg_file_we <= 1'b0;
            reg_file_wdata <= '0;
            reg_file_waddr <= '0;
        end
    end

    //
    always_comb begin
        if (mem_valid) begin
            csr_we = mem_csr_en;
            csr_waddr = mem_csr_addr;
            csr_wdata = mem_csr_wdata;
        end else begin
            csr_we = 1'b0;
            csr_waddr = '0;
            csr_wdata = '0;
        end
    end

    //ecall
    always_comb begin
        if (mem_valid && mem_csr_exception_flag) begin
            csr_exception_flag = 1'b1;
            csr_exception_mepc = mem_pc;
            csr_exception_mcause = 'd11;
            mem_csr_raddr = 12'h305;

        end else begin
            csr_exception_flag = 1'b0;
            csr_exception_mepc = '0;
            csr_exception_mcause = '0;
            mem_csr_raddr = 12'd0;
        end
    end

    always_comb begin
        if (mem_valid && mem_csr_ret_flag) begin
            case (mem_csr_ret_type)
                URET: begin
                    csr_uret_flag = 1'b1;
                    csr_sret_flag = 1'b0;
                    csr_mret_flag = 1'b0;
                end
                SRET: begin
                    csr_uret_flag = 1'b0;
                    csr_sret_flag = 1'b1;
                    csr_mret_flag = 1'b0;
                end
                MRET: begin
                    csr_uret_flag = 1'b0;
                    csr_sret_flag = 1'b0;
                    csr_mret_flag = 1'b1;
                end
                default: begin
                    csr_uret_flag = 1'b0;
                    csr_sret_flag = 1'b0;
                    csr_mret_flag = 1'b0;
                end
            endcase
        end else begin
            csr_uret_flag = 1'b0;
            csr_sret_flag = 1'b0;
            csr_mret_flag = 1'b0;
        end
    end


    always_comb begin
        mem_csr_rdata = (mem_valid && mem_csr_exception_flag) ? csr_rdata : '0;
    end


    assign csr_raddr = (mem_valid && mem_csr_exception_flag) ? mem_csr_raddr : id_csr_raddr;



    assign exception_flag = csr_exception_flag | exception_flag_reg;
    assign exception_vec_pc = (mem_valid && mem_csr_exception_flag) ? mem_csr_rdata : exception_vec_pc_reg;

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            exception_flag_reg   <= 1'b0;
            exception_vec_pc_reg <= '0;
        end else if (mem_valid && mem_csr_exception_flag) begin
            exception_flag_reg   <= 1'b1;
            exception_vec_pc_reg <= mem_csr_rdata;
        end else if (exception_flag && if_new_fetch_flag) begin
            exception_flag_reg   <= 1'b0;
            exception_vec_pc_reg <= '0;
        end
    end



    //###################################
    //END:WB
    //###################################
endmodule
`default_nettype wire
