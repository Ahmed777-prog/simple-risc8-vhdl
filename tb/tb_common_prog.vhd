library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.risc8_pkg.all;

entity tb_common_prog is
end entity tb_common_prog;

architecture sim of tb_common_prog is

    constant CLK_PERIOD : time := 10 ns;

    signal clk      : std_logic := '0';
    signal rst_n    : std_logic := '0';
    signal halted   : std_logic;
    signal pc_out   : std_logic_vector(7 downto 0);
    signal ac_out   : std_logic_vector(7 downto 0);
    signal z_out    : std_logic;

    signal sim_done : boolean := false;

    -- Observation counters for loop iterations and conditional branch outcomes
    signal jz_taken_cnt     : integer := 0;
    signal jz_not_taken_cnt : integer := 0;
    signal loop_iter_cnt    : integer := 0;

begin

    -- Instantiate Mandatory Top-Level Processor Entity (Exact 6 Ports)
    u_dut : entity work.simple_risc8
        port map (
            clk    => clk,
            rst_n  => rst_n,
            halted => halted,
            pc_out => pc_out,
            ac_out => ac_out,
            z_out  => z_out
        );

    -- 100 MHz System Clock Generator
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

    -- Architectural Branch & Loop Monitor (tracks exact FETCH->DECODE->EXECUTE of JZ at 0x0D)
    p_monitor : process(clk)
        variable prev_pc   : std_logic_vector(7 downto 0) := x"00";
        variable wait_exec : integer := 0;
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                jz_taken_cnt     <= 0;
                jz_not_taken_cnt <= 0;
                loop_iter_cnt    <= 0;
                prev_pc          := x"00";
                wait_exec        := 0;
            elsif halted = '0' then
                if wait_exec > 0 then
                    if wait_exec = 1 then
                        wait_exec := 2;
                    else
                        -- After EXECUTE of JZ 14, PC is 0x14 (taken) or 0x0E (not taken)
                        if pc_out = x"14" then
                            jz_taken_cnt <= jz_taken_cnt + 1;
                        elsif pc_out = x"0E" then
                            jz_not_taken_cnt <= jz_not_taken_cnt + 1;
                            loop_iter_cnt    <= loop_iter_cnt + 1;
                        end if;
                        wait_exec := 0;
                    end if;
                elsif (prev_pc = x"0D") and (pc_out = x"0E") then
                    -- Just completed FETCH of instruction at 0x0D (entering DECODE)
                    wait_exec := 1;
                end if;
                prev_pc := pc_out;
            end if;
        end if;
    end process p_monitor;

    -- Main Stimulus and Self-Checking Verification Process
    p_stim : process
        variable cycle_count : integer := 0;
    begin
        -- Load Mandatory Demonstration Program & Data into Memory
        rst_n           <= '0';
        sim_tb_mem_data <= C_MANDATORY_MEM;
        sim_tb_mem_load <= '1';
        wait for 2 ns;
        sim_tb_mem_load <= '0';
        wait for 2 * CLK_PERIOD;

        -- Verify Initial Memory Contents Before Releasing Reset
        assert sim_tb_mem_view(16#E0#) = x"0003" report "Init fail at E0" severity failure;
        assert sim_tb_mem_view(16#E1#) = x"0007" report "Init fail at E1" severity failure;
        assert sim_tb_mem_view(16#E2#) = x"0002" report "Init fail at E2" severity failure;
        assert sim_tb_mem_view(16#E3#) = x"0009" report "Init fail at E3" severity failure;
        assert sim_tb_mem_view(16#E4#) = x"0004" report "Init fail at E4" severity failure;
        assert sim_tb_mem_view(16#F5#) = x"0005" report "Init fail at F5" severity failure;
        assert sim_tb_mem_view(16#F6#) = x"0001" report "Init fail at F6" severity failure;
        assert sim_tb_mem_view(16#F7#) = x"000F" report "Init fail at F7" severity failure;
        assert sim_tb_mem_view(16#00#) = x"10E0" report "Init fail at 00" severity failure;
        assert sim_tb_mem_view(16#17#) = x"F000" report "Init fail at 17" severity failure;

        -- Verify Reset Architectural State
        assert pc_out = x"00" report "Reset PC must be 0x00" severity failure;
        assert ac_out = x"00" report "Reset AC must be 0x00" severity failure;
        assert z_out  = '0'   report "Reset Z must be 0"     severity failure;
        assert halted = '0'   report "Reset halted must be 0" severity failure;

        -- Release Active-Low Reset Synchronously
        wait until falling_edge(clk);
        rst_n <= '1';

        -- Wait for HLT Execution (with Watchdog Timeout)
        while (halted /= '1') and (cycle_count < 400) loop
            wait until rising_edge(clk);
            cycle_count := cycle_count + 1;
        end loop;

        assert halted = '1'
            report "TIMEOUT: Processor did not reach HLT within 400 cycles!"
            severity failure;

        -- Wait 1 falling edge so final cycle monitors settle cleanly
        wait until falling_edge(clk);

        -- Verify Mandatory Expected Architectural Outputs
        assert pc_out = x"18"
            report "FAIL: Expected final PC = 18, got " & slv_to_hex(pc_out)
            severity failure;
        assert ac_out = x"19"
            report "FAIL: Expected final AC = 19, got " & slv_to_hex(ac_out)
            severity failure;
        assert z_out = '0'
            report "FAIL: Expected final Z = 0"
            severity failure;
        assert halted = '1'
            report "FAIL: Expected halted = 1"
            severity failure;

        -- Verify Mandatory Final Memory Contents (Upper Byte = 00)
        assert sim_tb_mem_view(16#F0#) = x"0019"
            report "FAIL: Expected M[F0] = 0019 (sum 25), got " & slv_to_hex(sim_tb_mem_view(16#F0#))
            severity failure;
        assert sim_tb_mem_view(16#F1#) = x"0005"
            report "FAIL: Expected M[F1] = 0005 (5 iterations), got " & slv_to_hex(sim_tb_mem_view(16#F1#))
            severity failure;
        assert sim_tb_mem_view(16#F2#) = x"0009"
            report "FAIL: Expected M[F2] = 0009 (masked sum), got " & slv_to_hex(sim_tb_mem_view(16#F2#))
            severity failure;
        assert sim_tb_mem_view(16#F3#) = x"0000"
            report "FAIL: Expected M[F3] = 0000 (remaining), got " & slv_to_hex(sim_tb_mem_view(16#F3#))
            severity failure;
        assert sim_tb_mem_view(16#F4#) = x"0019"
            report "FAIL: Expected M[F4] = 0019 (OR result), got " & slv_to_hex(sim_tb_mem_view(16#F4#))
            severity failure;

        -- Verify Loop Iteration Count & Conditional Branch Outcomes
        assert loop_iter_cnt = 5
            report "FAIL: Expected 5 loop iterations, observed " & integer'image(loop_iter_cnt)
            severity failure;
        assert jz_not_taken_cnt = 5
            report "FAIL: Expected JZ not-taken 5 times, observed " & integer'image(jz_not_taken_cnt)
            severity failure;
        assert jz_taken_cnt = 1
            report "FAIL: Expected JZ taken 1 time, observed " & integer'image(jz_taken_cnt)
            severity failure;

        -- Clock 5 Additional Cycles After HLT to Verify Architectural Freeze
        for i in 1 to 5 loop
            wait until rising_edge(clk);
            wait for 1 ns;
            assert pc_out = x"18" and ac_out = x"19" and z_out = '0' and halted = '1'
                report "FAIL: Architectural state changed after HLT!"
                severity failure;
        end loop;
        report "tb_common_prog: mandatory program passed all checks." severity note;
        report "  M[F0]=" & slv_to_hex(sim_tb_mem_view(16#F0#)) &
               "  M[F1]=" & slv_to_hex(sim_tb_mem_view(16#F1#)) &
               "  M[F2]=" & slv_to_hex(sim_tb_mem_view(16#F2#)) &
               "  M[F3]=" & slv_to_hex(sim_tb_mem_view(16#F3#)) &
               "  M[F4]=" & slv_to_hex(sim_tb_mem_view(16#F4#)) severity note;
        report "  PC=" & slv_to_hex(pc_out) &
               "  AC=" & slv_to_hex(ac_out) &
               "  Z=0  halted=1  Cycles=" & integer'image(cycle_count) severity note;
        report "  Loop iterations=5 | JZ not-taken=5 | JZ taken=1" severity note;

        sim_done <= true;
        wait;
    end process p_stim;

end architecture sim;
