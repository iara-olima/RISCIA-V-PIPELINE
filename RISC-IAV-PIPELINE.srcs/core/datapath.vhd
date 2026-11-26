library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity datapath is
    Port (
        clk             : in  STD_LOGIC;
        rst             : in  STD_LOGIC;
        
        -- Entradas de Controle (Vindas da Control Unit na fase ID)
        id_Branch       : in  STD_LOGIC;
        id_Jump         : in  STD_LOGIC;
        id_ALUSrcA      : in  STD_LOGIC;
        id_ALUSrcB      : in  STD_LOGIC_VECTOR(1 downto 0);
        id_ALUOp        : in  STD_LOGIC_VECTOR(1 downto 0);
        id_DMWrite      : in  STD_LOGIC;
        id_DMRead       : in  STD_LOGIC;
        id_RegWrite     : in  STD_LOGIC;
        id_RegWrite2    : in  STD_LOGIC;
        id_WriteRegSrc  : in  STD_LOGIC_VECTOR(1 downto 0);
        id_WriteDataSrc : in  STD_LOGIC_VECTOR(1 downto 0);
        
        -- Saída para a Control Unit
        id_opcode_out   : out STD_LOGIC_VECTOR(2 downto 0);
        
        -- Interface com Memória de Instruções (Fase IF)
        instruction_in  : in  STD_LOGIC_VECTOR(15 downto 0);
        if_pc_out       : out STD_LOGIC_VECTOR(15 downto 0);
        
        -- Interface com Memória de Dados (Fase MEM)
        data_mem_in     : in  STD_LOGIC_VECTOR(15 downto 0);
        mem_addr_out    : out STD_LOGIC_VECTOR(15 downto 0);
        mem_data_out    : out STD_LOGIC_VECTOR(15 downto 0);
        mem_dmwrite_out : out STD_LOGIC;
        mem_dmread_out  : out STD_LOGIC
    );
end datapath;

