
`ifndef AXI_MONITOR_SV
`define AXI_MONITOR_SV

`include "tb_systemverilog/agents/axi_transaction.sv"

class axi_monitor;

    virtual axi_interface vif;

    mailbox #(axi_transaction) transaction_mbx;

    function new(
        virtual axi_interface vif_arg,
        mailbox #(axi_transaction) mbx
    );
        vif = vif_arg;
        transaction_mbx = mbx;
    endfunction

    task automatic run();

        bit aw_seen;
        bit w_seen;
        bit write_pending;
        bit read_pending;

        logic [31:0] captured_awaddr;
        logic [31:0] captured_wdata;
        logic [31:0] captured_araddr;

        logic [3:0] captured_wstrb;

        axi_transaction tr;

        $display("[MONITOR] Started");

        forever begin

            @(posedge vif.ACLK);

            if (vif.ARESETn === 1'b0) begin

                aw_seen       = 0;
                w_seen        = 0;
                write_pending = 0;
                read_pending  = 0;

            end
            else begin

                // Capture write address
                if (vif.AWVALID && vif.AWREADY) begin

                    captured_awaddr = vif.AWADDR;
                    aw_seen = 1;

                    $display("[MONITOR] AW handshake: ADDR=%h",
                             vif.AWADDR);
                end

                // Capture write data
                if (vif.WVALID && vif.WREADY) begin

                    captured_wdata = vif.WDATA;
                    captured_wstrb = vif.WSTRB;
                    w_seen = 1;

                    $display("[MONITOR] W handshake: DATA=%h STRB=%b",
                             vif.WDATA, vif.WSTRB);
                end

                // Both write channels accepted
                if ((aw_seen || (vif.AWVALID && vif.AWREADY)) &&
                    (w_seen  || (vif.WVALID && vif.WREADY))) begin

                    write_pending = 1;
                    aw_seen = 0;
                    w_seen  = 0;

                end

                // Capture write response
                if (vif.BVALID && vif.BREADY && write_pending) begin

                    tr = new();

                    tr.operation = axi_transaction::WRITE;
                    tr.addr      = captured_awaddr;
                    tr.data      = captured_wdata;
                    tr.strb      = captured_wstrb;
                    tr.resp      = vif.BRESP;

                    $display("\n[MONITOR] WRITE TRANSACTION");
                    tr.display();

                    transaction_mbx.put(tr);

                    $display("[MONITOR] WRITE sent to scoreboard");

                    write_pending = 0;

                end

                // Capture read address
                if (vif.ARVALID && vif.ARREADY) begin

                    captured_araddr = vif.ARADDR;
                    read_pending = 1;

                    $display("[MONITOR] AR handshake: ADDR=%h",
                             vif.ARADDR);
                end

                // Capture read response
                if (vif.RVALID && vif.RREADY && read_pending) begin

                    tr = new();

                    tr.operation = axi_transaction::READ;
                    tr.addr      = captured_araddr;
                    tr.read_data = vif.RDATA;
                    tr.resp      = vif.RRESP;

                    $display("\n[MONITOR] READ TRANSACTION");
                    tr.display();

                    $display("[MONITOR] Read Data = %h",
                             tr.read_data);

                    transaction_mbx.put(tr);

                    $display("[MONITOR] READ sent to scoreboard");

                    read_pending = 0;

                end

            end
        end

    endtask

endclass

`endif
