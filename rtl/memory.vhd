library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.risc8_pkg.all;

entity memory is
    port (
        clk        : in  std_logic;
        we         : in  std_logic;
        addr       : in  std_logic_vector(7 downto 0);
        wdata_byte : in  std_logic_vector(7 downto 0);
        rdata_word : out std_logic_vector(15 downto 0);
        rdata_byte : out std_logic_vector(7 downto 0)
    );
end entity memory;

architecture rtl of memory is
    signal ram      : ram_t := C_MANDATORY_MEM;
    signal word_out : std_logic_vector(15 downto 0);
begin

    -- Asynchronous (combinational) word read for FETCH and lower-byte read for loads
    word_out   <= ram(to_integer(unsigned(addr)));
    rdata_word <= word_out;
    rdata_byte <= word_out(7 downto 0);

    -- Synchronous write: STA stores {8'h00, AC} into 16-bit memory word
    p_mem_write : process(
        -- synthesis translate_off
        sim_tb_mem_load,
        -- synthesis translate_on
        clk
    )
    begin
        -- synthesis translate_off
        if sim_tb_mem_load = '1' then
            ram <= sim_tb_mem_data;
        else
        -- synthesis translate_on
            if rising_edge(clk) then
                if we = '1' then
                    ram(to_integer(unsigned(addr))) <= x"00" & wdata_byte;
                end if;
            end if;
        -- synthesis translate_off
        end if;
        -- synthesis translate_on
    end process p_mem_write;

    -- synthesis translate_off
    sim_tb_mem_view <= ram;
    -- synthesis translate_on

end architecture rtl;
