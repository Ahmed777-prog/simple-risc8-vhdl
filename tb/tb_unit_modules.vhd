library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.risc8_pkg.all;

entity tb_unit_modules is
end entity tb_unit_modules;

architecture sim of tb_unit_modules is

    -- ALU DUT signals
    signal alu_a      : std_logic_vector(7 downto 0) := x"00";
    signal alu_b      : std_logic_vector(7 downto 0) := x"00";
    signal alu_op     : alu_op_t := ALU_PASS_B;
    signal alu_res    : std_logic_vector(7 downto 0);
    signal alu_z      : std_logic;

    -- Decoder DUT signals
    signal dec_instr  : std_logic_vector(15 downto 0) := x"0000";
    signal dec_opcode : std_logic_vector(3 downto 0);
    signal dec_resv   : std_logic_vector(3 downto 0);
    signal dec_oper   : std_logic_vector(7 downto 0);
    signal dec_alu_op : alu_op_t;
    signal dec_imm    : std_logic;
    signal dec_mrd    : std_logic;
    signal dec_mwr    : std_logic;
    signal dec_acw    : std_logic;
    signal dec_zw     : std_logic;
    signal dec_jmp    : std_logic;
    signal dec_jz     : std_logic;
    signal dec_hlt    : std_logic;
    signal dec_rok    : std_logic;

begin

    u_alu : entity work.alu
        port map (
            a_in       => alu_a,
            b_in       => alu_b,
            alu_op     => alu_op,
            result_out => alu_res,
            zero_flag  => alu_z
        );

    u_decoder : entity work.decoder
        port map (
            instr_in        => dec_instr,
            opcode_out      => dec_opcode,
            reserved_out    => dec_resv,
            operand_out     => dec_oper,
            alu_op_out      => dec_alu_op,
            use_imm_out     => dec_imm,
            mem_read_out    => dec_mrd,
            mem_write_out   => dec_mwr,
            ac_write_out    => dec_acw,
            z_write_out     => dec_zw,
            is_jmp_out      => dec_jmp,
            is_jz_out       => dec_jz,
            is_hlt_out      => dec_hlt,
            reserved_ok_out => dec_rok
        );

    p_unit_test : process
    begin
        -- Direct ALU Unit Verification
        alu_a <= x"FF"; alu_b <= x"01"; alu_op <= ALU_ADD;
        wait for 5 ns;
        assert alu_res = x"00" and alu_z = '1' report "ALU FF+01 fail" severity failure;

        alu_a <= x"00"; alu_b <= x"01"; alu_op <= ALU_SUB;
        wait for 5 ns;
        assert alu_res = x"FF" and alu_z = '0' report "ALU 00-01 fail" severity failure;

        alu_a <= x"A0"; alu_b <= x"05"; alu_op <= ALU_OR;
        wait for 5 ns;
        assert alu_res = x"A5" and alu_z = '0' report "ALU OR fail" severity failure;

        alu_a <= x"19"; alu_b <= x"0F"; alu_op <= ALU_AND;
        wait for 5 ns;
        assert alu_res = x"09" and alu_z = '0' report "ALU AND fail" severity failure;

        alu_a <= x"55"; alu_b <= x"00"; alu_op <= ALU_PASS_B;
        wait for 5 ns;
        assert alu_res = x"00" and alu_z = '1' report "ALU PASS_B zero fail" severity failure;

        -- Direct Decoder Unit Verification (Z update rules & reserved bits)
        dec_instr <= x"0003"; -- LDI 03
        wait for 5 ns;
        assert dec_opcode = OP_LDI and dec_imm = '1' and dec_acw = '1' and dec_zw = '1' and dec_rok = '1'
            report "Decoder LDI fail" severity failure;

        dec_instr <= x"20F0"; -- STA F0 (must NOT update Z!)
        wait for 5 ns;
        assert dec_opcode = OP_STA and dec_mwr = '1' and dec_acw = '0' and dec_zw = '0'
            report "Decoder STA Z-rule fail" severity failure;

        dec_instr <= x"8014"; -- JZ 14 (must NOT update Z!)
        wait for 5 ns;
        assert dec_opcode = OP_JZ and dec_jz = '1' and dec_zw = '0'
            report "Decoder JZ fail" severity failure;

        dec_instr <= x"310F"; -- Non-zero reserved nibble [11:8] = 1
        wait for 5 ns;
        assert dec_rok = '0' report "Decoder reserved check fail" severity failure;

        dec_instr <= x"9000"; -- Unused opcode 9 -> safe NOP
        wait for 5 ns;
        assert dec_mwr = '0' and dec_acw = '0' and dec_zw = '0' and dec_jmp = '0' and dec_jz = '0' and dec_hlt = '0'
            report "Decoder unused opcode NOP fail" severity failure;

        report "tb_unit_modules: ALU and decoder checks passed." severity note;
        wait;
    end process p_unit_test;

end architecture sim;
