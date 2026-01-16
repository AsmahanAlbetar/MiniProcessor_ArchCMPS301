library ieee;
use ieee.std_logic_1164.all;

entity FullAdder is
    generic (N : integer := 32);
    port (
        A    : in  std_logic_vector(N-1 downto 0);
        B    : in  std_logic_vector(N-1 downto 0);
        Cin  : in  std_logic;
        S    : out std_logic_vector(N-1 downto 0);
        Cout : out std_logic
    );
end entity;

architecture FullAdder_Arch of FullAdder is
    component HalfAdder
        port(
            A, B, Cin : in  std_logic;
            S, Cout   : out std_logic
        );
    end component;

    signal C : std_logic_vector(N downto 0);
begin
    C(0) <= Cin;

    gen_adder: for i in 0 to N-1 generate
        HA_inst: HalfAdder port map(A(i), B(i), C(i), S(i), C(i+1));
    end generate;

    Cout <= C(N);
end architecture;
