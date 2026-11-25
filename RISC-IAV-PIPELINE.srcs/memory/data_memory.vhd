library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity data_memory is
    Port (
        clk        : in  STD_LOGIC;
        DMWrite    : in  STD_LOGIC; 
        DMRead     : in  STD_LOGIC;
        address    : in  STD_LOGIC_VECTOR(7 downto 0);
        write_data : in  STD_LOGIC_VECTOR(15 downto 0);
        read_data  : out STD_LOGIC_VECTOR(15 downto 0)
    );
end data_memory;

architecture Behavioral of data_memory is
    type ram_type is array (0 to 255) of STD_LOGIC_VECTOR(15 downto 0);
    signal RAM : ram_type := (others => (others => '0'));
begin
    
    -- Leitura controlada por DMRead
    read_data <= RAM(to_integer(unsigned(address))) when DMRead = '1' else (others => '0');

    -- Escrita Síncrona
    process(clk)
    begin
        if rising_edge(clk) then
            if DMWrite = '1' then
                RAM(to_integer(unsigned(address))) <= write_data;
            end if;
        end if;
    end process;
    
end Behavioral;