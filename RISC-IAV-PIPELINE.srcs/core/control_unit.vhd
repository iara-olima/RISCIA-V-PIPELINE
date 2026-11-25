library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity control_unit is
    Port (
        opcode       : in  STD_LOGIC_VECTOR(2 downto 0);
        
        -- Sinais consumidos na fase ID
        Branch       : out STD_LOGIC;
        Jump         : out STD_LOGIC;
        
        -- Sinais propagados para a fase EX
        ALUSrcA      : out STD_LOGIC;
        ALUSrcB      : out STD_LOGIC_VECTOR(1 downto 0);
        ALUOp        : out STD_LOGIC_VECTOR(1 downto 0);
        
        -- Sinais propagados para a fase MEM
        DMWrite      : out STD_LOGIC;
        DMRead       : out STD_LOGIC;
        
        -- Sinais propagados para a fase WB
        RegWrite     : out STD_LOGIC;
        RegWrite2    : out STD_LOGIC;
        WriteRegSrc  : out STD_LOGIC_VECTOR(1 downto 0);
        WriteDataSrc : out STD_LOGIC_VECTOR(1 downto 0)
    );
end control_unit;

architecture Combinational of control_unit is
begin
    process(opcode)
    begin
        Branch       <= '0';
        Jump         <= '0';
        ALUSrcA      <= '0';
        ALUSrcB      <= "00";
        ALUOp        <= "00";
        DMWrite      <= '0';
        DMRead       <= '0';
        RegWrite     <= '0';
        RegWrite2    <= '0';
        WriteRegSrc  <= "00";
        WriteDataSrc <= "00";

        case opcode is
            when "000" => -- ADD rd, rs1, rs2
                ALUSrcA      <= '1';
                ALUSrcB      <= "00";
                ALUOp        <= "00";
                RegWrite     <= '1';
                WriteRegSrc  <= "10"; -- rd
                WriteDataSrc <= "10"; -- ALUResult

            when "001" => -- AND rd, rs1, rs2
                ALUSrcA      <= '1';
                ALUSrcB      <= "00";
                ALUOp        <= "10";
                RegWrite     <= '1';
                WriteRegSrc  <= "10"; -- rd
                WriteDataSrc <= "10"; -- ALUResult

            when "010" => -- LW rd, rs1
                ALUSrcA      <= '1';
                ALUSrcB      <= "01"; -- offset = 0 (endereço = rs1 + 0)
                ALUOp        <= "00";
                DMRead       <= '1';
                RegWrite     <= '1';
                WriteRegSrc  <= "10"; -- rd
                WriteDataSrc <= "00"; -- Dado da memória

            when "011" => -- SW rd, rs1
                ALUSrcA      <= '1';
                ALUSrcB      <= "01"; -- offset = 0 (endereço = rs1 + 0)
                ALUOp        <= "00";
                DMWrite      <= '1';

            when "100" => -- BEQ rs2, rs1, offset
                Branch       <= '1';

            when "101" => -- JAL rd, offset11
                Jump         <= '1';
                RegWrite     <= '1';
                WriteRegSrc  <= "10"; -- rd
                WriteDataSrc <= "01"; -- PC + 1 (endereço de retorno)

            when "110" => -- ADDI rd, rs1, imm
                ALUSrcA      <= '1';
                ALUSrcB      <= "01"; -- offset estendido de 9 bits
                ALUOp        <= "00";
                RegWrite     <= '1';
                WriteRegSrc  <= "10"; -- rd
                WriteDataSrc <= "10"; -- ALUResult

            when "111" => -- LW+ rd, rs1 (rd <- Mem[rs1]; rs1 <- rs1 + 1)
                ALUSrcA      <= '1';
                ALUSrcB      <= "01"; -- offset = 0 (endereço = rs1 + 0)
                ALUOp        <= "00";
                DMRead       <= '1';
                RegWrite     <= '1';  -- Mem[rs1] em rd (Porta 1)
                RegWrite2    <= '1';  -- rs1 + 1 em rs1 (Porta 2)
                WriteRegSrc  <= "10"; -- rd
                WriteDataSrc <= "00"; -- Dado da memória

            when others =>
                null;
        end case;
    end process;
end Combinational;