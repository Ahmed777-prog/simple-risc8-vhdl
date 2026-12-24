library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package risc8_pkg is

    -- Required 4-bit Opcode Constants (IR[15:12])
    constant OP_LDI : std_logic_vector(3 downto 0) := x"0"; -- AC <- k; update Z
    constant OP_LDA : std_logic_vector(3 downto 0) := x"1"; -- AC <- M[a][7:0]; update Z
    constant OP_STA : std_logic_vector(3 downto 0) := x"2"; -- M[a] <- {00, AC}; Z unchanged
    constant OP_ADD : std_logic_vector(3 downto 0) := x"3"; -- AC <- AC + M[a][7:0]; update Z
    constant OP_SUB : std_logic_vector(3 downto 0) := x"4"; -- AC <- AC - M[a][7:0]; update Z
    constant OP_AND : std_logic_vector(3 downto 0) := x"5"; -- AC <- AC AND M[a][7:0]; update Z
    constant OP_OR  : std_logic_vector(3 downto 0) := x"6"; -- AC <- AC OR  M[a][7:0]; update Z
    constant OP_JMP : std_logic_vector(3 downto 0) := x"7"; -- PC <- a
    constant OP_JZ  : std_logic_vector(3 downto 0) := x"8"; -- If Z=1, PC <- a; else continue
    constant OP_HLT : std_logic_vector(3 downto 0) := x"F"; -- Halt execution

    -- Internal Control & ALU Enumeration Types
    type alu_op_t is (
        ALU_PASS_B,
        ALU_ADD,
        ALU_SUB,
        ALU_AND,
        ALU_OR
    );

    type fsm_state_t is (
        S_FETCH,
        S_DECODE,
        S_EXECUTE,
        S_HALT
    );

    -- Unified 256 x 16-bit Word-Addressed Memory Type & Mandatory Program
    type ram_t is array (0 to 255) of std_logic_vector(15 downto 0);

    constant C_MANDATORY_MEM : ram_t := (
        -- Program Instructions (Addresses 00 to 17 hex)
        16#00# => x"10E0", -- LDA E0
        16#01# => x"30E1", -- ADD E1
        16#02# => x"30E2", -- ADD E2
        16#03# => x"30E3", -- ADD E3
        16#04# => x"30E4", -- ADD E4
        16#05# => x"20F0", -- STA F0 ; sum
        16#06# => x"50F7", -- AND F7 ; mask
        16#07# => x"20F2", -- STA F2 ; masked sum
        16#08# => x"10F0", -- LDA F0
        16#09# => x"20F3", -- STA F3 ; remaining
        16#0A# => x"0000", -- LDI 00
        16#0B# => x"20F1", -- STA F1 ; count
        16#0C# => x"10F3", -- LDA F3 ; loop
        16#0D# => x"8014", -- JZ  14 ; exit when zero
        16#0E# => x"40F5", -- SUB F5
        16#0F# => x"20F3", -- STA F3
        16#10# => x"10F1", -- LDA F1
        16#11# => x"30F6", -- ADD F6
        16#12# => x"20F1", -- STA F1
        16#13# => x"700C", -- JMP 0C
        16#14# => x"10F0", -- LDA F0
        16#15# => x"60F2", -- OR  F2
        16#16# => x"20F4", -- STA F4
        16#17# => x"F000", -- HLT

        -- Five Input Values (Addresses E0 to E4 hex)
        16#E0# => x"0003",
        16#E1# => x"0007",
        16#E2# => x"0002",
        16#E3# => x"0009",
        16#E4# => x"0004",

        -- Output & Working Variables (Addresses F0 to F4 hex)
        16#F0# => x"0000",
        16#F1# => x"0000",
        16#F2# => x"0000",
        16#F3# => x"0000",
        16#F4# => x"0000",

        -- Constants (Addresses F5 to F7 hex)
        16#F5# => x"0005", -- Subtraction constant
        16#F6# => x"0001", -- Increment constant
        16#F7# => x"000F", -- Lower-nibble mask

        others => x"0000"
    );

    -- Hex conversion function for simulation messages
    function slv_to_hex(slv : std_logic_vector) return string;

    -- Simulation-only testbench memory signals
    -- synthesis translate_off
    signal sim_tb_mem_load : std_logic := '0';
    signal sim_tb_mem_data : ram_t     := C_MANDATORY_MEM;
    signal sim_tb_mem_view : ram_t     := (others => (others => '0'));
    -- synthesis translate_on

end package risc8_pkg;

package body risc8_pkg is

    function slv_to_hex(slv : std_logic_vector) return string is
        constant HEX_LUT : string(1 to 16) := "0123456789ABCDEF";
        constant N_BITS  : integer := slv'length;
        constant N_NIBS  : integer := (N_BITS + 3) / 4;
        variable padded  : std_logic_vector(N_NIBS * 4 - 1 downto 0) := (others => '0');
        variable res     : string(1 to N_NIBS);
        variable nib     : std_logic_vector(3 downto 0);
        variable idx     : integer;
    begin
        padded(N_BITS - 1 downto 0) := slv;
        for i in 0 to N_NIBS - 1 loop
            nib := padded((N_NIBS - 1 - i) * 4 + 3 downto (N_NIBS - 1 - i) * 4);
            if (nib(0) = '0' or nib(0) = '1') and
               (nib(1) = '0' or nib(1) = '1') and
               (nib(2) = '0' or nib(2) = '1') and
               (nib(3) = '0' or nib(3) = '1') then
                idx := to_integer(unsigned(nib));
                res(i + 1) := HEX_LUT(idx + 1);
            else
                res(i + 1) := 'X';
            end if;
        end loop;
        return res;
    end function slv_to_hex;

end package body risc8_pkg;
