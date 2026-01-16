library ieee;
use ieee.std_logic_1164.all;

entity tb is
end entity;

architecture sim of tb is
    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal IN_Port  : std_logic_vector(31 downto 0) := (others => '0');
    signal OUT_Port : std_logic_vector(31 downto 0);

    component Top 
        generic (
            DATA_WIDTH : integer := 32;
            MEM_DEPTH  : integer := 10 );
        port (
            clk      : in  std_logic;
            rst      : in  std_logic;
            IN_Port  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            OUT_Port : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
    end component;

begin
    -- Clock: 10 ns period
    clk <= not clk after 5 ns;

    DUT:TOP
        port map(
            clk      => clk,
            rst      => rst,
            IN_Port  => IN_Port,
            OUT_Port => OUT_Port
        );

    -- Reset sequence
    process
    begin
        rst <= '1';
        wait for 20 ns;
        rst <= '0';

         wait for 5 ns;  -- 20 ns (reset low) + 30 ns = 50 ns from reset
            IN_Port <= x"00000019";
            wait for 10 ns;
            IN_Port <= x"FFFFFFFF";
            wait for 10 ns;
            IN_Port <= x"FFFFF320";
            wait for 100 ns;
            IN_Port <= x"00000010";
            wait for 90 ns;
            IN_Port <= x"00000010";
            wait for 10 ns;
            IN_Port <= x"00000019";
            wait;
    end process;

end architecture;
