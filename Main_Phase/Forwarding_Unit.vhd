library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Forwarding_Unit is
    generic (
        DATA_WIDTH : integer := 32
    );
    port (
        -- Source registers (ID/EX)
        ID_EX_rs1 : in std_logic_vector(2 downto 0);
        ID_EX_rs2 : in std_logic_vector(2 downto 0);

        -- Destination registers
        EX_MEM_rd : in std_logic_vector(2 downto 0);
        MEM_WB_rd : in std_logic_vector(2 downto 0);

        -- Write enables
        EX_MEM_RegWrite : in std_logic;
        MEM_WB_RegWrite : in std_logic;

        -- Data sources
        ID_EX_rs1_data  : in std_logic_vector(DATA_WIDTH-1 downto 0);
        ID_EX_rs2_data  : in std_logic_vector(DATA_WIDTH-1 downto 0);
        EX_MEM_data     : in std_logic_vector(DATA_WIDTH-1 downto 0);
        MEM_WB_data     : in std_logic_vector(DATA_WIDTH-1 downto 0);

        -- Outputs to ALU
        ALU_op1 : out std_logic_vector(DATA_WIDTH-1 downto 0);
        ALU_op2 : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity;

architecture rtl of Forwarding_Unit is
begin
    -- Operand 1 forwarding
    process(all)
    begin
        ALU_op1 <= ID_EX_rs1_data;        -- Default: no forwarding

        -- EX/MEM forwarding (highest priority)
        if (EX_MEM_RegWrite = '1' and EX_MEM_rd /= "000" and EX_MEM_rd = ID_EX_rs1) then
            ALU_op1 <= EX_MEM_data;
        -- MEM/WB forwarding
        elsif (MEM_WB_RegWrite = '1' and MEM_WB_rd /= "000" and MEM_WB_rd = ID_EX_rs1) then
            ALU_op1 <= MEM_WB_data;
        end if;
    end process;

    -- Operand 2 forwarding
    process(all)
    begin
        ALU_op2 <= ID_EX_rs2_data;         -- Default: no forwarding

        -- EX/MEM forwarding (highest priority)
        if (EX_MEM_RegWrite = '1' and EX_MEM_rd /= "000" and EX_MEM_rd = ID_EX_rs2) then
            ALU_op2 <= EX_MEM_data;

        -- MEM/WB forwarding
        elsif (MEM_WB_RegWrite = '1' and MEM_WB_rd /= "000" and MEM_WB_rd = ID_EX_rs2) then
            ALU_op2 <= MEM_WB_data;
        end if;
    end process;

end architecture;
