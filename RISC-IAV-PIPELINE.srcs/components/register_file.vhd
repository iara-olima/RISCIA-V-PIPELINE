library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity register_file is
    Port (
        clk         : in  STD_LOGIC;
        rst         : in  STD_LOGIC;
        
        -- Porta de Escrita 1
        RegWrite1   : in  STD_LOGIC;
        write_reg1  : in  STD_LOGIC_VECTOR(1 downto 0);
        write_data1 : in  STD_LOGIC_VECTOR(15 downto 0);
        
        -- Porta de Escrita 2 (Exclusiva para pós-incremento do LW+: rs1)
        RegWrite2   : in  STD_LOGIC;
        write_reg2  : in  STD_LOGIC_VECTOR(1 downto 0);
        write_data2 : in  STD_LOGIC_VECTOR(15 downto 0);
        
        -- Portas de Leitura
        read_reg1   : in  STD_LOGIC_VECTOR(1 downto 0);
        read_reg2   : in  STD_LOGIC_VECTOR(1 downto 0);
        read_data1  : out STD_LOGIC_VECTOR(15 downto 0);
        read_data2  : out STD_LOGIC_VECTOR(15 downto 0)
    );
end register_file;

architecture Behavioral of register_file is
    type reg_array is array (0 to 3) of STD_LOGIC_VECTOR(15 downto 0);
    signal regs : reg_array := (others => (others => '0'));
begin

    process(clk, rst)
    begin
        if rst = '1' then
            regs <= (others => (others => '0'));
        elsif rising_edge(clk) then
            if RegWrite2 = '1' and write_reg2 /= "00" then
                regs(to_integer(unsigned(write_reg2))) <= write_data2;
            end if;
            
            if RegWrite1 = '1' and write_reg1 /= "00" then
                regs(to_integer(unsigned(write_reg1))) <= write_data1;
            end if;
        end if;
    end process;

    read_data1 <= (others => '0') when read_reg1 = "00" else
                  write_data1     when (RegWrite1 = '1' and write_reg1 = read_reg1) else
                  write_data2     when (RegWrite2 = '1' and write_reg2 = read_reg1) else
                  regs(to_integer(unsigned(read_reg1)));

    read_data2 <= (others => '0') when read_reg2 = "00" else
                  write_data1     when (RegWrite1 = '1' and write_reg1 = read_reg2) else
                  write_data2     when (RegWrite2 = '1' and write_reg2 = read_reg2) else
                  regs(to_integer(unsigned(read_reg2)));

end Behavioral;