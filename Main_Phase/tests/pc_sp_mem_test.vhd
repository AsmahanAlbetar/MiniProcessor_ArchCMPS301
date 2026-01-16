library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PC_SP_MEM_TEST is
end entity;

architecture sim of PC_SP_MEM_TEST is
    component Memory
        generic ( MEM_DEPTH : integer := 20; MEM_WIDTH : integer := 32);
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

    constant DATA_WIDTH : integer := 32;
    constant MEM_DEPTH  : integer := 20;

    -- Clock / reset
    signal clk : std_logic := '0';
    signal rst : std_logic := '0';

    -- PC signals
    signal PC_out    : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal PC_in     : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal PC_load   : std_logic;
    signal PC_inc    : std_logic;

    -- SP signals
    signal SP_out    : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal STACK_OP  : std_logic_vector(1 downto 0);
    signal SP_en     : std_logic;

    -- Memory signals
    signal Mem_addr  : std_logic_vector(MEM_DEPTH-1 downto 0);
    signal Mem_din   : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal Mem_dout  : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal Mem_rd    : std_logic;
    signal Mem_wr    : std_logic;

    -- Dummy flags
    signal FLAGS32   : std_logic_vector(DATA_WIDTH-1 downto 0)
                       := x"00000007"; -- Z=1 N=1 C=1 

begin

    -- Clock
    clk <= not clk after 5 ns;

    -- Memory
    MEM:Memory
        generic map(MEM_DEPTH => MEM_DEPTH, MEM_WIDTH => DATA_WIDTH)
        port map(
            clk       => clk,
            rst       => rst,
            Address   => Mem_addr,
            Data_in   => Mem_din,
            Data_out  => Mem_dout,
            Mem_Read  => Mem_rd,
            Mem_Write => Mem_wr
        );

    -- PC
    PCU:PC_Unit
        port map(
            clk       => clk,
            rst       => rst,
            Mem0_data => (others => '0'),
            PC_load   => PC_load,
            PC_in     => PC_in,
            PC_inc    => PC_inc,
            PC_out    => PC_out
        );

    -- SP
    SPU:SP_Unit
        port map(
            clk       => clk,
            rst       => rst,
            Operation => STACK_OP,
            Enb       => SP_en,
            SP_Out    => SP_out
        );

    -- Address selection (SP used for stack)
    Mem_addr <= std_logic_vector(resize(unsigned(SP_out), MEM_DEPTH));

    -- Stimulus
    process
    begin
        -- RESET
        rst <= '1';
        wait for 10 ns;
        rst <= '0';

        -- Initial PC increment
        PC_inc  <= '1';
        PC_load <= '0';
        STACK_OP <= "00";
        SP_en <= '0';
        Mem_rd <= '0';
        Mem_wr <= '0';
        wait for 20 ns;

        -- CALL 0x20
        -- SP--
        STACK_OP <= "10";
        SP_en    <= '1';
        wait for 10 ns;

        -- Mem[SP] = PC + 1
        Mem_din <= std_logic_vector(unsigned(PC_out) + 1);
        Mem_wr  <= '1';
        wait for 10 ns;
        Mem_wr <= '0';

        -- PC load
        PC_in   <= x"00000020";
        PC_load <= '1';
        PC_inc  <= '0';
        wait for 10 ns;
        PC_load <= '0';

        -- RET
        -- Read Mem[SP]
        Mem_rd <= '1';
        wait for 10 ns;

        -- PC ← Mem[SP]
        PC_in   <= Mem_dout;
        PC_load <= '1';
        wait for 10 ns;
        PC_load <= '0';

        -- SP++
        STACK_OP <= "01";
        SP_en    <= '1';
        wait for 10 ns;

        Mem_rd <= '0';

        -- INT
        -- SP--
        STACK_OP <= "10";
        SP_en    <= '1';
        wait for 10 ns;

        -- Push PC+1
        Mem_din <= std_logic_vector(unsigned(PC_out) + 1);
        Mem_wr  <= '1';
        wait for 10 ns;
        Mem_wr <= '0';

        -- SP--
        wait for 10 ns;

        -- Push FLAGS
        Mem_din <= FLAGS32;
        Mem_wr  <= '1';
        wait for 10 ns;
        Mem_wr <= '0';

        -- PC ← Interrupt vector (0x100)
        PC_in   <= x"00000100";
        PC_load <= '1';
        wait for 10 ns;
        PC_load <= '0';

        -- RTI
        -- Read FLAGS
        Mem_rd <= '1';
        wait for 10 ns;
        STACK_OP <= "01"; -- SP++
        wait for 10 ns;

        -- Read PC
        wait for 10 ns;
        PC_in <= Mem_dout;
        PC_load <= '1';
        wait for 10 ns;
        PC_load <= '0';

        STACK_OP <= "01"; -- SP++
        wait for 10 ns;

        Mem_rd <= '0';

        wait;
    end process;

end architecture;
