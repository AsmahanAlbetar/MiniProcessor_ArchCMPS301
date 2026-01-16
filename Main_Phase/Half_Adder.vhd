library ieee;
use ieee.std_logic_1164.all;

entity HalfAdder is
    port(
        A, B, Cin : in  std_logic;
        S, Cout  : out std_logic
    );
end entity;

architecture HalfAdder_Arch of HalfAdder is
begin
    S    <= A xor B xor Cin;
    Cout <= (A and B) or (Cin and (A xor B));
end architecture;
