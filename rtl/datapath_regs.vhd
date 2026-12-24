library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity datapath_regs is
    port (
        clk            : in  std_logic;
        rst_n          : in  std_logic;
        ir_we          : in  std_logic;
        mdr_we         : in  std_logic;
        pc_we          : in  std_logic;
        pc_load_sel    : in  std_logic;
        ac_we          : in  std_logic;
        z_we           : in  std_logic;
        mem_addr_sel   : in  std_logic;
        use_imm_sel    : in  std_logic;
        mem_rdata_word : in  std_logic_vector(15 downto 0);
        mem_rdata_byte : in  std_logic_vector(7 downto 0);
        operand_in     : in  std_logic_vector(7 downto 0);
        alu_result_in  : in  std_logic_vector(7 downto 0);
        alu_zero_in    : in  std_logic;
        ir_out         : out std_logic_vector(15 downto 0);
        alu_a_out      : out std_logic_vector(7 downto 0);
        alu_b_out      : out std_logic_vector(7 downto 0);
        mem_addr_out   : out std_logic_vector(7 downto 0);
        mem_wdata_out  : out std_logic_vector(7 downto 0);
        pc_out         : out std_logic_vector(7 downto 0);
        ac_out         : out std_logic_vector(7 downto 0);
        z_out          : out std_logic
    );
end entity datapath_regs;

architecture rtl of datapath_regs is
    signal pc_reg  : std_logic_vector(7 downto 0);
    signal ac_reg  : std_logic_vector(7 downto 0);
    signal ir_reg  : std_logic_vector(15 downto 0);
    signal mdr_reg : std_logic_vector(7 downto 0);
    signal z_reg   : std_logic;
    signal pc_next : std_logic_vector(7 downto 0);
begin

    -- Next PC multiplexer: PC + 1 during FETCH, or direct operand on JMP / taken JZ
    pc_next <= operand_in when pc_load_sel = '1' else
               std_logic_vector(unsigned(pc_reg) + 1);

    -- Synchronous architectural and internal registers with active-low reset
    p_regs : process(clk, rst_n)
    begin
        if rst_n = '0' then
            pc_reg  <= x"00";
            ac_reg  <= x"00";
            ir_reg  <= x"0000";
            mdr_reg <= x"00";
            z_reg   <= '0';
        elsif rising_edge(clk) then
            if ir_we = '1' then
                ir_reg <= mem_rdata_word;
            end if;

            if mdr_we = '1' then
                mdr_reg <= mem_rdata_byte;
            end if;

            if pc_we = '1' then
                pc_reg <= pc_next;
            end if;

            if ac_we = '1' then
                ac_reg <= alu_result_in;
            end if;

            if z_we = '1' then
                z_reg <= alu_zero_in;
            end if;
        end if;
    end process p_regs;

    -- Datapath multiplexers and output bindings
    mem_addr_out  <= pc_reg     when mem_addr_sel = '0' else operand_in;
    alu_b_out     <= operand_in when use_imm_sel  = '1' else mdr_reg;
    alu_a_out     <= ac_reg;
    mem_wdata_out <= ac_reg;

    ir_out <= ir_reg;
    pc_out <= pc_reg;
    ac_out <= ac_reg;
    z_out  <= z_reg;

end architecture rtl;