architecture Structural of datapath is

    component generic_reg
        Port (
            clk   : in  STD_LOGIC;
            rst   : in  STD_LOGIC;
            load  : in  STD_LOGIC;
            d_in  : in  STD_LOGIC_VECTOR(15 downto 0);
            d_out : out STD_LOGIC_VECTOR(15 downto 0)
        );
    end component;

    component register_file
        Port (
            clk         : in  STD_LOGIC;
            rst         : in  STD_LOGIC;
            RegWrite1   : in  STD_LOGIC;
            write_reg1  : in  STD_LOGIC_VECTOR(1 downto 0);
            write_data1 : in  STD_LOGIC_VECTOR(15 downto 0);
            RegWrite2   : in  STD_LOGIC;
            write_reg2  : in  STD_LOGIC_VECTOR(1 downto 0);
            write_data2 : in  STD_LOGIC_VECTOR(15 downto 0);
            read_reg1   : in  STD_LOGIC_VECTOR(1 downto 0);
            read_reg2   : in  STD_LOGIC_VECTOR(1 downto 0);
            read_data1  : out STD_LOGIC_VECTOR(15 downto 0);
            read_data2  : out STD_LOGIC_VECTOR(15 downto 0)
        );
    end component;

    component alu
        Port (
            A      : in  STD_LOGIC_VECTOR(15 downto 0);
            B      : in  STD_LOGIC_VECTOR(15 downto 0);
            ALUOp  : in  STD_LOGIC_VECTOR(1 downto 0);
            Result : out STD_LOGIC_VECTOR(15 downto 0);
            Z      : out STD_LOGIC
        );
    end component;

    -- ====================================================================
    -- SINAIS INTERNOS POR ESTÁGIO
    -- ====================================================================
    
    -- Sinais FASE IF
    signal if_pc, if_pc_plus_1, if_next_pc : STD_LOGIC_VECTOR(15 downto 0);

    -- Sinais FASE ID
    signal id_pc, id_instruction : STD_LOGIC_VECTOR(15 downto 0);
    signal id_reg_a, id_reg_b : STD_LOGIC_VECTOR(15 downto 0);
    signal id_sign_ext, id_sign_ext_11 : STD_LOGIC_VECTOR(15 downto 0);
    signal id_write_reg_addr, id_read_reg2_addr : STD_LOGIC_VECTOR(1 downto 0);
    signal id_rs1, id_rs2 : STD_LOGIC_VECTOR(1 downto 0);
    
    -- Sinais de Desvio Antecipado e Controle de Fluxo (ID)
    signal id_comp_a, id_comp_b : STD_LOGIC_VECTOR(15 downto 0);
    signal id_equal, id_PCSrc, if_id_flush : STD_LOGIC;
    signal id_branch_offset, id_branch_target : STD_LOGIC_VECTOR(15 downto 0);
    
    -- Sinais de Hazard
    signal stall_flag, pc_load, if_id_load : STD_LOGIC;

    -- Sinais FASE EX
    signal ex_pc, ex_reg_a, ex_reg_b : STD_LOGIC_VECTOR(15 downto 0);
    signal ex_sign_ext, ex_sign_ext_11 : STD_LOGIC_VECTOR(15 downto 0);
    signal ex_write_reg_addr : STD_LOGIC_VECTOR(1 downto 0);
    signal ex_rs1, ex_rs2 : STD_LOGIC_VECTOR(1 downto 0);
    signal alu_in_a, alu_in_b, ex_alu_result : STD_LOGIC_VECTOR(15 downto 0);
    signal ex_zero_flag : STD_LOGIC;
    
    signal ex_ALUSrcA : STD_LOGIC;
    signal ex_ALUSrcB, ex_ALUOp : STD_LOGIC_VECTOR(1 downto 0);
    signal ex_DMWrite, ex_DMRead, ex_RegWrite, ex_RegWrite2 : STD_LOGIC;
    signal ex_WriteDataSrc : STD_LOGIC_VECTOR(1 downto 0);
    
    -- Sinais de Forwarding (EX)
    signal ForwardA, ForwardB : STD_LOGIC_VECTOR(1 downto 0);
    signal forwarded_a, forwarded_b : STD_LOGIC_VECTOR(15 downto 0);

    -- Sinais FASE MEM
    signal mem_pc, mem_alu_result, mem_reg_b, mem_rs1_inc : STD_LOGIC_VECTOR(15 downto 0);
    signal mem_write_reg_addr, mem_rs1 : STD_LOGIC_VECTOR(1 downto 0);
    signal mem_DMWrite, mem_DMRead, mem_RegWrite, mem_RegWrite2 : STD_LOGIC;
    signal mem_WriteDataSrc : STD_LOGIC_VECTOR(1 downto 0);
    signal mem_fwd_result : STD_LOGIC_VECTOR(15 downto 0);

    -- Sinais FASE WB
    signal wb_pc, wb_alu_result, wb_read_data, wb_write_data, wb_rs1_inc : STD_LOGIC_VECTOR(15 downto 0);
    signal wb_write_reg_addr, wb_rs1 : STD_LOGIC_VECTOR(1 downto 0);
    signal wb_RegWrite, wb_RegWrite2 : STD_LOGIC;
    signal wb_WriteDataSrc : STD_LOGIC_VECTOR(1 downto 0);

