library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PC_Unit is
    generic (
        DATA_WIDTH : integer := 32
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;

        Mem0_data : in  std_logic_vector(DATA_WIDTH-1 downto 0); -- Memory[0] for reset
        PC_load   : in  std_logic;                               -- Load PC from branch/jump/RTI/INT  enable
        PC_in     : in  std_logic_vector(DATA_WIDTH-1 downto 0); -- Address from ALU / SP / memory
        PC_inc    : in  std_logic;                               -- Increment PC
        PC_out    : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity;

architecture PC_Unit_Arch of PC_Unit is
    signal PC_next : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal PC_reg  : std_logic_vector(DATA_WIDTH-1 downto 0);
begin

    -- 3-way MUX to choose next PC
    PC_next <= Mem0_data when rst = '1' else
               PC_in     when PC_load = '1' else
               std_logic_vector(unsigned(PC_reg) + 1) when PC_inc = '1' else  -- Normal increment
               PC_reg; --no increment 

    -- PC register
    process(clk)
    begin
        if rising_edge(clk) then
            PC_reg <= PC_next;
        end if;
    end process;

    PC_out <= PC_reg;

end architecture PC_Unit_Arch;