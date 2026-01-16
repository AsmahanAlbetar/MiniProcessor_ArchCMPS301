library ieee;
use ieee.std_logic_1164.all;

entity CCR_Unit is
    port(
        clk           : in  std_logic;
        rst           : in  std_logic;
        -- Main control signal for ALU operations (ADD, SUB, AND, INC, NOT)
        Load          : in  std_logic;
        SetC_En       : in  std_logic;

        Zero_in       : in  std_logic; 
        Negative_in   : in  std_logic; 
        Carry_in      : in  std_logic; 

        Zero_out      : out std_logic; 
        Negative_out  : out std_logic; 
        Carry_out     : out std_logic 
    );
end entity;

architecture CCR_Unit_Arch of CCR_Unit is
    signal Z, N, C : std_logic := '0';
begin
    process(clk, rst)
    begin
        if rst = '1' then
            Z <= '0';
            N <= '0';
            C <= '0';
        elsif rising_edge(clk) then
            if Load = '1' then
                Z <= Zero_in;
                N <= Negative_in;
                C <= Carry_in;
            elsif SetC_En = '1' then
                C <= '1';                
            end if;
        end if;
    end process;

    Zero_out     <= Z;
    Negative_out <= N;
    Carry_out    <= C;
end architecture CCR_Unit_Arch;