library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SP_Unit is
  generic ( DATA_WIDTH: integer := 32 );
  port(
    clk        : in  std_logic;
    rst        : in  std_logic;
    Operation  : in  std_logic_vector(1 downto 0); -- "01" pop/inc, "10" push/dec
    Enb        : in  std_logic;
    SP_Out     : out std_logic_vector(DATA_WIDTH-1 downto 0);
    SP_For_Mem : out std_logic_vector(DATA_WIDTH-1 downto 0)
  );
end entity;

architecture SP_Unit_Arch of SP_Unit is
  signal SP_Register : std_logic_vector(DATA_WIDTH-1 downto 0);
begin

  -- address to use for memory THIS cycle
  -- PUSH uses SP, POP must use SP+1 (because pop is "SP+=1 then read")
  SP_For_Mem <= std_logic_vector(unsigned(SP_Register) + 1) when Operation = "01"
                else SP_Register;

  -- SP update (you can keep rising edge OR falling edge, but be consistent)
  process(clk, rst)
  begin
    if rst='1' then
      SP_Register <= std_logic_vector(to_unsigned(2**10 - 1, DATA_WIDTH));
    elsif falling_edge(clk) then
      if Enb='1' then
        case Operation is
          when "01" => SP_Register <= std_logic_vector(unsigned(SP_Register) + 1); -- POP
          when "10" => SP_Register <= std_logic_vector(unsigned(SP_Register) - 1); -- PUSH
          when others => null;
        end case;
      end if;
    end if;
  end process;

  SP_Out <= SP_Register;

end architecture;


-- entity SP_Unit is
--     generic (
--         DATA_WIDTH: integer := 32   
--     );
--     port (
--         clk       : in  std_logic;
--         rst       : in  std_logic;
--         Operation : in  std_logic_vector(1 downto 0);  -- "01"=Increment (pop), "10"=Decrement (push)
--         Enb       : in  std_logic;
--         SP_Out  : out std_logic_vector(DATA_WIDTH-1 downto 0)
--     );
-- end entity SP_Unit;
-- -- SP itself never accesses memory
-- -- It only produces an address
-- architecture SP_Unit_Arch of SP_Unit is
--     signal SP_Register: std_logic_vector(DATA_WIDTH-1 downto 0);
-- begin
--     process(clk, rst)
--     begin
--         if rst = '1' then
--             SP_Register <= std_logic_vector(to_unsigned(2**10 - 1, DATA_WIDTH));  -- Reset to top of 1 MB memory
--         elsif falling_edge(clk) then
--             if Enb = '1' then
--                 case Operation is
--                     when "01" =>  -- Increment (pop)
--                         SP_Register <= std_logic_vector(unsigned(SP_Register) + 1);
--                     when "10" =>  -- Decrement (push)
--                         SP_Register <= std_logic_vector(unsigned(SP_Register) - 1);
--                     when others =>
--                         SP_Register <= SP_Register;  -- No operation
--                 end case;
--             end if;
--         end if; 
--     end process;

--     SP_Out <= SP_Register;
-- end architecture SP_Unit_Arch;
