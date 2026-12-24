library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.risc8_pkg.all;

entity alu is
    port (
        a_in       : in  std_logic_vector(7 downto 0);
        b_in       : in  std_logic_vector(7 downto 0);
        alu_op     : in  alu_op_t;
        result_out : out std_logic_vector(7 downto 0);
        zero_flag  : out std_logic
    );
end entity alu;

architecture rtl of alu is
    signal alu_res : std_logic_vector(7 downto 0);
begin

    p_alu_comb : process(a_in, b_in, alu_op)
        variable u_a : unsigned(7 downto 0);
        variable u_b : unsigned(7 downto 0);
    begin
        u_a := unsigned(a_in);
        u_b := unsigned(b_in);

        case alu_op is
            when ALU_PASS_B =>
                alu_res <= b_in;
            when ALU_ADD =>
                -- 8-bit unsigned addition wraps modulo 256
                alu_res <= std_logic_vector(u_a + u_b);
            when ALU_SUB =>
                -- 8-bit unsigned subtraction wraps modulo 256
                alu_res <= std_logic_vector(u_a - u_b);
            when ALU_AND =>
                alu_res <= a_in and b_in;
            when ALU_OR =>
                alu_res <= a_in or b_in;
        end case;
    end process p_alu_comb;

    result_out <= alu_res;
    zero_flag  <= '1' when alu_res = x"00" else '0';

end architecture rtl;
