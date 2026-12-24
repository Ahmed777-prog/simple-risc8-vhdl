library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.risc8_pkg.all;

entity tb_selfcheck is
end entity tb_selfcheck;

architecture sim of tb_selfcheck is

    constant CLK_PERIOD : time := 10 ns;

    signal clk      : std_logic := '0';
    signal rst_n    : std_logic := '0';
    signal halted   : std_logic;
    signal pc_out   : std_logic_vector(7 downto 0);
    signal ac_out   : std_logic_vector(7 downto 0);
    signal z_out    : std_logic;
    signal sim_done : boolean   := false;

    -- Suite 1: LDI, LDA, STA, Z-Flag Preservation, and Upper-Byte [15:8] Masking
    constant C_SUITE1_MEM : ram_t := (
        16#00# => x"1080", -- LDA 80  -> M[80]=AB3C => AC=3C (ignores AB), Z=0
        16#01# => x"2081", -- STA 81  -> M[81]=003C (overwrites CAFE upper byte with 00)
        16#02# => x"0000", -- LDI 00  -> AC=00, Z=1
        16#03# => x"2082", -- STA 82  -> M[82]=0000, Z must STAY 1
        16#04# => x"8007", -- JZ  07  -> Taken because STA preserved Z=1
        16#05# => x"00FF", -- LDI FF  (skipped)
        16#06# => x"2083", -- STA 83  (skipped; M[83] remains 1234)
        16#07# => x"005A", -- LDI 5A  -> AC=5A, Z=0
        16#08# => x"F000", -- HLT     -> PC=09, AC=5A, Z=0
        16#80# => x"AB3C",
        16#81# => x"CAFE",
        16#82# => x"BEEF",
        16#83# => x"1234",
        others => x"0000"
    );

    -- Suite 2: Arithmetic Modulo-256 Wraparound (ADD Overflow & SUB Underflow)
    constant C_SUITE2_MEM : ram_t := (
        16#00# => x"00FF", -- LDI FF  -> AC=FF, Z=0
        16#01# => x"3090", -- ADD 90  -> FF + 01 = 00 (wraparound!), Z=1
        16#02# => x"2094", -- STA 94  -> M[94]=0000, Z stays 1
        16#03# => x"4090", -- SUB 90  -> 00 - 01 = FF (underflow wraparound!), Z=0
        16#04# => x"2095", -- STA 95  -> M[95]=00FF
        16#05# => x"3091", -- ADD 91  -> FF + 05 = 04, Z=0
        16#06# => x"2096", -- STA 96  -> M[96]=0004
        16#07# => x"4092", -- SUB 92  -> 04 - 04 = 00, Z=1
        16#08# => x"F000", -- HLT     -> PC=09, AC=00, Z=1 (HLT preserves Z=1)
        16#90# => x"7701", -- Upper byte 77 must be ignored
        16#91# => x"9905", -- Upper byte 99 must be ignored
        16#92# => x"0004",
        others => x"0000"
    );

    -- Suite 3: Bitwise AND / OR True Bit-Level Coverage (0xA0 OR 0x05 = 0xA5)
    constant C_SUITE3_MEM : ram_t := (
        16#00# => x"00A0", -- LDI A0  -> AC=A0, Z=0
        16#01# => x"60A0", -- OR  A0  -> A0 OR 05 = A5, Z=0
        16#02# => x"20A4", -- STA A4  -> M[A4]=00A5
        16#03# => x"50A1", -- AND A1  -> A5 AND 5A = 00, Z=1
        16#04# => x"20A5", -- STA A5  -> M[A5]=0000
        16#05# => x"60A2", -- OR  A2  -> 00 OR 00 = 00, Z=1
        16#06# => x"00CA", -- LDI CA  -> AC=CA, Z=0
        16#07# => x"50A3", -- AND A3  -> CA AND FE = CA, Z=0
        16#08# => x"20A6", -- STA A6  -> M[A6]=00CA
        16#09# => x"F000", -- HLT     -> PC=0A, AC=CA, Z=0
        16#A0# => x"FF05",
        16#A1# => x"EE5A",
        16#A2# => x"3300",
        16#A3# => x"00FE",
        others => x"0000"
    );

    -- Suite 4: JMP, Both Outcomes of JZ, Loop Termination & Post-HLT Freeze
    constant C_SUITE4_MEM : ram_t := (
        16#00# => x"7003", -- JMP 03  -> jump over poison instructions
        16#01# => x"00EE", -- LDI EE  (skipped)
        16#02# => x"20B3", -- STA B3  (skipped; M[B3] stays 0000)
        16#03# => x"0003", -- LDI 03  -> counter = 3
        16#04# => x"20B0", -- STA B0
        16#05# => x"10B0", -- LDA B0  (loop head)
        16#06# => x"800D", -- JZ  0D  (not taken 3x, taken 1x)
        16#07# => x"40B1", -- SUB B1  -> counter - 1
        16#08# => x"20B0", -- STA B0
        16#09# => x"10B2", -- LDA B2
        16#0A# => x"30B4", -- ADD B4  -> acc += 0x0A
        16#0B# => x"20B2", -- STA B2
        16#0C# => x"7005", -- JMP 05
        16#0D# => x"10B2", -- LDA B2  -> AC = 0x1E (30), Z=0
        16#0E# => x"F000", -- HLT     -> PC=0F, AC=1E, Z=0
        16#B0# => x"0000",
        16#B1# => x"0001",
        16#B2# => x"0000",
        16#B3# => x"0000",
        16#B4# => x"000A",
        others => x"0000"
    );

    -- Suite 5: Mid-Execution Active-Low Reset (rst_n) Recovery Test
    constant C_SUITE5_MEM : ram_t := (
        16#00# => x"0077", -- LDI 77  -> AC=77, Z=0
        16#01# => x"30C0", -- ADD C0  -> 77 + 11 = 88
        16#02# => x"20C1", -- STA C1  -> M[C1]=0088
        16#03# => x"F000", -- HLT     -> PC=04, AC=88, Z=0
        16#C0# => x"0011",
        16#C1# => x"0000",
        others => x"0000"
    );

