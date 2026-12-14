`timescale 1ns/1ps

module rps_tb;

    reg  [1:0]  mode_sel;
    reg  [1:0]  player_move_in;
    reg  [1:0]  prev_com_move_in;
    reg  [1:0]  prev_result;
    reg  [1:0]  prev_mode_sel; // ⬅️ 新增：前一局模式選擇 (與 DUT 對齊)
    reg  [6:0]  rand7;
    reg  [1:0]  rand2;

    wire [1:0]  com_move_dut;
    wire [1:0]  round_result_dut;


    // DUT
    single_round u_dut (
        .mode_sel(mode_sel),
        .player_move_in(player_move_in),
        .prev_com_move_in(prev_com_move_in),
        .prev_result(prev_result),
        .prev_mode_sel(prev_mode_sel), // ⬅️ 新增連接
        .rand7(rand7),
        .rand2(rand2),
        .com_move(com_move_dut),
        .round_result(round_result_dut)
    );


    // File operate & Read variable
    integer stimulus_file;
    integer golden_file;

    integer scan_res;
    
    // Use integer
    integer rd_mode_sel, rd_player_move, rd_prev_com, rd_prev_result, rd_prev_mode_sel, rd_rand7, rd_rand2; // ⬅️ 新增 rd_prev_mode_sel

    integer expected_com_move;
    integer expected_round_result;
    
    integer total_tests = 0;
    integer failures = 0;


    initial begin
        // 1. Open file
        stimulus_file = $fopen("stimulus.txt", "r"); // 讀取隨機測試檔案
        golden_file = $fopen("golden_pattern.txt", "r");

        if (stimulus_file == 0 || golden_file == 0) begin
            $display("ERROR: Cannot open stimulus.txt or golden_pattern.txt. Please run C generator first.");
            $finish;
        end


        $display("---------------------------------------------------------------------------------------------------------------------------------");
        $display("STARTING SELF-CHECKING TESTBENCH for rps DUT (Random Tests).");
        $display("---------------------------------------------------------------------------------------------------------------------------------");
        
        // 2. Test loop
        while (!$feof(stimulus_file) && !$feof(golden_file)) begin
            
            // Read input (7 values: mode, player, prev_com, prev_res, prev_mode, rand7, rand2)
            scan_res = $fscanf(stimulus_file, "%d %d %d %d %d %d %d\n",  // ⬅️ 欄位數量從 6 變為 7
                                 rd_mode_sel, rd_player_move, rd_prev_com, 
                                 rd_prev_result, rd_prev_mode_sel, rd_rand7, rd_rand2); // ⬅️ 新增 rd_prev_mode_sel
            
            // Checking read successfully or EOF
            if (scan_res < 7) break; // 檢查值數量是否小於 7

            // Read the golden output (2 values)
            scan_res = $fscanf(golden_file, "%d %d\n", 
                                 expected_com_move, expected_round_result);

            if (scan_res < 2) break; // Check less then # expected values
            
            total_tests++;

            // 3. Apply input
            mode_sel         = rd_mode_sel;
            player_move_in   = rd_player_move;
            prev_com_move_in = rd_prev_com;
            prev_result      = rd_prev_result;
            prev_mode_sel    = rd_prev_mode_sel; // ⬅️ 新增賦值
            rand7            = rd_rand7;
            rand2            = rd_rand2;

            // 4. Waiting for DUT output stable
            #10; // Make sure the combinational circuit's output stable

            // 5. Check result
            if (com_move_dut !== expected_com_move || 
                round_result_dut !== expected_round_result) 
            begin
                failures++;
                $display("---------------------------------------------------------------------------------------------------------------------------------");
                $display("FAILURE! Test #%0d @%0t", total_tests, $time);
                $display("Input: mode_sel=%b, player_move_in=%b, prev_com_move_in=%b, prev_result=%b, prev_mode_sel=%b, rand7=%0d, rand2=%b", // ⬅️ 更新 display
                          mode_sel, player_move_in, prev_com_move_in, prev_result, prev_mode_sel, rand7, rand2);
                $display("  DUT Output: com_move=%b, round_result=%b", com_move_dut, round_result_dut);
                $display("  Golden Ref: com_move=%b, round_result=%b", expected_com_move, expected_round_result);
                $display("---------------------------------------------------------------------------------------------------------------------------------");
            end 
        end 

        // 6. Output summary
        $display("---------------------------------------------------------------------------------------------------------------------------------");
        $display("TEST SUMMARY:");
        $display("Total Tests Run: %0d", total_tests);
        $display("Total Failures: %0d", failures);
        
        if (failures == 0) begin
            $display("*********************************************************************************************************************************");
            $display("           🎉 VERIFICATION SUCCESSFUL! RTL matches Golden Reference Model for all %0d tests! 🎉", total_tests);
            $display("                                                                                                            ");
            $display("                                                     ...                                  ..        ...     ");
            $display("            ...   .....  :....                       ...    .                            :...      ....     ");
            $display("     ....  :....:-......-:.....                 ..   :..   ..:                            ...      ...:     ");
            $display("    ......=:....:=:.....-......                 ...  :..   ..:                            :...     ...      ");
            $display("    ......-:.....-:....:-:.....                 :..  :..   ..:                             ...    :...      ");
            $display("    ::::::=::::::-::::::--::::-                 ...  :..   ..:                             :...   :..:      ");
            $display("    ---:--=--:.............:--=            :..  :..  :..  ...:                             -:..   :...      ");
            $display("    -====-:-=-:.::.............            ::.  :..  :... :..:                      .  :...::... :...       ");
            $display("    ::::::::-==---::--::.......:            :.. ...: ...: :..                     :...-:...:-........       ");
            $display("    ......:::--=++++++=::......::           :..  ...  .......                     :...:-:::::..::...:       ");
            $display("    ........:::--=====+-.......:-           :..  ............:       .:           --:-==-:.:.....:::::      ");
            $display("     ..........::::::-::.......:            :... ............:    ..:::--         -==-:-=:::::::.....:      ");
            $display("     .........................:-             :....................::-             .::::::-=====-:......     ");
            $display("     ........................:-              :...................::                ::..:::-====+-:....:     ");
            $display("      ......................:--              :..................::                 :......::::::-:...::     ");
            $display("       ::..................:--                :................::                  ::.........::::..::      ");
            $display("        ::::::::::::::::::--                  ::..............::                    ::.........::::::       ");
            $display("          ----:::::::::---=                    :::...:::::::::-                      :::.......::::-        ");
            $display("              ==------=-                        --:::::::::--                          -::::::::--          ");
            $display("                                                    =---=                                                   ");
            $display("                                                                                                            ");
            $display("                                                                                                            ");
            $display("*********************************************************************************************************************************");
            $finish;
        end else begin
            $display("VERIFICATION FAILED: %0d errors found.", failures);
            $stop;
        end

        // 7. Close file
        $fclose(stimulus_file);
        $fclose(golden_file);
    end

    // Export the fsdb file
    initial begin
        $dumpfile("rps.fsdb");
        $dumpvars(0, rps_tb);
    end

endmodule