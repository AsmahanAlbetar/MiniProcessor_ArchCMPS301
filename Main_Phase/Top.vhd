library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TOP is
    generic (
        DATA_WIDTH : integer := 32;
        MEM_DEPTH  : integer := 10
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        IN_Port  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        OUT_Port : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity;

architecture PIPELINED of TOP is
    component ALU
        generic (DATA_WIDTH : integer := 32);
        port (
            A       : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            B       : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            Opcode  : in  std_logic_vector(5 downto 0);
            ALU_out : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Zero    : out std_logic;
            Negative: out std_logic;
            Carry   : out std_logic
        );
    end component;

    component CCR_Unit
        port(
            clk          : in  std_logic;
            rst          : in  std_logic;
            Load         : in  std_logic;
            SetC_En      : in  std_logic;
            Zero_in      : in  std_logic;
            Negative_in  : in  std_logic;
            Carry_in     : in  std_logic;
            Zero_out     : out std_logic;
            Negative_out : out std_logic;
            Carry_out    : out std_logic
        );
    end component;

    component ControlUnit
        port (
            Opcode         : in std_logic_vector(5 downto 0);
            Z_flag         : in std_logic;
            N_flag         : in std_logic;
            C_flag         : in std_logic;

            PC_load        : out std_logic;
            PC_sel         : out std_logic_vector(1 downto 0);
            PC_inc_en      : out std_logic;

            Reg_one_write_en   : out std_logic;
            RegWrite2          : out std_logic;

            Rsrc1_addr_sel : out std_logic;
            Rdest_sel      : out std_logic;

            ALU_A_sel      : out std_logic;
            ALU_B_sel      : out std_logic;

            Mem_read_en    : out std_logic;
            Mem_write_en   : out std_logic;
            Mem_addr_sel   : out std_logic_vector(1 downto 0);
            Mem_data_sel   : out std_logic;

            WB_sel         : out std_logic_vector(1 downto 0);

            STACK_OP       : out std_logic_vector(1 downto 0);

            LoadFlags      : out std_logic;
            SetC_En        : out std_logic;
            OUT_en         : out std_logic;
            HLT             : out std_logic;
            Imm_signed       : out std_logic
        );
    end component;

    component Memory
        generic ( MEM_DEPTH : integer := 10; MEM_WIDTH : integer := 32);
        port (
            clk       : in std_logic;
            rst       : in std_logic;
            Address   : in std_logic_vector(MEM_DEPTH - 1 downto 0);
            Data_in   : in std_logic_vector(MEM_WIDTH - 1 downto 0);
            Data_out  : out std_logic_vector(MEM_WIDTH - 1 downto 0);
            Mem_Read  : in std_logic;
            Mem_Write : in std_logic
        );
    end component;

    component PC_Unit
        generic (DATA_WIDTH : integer := 32);
        port (
            clk       : in  std_logic;
            rst       : in  std_logic;
            Mem0_data : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_load   : in  std_logic;
            PC_in     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_inc    : in  std_logic;
            PC_out    : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    component Register_File
        generic (ADDR_WIDTH : integer := 3; DATA_WIDTH : integer := 32);
        port(
            clk        : in  std_logic;
            rst        : in  std_logic;
            RegWrite   : in  std_logic;
            RegWrite2  : in  std_logic;
            Rdst2_addr : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            Rdst2_data : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc1_addr : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            Rsrc2_addr : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            Rdst_addr  : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
            Rdst_data  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc1_data : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc2_data : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    component SP_Unit
        generic ( DATA_WIDTH: integer := 32 );
        port(
            clk        : in  std_logic;
            rst        : in  std_logic;
            Operation  : in  std_logic_vector(1 downto 0); -- "01" pop/inc, "10" push/dec
            Enb        : in  std_logic;
            SP_Out     : out std_logic_vector(DATA_WIDTH-1 downto 0);
            SP_For_Mem : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    component IF_DE_Pipeline
        generic (DATA_WIDTH : integer := 32);
        port (
            clk       : in std_logic;
            rst       : in std_logic;
            en        : in std_logic;
            --flush     : in std_logic;
            Instr_in   : in std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_in : in std_logic_vector(DATA_WIDTH-1 downto 0);
            --pred_in   : in std_logic;
            Instr_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_out: out std_logic_vector(DATA_WIDTH-1 downto 0)
            --pred_out  : out std_logic
        );
    end component;

    component ID_EX_Pipeline
        generic (DATA_WIDTH : integer := 32);
        port (
            clk     : in  std_logic;
            rst     : in  std_logic;

            opcode_in       : in std_logic_vector(5 downto 0);
            PC_in           : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc1_data_in   : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc2_data_in   : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc1_field_in  : in std_logic_vector(2 downto 0);
            Rsrc2_field_in  : in std_logic_vector(2 downto 0);
            imm32_in        : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rdst_field_in   : in std_logic_vector(2 downto 0);

            Z_flag_in       : in std_logic;
            N_flag_in       : in std_logic;
            C_flag_in       : in std_logic;

            PC_load_in      : in std_logic;
            PC_sel_in       : in std_logic_vector(1 downto 0);
            PC_inc_en_in    : in std_logic;

            Reg_one_write_en_in : in std_logic;
            ALU_A_sel_in    : in std_logic;
            ALU_B_sel_in    : in std_logic;

            Mem_read_en_in  : in std_logic;
            Mem_write_en_in : in std_logic;
            Mem_addr_sel_in : in std_logic_vector(1 downto 0);
            Mem_data_sel_in : in std_logic;

            WB_sel_in       : in std_logic_vector(1 downto 0);

            STACK_OP_in     : in std_logic_vector(1 downto 0);

            LoadFlags_in    : in std_logic;
            SetC_En_in      : in std_logic;
            OUT_en          : in std_logic;
            SP_For_Mem_in : in std_logic_vector(DATA_WIDTH-1 downto 0);
            IN_data_in: in std_logic_vector(DATA_WIDTH-1 downto 0);  
            -- flush     : in std_logic;
            -- pred_in   : in std_logic;


            opcode_out       : out std_logic_vector(5 downto 0);
            PC_out           : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc1_data_out   : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc2_data_out   : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc1_field_out  : out std_logic_vector(2 downto 0);
            Rsrc2_field_out  : out std_logic_vector(2 downto 0);
            imm32_out        : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rdst_field_out   : out std_logic_vector(2 downto 0);

            Z_flag_out       : out std_logic;
            N_flag_out       : out std_logic;
            C_flag_out       : out std_logic;

            PC_load_out      : out std_logic;
            PC_sel_out       : out std_logic_vector(1 downto 0);
            PC_inc_en_out    : out std_logic;

            Reg_one_write_en_out : out std_logic;
            ALU_A_sel_out    : out std_logic;
            ALU_B_sel_out    : out std_logic;

            Mem_read_en_out  : out std_logic;
            Mem_write_en_out : out std_logic;
            Mem_addr_sel_out : out std_logic_vector(1 downto 0);
            Mem_data_sel_out : out std_logic;

            WB_sel_out       : out std_logic_vector(1 downto 0);

            STACK_OP_out     : out std_logic_vector(1 downto 0);

            LoadFlags_out    : out std_logic;
            SetC_En_out      : out std_logic;
            OUT_en_out       : out std_logic;
            SP_For_Mem_out : out std_logic_vector(DATA_WIDTH-1 downto 0);
            IN_data_out: out std_logic_vector(DATA_WIDTH-1 downto 0)
            --pred_out  : out std_logic

        );
    end component;

    component EX_MEM_Pipeline
        generic (DATA_WIDTH : integer := 32);
        port (
            clk                 : in  std_logic;
            rst                 : in  std_logic;

            ALU_result_in       : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc2_data_in       : in std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_in               : in std_logic_vector(DATA_WIDTH-1 downto 0);
            imm32_in            : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rdst_field_in       : in std_logic_vector(2 downto 0);

            Z_flag_in           : in std_logic;
            N_flag_in           : in std_logic;
            C_flag_in           : in std_logic;

            Reg_one_write_en_in : in std_logic;
            Mem_read_en_in      : in std_logic;
            Mem_write_en_in     : in std_logic;
            Mem_addr_sel_in     : in std_logic_vector(1 downto 0);
            Mem_data_sel_in     : in std_logic;
            WB_sel_in           : in std_logic_vector(1 downto 0);
            STACK_OP_in         : in std_logic_vector(1 downto 0);
            LoadFlags_in        : in std_logic;
            SetC_En_in          : in std_logic;
            OUT_en          : in std_logic;
            SP_For_Mem_in : in std_logic_vector(DATA_WIDTH-1 downto 0);
            IN_data_in: in std_logic_vector(DATA_WIDTH-1 downto 0);  

            ALU_result_out      : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rsrc2_data_out      : out std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_out              : out std_logic_vector(DATA_WIDTH-1 downto 0);
            imm32_out           : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rdst_field_out      : out std_logic_vector(2 downto 0);

            Z_flag_out          : out std_logic;
            N_flag_out          : out std_logic;
            C_flag_out          : out std_logic;

            Reg_one_write_en_out : out std_logic;
            Mem_read_en_out      : out std_logic;
            Mem_write_en_out     : out std_logic;
            Mem_addr_sel_out     : out std_logic_vector(1 downto 0);
            Mem_data_sel_out     : out std_logic;
            WB_sel_out           : out std_logic_vector(1 downto 0);
            STACK_OP_out         : out std_logic_vector(1 downto 0);
            LoadFlags_out        : out std_logic;
            SetC_En_out          : out std_logic;
            OUT_en_out       : out std_logic;
            SP_For_Mem_out : out std_logic_vector(DATA_WIDTH-1 downto 0);
            IN_data_out: out std_logic_vector(DATA_WIDTH-1 downto 0)

        );
    end component;

    component MEM_WB_Pipeline
        generic (DATA_WIDTH : integer := 32);
        port (
            clk              : in  std_logic;
            rst              : in  std_logic;

            Mem_read_data_in : in std_logic_vector(DATA_WIDTH-1 downto 0);
            ALU_result_in    : in std_logic_vector(DATA_WIDTH-1 downto 0);
            imm32_in         : in std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_in            : in std_logic_vector(DATA_WIDTH-1 downto 0);
            Rdst_field_in    : in std_logic_vector(2 downto 0);

            Reg_one_write_en_in : in std_logic;
            WB_sel_in           : in std_logic_vector(1 downto 0);
            LoadFlags_in        : in std_logic;
            SetC_En_in          : in std_logic;
            OUT_en          : in std_logic;
            SP_For_Mem_in : in std_logic_vector(DATA_WIDTH-1 downto 0);
            IN_data_in: in std_logic_vector(DATA_WIDTH-1 downto 0);  

            Mem_read_data_out : out std_logic_vector(DATA_WIDTH-1 downto 0);
            ALU_result_out    : out std_logic_vector(DATA_WIDTH-1 downto 0);
            imm32_out         : out std_logic_vector(DATA_WIDTH-1 downto 0);
            PC_out            : out std_logic_vector(DATA_WIDTH-1 downto 0);
            Rdst_field_out    : out std_logic_vector(2 downto 0);

            Reg_one_write_en_out : out std_logic;
            WB_sel_out           : out std_logic_vector(1 downto 0);
            LoadFlags_out        : out std_logic;
            SetC_En_out          : out std_logic;
            OUT_en_out       : out std_logic;
            SP_For_Mem_out : out std_logic_vector(DATA_WIDTH-1 downto 0);
            IN_data_out: out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    component Forwarding_Unit
    generic (
        DATA_WIDTH : integer := 32
    );
    port (
        ID_EX_rs1 : in std_logic_vector(2 downto 0);
        ID_EX_rs2 : in std_logic_vector(2 downto 0);
        EX_MEM_rd : in std_logic_vector(2 downto 0);
        MEM_WB_rd : in std_logic_vector(2 downto 0);
        EX_MEM_RegWrite : in std_logic;
        MEM_WB_RegWrite : in std_logic;
        ID_EX_rs1_data  : in std_logic_vector(DATA_WIDTH-1 downto 0);
        ID_EX_rs2_data  : in std_logic_vector(DATA_WIDTH-1 downto 0);
        EX_MEM_data     : in std_logic_vector(DATA_WIDTH-1 downto 0);
        MEM_WB_data     : in std_logic_vector(DATA_WIDTH-1 downto 0);
        ALU_op1 : out std_logic_vector(DATA_WIDTH-1 downto 0);
        ALU_op2 : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
    end component;

    -- Signals
    -- PC / IF
    signal PC_if         : std_logic_vector(DATA_WIDTH-1 downto 0); --in: FDR 
    signal PC_next       : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal Instr_if      : std_logic_vector(DATA_WIDTH-1 downto 0);

    -- IF/ID
    signal IFID_PC       : std_logic_vector(DATA_WIDTH-1 downto 0); --out:DFR
    signal IFID_Instr    : std_logic_vector(DATA_WIDTH-1 downto 0);

    -- ID
    signal Opcode_id     : std_logic_vector(5 downto 0);
    signal Rdst_id       : std_logic_vector(2 downto 0);
    signal Rsrc1_id      : std_logic_vector(2 downto 0);
    signal Rsrc2_id      : std_logic_vector(2 downto 0);
    signal imm32_id      : std_logic_vector(DATA_WIDTH-1 downto 0);

    signal Rsrc1_data_id : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal Rsrc2_data_id : std_logic_vector(DATA_WIDTH-1 downto 0);

    -- CU outputs (ID-stage control)
    signal PC_load_id        : std_logic;
    signal PC_sel_id         : std_logic_vector(1 downto 0);
    signal PC_inc_en_id      : std_logic;

    signal RegWrite_id       : std_logic;
    signal RegWrite2_id      : std_logic;

    signal Rsrc1_addr_sel_id : std_logic;
    signal Rdest_sel_id      : std_logic;

    signal ALU_A_sel_id      : std_logic;
    signal ALU_B_sel_id      : std_logic;

    signal Mem_read_id       : std_logic;
    signal Mem_write_id      : std_logic;
    signal Mem_addr_sel_id   : std_logic_vector(1 downto 0);
    signal Mem_data_sel_id   : std_logic;

    signal WB_sel_id         : std_logic_vector(1 downto 0);

    signal STACK_OP_id       : std_logic_vector(1 downto 0);

    signal LoadFlags_id      : std_logic;
    signal SetC_En_id        : std_logic;
    signal OUT_en_id         : std_logic;

    -- RF address mux outputs (ID stage)
    signal RF_Rsrc1_addr     : std_logic_vector(2 downto 0);
    signal RF_Rsrc2_addr     : std_logic_vector(2 downto 0);
    signal RF_Waddr_id       : std_logic_vector(2 downto 0); -- (not used directly; WB stage decides)

    -- ID/EX outputs
    signal IDEX_opcode       : std_logic_vector(5 downto 0);
    signal IDEX_PC           : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IDEX_Rsrc1_data   : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IDEX_Rsrc2_data   : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IDEX_imm32        : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IDEX_Rdst         : std_logic_vector(2 downto 0);

    signal IDEX_PC_load      : std_logic;
    signal IDEX_PC_sel       : std_logic_vector(1 downto 0);
    signal IDEX_PC_inc_en    : std_logic;

    signal IDEX_RegWrite     : std_logic;
    signal IDEX_ALU_A_sel    : std_logic;
    signal IDEX_ALU_B_sel    : std_logic;

    signal IDEX_Mem_read     : std_logic;
    signal IDEX_Mem_write    : std_logic;
    signal IDEX_Mem_addr_sel : std_logic_vector(1 downto 0);
    signal IDEX_Mem_data_sel : std_logic;

    Signal IDEX_Rsrc1_field : std_logic_vector(2 downto 0);
    Signal IDEX_Rsrc2_field : std_logic_vector(2 downto 0);

    signal IDEX_WB_sel       : std_logic_vector(1 downto 0);
    signal IDEX_STACK_OP     : std_logic_vector(1 downto 0);

    signal IDEX_LoadFlags    : std_logic;
    signal IDEX_SetC_En      : std_logic;
    signal IDEX_OUT_en      : std_logic;

    -- EX stage ALU
    signal ALU_A             : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ALU_B             : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ALU_result_ex     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ALU_Z_ex          : std_logic;
    signal ALU_N_ex          : std_logic;
    signal ALU_C_ex          : std_logic;

    -- EX/MEM outputs
    signal EXMEM_ALU_result  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal EXMEM_Rsrc2_data  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal EXMEM_PC          : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal EXMEM_imm32       : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal EXMEM_Rdst        : std_logic_vector(2 downto 0);

    signal EXMEM_RegWrite    : std_logic;
    signal EXMEM_Mem_read    : std_logic;
    signal EXMEM_Mem_write   : std_logic;
    signal EXMEM_Mem_addr_sel: std_logic_vector(1 downto 0);
    signal EXMEM_Mem_data_sel: std_logic;
    signal EXMEM_WB_sel      : std_logic_vector(1 downto 0);
    signal EXMEM_STACK_OP    : std_logic_vector(1 downto 0);
    signal EXMEM_LoadFlags   : std_logic;
    signal EXMEM_SetC_En     : std_logic;
    signal EXMEM_OUT_en      : std_logic;

    -- MEM/WB outputs
    signal MEMWB_MemData     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal MEMWB_ALU_result  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal MEMWB_imm32       : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal MEMWB_PC          : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal MEMWB_Rdst        : std_logic_vector(2 downto 0);

    signal MEMWB_RegWrite    : std_logic;
    signal MEMWB_WB_sel      : std_logic_vector(1 downto 0);
    signal MEMWB_LoadFlags   : std_logic;
    signal MEMWB_SetC_En     : std_logic;
    signal MEMWB_OUT_en      : std_logic;

    -- Writeback data
    signal WB_data           : std_logic_vector(DATA_WIDTH-1 downto 0);

    -- Memory interface
    signal Mem_Address       : std_logic_vector(MEM_DEPTH-1 downto 0);
    signal Mem_WriteData     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal Mem_ReadData      : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal Mem_Read_en_eff   : std_logic;
    signal Mem_Write_en_eff  : std_logic;

    -- SP
    signal SP_out            : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal SP_write_en       : std_logic;

    -- CCR (registered flags)
    signal CCR_Z             : std_logic;
    signal CCR_N             : std_logic;
    signal CCR_C             : std_logic;

    -- Flags packed for stack/memory
    signal Flags32           : std_logic_vector(DATA_WIDTH-1 downto 0);

    -- Reset vector read (Mem[0])
    signal Mem0_data_sig     : std_logic_vector(DATA_WIDTH-1 downto 0);

    -- PC input mux sources
    signal PC_from_Imm       : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal PC_from_Stack     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal PC_from_IntV      : std_logic_vector(DATA_WIDTH-1 downto 0);

    signal OUT_reg : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal SP_for_memory : std_logic_vector(DATA_WIDTH-1 downto 0);

    --push signals
    signal SP_For_Mem_id : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal SP_For_Mem_ex : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal SP_For_Mem_mem : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal SP_For_Mem_wb : std_logic_vector(DATA_WIDTH-1 downto 0);

    signal HLT:std_logic;
    signal HLT_reg : std_logic;
    signal Imm_signed : std_logic;

    signal FWD_A, FWD_B : std_logic_vector(DATA_WIDTH-1 downto 0);

    --stall signal
    signal IF_stall : std_logic;
    
    signal IN_data_id  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IN_data_ex  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IN_data_mem : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal IN_data_wb  : std_logic_vector(DATA_WIDTH-1 downto 0);

    --FSM/flush signals
    -- signal pred_taken_if   : std_logic;
    -- signal pred_taken_ifid : std_logic;
    -- signal pred_taken_idex : std_logic;

    -- signal is_branch_if  : std_logic;
    -- signal is_branch_ex  : std_logic;

    -- signal branch_target_if : std_logic_vector(31 downto 0);
    -- signal pc_plus1_if      : std_logic_vector(31 downto 0);

    -- signal actual_taken_ex  : std_logic;

    -- signal mispredict    : std_logic;
    -- signal flush_ifid    : std_logic;
    -- signal flush_idex    : std_logic;


begin
    -- 1) Program Counter Unit (uses Mem[0] on reset internally)

    -- PC input MUX sources (you can later refine these)
    PC_from_Imm   <= IDEX_imm32;          -- jump/call target (from EX stage imm)
    PC_from_Stack <= Mem_ReadData;        -- RET/RTI expects stack read data
    PC_from_IntV  <= x"00000100";         -- interrupt vector constant (example)

    -- PC Input MUX (PC_sel)
    with IDEX_PC_sel select
        PC_next <= PC_from_Imm   when "00",
                   PC_from_Stack when "01",
                   PC_from_IntV  when "10",
                   PC_next when others;
                   --std_logic_vector(unsigned(PC_if) + 1) when others;

    -- Mem0_data_sig is driven when memory address is 0
    Mem0_data_sig <= Mem_ReadData when unsigned(Mem_Address) = "0" else (others => '0');

    process(clk, rst)
        begin
            if rst = '1' then
                HLT_reg <= '0';
            elsif rising_edge(clk) then
                if HLT = '1' then
                    HLT_reg <= '1';  -- latch forever
                end if;
            end if;
        end process;

    PCU: PC_Unit
        generic map(DATA_WIDTH => DATA_WIDTH)
        port map(
            clk       => clk,
            rst       => rst,
            Mem0_data => Mem0_data_sig,
            PC_load   => PC_load_id and not IF_stall and not HLT_reg , --IDEX_PC_load and not HLT_reg and not IF_stall,
            PC_in     => PC_next,
            PC_inc    => PC_inc_en_id and not IF_stall  and not HLT_reg,--IDEX_PC_inc_en and not HLT_reg and not IF_stall,
            PC_out    => PC_if
        );


    -- 2) Unified Memory (Instruction + Data) + Memory Address MUX

    -- Memory Address MUX (PC / ALU_result / SP)
    -- We “prefer” MEM stage access; otherwise fetch from PC.
    process(all)
    begin
        -- default: instruction fetch
        Mem_Address      <= PC_if(MEM_DEPTH-1 downto 0);
        Mem_Read_en_eff  <= '1';
        Mem_Write_en_eff <= '0';

        -- if MEM stage is doing something, override address
        if (EXMEM_Mem_read = '1') or (EXMEM_Mem_write = '1') or (EXMEM_STACK_OP /= "00") then
            case EXMEM_Mem_addr_sel is
                when "00" => Mem_Address <= PC_if(MEM_DEPTH-1 downto 0); -- (rare)
                when "01" => Mem_Address <= EXMEM_ALU_result(MEM_DEPTH-1 downto 0);
                when "10" => Mem_Address <= SP_For_Mem_mem(MEM_DEPTH-1 downto 0); 
                when others => Mem_Address <= (others => '0');
            end case;

            Mem_Read_en_eff  <= EXMEM_Mem_read;
            Mem_Write_en_eff <= EXMEM_Mem_write;
        end if;
        --  if (EXMEM_STACK_OP /= "00") then
        --     Mem_Address <= SP_For_Mem_mem(MEM_DEPTH-1 downto 0);
        --     Mem_Read_en_eff  <= EXMEM_Mem_read;
        --     Mem_Write_en_eff <= EXMEM_Mem_write;
        -- end if;
    end process;

    IF_stall <= '1' when 
        (EXMEM_Mem_read = '1') and 
        (EXMEM_Mem_write = '1') --or 
        --(EXMEM_STACK_OP /= "00")
    else '0';


    MEM: Memory
        generic map(MEM_DEPTH => MEM_DEPTH, MEM_WIDTH => DATA_WIDTH)
        port map(
            clk       => clk,
            rst       => rst,
            Address   => Mem_Address,
            Data_in   => Mem_WriteData,
            Data_out  => Mem_ReadData,
            Mem_Read  => Mem_Read_en_eff,
            Mem_Write => Mem_Write_en_eff
        );

    -- Instruction fetch data (when memory is serving PC address)
    Instr_if <= Mem_ReadData;

    IN_data_id <= IN_Port;
    -- 3) IF/ID Pipeline
    IFID: IF_DE_Pipeline
        port map(
            clk       => clk,
            rst       => rst,
            en =>  not IF_stall,
            Instr_in  => Instr_if,
            PC_in     => PC_if,
            Instr_out => IFID_Instr,
            PC_out    => IFID_PC
        );

    -- 4) Decode fields + Immediate
    Opcode_id <= IFID_Instr(31 downto 26);
    Rdst_id   <= IFID_Instr(25 downto 23);
    Rsrc1_id  <= IFID_Instr(22 downto 20);
    Rsrc2_id  <= IFID_Instr(19 downto 17);
    imm32_id <=
    (DATA_WIDTH-1 downto 16 => IFID_Instr(15)) & IFID_Instr(15 downto 0)
        when Imm_signed = '1'
    else
    (DATA_WIDTH-1 downto 16 => '0') & IFID_Instr(15 downto 0);
    

    -- 5) CCR + flags packing
    Flags32 <= (DATA_WIDTH-1 downto 3 => '0') & CCR_N & CCR_C & CCR_Z;

    CCRi: CCR_Unit
        port map(
            clk          => clk,
            rst          => rst,
            Load         => MEMWB_LoadFlags,     -- update flags from WB stage
            SetC_En      => MEMWB_SetC_En,
            Zero_in      => ALU_Z_ex,
            Negative_in  => ALU_N_ex,
            Carry_in     => ALU_C_ex,
            Zero_out     => CCR_Z,
            Negative_out => CCR_N,
            Carry_out    => CCR_C
        );

    -- 6) Control Unit (ID stage)
    CU: ControlUnit
        port map(
            Opcode         => Opcode_id,
            Z_flag         => CCR_Z,
            N_flag         => CCR_N,
            C_flag         => CCR_C,

            PC_load        => PC_load_id,
            PC_sel         => PC_sel_id,
            PC_inc_en      => PC_inc_en_id,

            Reg_one_write_en => RegWrite_id,
            RegWrite2        => RegWrite2_id,

            Rsrc1_addr_sel => Rsrc1_addr_sel_id,
            Rdest_sel      => Rdest_sel_id,

            ALU_A_sel      => ALU_A_sel_id,
            ALU_B_sel      => ALU_B_sel_id,

            Mem_read_en    => Mem_read_id,
            Mem_write_en   => Mem_write_id,
            Mem_addr_sel   => Mem_addr_sel_id,
            Mem_data_sel   => Mem_data_sel_id,

            WB_sel         => WB_sel_id,

            STACK_OP       => STACK_OP_id,

            LoadFlags      => LoadFlags_id,
            SetC_En        => SetC_En_id,
            OUT_en         => OUT_en_id,
            HLT         => HLT,
            Imm_signed => Imm_signed
        );

    -- 7) Register File Address MUXes (ID stage)

    -- (A) Rsrc1_addr MUX: normal=Rsrc1
    RF_Rsrc1_addr <= Rsrc1_id when Rsrc1_addr_sel_id = '0' else Rdst_id;

    -- (B) Rsrc2 normally Rsrc2 (you can extend for SWAP if needed)
    RF_Rsrc2_addr <= Rsrc2_id;

    -- Destination write reg mux is effectively handled in WB stage
    -- (your design uses MEMWB_Rdst already coming from pipeline)

    -- 8) Register File (WB writes happen here)
    RF: Register_File
        port map(
            clk        => clk,
            rst        => rst,
            
            RegWrite   => MEMWB_RegWrite,
            RegWrite2  => '0',                 -- if you want SWAP dual-write, wire this too
            Rdst2_addr => (others => '0'),
            Rdst2_data => (others => '0'),

            Rsrc1_addr => RF_Rsrc1_addr,
            Rsrc2_addr => RF_Rsrc2_addr,

            Rdst_addr  => MEMWB_Rdst,
            Rdst_data  => WB_data,

            Rsrc1_data => Rsrc1_data_id,
            Rsrc2_data => Rsrc2_data_id
        );

        SP_For_Mem_id <= SP_out when STACK_OP_id = "00" else  -- No stack operation
                         SP_out when STACK_OP_id = "10" else  -- PUSH: use current SP
                         std_logic_vector(unsigned(SP_out) + 1);  -- POP: use SP+1

    -- 9) ID/EX Pipeline (control + data)
    IDEX: ID_EX_Pipeline
        port map(
            clk     => clk,
            rst     => rst,

            opcode_in       => Opcode_id,
            PC_in           => IFID_PC,
            Rsrc1_data_in   => Rsrc1_data_id,
            Rsrc2_data_in   => Rsrc2_data_id,
            Rsrc1_field_in  => RF_Rsrc1_addr,
            Rsrc2_field_in  => RF_Rsrc2_addr,
            imm32_in        => imm32_id,
            Rdst_field_in   => Rdst_id,

            Z_flag_in       => CCR_Z,
            N_flag_in       => CCR_N,
            C_flag_in       => CCR_C,

            PC_load_in      => PC_load_id,
            PC_sel_in       => PC_sel_id,
            PC_inc_en_in    => PC_inc_en_id,

            Reg_one_write_en_in => RegWrite_id,
            ALU_A_sel_in    => ALU_A_sel_id,
            ALU_B_sel_in    => ALU_B_sel_id,

            Mem_read_en_in  => Mem_read_id,
            Mem_write_en_in => Mem_write_id,
            Mem_addr_sel_in => Mem_addr_sel_id,
            Mem_data_sel_in => Mem_data_sel_id,

            WB_sel_in       => WB_sel_id,

            STACK_OP_in     => STACK_OP_id,

            LoadFlags_in    => LoadFlags_id,
            SetC_En_in      => SetC_En_id,
            OUT_en          => OUT_en_id,
            SP_For_Mem_in => SP_For_Mem_id,

            opcode_out       => IDEX_opcode,
            PC_out           => IDEX_PC,
            Rsrc1_data_out   => IDEX_Rsrc1_data,
            Rsrc2_data_out   => IDEX_Rsrc2_data,
            Rsrc1_field_out  => IDEX_Rsrc1_field,
            Rsrc2_field_out  => IDEX_Rsrc2_field,
            imm32_out        => IDEX_imm32,
            Rdst_field_out   => IDEX_Rdst,

            Z_flag_out       => open,
            N_flag_out       => open,
            C_flag_out       => open,

            PC_load_out      => IDEX_PC_load,
            PC_sel_out       => IDEX_PC_sel,
            PC_inc_en_out    => IDEX_PC_inc_en,

            Reg_one_write_en_out => IDEX_RegWrite,
            ALU_A_sel_out    => IDEX_ALU_A_sel,
            ALU_B_sel_out    => IDEX_ALU_B_sel,

            Mem_read_en_out  => IDEX_Mem_read,
            Mem_write_en_out => IDEX_Mem_write,
            Mem_addr_sel_out => IDEX_Mem_addr_sel,
            Mem_data_sel_out => IDEX_Mem_data_sel,

            WB_sel_out       => IDEX_WB_sel,

            STACK_OP_out     => IDEX_STACK_OP,

            LoadFlags_out    => IDEX_LoadFlags,
            SetC_En_out      => IDEX_SetC_En,
            OUT_en_out       => IDEX_OUT_en,
            SP_For_Mem_out => SP_For_Mem_ex,
            IN_data_in  => IN_data_id,
            IN_data_out => IN_data_ex
        );

    FWD: Forwarding_Unit
    port map(
        ID_EX_rs1 => IDEX_Rsrc1_field,
        ID_EX_rs2 => IDEX_Rsrc2_field,

        EX_MEM_rd => EXMEM_Rdst,
        MEM_WB_rd => MEMWB_Rdst,

        EX_MEM_RegWrite => EXMEM_RegWrite,
        MEM_WB_RegWrite => MEMWB_RegWrite,

        ID_EX_rs1_data => IDEX_Rsrc1_data,
        ID_EX_rs2_data => IDEX_Rsrc2_data,
        EX_MEM_data    => EXMEM_ALU_result,
        MEM_WB_data    => WB_data,

        ALU_op1 => FWD_A,
        ALU_op2 => FWD_B
    );

    -- 10) Stack Pointer Unit
    SP_write_en <= '1' when IDEX_STACK_OP /= "00" else '0';

    SPU: SP_Unit
        generic map(DATA_WIDTH => DATA_WIDTH)
        port map(
            clk       => clk,
            rst       => rst,
            Operation => IDEX_STACK_OP,
            Enb       => SP_write_en,
            SP_Out    => SP_out,
            SP_For_Mem => SP_for_memory
        );

    -- 11) ALU Input MUXes (EX stage)
        
    -- ALU selection AFTER forwarding
    ALU_A <= FWD_A when IDEX_ALU_A_sel = '0' else FWD_B;
    ALU_B <= FWD_B when IDEX_ALU_B_sel = '0' else IDEX_imm32;

    ALU_inst: ALU
        generic map(DATA_WIDTH => DATA_WIDTH)
        port map(
            A        => ALU_A,
            B        => ALU_B,
            Opcode   => IDEX_opcode,
            ALU_out  => ALU_result_ex,
            Zero     => ALU_Z_ex,
            Negative => ALU_N_ex,
            Carry    => ALU_C_ex
        );

    -- 12) EX/MEM Pipeline
    EXMEM: EX_MEM_Pipeline
        port map(
            clk                 => clk,
            rst                 => rst,

            ALU_result_in       => ALU_result_ex,
            Rsrc2_data_in       => IDEX_Rsrc1_data,  -- used for stores if needed   change from  IDEX_Rsrc2_data to IDEX_Rsrc1_data
            PC_in               => IDEX_PC,
            imm32_in            => IDEX_imm32,
            Rdst_field_in       => IDEX_Rdst,

            Z_flag_in           => ALU_Z_ex,
            N_flag_in           => ALU_N_ex,
            C_flag_in           => ALU_C_ex,

            Reg_one_write_en_in => IDEX_RegWrite,
            Mem_read_en_in      => IDEX_Mem_read,
            Mem_write_en_in     => IDEX_Mem_write,
            Mem_addr_sel_in     => IDEX_Mem_addr_sel,
            Mem_data_sel_in     => IDEX_Mem_data_sel,
            WB_sel_in           => IDEX_WB_sel,
            STACK_OP_in         => IDEX_STACK_OP,
            LoadFlags_in        => IDEX_LoadFlags,
            SetC_En_in          => IDEX_SetC_En,
            OUT_en              => IDEX_OUT_en,
            SP_For_Mem_in => SP_For_Mem_ex,

            ALU_result_out      => EXMEM_ALU_result,
            Rsrc2_data_out      => EXMEM_Rsrc2_data,
            PC_out              => EXMEM_PC,
            imm32_out           => EXMEM_imm32,
            Rdst_field_out      => EXMEM_Rdst,

            Z_flag_out          => open,
            N_flag_out          => open,
            C_flag_out          => open,

            Reg_one_write_en_out => EXMEM_RegWrite,
            Mem_read_en_out      => EXMEM_Mem_read,
            Mem_write_en_out     => EXMEM_Mem_write,
            Mem_addr_sel_out     => EXMEM_Mem_addr_sel,
            Mem_data_sel_out     => EXMEM_Mem_data_sel,
            WB_sel_out           => EXMEM_WB_sel,
            STACK_OP_out         => EXMEM_STACK_OP,
            LoadFlags_out        => EXMEM_LoadFlags,
            SetC_En_out          => EXMEM_SetC_En,
            OUT_en_out           => EXMEM_OUT_en,
            SP_For_Mem_out => SP_For_Mem_mem,
            IN_data_in  => IN_data_ex,
            IN_data_out => IN_data_mem
        );

    -- 13) Memory Data Input MUX (MEM stage)

    -- Because Mem_data_sel is 1-bit in your CU: we implement 2-way
    -- 0 => store Rsrc2_data (or Rsrc1 depending on ISA; you can swap)
    -- 1 => Flags32 (used for INT/RTI style)
    Mem_WriteData <= EXMEM_Rsrc2_data when EXMEM_Mem_data_sel = '0' else Flags32;  

    -- 14) MEM/WB Pipeline
    MEMWB: MEM_WB_Pipeline
        port map(
            clk => clk,
            rst => rst,

            Mem_read_data_in => Mem_ReadData,
            ALU_result_in    => EXMEM_ALU_result,
            imm32_in         => EXMEM_imm32,
            PC_in            => EXMEM_PC,
            Rdst_field_in    => EXMEM_Rdst,

            Reg_one_write_en_in => EXMEM_RegWrite,
            WB_sel_in           => EXMEM_WB_sel,
            LoadFlags_in        => EXMEM_LoadFlags,
            SetC_En_in          => EXMEM_SetC_En,
            OUT_en              => EXMEM_OUT_en,
            SP_For_Mem_in => SP_For_Mem_mem,

            Mem_read_data_out => MEMWB_MemData,
            ALU_result_out    => MEMWB_ALU_result,
            imm32_out         => MEMWB_imm32,
            PC_out            => MEMWB_PC,
            Rdst_field_out    => MEMWB_Rdst,

            Reg_one_write_en_out => MEMWB_RegWrite,
            WB_sel_out           => MEMWB_WB_sel,
            LoadFlags_out        => MEMWB_LoadFlags,
            SetC_En_out          => MEMWB_SetC_En,
            OUT_en_out           => MEMWB_OUT_en,
            SP_For_Mem_out => SP_For_Mem_wb,
            IN_data_in  => IN_data_mem,
            IN_data_out => IN_data_wb

        );

    -- 15) Writeback MUX (ALU / Mem / imm / IN)

    with MEMWB_WB_sel select
        WB_data <= MEMWB_ALU_result when "00",
                   MEMWB_MemData    when "01",
                   MEMWB_imm32      when "10",
                   IN_data_wb       when "11",
                   (others => '0')  when others;

    OUT_Port <= MEMWB_ALU_result when MEMWB_OUT_en = '1' else OUT_reg;

    process(clk, rst)
    begin
        if rst = '1' then
            OUT_reg <= (others => '0');
        elsif rising_edge(clk) then
            if MEMWB_OUT_en  = '1' then -- OUT selected
                OUT_reg <= MEMWB_ALU_result;
            end if;
        end if;
    end process;


end architecture;