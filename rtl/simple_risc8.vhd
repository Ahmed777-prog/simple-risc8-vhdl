library ieee;
use ieee.std_logic_1164.all;
use work.risc8_pkg.all;

entity simple_risc8 is
    port (
        clk    : in  std_logic;
        rst_n  : in  std_logic;
        halted : out std_logic;
        pc_out : out std_logic_vector(7 downto 0);
        ac_out : out std_logic_vector(7 downto 0);
        z_out  : out std_logic
    );
end entity simple_risc8;

architecture rtl of simple_risc8 is

    -- Memory interface signals
    signal mem_we         : std_logic;
    signal mem_addr       : std_logic_vector(7 downto 0);
    signal mem_wdata_byte : std_logic_vector(7 downto 0);
    signal mem_rdata_word : std_logic_vector(15 downto 0);
    signal mem_rdata_byte : std_logic_vector(7 downto 0);

    -- Datapath & ALU interconnect signals
    signal ir_word        : std_logic_vector(15 downto 0);
    signal alu_a          : std_logic_vector(7 downto 0);
    signal alu_b          : std_logic_vector(7 downto 0);
    signal alu_result     : std_logic_vector(7 downto 0);
    signal alu_zero       : std_logic;
    signal pc_s           : std_logic_vector(7 downto 0);
    signal ac_s           : std_logic_vector(7 downto 0);
    signal z_s            : std_logic;

    -- Decoder output signals
    signal dec_opcode     : std_logic_vector(3 downto 0);
    signal dec_reserved   : std_logic_vector(3 downto 0);
    signal dec_operand    : std_logic_vector(7 downto 0);
    signal dec_alu_op     : alu_op_t;
    signal dec_use_imm    : std_logic;
    signal dec_mem_read   : std_logic;
    signal dec_mem_write  : std_logic;
    signal dec_ac_write   : std_logic;
    signal dec_z_write    : std_logic;
    signal dec_is_jmp     : std_logic;
    signal dec_is_jz      : std_logic;
    signal dec_is_hlt     : std_logic;
    signal dec_res_ok     : std_logic;

    -- Control FSM signals
    signal ctrl_addr_sel  : std_logic;
    signal ctrl_ir_we     : std_logic;
    signal ctrl_mdr_we    : std_logic;
    signal ctrl_pc_we     : std_logic;
    signal ctrl_pc_ld_sel : std_logic;
    signal ctrl_ac_we     : std_logic;
    signal ctrl_z_we      : std_logic;
    signal ctrl_halted    : std_logic;

begin

    -- Unified 256 x 16-bit Word-Addressed Memory
    u_memory : entity work.memory
        port map (
            clk        => clk,
            we         => mem_we,
            addr       => mem_addr,
            wdata_byte => mem_wdata_byte,
            rdata_word => mem_rdata_word,
            rdata_byte => mem_rdata_byte
        );

    -- Instruction Decoder
    u_decoder : entity work.decoder
        port map (
            instr_in        => ir_word,
            opcode_out      => dec_opcode,
            reserved_out    => dec_reserved,
            operand_out     => dec_operand,
            alu_op_out      => dec_alu_op,
            use_imm_out     => dec_use_imm,
            mem_read_out    => dec_mem_read,
            mem_write_out   => dec_mem_write,
            ac_write_out    => dec_ac_write,
            z_write_out     => dec_z_write,
            is_jmp_out      => dec_is_jmp,
            is_jz_out       => dec_is_jz,
            is_hlt_out      => dec_is_hlt,
            reserved_ok_out => dec_res_ok
        );

    -- 8-bit Unsigned ALU
    u_alu : entity work.alu
        port map (
            a_in       => alu_a,
            b_in       => alu_b,
            alu_op     => dec_alu_op,
            result_out => alu_result,
            zero_flag  => alu_zero
        );

    -- Registers & Datapath Multiplexers (PC, AC, IR, MDR, Z)
    u_datapath_regs : entity work.datapath_regs
        port map (
            clk            => clk,
            rst_n          => rst_n,
            ir_we          => ctrl_ir_we,
            mdr_we         => ctrl_mdr_we,
            pc_we          => ctrl_pc_we,
            pc_load_sel    => ctrl_pc_ld_sel,
            ac_we          => ctrl_ac_we,
            z_we           => ctrl_z_we,
            mem_addr_sel   => ctrl_addr_sel,
            use_imm_sel    => dec_use_imm,
            mem_rdata_word => mem_rdata_word,
            mem_rdata_byte => mem_rdata_byte,
            operand_in     => dec_operand,
            alu_result_in  => alu_result,
            alu_zero_in    => alu_zero,
            ir_out         => ir_word,
            alu_a_out      => alu_a,
            alu_b_out      => alu_b,
            mem_addr_out   => mem_addr,
            mem_wdata_out  => mem_wdata_byte,
            pc_out         => pc_s,
            ac_out         => ac_s,
            z_out          => z_s
        );

    -- Multicycle Fetch / Decode / Execute / Halt Control FSM
    u_control_fsm : entity work.control_fsm
        port map (
            clk           => clk,
            rst_n         => rst_n,
            z_flag_in     => z_s,
            mem_read_dec  => dec_mem_read,
            mem_write_dec => dec_mem_write,
            ac_write_dec  => dec_ac_write,
            z_write_dec   => dec_z_write,
            is_jmp_dec    => dec_is_jmp,
            is_jz_dec     => dec_is_jz,
            is_hlt_dec    => dec_is_hlt,
            mem_addr_sel  => ctrl_addr_sel,
            mem_we        => mem_we,
            ir_we         => ctrl_ir_we,
            mdr_we        => ctrl_mdr_we,
            pc_we         => ctrl_pc_we,
            pc_load_sel   => ctrl_pc_ld_sel,
            ac_we         => ctrl_ac_we,
            z_we          => ctrl_z_we,
            halted_out    => ctrl_halted
        );

    -- Mandatory External Observation Ports
    halted <= ctrl_halted;
    pc_out <= pc_s;
    ac_out <= ac_s;
    z_out  <= z_s;

end architecture rtl;
