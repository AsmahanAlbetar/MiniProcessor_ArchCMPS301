library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ID_EX_Pipeline is
    generic (DATA_WIDTH : integer := 32);
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        opcode_in       : in std_logic_vector(5 downto 0);
        PC_in           : in std_logic_vector(DATA_WIDTH-1 downto 0);
        Rsrc1_data_in   : in std_logic_vector(DATA_WIDTH-1 downto 0);
        Rsrc2_data_in   : in std_logic_vector(DATA_WIDTH-1 downto 0);
        Rsrc1_field_in  : in std_logic_vector(2 downto 0);  -- for data forwarding
        Rsrc2_field_in  : in std_logic_vector(2 downto 0);  -- for data forwarding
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
        Rsrc1_field_out  : out std_logic_vector(2 downto 0);            -- for data forwarding
        Rsrc2_field_out  : out std_logic_vector(2 downto 0);            -- for data forwarding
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
end entity;

architecture ID_EX_Pipeline_Arch of ID_EX_Pipeline is
    --signal pred_r : std_logic;
begin
    process(clk, rst)
    begin
        if rst = '1' then
            opcode_out        <= (others => '0');
            PC_out            <= (others => '0');
            Rsrc1_data_out    <= (others => '0');
            Rsrc2_data_out    <= (others => '0');
            Rdst_field_out    <= (others => '0');
            Rsrc1_field_out   <= (others => '0');
            Rsrc2_field_out   <= (others => '0');
            imm32_out         <= (others => '0');
            Z_flag_out        <= '0';
            N_flag_out        <= '0';
            C_flag_out        <= '0';
            PC_load_out       <= '0';
            PC_sel_out        <= (others => '0');
            PC_inc_en_out     <= '0';
            Reg_one_write_en_out <= '0';
            ALU_A_sel_out     <= '0';
            ALU_B_sel_out     <= '0';
            Mem_read_en_out   <= '0';
            Mem_write_en_out  <= '0';
            Mem_addr_sel_out  <= (others => '0');
            Mem_data_sel_out  <= '0';
            WB_sel_out        <= (others => '0');
            STACK_OP_out      <= (others => '0');
            LoadFlags_out     <= '0';
            SetC_En_out       <= '0';
            OUT_en_out        <= '0';
            SP_For_Mem_out <= (others => '0');
            IN_data_out <= (others => '0');
            --pred_out <= '0';
        elsif rising_edge(clk) then
            opcode_out        <= opcode_in;
            PC_out            <= PC_in;
            Rsrc1_data_out    <= Rsrc1_data_in;
            Rsrc2_data_out    <= Rsrc2_data_in;
            Rdst_field_out    <= Rdst_field_in;
            Rsrc1_field_out   <= Rsrc1_field_in;
            Rsrc2_field_out   <= Rsrc2_field_in;
            imm32_out         <= imm32_in;
            Z_flag_out        <= Z_flag_in;
            N_flag_out        <= N_flag_in;
            C_flag_out        <= C_flag_in;
            PC_load_out       <= PC_load_in;
            PC_sel_out        <= PC_sel_in;
            PC_inc_en_out     <= PC_inc_en_in;
            Reg_one_write_en_out <= Reg_one_write_en_in;
            ALU_A_sel_out     <= ALU_A_sel_in;
            ALU_B_sel_out     <= ALU_B_sel_in;
            Mem_read_en_out   <= Mem_read_en_in;
            Mem_write_en_out  <= Mem_write_en_in;
            Mem_addr_sel_out  <= Mem_addr_sel_in;
            Mem_data_sel_out  <= Mem_data_sel_in;
            WB_sel_out        <= WB_sel_in;
            STACK_OP_out      <= STACK_OP_in;
            LoadFlags_out     <= LoadFlags_in;
            SetC_En_out       <= SetC_En_in;
            OUT_en_out        <= OUT_en;
            SP_For_Mem_out <= SP_For_Mem_in;
            IN_data_out <= IN_data_in;
            --pred_out <= pred_r;
        end if;
    end process;
end architecture;