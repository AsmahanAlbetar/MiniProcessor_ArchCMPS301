library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Register_File is 
    generic ( ADDR_WIDTH : integer := 3;  
              DATA_WIDTH : integer := 32);
        port(clk         : in std_logic;
             rst         : in std_logic;
             RegWrite   : in std_logic;

            --  Reg_One_Write    : in  std_logic;
            --  Reg_Two_Write    : in  std_logic;
            -- Write Port 2 (NEW for SWAP)
             RegWrite2  : in  std_logic;
             Rdst2_addr : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
             Rdst2_data : in  std_logic_vector(DATA_WIDTH-1 downto 0);


             Rsrc1_addr  : in  std_logic_vector(ADDR_WIDTH-1 downto 0);  
             Rsrc2_addr  : in  std_logic_vector(ADDR_WIDTH-1 downto 0);

             Rdst_addr   : in  std_logic_vector(ADDR_WIDTH-1 downto 0);  
             Rdst_data   : in  std_logic_vector(DATA_WIDTH-1 downto 0);

             Rsrc1_data  : out std_logic_vector(DATA_WIDTH-1 downto 0);
             Rsrc2_data  : out std_logic_vector(DATA_WIDTH-1 downto 0)
             );
end entity;

architecture Register_File_Arch of Register_File is 
        type reg_array  is array (0 to 7) of std_logic_vector(DATA_WIDTH-1 downto 0);
        signal regs : reg_array  := (others => (others => '0'));
    begin

        process(clk, rst)
            begin
                if rst = '1' then
                    regs <= (others => (others => '0'));
                elsif rising_edge(clk) then
                    if RegWrite = '1' then
                        regs(to_integer(unsigned(Rdst_addr))) <= Rdst_data;
                    end if;
                    -- Write Port 2 (NEW)
                    -- If both ports write the same register,
                    -- port 2 has priority (SWAP safety)
                    if RegWrite2 = '1' then
                        regs(to_integer(unsigned(Rdst2_addr))) <= Rdst2_data;
                    end if;
                end if;
        end process;

        process(all)
        begin
            if RegWrite = '1' and Rsrc1_addr = Rdst_addr then
                Rsrc1_data <= Rdst_data;
            elsif RegWrite2 = '1' and Rsrc1_addr = Rdst2_addr then
                Rsrc1_data <= Rdst2_data;
            else
                Rsrc1_data <= regs(to_integer(unsigned(Rsrc1_addr)));
            end if;

            if RegWrite = '1' and Rsrc2_addr = Rdst_addr then
                Rsrc2_data <= Rdst_data;
            elsif RegWrite2= '1' and Rsrc2_addr = Rdst2_addr then
                Rsrc2_data <= Rdst2_data;
            else
                Rsrc2_data <= regs(to_integer(unsigned(Rsrc2_addr)));
            end if;      
        end process;

        -- Rsrc1_data <= regs(to_integer(unsigned(Rsrc1_addr)));
        -- Rsrc2_data <= regs(to_integer(unsigned(Rsrc2_addr)));

end architecture Register_File_Arch; 