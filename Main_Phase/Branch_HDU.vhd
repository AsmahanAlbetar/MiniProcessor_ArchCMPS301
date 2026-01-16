library ieee;
use ieee.std_logic_1164.all;

entity Branch_HDU is
    port(
        is_branch_ex   : in  std_logic;
        pred_taken_ex  : in  std_logic;  -- latched prediction for THIS branch
        actual_taken_ex: in  std_logic;

        pc_plus1_ex    : in  std_logic_vector(31 downto 0);
        target_ex      : in  std_logic_vector(31 downto 0);

        mispredict     : out std_logic;
        flush_ifid     : out std_logic;
        flush_idex     : out std_logic;
        correct_pc     : out std_logic_vector(31 downto 0)
    );
end entity;

architecture rtl of Branch_HDU is
begin
    process(all)
    begin
        mispredict <= '0';
        flush_ifid <= '0';
        flush_idex <= '0';
        correct_pc <= pc_plus1_ex;

        if is_branch_ex = '1' then
            if pred_taken_ex /= actual_taken_ex then
                mispredict <= '1';
                flush_ifid <= '1';
                flush_idex <= '1';

                if actual_taken_ex = '1' then
                    correct_pc <= target_ex;
                else
                    correct_pc <= pc_plus1_ex;
                end if;
            end if;
        end if;
    end process;
end architecture;
