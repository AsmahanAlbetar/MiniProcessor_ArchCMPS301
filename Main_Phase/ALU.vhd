library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ALU is
    generic (DATA_WIDTH : integer := 32);
    port (
        A        : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        B        : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        Opcode   : in  std_logic_vector(5 downto 0);
        ALU_out  : out std_logic_vector(DATA_WIDTH-1 downto 0);

        Zero     : out std_logic;
        Negative : out std_logic;
        Carry    : out std_logic
    );
end entity;

architecture Behavioral of ALU is
begin
    process(A, B, Opcode)
        variable A_u   : unsigned(DATA_WIDTH-1 downto 0);
        variable B_u   : unsigned(DATA_WIDTH-1 downto 0);
        variable SUM_v : unsigned(DATA_WIDTH downto 0);
        variable RES_v : unsigned(DATA_WIDTH-1 downto 0);
    begin
        A_u := unsigned(A);
        B_u := unsigned(B);

        -- defaults
        RES_v := (others => '0');
        SUM_v := (others => '0');

        case Opcode is
            when "000011" =>  -- NOT
                RES_v := not A_u;
                SUM_v(DATA_WIDTH) := '0';

            when "000100" =>  -- INC
                SUM_v := ('0' & A_u) + 1;
                RES_v := SUM_v(DATA_WIDTH-1 downto 0);

            when "010010" =>  -- ADD
                SUM_v := ('0' & A_u) + ('0' & B_u);
                RES_v := SUM_v(DATA_WIDTH-1 downto 0);

            when "010011" =>  -- SUB (A - B)
                SUM_v := ('0' & A_u) + ('0' & (not B_u)) + 1;
                RES_v := SUM_v(DATA_WIDTH-1 downto 0);

            when "010100" =>  -- AND
                RES_v := A_u and B_u;
                SUM_v(DATA_WIDTH) := '0';

            when "010101" | "100011" | "100100" =>  -- IADD, LDD, STD
                SUM_v := ('0' & A_u) + ('0' & B_u);
                RES_v := SUM_v(DATA_WIDTH-1 downto 0);

            when "010000" => --mov
                SUM_v := ('0' & A_u);
                RES_v := SUM_v(DATA_WIDTH-1 downto 0);

             when "000101" =>  -- OUT instruction (pass through A)
                RES_v := A_u;  -- Pass register value through
                SUM_v(DATA_WIDTH) := '0';

            when others =>
                RES_v := (others => '0');
                SUM_v(DATA_WIDTH) := '0';
        end case;

        ALU_out  <= std_logic_vector(RES_v);
        Carry    <= SUM_v(DATA_WIDTH);
        --Zero     <= '1' when RES_v = '0' else '0';
        if RES_v = 0 then
            Zero <= '1';
        else
            Zero <= '0';
        end if;
        Negative <= RES_v(DATA_WIDTH-1);
    end process;
end architecture;
