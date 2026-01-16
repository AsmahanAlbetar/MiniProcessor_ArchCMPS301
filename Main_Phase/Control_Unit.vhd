library ieee;
use ieee.std_logic_1164.all;

entity ControlUnit is
    port(
        -- Instruction Port
        OpCode           : in std_logic_vector(5 downto 0);
        Z_flag           : in std_logic;
        N_flag           : in std_logic;
        C_flag           : in std_logic;

    -- Control Outputs (These signals are passed through pipeline registers)
    PC_load     : out std_logic;            -- '1' asserts potential PC load (actual load is gated by Branch/Jump logic)
    PC_sel      :out std_logic_vector(1 downto 0); -- 00: Immediate/Target, 01: Stack Top, 10: Int Vector
    PC_inc_en   : out std_logic;            -- '1' enables standard PC+1 increment

    Reg_one_write_en  : out std_logic;            -- '1' enables write to Register File
    RegWrite2 : out std_logic;                    -- Second write port enable (SWAP)
    Rsrc1_addr_sel    : out std_logic;            -- '1' selects Rdst field as the Rsrc1 address (for NOT/INC/PUSH)
    Rdest_sel         : out std_logic;            -- Not explicitly used by current instruction set (Default Rdst)
   
    ALU_A_sel    : out std_logic;            -- '0': Rsrc1 Data, '1': Rsrc2 Data (for STD address calc)
    ALU_B_sel    : out std_logic;            -- '0': Rsrc2 Data, '1': Immediate/Offset
   
    Mem_read_en   : out std_logic;            -- '1' enables Data Memory read (LDD/POP/RET/RTI)
    Mem_write_en  : out std_logic;            -- '1' enables Data Memory write (STD/PUSH/CALL/INT)
    Mem_addr_sel  : out std_logic_vector(1 downto 0); -- 00: PC , 01: ALU Result (LDD/STD) 10: SP Unit Address (Stack)
    Mem_data_sel  : out std_logic;            -- '0': Register Data, '1': PC+1/Flags (for stack PUSH/INT)

    WB_sel     : out std_logic_vector(1 downto 0); -- 00: ALU Result, 01: Memory Data, 10: Immediate (LDM), 11: Special (IN_Port or MOV)
   
    STACK_OP    : out std_logic_vector(1 downto 0); -- 00: None, 01: SP++, 10: SP--
   
    LoadFlags   : out std_logic;            -- '1' enables Z/N/C update in CCR Unit
    SetC_En     : out std_logic;         -- '1' enables dedicated C flag set to '1' (for SETC instruction)
    OUT_en : out std_logic;
    HLT : out std_logic;
    Imm_signed : out std_logic
  );
end entity;