begin

    -- ====================================================================
    -- FASE 1: INSTRUCTION FETCH (IF)
    -- ====================================================================
    if_pc_plus_1 <= std_logic_vector(unsigned(if_pc) + 1);
    
    -- Seleciona destino do salto confirmado em ID ou avanço sequencial PC + 1
    if_next_pc <= id_branch_target when id_PCSrc = '1' else if_pc_plus_1;
    
    Inst_PC: generic_reg port map(
        clk   => clk,
        rst   => rst,
        load  => pc_load,
        d_in  => if_next_pc,
        d_out => if_pc
    );
    if_pc_out <= if_pc;

    -- ==========================================
    -- REGISTRADOR 1: IF / ID (Com suporte a Stall e Flush)
    -- ==========================================
    REG_IF_ID: process(clk, rst)
    begin
        if rst = '1' then
            id_pc          <= (others => '0');
            id_instruction <= (others => '0');
        elsif rising_edge(clk) then
            if if_id_flush = '1' then
                -- Descarta a instrução incorreta buscada durante um salto tomado
                id_pc          <= (others => '0');
                id_instruction <= (others => '0');
            elsif if_id_load = '1' then
                id_pc          <= if_pc_plus_1;
                id_instruction <= instruction_in;
            end if;
        end if;
    end process;


    -- ====================================================================
    -- FASE 2: INSTRUCTION DECODE (ID)
    -- ====================================================================
    id_opcode_out <= id_instruction(15 downto 13);
    
    id_sign_ext    <= std_logic_vector(resize(signed(id_instruction(8 downto 0)), 16));
    id_sign_ext_11 <= std_logic_vector(resize(signed(id_instruction(10 downto 0)), 16));

    id_rs1 <= id_instruction(10 downto 9);
    id_read_reg2_addr <= id_instruction(12 downto 11) when (id_instruction(15 downto 13) = "011" or id_instruction(15 downto 13) = "010" or id_instruction(15 downto 13) = "100" or id_instruction(15 downto 13) = "101") else
                         id_instruction(8 downto 7);
    id_rs2 <= id_read_reg2_addr;

    with id_WriteRegSrc select
        id_write_reg_addr <= id_instruction(12 downto 11) when "10", 
                             id_instruction(10 downto 9)  when "01", 
                             "00"                         when others;

    Inst_RegFile: register_file port map(
        clk         => clk,
        rst         => rst,
        RegWrite1   => wb_RegWrite,
        write_reg1  => wb_write_reg_addr,
        write_data1 => wb_write_data,
        RegWrite2   => wb_RegWrite2,
        write_reg2  => wb_rs1,
        write_data2 => wb_rs1_inc,
        read_reg1   => id_rs1,
        read_reg2   => id_rs2,
        read_data1  => id_reg_a,
        read_data2  => id_reg_b
    );

    -- ---------------------------------------------------------
    -- FORWARDING PARA O COMPARADOR DO BEQ NA FASE ID
    -- ---------------------------------------------------------
    id_comp_a <= mem_fwd_result when (mem_RegWrite = '1' and mem_write_reg_addr /= "00" and mem_write_reg_addr = id_rs1) else
                 mem_rs1_inc    when (mem_RegWrite2 = '1' and mem_rs1 /= "00" and mem_rs1 = id_rs1) else
                 wb_write_data  when (wb_RegWrite = '1' and wb_write_reg_addr /= "00" and wb_write_reg_addr = id_rs1) else
                 wb_rs1_inc     when (wb_RegWrite2 = '1' and wb_rs1 /= "00" and wb_rs1 = id_rs1) else
                 id_reg_a;

    id_comp_b <= mem_fwd_result when (mem_RegWrite = '1' and mem_write_reg_addr /= "00" and mem_write_reg_addr = id_rs2) else
                 mem_rs1_inc    when (mem_RegWrite2 = '1' and mem_rs1 /= "00" and mem_rs1 = id_rs2) else
                 wb_write_data  when (wb_RegWrite = '1' and wb_write_reg_addr /= "00" and wb_write_reg_addr = id_rs2) else
                 wb_rs1_inc     when (wb_RegWrite2 = '1' and wb_rs1 /= "00" and wb_rs1 = id_rs2) else
                 id_reg_b;

    id_equal <= '1' when (id_comp_a = id_comp_b) else '0';

    -- Somador dedicado de desvio (PC + offset de 9 bits para BEQ ou 11 bits para JAL)
    id_branch_offset <= id_sign_ext_11 when id_Jump = '1' else id_sign_ext;
    id_branch_target <= std_logic_vector(unsigned(id_pc) + unsigned(id_branch_offset));

    -- ---------------------------------------------------------
    -- HAZARD DETECTION UNIT (Load-Use + Dependências de BEQ)
    -- ---------------------------------------------------------
    stall_flag <= '1' when (
        -- 1. Caso clássico Load-Use (LW ou LW+ em EX seguido de uso em ID)
        (ex_DMRead = '1' and ex_write_reg_addr /= "00" and (ex_write_reg_addr = id_rs1 or ex_write_reg_addr = id_rs2)) or
        -- 2. BEQ em ID dependendo de resultado ainda sendo calculado em EX
        (id_Branch = '1' and ex_RegWrite = '1' and ex_write_reg_addr /= "00" and (ex_write_reg_addr = id_rs1 or ex_write_reg_addr = id_rs2)) or
        (id_Branch = '1' and ex_RegWrite2 = '1' and ex_rs1 /= "00" and (ex_rs1 = id_rs1 or ex_rs1 = id_rs2)) or
        -- 3. BEQ em ID dependendo de LW ainda lendo a memória em MEM
        (id_Branch = '1' and mem_DMRead = '1' and mem_write_reg_addr /= "00" and (mem_write_reg_addr = id_rs1 or mem_write_reg_addr = id_rs2))
    ) else '0';

    pc_load     <= not stall_flag;
    if_id_load  <= not stall_flag;

    id_PCSrc    <= ((id_Branch and id_equal) or id_Jump) and (not stall_flag);
    if_id_flush <= id_PCSrc;

    -- ==========================================
    -- REGISTRADOR 2: ID / EX
    -- ==========================================
    REG_ID_EX: process(clk, rst)
    begin
        if rst = '1' then
            ex_pc <= (others=>'0'); ex_reg_a <= (others=>'0'); ex_reg_b <= (others=>'0'); 
            ex_sign_ext <= (others=>'0'); ex_sign_ext_11 <= (others=>'0'); 
            ex_write_reg_addr <= "00"; ex_rs1 <= "00"; ex_rs2 <= "00";
            ex_RegWrite <= '0'; ex_RegWrite2 <= '0'; ex_DMWrite <= '0'; ex_DMRead <= '0'; 
            ex_ALUSrcA <= '0'; ex_ALUSrcB <= "00"; ex_ALUOp <= "00"; ex_WriteDataSrc <= "00";
        elsif rising_edge(clk) then
            ex_pc             <= id_pc;
            ex_reg_a          <= id_reg_a;
            ex_reg_b          <= id_reg_b;
            ex_sign_ext       <= id_sign_ext;
            ex_sign_ext_11    <= id_sign_ext_11;
            ex_write_reg_addr <= id_write_reg_addr;
            ex_rs1            <= id_rs1;
            ex_rs2            <= id_rs2;
            
            if stall_flag = '1' then
                ex_RegWrite  <= '0';
                ex_RegWrite2 <= '0';
                ex_DMWrite   <= '0';
                ex_DMRead    <= '0';
            else
                ex_ALUSrcA      <= id_ALUSrcA;
                ex_ALUSrcB      <= id_ALUSrcB;
                ex_ALUOp        <= id_ALUOp;
                ex_DMWrite      <= id_DMWrite;
                ex_DMRead       <= id_DMRead;
                ex_RegWrite     <= id_RegWrite;
                ex_RegWrite2    <= id_RegWrite2;
                ex_WriteDataSrc <= id_WriteDataSrc;
            end if;
        end if;
    end process;


    -- ====================================================================
    -- FASE 3: EXECUTE (EX)
    -- ====================================================================
    process(ex_rs1, ex_rs2, mem_write_reg_addr, mem_RegWrite, mem_rs1, mem_RegWrite2,
            wb_write_reg_addr, wb_RegWrite, wb_rs1, wb_RegWrite2)
    begin
        ForwardA <= "00";
        ForwardB <= "00";
        
        -- Forwarding para rs1 (inclui segunda escrita do LW+ com código "11")
        if (mem_RegWrite = '1' and mem_write_reg_addr /= "00" and mem_write_reg_addr = ex_rs1) then
            ForwardA <= "10";
        elsif (mem_RegWrite2 = '1' and mem_rs1 /= "00" and mem_rs1 = ex_rs1) then
            ForwardA <= "11";
        elsif (wb_RegWrite = '1' and wb_write_reg_addr /= "00" and wb_write_reg_addr = ex_rs1) then
            ForwardA <= "01";
        elsif (wb_RegWrite2 = '1' and wb_rs1 /= "00" and wb_rs1 = ex_rs1) then
            ForwardA <= "01";
        end if;

        -- Forwarding para rs2
        if (mem_RegWrite = '1' and mem_write_reg_addr /= "00" and mem_write_reg_addr = ex_rs2) then
            ForwardB <= "10";
        elsif (mem_RegWrite2 = '1' and mem_rs1 /= "00" and mem_rs1 = ex_rs2) then
            ForwardB <= "11";
        elsif (wb_RegWrite = '1' and wb_write_reg_addr /= "00" and wb_write_reg_addr = ex_rs2) then
            ForwardB <= "01";
        elsif (wb_RegWrite2 = '1' and wb_rs1 /= "00" and wb_rs1 = ex_rs2) then
            ForwardB <= "01";
        end if;
    end process;

    forwarded_a <= ex_reg_a       when ForwardA = "00" else
                   mem_fwd_result when ForwardA = "10" else
                   mem_rs1_inc    when ForwardA = "11" else
                   wb_rs1_inc     when (wb_RegWrite2 = '1' and wb_rs1 = ex_rs1 and not (wb_RegWrite = '1' and wb_write_reg_addr = ex_rs1)) else
                   wb_write_data;

    forwarded_b <= ex_reg_b       when ForwardB = "00" else
                   mem_fwd_result when ForwardB = "10" else
                   mem_rs1_inc    when ForwardB = "11" else
                   wb_rs1_inc     when (wb_RegWrite2 = '1' and wb_rs1 = ex_rs2 and not (wb_RegWrite = '1' and wb_write_reg_addr = ex_rs2)) else
                   wb_write_data;

    alu_in_a <= forwarded_a when ex_ALUSrcA = '1' else ex_pc;

    with ex_ALUSrcB select
        alu_in_b <= forwarded_b        when "00",
                    ex_sign_ext        when "01", 
                    ex_sign_ext_11     when "10", 
                    "0000000000000001" when "11", 
                    (others => '0')    when others;

    Inst_ALU: alu port map(
        A      => alu_in_a,
        B      => alu_in_b,
        ALUOp  => ex_ALUOp,
        Result => ex_alu_result,
        Z      => ex_zero_flag
    );

    -- ==========================================
    -- REGISTRADOR 3: EX / MEM
    -- ==========================================
    REG_EX_MEM: process(clk, rst)
    begin
        if rst = '1' then
            mem_pc <= (others=>'0'); mem_alu_result <= (others=>'0'); mem_reg_b <= (others=>'0');
            mem_write_reg_addr <= "00"; mem_rs1 <= "00";
            mem_RegWrite <= '0'; mem_RegWrite2 <= '0'; mem_DMWrite <= '0'; mem_DMRead <= '0';
            mem_WriteDataSrc <= "00";
        elsif rising_edge(clk) then
            mem_pc             <= ex_pc;
            mem_alu_result     <= ex_alu_result;
            mem_reg_b          <= forwarded_b;
            mem_write_reg_addr <= ex_write_reg_addr;
            mem_rs1            <= ex_rs1;
            mem_DMWrite        <= ex_DMWrite;
            mem_DMRead         <= ex_DMRead;
            mem_RegWrite       <= ex_RegWrite;
            mem_RegWrite2      <= ex_RegWrite2;
            mem_WriteDataSrc   <= ex_WriteDataSrc;
        end if;
    end process;


    -- ====================================================================
    -- FASE 4: MEMORY (MEM)
    -- ====================================================================
    mem_addr_out    <= mem_alu_result;
    mem_data_out    <= mem_reg_b;
    mem_dmwrite_out <= mem_DMWrite;
    mem_dmread_out  <= mem_DMRead;
    
    mem_rs1_inc     <= std_logic_vector(unsigned(mem_alu_result) + 1);
    mem_fwd_result  <= mem_pc when mem_WriteDataSrc = "01" else mem_alu_result;

    -- ==========================================
    -- REGISTRADOR 4: MEM / WB
    -- ==========================================
    REG_MEM_WB: process(clk, rst)
    begin
        if rst = '1' then
            wb_pc <= (others=>'0'); wb_alu_result <= (others=>'0'); wb_read_data <= (others=>'0');
            wb_rs1_inc <= (others=>'0'); wb_write_reg_addr <= "00"; wb_rs1 <= "00";
            wb_RegWrite <= '0'; wb_RegWrite2 <= '0'; wb_WriteDataSrc <= "00";
        elsif rising_edge(clk) then
            wb_pc             <= mem_pc;
            wb_alu_result     <= mem_alu_result;
            wb_read_data      <= data_mem_in;
            wb_rs1_inc        <= mem_rs1_inc;
            wb_write_reg_addr <= mem_write_reg_addr;
            wb_rs1            <= mem_rs1;
            wb_RegWrite       <= mem_RegWrite;
            wb_RegWrite2      <= mem_RegWrite2;
            wb_WriteDataSrc   <= mem_WriteDataSrc;
        end if;
    end process;


    -- ====================================================================
    -- FASE 5: WRITE-BACK (WB)
    -- ====================================================================
    with wb_WriteDataSrc select
        wb_write_data <= wb_read_data  when "00", 
                         wb_alu_result when "10", 
                         wb_pc         when "01",
                         (others => '0') when others;

end Structural;