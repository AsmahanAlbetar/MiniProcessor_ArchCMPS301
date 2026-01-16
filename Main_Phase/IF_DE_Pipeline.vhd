library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity IF_DE_Pipeline is
    generic (
        DATA_WIDTH : integer := 32
    );
    port (
        clk       : in std_logic;
        rst       : in std_logic;
        en        : in std_logic;
        Instr_in   : in std_logic_vector(DATA_WIDTH-1 downto 0);
        PC_in : in std_logic_vector(DATA_WIDTH-1 downto 0);
        Instr_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);
        PC_out: out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity;

architecture IF_DE_Pipeline_Arch of IF_DE_Pipeline is
    begin
        process(clk, rst)
        begin
            if rst = '1' then
                Instr_out   <= (others => '0');
                PC_out <= (others => '0');
            elsif rising_edge(clk) then
                if en='1' then 
                    Instr_out   <= Instr_in;
                    PC_out <= PC_in;
                end if;
            end if;
        end process;
end architecture;