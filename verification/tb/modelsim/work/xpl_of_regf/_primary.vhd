library verilog;
use verilog.vl_types.all;
entity xpl_of_regf is
    port(
        i_sys_clk       : in     vl_logic;
        i_sys_rst       : in     vl_logic;
        i_wrbk_we       : in     vl_logic;
        i_wrbk_wa       : in     vl_logic_vector(4 downto 0);
        i_wrbk_wd       : in     vl_logic_vector(31 downto 0);
        i_dec_ra0       : in     vl_logic_vector(4 downto 0);
        o_regf_rd0      : out    vl_logic_vector(31 downto 0);
        i_dec_ra1       : in     vl_logic_vector(4 downto 0);
        o_regf_rd1      : out    vl_logic_vector(31 downto 0)
    );
end xpl_of_regf;