architecture Behavioral of ControlUnit is
begin
  process(Opcode, Z_flag, N_flag, C_flag)
  begin
    -- === Default/No-op values for sequential execution ===
    PC_load     <= '0';
    PC_sel     <= "00";              -- Default target (Immediate/Branch)
    PC_inc_en    <= '1';              -- Default: Enable standard PC+1 increment
    Reg_one_write_en  <= '0';
    RegWrite2 <= '0';
    Rsrc1_addr_sel <= '0';              -- Default: Use Rsrc1 field
    Rdest_sel    <= '0';              -- Default: Use Rdst field
   
    ALU_A_sel    <= '0';              -- Default: Rsrc1 Data
    ALU_B_sel    <= '0';              -- Default: Rsrc2 Data
   
    Mem_read_en   <= '0';
    Mem_write_en  <= '0';
    Mem_addr_sel  <= "00";              -- Default: Pc Result
    Mem_data_sel  <= '0';              -- Default: Register Data
   
    WB_sel     <= "00";              -- Default: ALU Result
   
    STACK_OP    <= "00";              -- Default: No Stack Operation
   
    LoadFlags    <= '0';
    SetC_En     <= '0';
    OUT_en <= '0';
    HLT <= '0';
    Imm_signed <= '0';
    case Opcode is
     
      when "000000" => -- NOP
        PC_inc_en <= '1'; 

      when "000001" => -- HLT
        PC_inc_en <= '0'; 
        PC_load   <= '0';
        HLT <= '1';
        

      when "000010" => -- SETC
        SetC_En <= '1';

      when "000011" => -- NOT Rdst
        Reg_one_write_en  <= '1';
        Rsrc1_addr_sel <= '1'; -- Read Rdst data for ALU A
        LoadFlags    <= '1'; 

      when "000100" => -- INC Rdst
        Reg_one_write_en  <= '1';
        Rsrc1_addr_sel <= '1'; -- Read Rdst data for ALU A
        LoadFlags    <= '1'; 

      when "000101" => -- OUT Rdst (Register to output port. No write-back/memory)
        Rsrc1_addr_sel <= '1';     -- Read Rdst data
        OUT_en <= '1';
        ALU_A_sel <= '0';          -- Use Rsrc1_data (which is Rdst value)
        WB_sel <= "00";    

      when "000110" => -- IN Rdst (Input port to Register)
        Reg_one_write_en  <= '1';
        WB_sel     <= "11";            -- Select IN_Port

      when "010000" => -- MOV Rdst, Rsrc
        Reg_one_write_en  <= '1';
        WB_sel            <= "00";            -- Select Rsrc1 Data
        ALU_A_sel        <= '0';  -- A = Rsrc1
        ALU_B_sel        <= '1';  -- B = imm32 = 0

      when "010001" => -- SWAP Rsrc, Rdst (Assuming external multi-cycle/multi-write logic or simplification)
        Reg_one_write_en <= '1'; -- write port 1
        RegWrite2        <= '1'; -- write port 2
       

      when "010010" => -- ADD Rdst, Rsrc1, Rsrc2
        Reg_one_write_en  <= '1';
        LoadFlags    <= '1';

      when "010011" => -- SUB Rdst, Rsrc1, Rsrc2
        Reg_one_write_en  <= '1';
        LoadFlags    <= '1';

      when "010100" => -- AND Rdst, Rsrc1, Rsrc2
        Reg_one_write_en  <= '1';
        LoadFlags    <= '1';

      when "010101" => -- IADD Rdst, Rsrc1, Immediate
        Reg_one_write_en  <= '1';
        ALU_B_sel    <= '1';            -- Select Immediate for ALU B
        LoadFlags    <= '1';
        Imm_signed <= '1';

      when "100000" => -- PUSH Rdst
        Mem_write_en  <= '1';
        Mem_addr_sel  <= "10";            -- SP address
        Mem_data_sel  <= '0';            -- Select Rdst Data for Memory Write
        Rsrc1_addr_sel <= '1';            -- Read Rdst data for MUX 5 Input 0
        STACK_OP    <= "10";            -- SP--

      when "100001" => -- POP Rdst
        Reg_one_write_en  <= '1';
        Mem_read_en   <= '1';
        Mem_addr_sel  <= "10";            -- SP address
        WB_sel     <= "01";            -- Write Memory Data back
        STACK_OP    <= "01";            -- SP++

      when "100010" => -- LDM Rdst, Imm
        Reg_one_write_en  <= '1';
        WB_sel     <= "10";            -- Select Immediate

      when "100011" => -- LDD Rdst, Offset(Rsrc)
        Reg_one_write_en  <= '1'; 
        Mem_read_en   <= '1'; 
        ALU_B_sel    <= '1';            -- Select Offset for ALU B 
        Mem_addr_sel  <= "01";            -- Address from ALU Result
        WB_sel     <= "01";            -- Write Memory Data back

      when "100100" => -- STD Rsrc1, Offset(Rsrc2)
        Mem_write_en  <= '1';  
        ALU_A_sel    <= '1';            -- Select Rsrc2 for ALU A (Base Register)
        ALU_B_sel    <= '1';            -- Select Offset for ALU B 
        Mem_addr_sel  <= "01";            -- Address from ALU Result             change from 00 to 01
        Mem_data_sel  <= '0';            -- Select Rsrc1 Data for Memory Write

        when "110000" => -- JZ
          if Z_flag = '1' then
              PC_load   <= '1';
              PC_sel    <= "00";
              PC_inc_en <= '0';
          end if;

      when "110001" => -- JN
          if N_flag = '1' then
              PC_load   <= '1';
              PC_sel    <= "00";
              PC_inc_en <= '0';
          end if;

      when "110010" => -- JC
          if C_flag = '1' then
              PC_load   <= '1';
              PC_sel    <= "00";
              PC_inc_en <= '0';
          end if; 

      when "110011" => -- JMP Imm (Unconditional Jump)
        PC_load     <= '1';            -- Unconditional Jump
        PC_sel     <= "00";            -- Target is Immediate
        PC_inc_en    <= '0';            -- Disable sequential PC+1

      when "110100" => -- CALL Imm
        PC_load     <= '1';
        PC_sel     <= "00";            -- Target is Immediate
        PC_inc_en    <= '0';
        Mem_addr_sel  <= "10";            -- SP address
        Mem_write_en  <= '1';
        STACK_OP    <= "10";            -- SP--

      when "110101" => -- RET
        PC_load     <= '1';
        PC_sel     <= "01";            -- Target is Stack Top (Memory Data)
        PC_inc_en    <= '0';
        Mem_addr_sel  <= "10";            -- SP address
        Mem_read_en   <= '1';
        STACK_OP    <= "01";            -- SP++

      when "110110" => -- INT index
        PC_load     <= '1';
        PC_sel     <= "10";            -- Target is Interrupt Vector
        PC_inc_en    <= '0';
        Mem_addr_sel  <= "10";            -- SP address
        Mem_write_en  <= '1';
        Mem_data_sel  <= '1';                         -- flags+(pc+1-)
        STACK_OP    <= "10";            -- SP--
        -- Note: Saving Flags requires an additional cycle/logic not shown here.

      when "110111" => -- RTI
        PC_load     <= '1';
        PC_sel     <= "01";            -- Target is Stack Top (Memory Data)
        PC_inc_en    <= '0';
        Mem_addr_sel  <= "10";            -- SP address
        Mem_read_en   <= '1';
        STACK_OP    <= "01";            -- SP++
        -- Note: Restoring Flags requires an additional cycle/logic not shown here.

      when others =>
        PC_inc_en    <= '1';            -- Default for unhandled or sequential ops
    end case;
  end process;

end architecture Behavioral;