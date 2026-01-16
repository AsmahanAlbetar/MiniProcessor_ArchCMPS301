library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity FSM is
    port(
        clk   : in  std_logic;
        rst   : in  std_logic;

        -- branch seen in EX (resolve point)
        is_branch_ex : in  std_logic;
        opcode_ex    : in  std_logic_vector(5 downto 0);
        zf           : in  std_logic;
        cf           : in  std_logic;
        nf           : in  std_logic;

        -- predicted taken (combinational from current state)
        predict_taken : out std_logic;

        -- resolved outcome in EX
        actual_taken  : out std_logic
    );
end entity;

architecture rtl of FSM is
    signal state : std_logic_vector(1 downto 0); -- 00,01,10,11

    -- CHANGE THESE 3 CONSTANTS TO YOUR REAL BRANCH OPCODES:
    constant OP_JZ : std_logic_vector(5 downto 0) := "100100"; -- example
    constant OP_JC : std_logic_vector(5 downto 0) := "101000"; -- example
    constant OP_JN : std_logic_vector(5 downto 0) := "100110"; -- example

    signal taken_ex : std_logic;
begin
    -- 2-bit predictor output
    predict_taken <= state(1);

    -- resolve in EX
    taken_ex <= '1' when
        (opcode_ex = OP_JZ and zf = '1') or
        (opcode_ex = OP_JC and cf = '1') or
        (opcode_ex = OP_JN and nf = '1')
    else '0';

    actual_taken <= taken_ex;

    -- update counter only when a real branch is in EX
    process(clk, rst)
    begin
        if rst = '1' then
            state <= "01"; -- weakly not taken
        elsif rising_edge(clk) then
            if is_branch_ex = '1' then
                if taken_ex = '1' then
                    if state /= "11" then
                        state <= std_logic_vector(unsigned(state) + 1);
                    end if;
                else
                    if state /= "00" then
                        state <= std_logic_vector(unsigned(state) - 1);
                    end if;
                end if;
            end if;
        end if;
    end process;

end architecture;
