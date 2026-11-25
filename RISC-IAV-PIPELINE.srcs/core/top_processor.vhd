library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_processor is
    Port (
        clk   : in  STD_LOGIC;
        rst   : in  STD_LOGIC;
        Start : in  STD_LOGIC
    );
end top_processor;

architecture Structural of top_processor is

    component control_unit
        Port (
            opcode       : in  STD_LOGIC_VECTOR(2 downto 0);
            Branch       : out STD_LOGIC;
            Jump         : out STD_LOGIC;
            ALUSrcA      : out STD_LOGIC;
            ALUSrcB      : out STD_LOGIC_VECTOR(1 downto 0);
            ALUOp        : out STD_LOGIC_VECTOR(1 downto 0);
            DMWrite      : out STD_LOGIC;
            DMRead       : out STD_LOGIC;
            RegWrite     : out STD_LOGIC;
            RegWrite2    : out STD_LOGIC;
            WriteRegSrc  : out STD_LOGIC_VECTOR(1 downto 0);
            WriteDataSrc : out STD_LOGIC_VECTOR(1 downto 0)
        );
    end component;

    component datapath
        Port (
            clk             : in  STD_LOGIC;
            rst             : in  STD_LOGIC;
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
            id_opcode_out   : out STD_LOGIC_VECTOR(2 downto 0);
            instruction_in  : in  STD_LOGIC_VECTOR(15 downto 0);
            if_pc_out       : out STD_LOGIC_VECTOR(15 downto 0);
            data_mem_in     : in  STD_LOGIC_VECTOR(15 downto 0);
            mem_addr_out    : out STD_LOGIC_VECTOR(15 downto 0);
            mem_data_out    : out STD_LOGIC_VECTOR(15 downto 0);
            mem_dmwrite_out : out STD_LOGIC;
            mem_dmread_out  : out STD_LOGIC
        );
    end component;

    component inst_memory
        Port ( address : in STD_LOGIC_VECTOR(7 downto 0); instruction : out STD_LOGIC_VECTOR(15 downto 0));
    end component;

    component data_memory
        Port ( clk : in STD_LOGIC; DMWrite : in STD_LOGIC; DMRead : in STD_LOGIC; address : in STD_LOGIC_VECTOR(7 downto 0);
               write_data : in STD_LOGIC_VECTOR(15 downto 0); read_data : out STD_LOGIC_VECTOR(15 downto 0));
    end component;

    signal w_opcode       : STD_LOGIC_VECTOR(2 downto 0);
    signal w_Branch       : STD_LOGIC;
    signal w_Jump         : STD_LOGIC;
    signal w_ALUSrcA      : STD_LOGIC;
    signal w_ALUSrcB      : STD_LOGIC_VECTOR(1 downto 0);
    signal w_ALUOp        : STD_LOGIC_VECTOR(1 downto 0);
    signal w_DMWrite      : STD_LOGIC;
    signal w_DMRead       : STD_LOGIC;
    signal w_RegWrite     : STD_LOGIC;
    signal w_RegWrite2    : STD_LOGIC;
    signal w_WriteRegSrc  : STD_LOGIC_VECTOR(1 downto 0);
    signal w_WriteDataSrc : STD_LOGIC_VECTOR(1 downto 0);

    signal b_if_pc_out       : STD_LOGIC_VECTOR(15 downto 0);
    signal b_instruction     : STD_LOGIC_VECTOR(15 downto 0);
    signal b_mem_addr_out    : STD_LOGIC_VECTOR(15 downto 0);
    signal b_mem_data_out    : STD_LOGIC_VECTOR(15 downto 0);
    signal b_data_mem_in     : STD_LOGIC_VECTOR(15 downto 0);
    signal w_mem_dmwrite_out : STD_LOGIC;
    signal w_mem_dmread_out  : STD_LOGIC;

begin

    Inst_ControlUnit: control_unit port map (
        opcode       => w_opcode,
        Branch       => w_Branch,
        Jump         => w_Jump,
        ALUSrcA      => w_ALUSrcA,
        ALUSrcB      => w_ALUSrcB,
        ALUOp        => w_ALUOp,
        DMWrite      => w_DMWrite,
        DMRead       => w_DMRead,
        RegWrite     => w_RegWrite,
        RegWrite2    => w_RegWrite2,
        WriteRegSrc  => w_WriteRegSrc,
        WriteDataSrc => w_WriteDataSrc
    );

    Inst_Datapath: datapath port map (
        clk             => clk,
        rst             => rst,
        id_Branch       => w_Branch,
        id_Jump         => w_Jump,
        id_ALUSrcA      => w_ALUSrcA,
        id_ALUSrcB      => w_ALUSrcB,
        id_ALUOp        => w_ALUOp,
        id_DMWrite      => w_DMWrite,
        id_DMRead       => w_DMRead,
        id_RegWrite     => w_RegWrite,
        id_RegWrite2    => w_RegWrite2,
        id_WriteRegSrc  => w_WriteRegSrc,
        id_WriteDataSrc => w_WriteDataSrc,
        id_opcode_out   => w_opcode,
        instruction_in  => b_instruction,
        if_pc_out       => b_if_pc_out,
        data_mem_in     => b_data_mem_in,
        mem_addr_out    => b_mem_addr_out,
        mem_data_out    => b_mem_data_out,
        mem_dmwrite_out => w_mem_dmwrite_out,
        mem_dmread_out  => w_mem_dmread_out
    );

    Inst_IMEM: inst_memory port map (
        address     => b_if_pc_out(7 downto 0), 
        instruction => b_instruction
    );

    Inst_DMEM: data_memory port map (
        clk        => clk,
        DMWrite    => w_mem_dmwrite_out,
        DMRead     => w_mem_dmread_out,
        address    => b_mem_addr_out(7 downto 0),
        write_data => b_mem_data_out,
        read_data  => b_data_mem_in
    );

end Structural;