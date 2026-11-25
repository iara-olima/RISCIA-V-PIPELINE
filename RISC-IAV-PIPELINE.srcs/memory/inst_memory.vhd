library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity inst_memory is
    Port (
        address     : in  STD_LOGIC_VECTOR(7 downto 0);
        instruction : out STD_LOGIC_VECTOR(15 downto 0)
    );
end inst_memory;

architecture Behavioral of inst_memory is
    type rom_type is array (0 to 255) of STD_LOGIC_VECTOR(15 downto 0);

    constant ROM : rom_type := (
        -- 1. Teste de ALU e Forwarding (EX -> EX e MEM -> EX)
        0  => "1100100000000101", -- ADDI x1, x0, 5      -> x1 = 5
        1  => "1101001000001010", -- ADDI x2, x1, 10     -> x2 = 15 [Forward EX->EX em x1]
        2  => "0001101100000000", -- ADD  x3, x1, x2     -> x3 = 20 [Forward MEM->EX em x1, EX->EX em x2]
        3  => "0011111100000000", -- AND  x3, x3, x2     -> x3 = 20 AND 15 = 4 [Forward EX->EX em x3]

        -- 2. Teste de Memória, Forwarding de Store e Load-Use Stall
        4  => "0111101000000000", -- SW   x3, x1(0)      -> RAM[5] = 4
        5  => "0101001000000000", -- LW   x2, x1(0)      -> x2 = RAM[5] = 4
        6  => "0001010010000000", -- ADD  x2, x2, x1     -> x2 = 4 + 5 = 9 [Stall Load-Use + Bolha + Forward WB->EX]

        -- 3. Teste de BEQ Antecipado em ID + Stall de Desvio + Flush
        7  => "1001010000000010", -- BEQ  x2, x2, +2     -> (id_pc=8) + 2 = 10 [Stall 1 ciclo pelo ADD anterior + Flush em Addr 8]
        8  => "1100100001100011", -- ADDI x1, x0, 99     -> Deve ser descartada pelo if_id_flush
        9  => "1101000001011000", -- ADDI x2, x0, 88     -> Nunca deve ser buscada

        -- 4. Teste de JAL + Endereço de Retorno + Flush
        10 => "1011100000000010", -- JAL  x3, +2         -> x3 = 11; salto para (id_pc=11) + 2 = 13 [Flush em Addr 11]
        11 => "1100100001001101", -- ADDI x1, x0, 77     -> Deve ser descartada pelo if_id_flush
        12 => "1101000001000010", -- ADDI x2, x0, 66     -> Nunca deve ser buscada

        -- 5. Teste de LW+ (Escrita Dupla em WB) + Forwarding Pós-Incremento
        13 => "1111001000000000", -- LW+  x2, x1         -> x2 = RAM[5] = 4 E x1 = 5 + 1 = 6 
        14 => "0001101100000000", -- ADD  x3, x1, x2     -> x3 = 6 + 4 = 10 [Stall Load-Use + Forward duplo do LW+]

        others => (others => '0') -- NOPs
    );
begin
    instruction <= ROM(to_integer(unsigned(address)));
end Behavioral;