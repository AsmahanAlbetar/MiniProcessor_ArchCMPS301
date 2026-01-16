library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PC_SP_CU_TEST is
end entity;

architecture sim of PC_SP_CU_TEST is

    constant DATA_WIDTH : integer := 32;

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';

    -- Control inputs
    signal Opcode    : std_logic_vector(5 downto 0);
    signal Z, N, C   : std_logic := '0';

    -- CU outputs
    signal PC_load   : std_logic;
    signal PC_inc_en : std_logic;
    signal PC_sel    : std_logic_vector(1 downto 0);
    signal STACK_OP  : std_logic_vector(1 downto 0);

    -- PC/SP wires
    signal PC_out    : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal PC_in     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal SP_out    : std_logic_vector(DATA_WIDTH-1 downto 0);

    component ControlUnit 
        port (
            Opcode         : in std_logic_vector(5 downto 0);
            Z_flag         : in std_logic;
            N_flag         : in std_logic;
            C_flag         : in std_logic;
            PC_load        : out std_logic;
            PC_sel         : out std_logic_vector(1 downto 0);
            PC_inc_en      : out std_logic; -- Added PC_inc_en
            Reg_one_write_en : out std_logic;
            Rsrc1_addr_sel : out std_logic;
            Rdest_sel      : out std_logic;
            ALU_A_sel      : out std_logic;
            ALU_B_sel      : out std_logic;
            Mem_read_en    : out std_logic;
            Mem_write_en   : out std_logic;
            Mem_addr_sel   : out std_logic_vector(1 downto 0);
            Mem_data_sel   : out std_logic;
            WB_sel         : out std_logic_vector(1 downto 0);
            STACK_OP       : out std_logic_vector(1 downto 0); -- Changed from SP_input_sel/SP_inc_sel
            LoadFlags      : out std_logic;
            SetC_En        : out std_logic -- Added SetC_En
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
            PC_inc    : in  std_logic; -- Used for PC_inc_en
            PC_out    : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    component SP_Unit
        generic (DATA_WIDTH : integer := 32);
        port(
            clk       : in  std_logic;
            rst       : in  std_logic;
            Operation : in  std_logic_vector(1 downto 0); -- "01"=Increment (pop), "10"=Decrement (push)
            Enb       : in  std_logic;
            SP_Out    : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;
begin

    -- Clock
    clk <= not clk after 5 ns;

    -- Control Unit
    cu_dut: ControlUnit
        port map(
            Opcode         => Opcode,
            Z_flag         => Z,
            N_flag         => N,
            C_flag         => C,
            PC_load        => PC_load,
            PC_sel         => PC_sel,
            PC_inc_en      => PC_inc_en,
            Reg_one_write_en   => open,
            Rsrc1_addr_sel => open,
            Rdest_sel      => open,
            ALU_A_sel      => open,
            ALU_B_sel      => open,
            Mem_read_en    => open,
            Mem_write_en   => open,
            Mem_addr_sel   => open,
            Mem_data_sel   => open,
            WB_sel         => open,
            STACK_OP       => STACK_OP,
            LoadFlags      => open,
            SetC_En        => open
        );

    -- PC input mux (simplified)
    PC_in <= x"00000020";  -- arbitrary jump target

    PCU: PC_Unit
        port map(
            clk       => clk,
            rst       => rst,
            Mem0_data => (others => '0'),
            PC_load   => PC_load,
            PC_in     => PC_in,
            PC_inc    => PC_inc_en,
            PC_out    => PC_out
        );

    SPU: SP_Unit
        port map(
            clk       => clk,
            rst       => rst,
            Operation => STACK_OP,
            Enb       => '1',
            SP_Out    => SP_out
        );

    -- Stimulus
    process
    begin
        -- Reset
        rst <= '1';
        wait for 10 ns;
        rst <= '0';

        -- Normal increment
        Opcode <= "000000"; -- NOP
        wait for 20 ns;

        -- CALL PC_out jumps from 00000002 → 00000020
        Opcode <= "110100";
        wait for 20 ns;
        -- RET
        -- We are not using memory
        -- PC_in is forced to 0x20
        -- So RET loads the same value again
        Opcode <= "110101";
        -- In the full system, RET will load:
        -- PC ← Mem[SP]
        wait for 20 ns;

        -- JMP
        Opcode <= "110011";
        wait for 20 ns;

        wait;
    end process;

end architecture;
