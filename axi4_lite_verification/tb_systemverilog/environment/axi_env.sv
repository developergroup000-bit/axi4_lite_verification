
`ifndef AXI_ENV_SV
`define AXI_ENV_SV

`include "tb_systemverilog/agents/axi_driver.sv"
`include "tb_systemverilog/agents/axi_monitor.sv"
`include "tb_systemverilog/environment/axi_scoreboard.sv"

class axi_env;

    // Environment components
    axi_driver driver;
    axi_monitor monitor;
    axi_scoreboard scoreboard;

    // Communication between monitor and scoreboard
    mailbox #(axi_transaction) transaction_mbx;

    // Constructor
    function new(virtual axi_interface vif_arg);

        // Create mailbox
        transaction_mbx = new();

        // Create components and connect them
        driver = new(vif_arg);
        monitor = new(vif_arg, transaction_mbx);
        scoreboard = new(transaction_mbx);
    endfunction

    // Initialize environment
    function void initialize();
        driver.initialize();
    endfunction

    // Release reset
    task automatic release_reset();
        driver.release_reset();
    endtask

    // Start background components
    task automatic run();

        fork
            monitor.run();
            scoreboard.run();
        join_none

    endtask

endclass

`endif