begin

    u_dut : entity work.simple_risc8
        port map (
            clk    => clk,
            rst_n  => rst_n,
            halted => halted,
            pc_out => pc_out,
            ac_out => ac_out,
            z_out  => z_out
        );

    p_clk : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process p_clk;

    p_tests : process

        procedure load_and_run_until_halt(
            constant prog_img : in ram_t;
            constant max_cyc  : in integer;
            constant tag      : in string
        ) is
            variable cyc : integer := 0;
        begin
            wait until falling_edge(clk);
            rst_n           <= '0';
            sim_tb_mem_data <= prog_img;
            sim_tb_mem_load <= '1';
            wait for 2 ns;
            sim_tb_mem_load <= '0';
            wait for CLK_PERIOD;
            wait until falling_edge(clk);
            rst_n <= '1';

            while (halted /= '1') and (cyc < max_cyc) loop
                wait until rising_edge(clk);
                cyc := cyc + 1;
            end loop;

            assert halted = '1'
                report "TIMEOUT in " & tag
                severity failure;
            wait until falling_edge(clk);
        end procedure load_and_run_until_halt;

    begin
        -- Run Suite 1
        load_and_run_until_halt(C_SUITE1_MEM, 100, "Suite 1 (Upper-Byte Masking & Z Preservation)");
        assert pc_out = x"09" and ac_out = x"5A" and z_out = '0'
            report "Suite 1 register mismatch" severity failure;
        assert sim_tb_mem_view(16#81#) = x"003C"
            report "Suite 1 STA failed to clear upper byte to 00" severity failure;
        assert sim_tb_mem_view(16#82#) = x"0000"
            report "Suite 1 M[82] mismatch" severity failure;
        assert sim_tb_mem_view(16#83#) = x"1234"
            report "Suite 1 JZ failed after STA (Z was corrupted by STA)" severity failure;
        report "PASS [Suite 1]: LDI/LDA/STA, Z-Flag Isolation & Upper-Byte Masking" severity note;

        -- Run Suite 2
        load_and_run_until_halt(C_SUITE2_MEM, 100, "Suite 2 (Modulo-256 Wraparound)");
        assert pc_out = x"09" and ac_out = x"00" and z_out = '1'
            report "Suite 2 final register/Z mismatch" severity failure;
        assert sim_tb_mem_view(16#94#) = x"0000"
            report "Suite 2 ADD wraparound FF+01 failed" severity failure;
        assert sim_tb_mem_view(16#95#) = x"00FF"
            report "Suite 2 SUB underflow 00-01 failed" severity failure;
        assert sim_tb_mem_view(16#96#) = x"0004"
            report "Suite 2 ADD wraparound FF+05 failed" severity failure;
        report "PASS [Suite 2]: 8-bit Unsigned Modulo-256 ADD/SUB Wraparound" severity note;

        -- Run Suite 3
        load_and_run_until_halt(C_SUITE3_MEM, 100, "Suite 3 (Bitwise AND/OR)");
        assert pc_out = x"0A" and ac_out = x"CA" and z_out = '0'
            report "Suite 3 register mismatch" severity failure;
        assert sim_tb_mem_view(16#A4#) = x"00A5"
            report "Suite 3 OR test (A0 OR 05 = A5) failed" severity failure;
        assert sim_tb_mem_view(16#A5#) = x"0000"
            report "Suite 3 AND zero result failed" severity failure;
        assert sim_tb_mem_view(16#A6#) = x"00CA"
            report "Suite 3 AND mask failed" severity failure;
        report "PASS [Suite 3]: Bitwise AND & OR Full Bit-Pattern Coverage" severity note;

        -- Run Suite 4 + Post-HLT Architectural Freeze Check
        load_and_run_until_halt(C_SUITE4_MEM, 250, "Suite 4 (JMP, JZ Both Outcomes & Loop)");
        assert pc_out = x"0F" and ac_out = x"1E" and z_out = '0'
            report "Suite 4 register mismatch" severity failure;
        assert sim_tb_mem_view(16#B0#) = x"0000"
            report "Suite 4 loop counter did not reach 0" severity failure;
        assert sim_tb_mem_view(16#B2#) = x"001E"
            report "Suite 4 accumulated loop sum mismatch" severity failure;
        assert sim_tb_mem_view(16#B3#) = x"0000"
            report "Suite 4 JMP failed to skip poison instruction" severity failure;

        -- Clock 10 extra cycles after HLT
        for k in 1 to 10 loop
            wait until rising_edge(clk);
            wait for 1 ns;
            assert pc_out = x"0F" and ac_out = x"1E" and z_out = '0' and halted = '1'
                report "Suite 4 post-HLT architectural freeze violated" severity failure;
        end loop;
        report "PASS [Suite 4]: JMP, JZ Taken/Not-Taken, Loop Termination & Post-HLT Freeze" severity note;

        -- Run Suite 5: Mid-Execution Reset Assertion & Clean Restart
        wait until falling_edge(clk);
        rst_n           <= '0';
        sim_tb_mem_data <= C_SUITE5_MEM;
        sim_tb_mem_load <= '1';
        wait for 2 ns;
        sim_tb_mem_load <= '0';
        wait for CLK_PERIOD;
        wait until falling_edge(clk);
        rst_n <= '1';

        -- Execute 4 clock cycles (LDI 77 finishes, AC becomes 0x77, next instruction in DECODE)
        for k in 1 to 4 loop
            wait until rising_edge(clk);
        end loop;
        wait for 1 ns;
        assert ac_out = x"77" and halted = '0'
            report "Suite 5 mid-run setup mismatch" severity failure;

        -- Assert active-low reset asynchronously mid-instruction!
        rst_n <= '0';
        wait for 2 ns;
        assert pc_out = x"00" and ac_out = x"00" and z_out = '0' and halted = '0'
            report "Suite 5 active-low reset failed to clear registers immediately" severity failure;

        -- Release reset and verify clean re-execution to HLT
        wait until falling_edge(clk);
        rst_n <= '1';
        for k in 1 to 20 loop
            wait until rising_edge(clk);
            exit when halted = '1';
        end loop;
        wait until falling_edge(clk);
        assert halted = '1' and pc_out = x"04" and ac_out = x"88" and z_out = '0'
            report "Suite 5 recovery after mid-run reset failed" severity failure;
        assert sim_tb_mem_view(16#C1#) = x"0088"
            report "Suite 5 memory write after reset recovery failed" severity failure;
        report "PASS [Suite 5]: Mid-Execution Active-Low Reset & Clean Recovery" severity note;
        report "tb_selfcheck: all 5 test suites passed." severity note;

        sim_done <= true;
        wait;
    end process p_tests;

end architecture sim;
