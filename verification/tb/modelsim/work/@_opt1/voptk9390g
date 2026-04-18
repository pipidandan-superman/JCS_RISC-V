library verilog;
use verilog.vl_types.all;
entity xpl_if_bpu is
    port(
        i_sys_clk       : in     vl_logic;
        i_sys_rst       : in     vl_logic;
        i_pref_instr_pc : in     vl_logic_vector(31 downto 0);
        i_if_stall      : in     vl_logic;
        i_if_flush_pc   : in     vl_logic;
        i_mdec_b        : in     vl_logic;
        i_mdec_jal      : in     vl_logic;
        i_mdec_jalr     : in     vl_logic;
        i_mdec_b_ofs    : in     vl_logic_vector(31 downto 0);
        i_mdec_jal_ofs  : in     vl_logic_vector(31 downto 0);
        i_bjp_commit    : in     vl_logic;
        o_bpu_taken     : out    vl_logic;
        o_bpu_stall_req : out    vl_logic;
        o_bpu_target    : out    vl_logic_vector(31 downto 0)
    );
end xpl_if_bpu;
