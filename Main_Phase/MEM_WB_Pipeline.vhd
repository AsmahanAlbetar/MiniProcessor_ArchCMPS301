library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity MEM_WB_Pipeline is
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
        OUT_en             : in std_logic;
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
        OUT_en_out          : out std_logic;
        SP_For_Mem_out : out std_logic_vector(DATA_WIDTH-1 downto 0);
        IN_data_out: out std_logic_vector(DATA_WIDTH-1 downto 0)


    );
end entity;

architecture MEM_WB_Pipeline_Arch of MEM_WB_Pipeline is
begin
    process(clk, rst)
    begin
        if rst = '1' then
            Mem_read_data_out <= (others => '0');
            ALU_result_out    <= (others => '0');
            imm32_out         <= (others => '0');
            PC_out            <= (others => '0');
            Rdst_field_out    <= (others => '0');
            Reg_one_write_en_out <= '0';
            WB_sel_out           <= (others => '0');
            LoadFlags_out        <= '0';
            SetC_En_out          <= '0';
            OUT_en_out           <= '0';
            SP_For_Mem_out <= (others => '0');
                        IN_data_out <= (others => '0');
        elsif rising_edge(clk) then
            Mem_read_data_out <= Mem_read_data_in;
            ALU_result_out    <= ALU_result_in;
            imm32_out         <= imm32_in;
            PC_out            <= PC_in;
            Rdst_field_out    <= Rdst_field_in;
            Reg_one_write_en_out <= Reg_one_write_en_in;
            WB_sel_out           <= WB_sel_in;
            LoadFlags_out        <= LoadFlags_in;
            SetC_En_out          <= SetC_En_in;
            OUT_en_out           <= OUT_en;
            SP_For_Mem_out <=  SP_For_Mem_in;
            IN_data_out <= IN_data_in;

        end if;
    end process;
end architecture;
