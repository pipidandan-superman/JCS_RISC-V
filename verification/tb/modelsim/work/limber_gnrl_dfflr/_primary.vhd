library verilog;
use verilog.vl_types.all;
entity limber_gnrl_dfflr is
    generic(
        DW              : integer := 8
    );
    port(
        clk             : in     vl_logic;
        rst             : in     vl_logic;
        lden            : in     vl_logic;
        dnxt            : in     vl_logic_vector;
        qout            : out    vl_logic_vector
    );
    attribute mti_svvh_generic_type : integer;
    attribute mti_svvh_generic_type of DW : constant is 1;
end limber_gnrl_dfflr;
