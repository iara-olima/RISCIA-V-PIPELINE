library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity alu is
    Port (
        A      : in  STD_LOGIC_VECTOR(15 downto 0);
        B      : in  STD_LOGIC_VECTOR(15 downto 0);
        ALUOp  : in  STD_LOGIC_VECTOR(1 downto 0);
        Result : out STD_LOGIC_VECTOR(15 downto 0);
        Z      : out STD_LOGIC
    );
end alu;

architecture Behavioral of alu is
    signal temp_result : STD_LOGIC_VECTOR(15 downto 0);
begin
    process(A, B, ALUOp)
    begin
        case ALUOp is
            when "00"   => temp_result <= std_logic_vector(unsigned(A) + unsigned(B));
            when "01"   => temp_result <= std_logic_vector(unsigned(A) - unsigned(B));
            when "10"   => temp_result <= A and B;
            when others => temp_result <= (others => '0');
        end case;
    end process;

    Result <= temp_result;
    Z <= '1' when temp_result = x"0000" else '0';

end Behavioral;