library ieee;
use ieee.std_logic_1164.all;
use work.risc8_pkg.all;

entity decoder is
    port (
        instr_in        : in  std_logic_vector(15 downto 0);
        opcode_out      : out std_logic_vector(3 downto 0);
        reserved_out    : out std_logic_vector(3 downto 0);
        operand_out     : out std_logic_vector(7 downto 0);
        alu_op_out      : out alu_op_t;
        use_imm_out     : out std_logic;
        mem_read_out    : out std_logic;
        mem_write_out   : out std_logic;
        ac_write_out    : out std_logic;
        z_write_out     : out std_logic;
        is_jmp_out      : out std_logic;
        is_jz_out       : out std_logic;
        is_hlt_out      : out std_logic;
        reserved_ok_out : out std_logic
    );
end entity decoder;

architecture rtl of decoder is
    signal opcode_s   : std_logic_vector(3 downto 0);
    signal reserved_s : std_logic_vector(3 downto 0);
begin

    opcode_s     <= instr_in(15 downto 12);
    reserved_s   <= instr_in(11 downto 8);

    opcode_out      <= opcode_s;
    reserved_out    <= reserved_s;
    operand_out     <= instr_in(7 downto 0);
    reserved_ok_out <= '1' when reserved_s = "0000" else '0';

    p_decode : process(opcode_s)
    begin
        -- Safe defaults (no architectural updates for unused opcodes)
        alu_op_out    <= ALU_PASS_B;
        use_imm_out   <= '0';
        mem_read_out  <= '0';
        mem_write_out <= '0';
        ac_write_out  <= '0';
        z_write_out   <= '0';
        is_jmp_out    <= '0';
        is_jz_out     <= '0';
        is_hlt_out    <= '0';

        case opcode_s is
            when OP_LDI =>
                alu_op_out   <= ALU_PASS_B;
                use_imm_out  <= '1';
                ac_write_out <= '1';
                z_write_out  <= '1';

            when OP_LDA =>
                alu_op_out   <= ALU_PASS_B;
                mem_read_out <= '1';
                ac_write_out <= '1';
                z_write_out  <= '1';

            when OP_STA =>
                mem_write_out <= '1';
                -- Z flag explicitly unchanged

            when OP_ADD =>
                alu_op_out   <= ALU_ADD;
                mem_read_out <= '1';
                ac_write_out <= '1';
                z_write_out  <= '1';

            when OP_SUB =>
                alu_op_out   <= ALU_SUB;
                mem_read_out <= '1';
                ac_write_out <= '1';
                z_write_out  <= '1';

            when OP_AND =>
                alu_op_out   <= ALU_AND;
                mem_read_out <= '1';
                ac_write_out <= '1';
                z_write_out  <= '1';

            when OP_OR =>
                alu_op_out   <= ALU_OR;
                mem_read_out <= '1';
                ac_write_out <= '1';
                z_write_out  <= '1';

            when OP_JMP =>
                is_jmp_out <= '1';

            when OP_JZ =>
                is_jz_out  <= '1';

            when OP_HLT =>
                is_hlt_out <= '1';

            when others =>
                -- Unused opcodes (9..E) are reserved and act as safe NOP
                null;
        end case;
    end process p_decode;

end architecture rtl;
