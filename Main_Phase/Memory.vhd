library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity Memory is
    generic ( MEM_DEPTH : integer := 10; --changed to 10 instead of 20 
              MEM_WIDTH : integer := 32);
        port (clk       : in std_logic;
              rst       : in std_logic;
              Address   : in std_logic_vector(MEM_DEPTH - 1 downto 0);
              Data_in   : in std_logic_vector(MEM_WIDTH - 1 downto 0);
              Data_out  : out std_logic_vector(MEM_WIDTH - 1 downto 0);
              Mem_Read  : in std_logic;
              Mem_Write : in std_logic);
end entity;

architecture Memory_Arch of Memory is 

    type Mem_Type is array (0 to 2**MEM_DEPTH - 1) of std_logic_vector(MEM_WIDTH-1 downto 0);

        impure function init_mem_from_file return Mem_Type is
            file mem_file     : text open read_mode is "program.mem";
            variable line_buf : line;
            variable tmp      : Mem_Type := (others => (others => '0'));
            variable idx      : integer := 0;  -- start writing from address 0
            variable bin_word : std_logic_vector(MEM_WIDTH-1 downto 0);
            begin
                -- Load program.mem starting from address 1
                while not endfile(mem_file) loop
                    readline(mem_file, line_buf);
                    read(line_buf, bin_word);   -- read 32-bit binary word

                    if idx < tmp'length then
                        tmp(idx) := bin_word;
                        idx := idx + 1;
                    end if;
                end loop;
            return tmp;
        end function;

    signal Mem : Mem_Type := init_mem_from_file;
begin 
    -- Synchronous write (CPU writes only)
    process(clk)
    begin
        if rising_edge(clk) then
            if Mem_Write = '1' then
                Mem(to_integer(unsigned(Address))) <= Data_in;
            end if;
        end if;
    end process;

    -- Combinational read
    Data_out <= Mem(to_integer(unsigned(Address)))
                when Mem_Read = '1'
                else (others => '0');

end architecture Memory_Arch;