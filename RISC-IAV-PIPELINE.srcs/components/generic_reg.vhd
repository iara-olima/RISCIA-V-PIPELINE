library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity generic_reg is
    Port (
        clk   : in  STD_LOGIC;
        rst   : in  STD_LOGIC;
        load  : in  STD_LOGIC; -- Sinal de enable (PCWrite, LDR)
        d_in  : in  STD_LOGIC_VECTOR(15 downto 0);
        d_out : out STD_LOGIC_VECTOR(15 downto 0)
    );
end generic_reg;

architecture Behavioral of generic_reg is
begin
    process(clk, rst)
    begin
        if rst = '1' then
            d_out <= (others => '0');
        elsif rising_edge(clk) then
            if load = '1' then
                d_out <= d_in;
            end if;
        end if;
    end process;
end Behavioral;