library ieee;
use ieee.std_logic_1164.all;
use work.risc8_pkg.all;

entity control_fsm is
    port (
        clk           : in  std_logic;
        rst_n         : in  std_logic;
        z_flag_in     : in  std_logic;
        mem_read_dec  : in  std_logic;
        mem_write_dec : in  std_logic;
        ac_write_dec  : in  std_logic;
        z_write_dec   : in  std_logic;
        is_jmp_dec    : in  std_logic;
        is_jz_dec     : in  std_logic;
        is_hlt_dec    : in  std_logic;
        mem_addr_sel  : out std_logic;
        mem_we        : out std_logic;
        ir_we         : out std_logic;
        mdr_we        : out std_logic;
        pc_we         : out std_logic;
        pc_load_sel   : out std_logic;
        ac_we         : out std_logic;
        z_we          : out std_logic;
        halted_out    : out std_logic
    );
end entity control_fsm;

architecture rtl of control_fsm is
    signal state_reg  : fsm_state_t;
    signal state_next : fsm_state_t;
begin

    -- State Register (Active-low reset to S_FETCH)
    p_state_reg : process(clk, rst_n)
    begin
        if rst_n = '0' then
            state_reg <= S_FETCH;
        elsif rising_edge(clk) then
            state_reg <= state_next;
        end if;
    end process p_state_reg;

    -- Next-State and Control Output Logic
    p_ctrl_comb : process(
        state_reg,
        z_flag_in,
        mem_read_dec,
        mem_write_dec,
        ac_write_dec,
        z_write_dec,
        is_jmp_dec,
        is_jz_dec,
        is_hlt_dec
    )
    begin
        -- Default inactive control signals (prevents latches and unintended writes)
        state_next   <= state_reg;
        mem_addr_sel <= '0';
        mem_we       <= '0';
        ir_we        <= '0';
        mdr_we       <= '0';
        pc_we        <= '0';
        pc_load_sel  <= '0';
        ac_we        <= '0';
        z_we         <= '0';
        halted_out   <= '0';

        case state_reg is
            when S_FETCH =>
                -- Read M[PC] into IR and increment PC <- PC + 1
                mem_addr_sel <= '0';
                ir_we        <= '1';
                pc_we        <= '1';
                pc_load_sel  <= '0';
                state_next   <= S_DECODE;

            when S_DECODE =>
                -- Decode IR; present direct operand address to memory and latch MDR if needed
                mem_addr_sel <= '1';
                if mem_read_dec = '1' then
                    mdr_we <= '1';
                end if;
                state_next <= S_EXECUTE;

            when S_EXECUTE =>
                mem_addr_sel <= '1';

                if is_hlt_dec = '1' then
                    -- HLT prevents subsequent updates and enters locked S_HALT state
                    state_next <= S_HALT;
                else
                    mem_we <= mem_write_dec;
                    ac_we  <= ac_write_dec;
                    z_we   <= z_write_dec;

                    if (is_jmp_dec = '1') or (is_jz_dec = '1' and z_flag_in = '1') then
                        pc_we       <= '1';
                        pc_load_sel <= '1';
                    end if;

                    state_next <= S_FETCH;
                end if;

            when S_HALT =>
                -- Architectural state frozen until active-low reset rst_n = '0'
                halted_out <= '1';
                state_next <= S_HALT;
        end case;
    end process p_ctrl_comb;

end architecture rtl;
