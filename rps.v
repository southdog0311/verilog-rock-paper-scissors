// 檔案: rps.v
// 說明: 整合後的 Verilog 程式碼，加入「地獄模式 (Hell Mode)」，mode_sel 改為 2 bits。
// 結構優化：純組合邏輯版本。新增 prev_mode_sel 作為輸入，用以實現平手時的策略繼承（狀態依賴轉為輸入依賴）。

// ==================================================================
// 模組 1: bias_rps_7 (隨機數偏向 R/P/S)
// ==================================================================
module bias_rps_7(
  input  wire [6:0] rand7,     // uniform 0..127
  output wire [1:0] com_move   // 00=R,01=P,10=S
);
  // moves encoding
  localparam R = 2'b00; // Rock
  localparam P = 2'b01; // Paper
  localparam S = 2'b10; // Scissors

  // 邊界值 (7-bit 隨機數 0..127)
  localparam R_UPPER = 7'd46;
  localparam P_UPPER = 7'd88;

  assign com_move = (rand7 < R_UPPER) ? R : 
                    (rand7 < P_UPPER) ? P : S;
endmodule


// ==================================================================
// 模組 2: tie_strategy (平手時的 transform 策略)
// ==================================================================
module tie_strategy(
  input  wire [1:0] r2,
  output wire [1:0] transform
);
  // transform encoding
  localparam T_0 = 2'b00; // T0 (No change)
  localparam T_P = 2'b01; // T+ (R->P, P->S, S->R)
  localparam T_M = 2'b10; // T- (R->S, S->P, P->R)
  
  // 邊界值 (2-bit 隨機數 0..3)
  localparam T0_UPPER = 2'd2;      // 0, 1 -> T0
  localparam T_P_MATCH = 2'd2;     // 2 -> T+

  assign transform = (r2 < T0_UPPER) ? T_0 :
                     (r2 == T_P_MATCH) ? T_P : T_M;
endmodule


// ==================================================================
// 模組 3: transform_move (應用 transform 到 move)
// ==================================================================
module transform_move(
  input  wire [1:0] prev_move,    // 00 R, 01 P, 10 S
  input  wire [1:0] tr,           // 00 T0, 01 T+, 10 T-
  output wire [1:0] new_move      // 變更：改回 wire，用 assign 實現純組合
);
  // moves encoding
  localparam R = 2'b00;
  localparam P = 2'b01;
  localparam S = 2'b10;
  localparam SANITIZED_INVALID_MOVE = S; 

  // transform encoding
  localparam T_0 = 2'b00;
  localparam T_P = 2'b01;
  localparam T_M = 2'b10;
  
  // 變更：將原本的 always @(*) 轉換為 assign
  assign new_move = (tr == T_0) ? prev_move :
                    (tr == T_P) ? ((prev_move == R) ? P : (prev_move == P) ? S : (prev_move == S) ? R : SANITIZED_INVALID_MOVE) :
                    (tr == T_M) ? ((prev_move == R) ? S : (prev_move == S) ? P : (prev_move == P) ? R : SANITIZED_INVALID_MOVE) :
                    prev_move; // default
endmodule


// ==================================================================
// 模組 4: single_round (主模組)
// ==================================================================
module single_round(
  input  wire [1:0]  mode_sel,           // 00=general, 01=expert, 10=hell
  input  wire [1:0]  player_move_in,
  input  wire [1:0]  prev_com_move_in,
  input  wire [1:0]  prev_result,        // 00=win,01=lose,10=draw,11=first (Player Perspective)
  input  wire [1:0]  prev_mode_sel,      // 變更：新增輸入：前一局選擇的模式 (由軟體/控制器提供)
  input  wire [6:0]  rand7,
  input  wire [1:0]  rand2,
  output wire [1:0]  com_move,           // 變更：改回 wire
  output wire [1:0]  round_result
);
  // moves encoding
  localparam R = 2'b00;
  localparam P = 2'b01;
  localparam S = 2'b10;
  localparam INVALID_MOVE = 2'b11;
  localparam SANITIZED_INVALID_MOVE = S;

  // prev_result encoding (Player Perspective)
  localparam PREV_WIN   = 2'b00;
  localparam PREV_LOSE  = 2'b01;
  localparam PREV_DRAW  = 2'b10;
  localparam PREV_FIRST = 2'b11;

  // round_result encoding (Player Perspective)
  localparam WIN  = 2'b00;
  localparam LOSE = 2'b01;
  localparam DRAW = 2'b10;
  
  // 模式定義
  localparam MODE_GENERAL = 2'b00;
  localparam MODE_EXPERT  = 2'b01;
  localparam MODE_HELL    = 2'b10;
  
  // sanitize
  wire [1:0] player_move = (player_move_in == INVALID_MOVE) ? SANITIZED_INVALID_MOVE : player_move_in;
  wire [1:0] prev_com_move = (prev_com_move_in == INVALID_MOVE) ? SANITIZED_INVALID_MOVE : prev_com_move_in;

  // base biased move
  wire [1:0] base_move;
  bias_rps_7 b0(.rand7(rand7), .com_move(base_move));

  // expert: 出贏 m 的拳 (R->P, P->S, S->R)
  function automatic [1:0] counter_f; 
    input [1:0] m;
    begin
      case (m)
        R: counter_f = P;
        P: counter_f = S;
        S: counter_f = R;
        default: counter_f = P; 
      endcase
    end
  endfunction

  // hell: 出贏玩家的拳 (R->P, P->S, S->R)
  function automatic [1:0] win_player_f; 
    input [1:0] p;
    begin
      case (p)
        R: win_player_f = P; // 玩家出R → 電腦出P
        P: win_player_f = S; // 玩家出P → 電腦出S
        S: win_player_f = R; // 玩家出S → 電腦出R
        default: win_player_f = S;
      endcase
    end
  endfunction

  wire [1:0] expert_move = counter_f(base_move);
  wire [1:0] hell_move   = win_player_f(player_move); 

  // tie 策略與 transform
  wire [1:0] tr;
  tie_strategy ts(.r2(rand2), .transform(tr));

  wire [1:0] tied_move;
  transform_move tm(.prev_move(prev_com_move), .tr(tr), .new_move(tied_move));

  // tie 下專家模式：先用 tie，再反制 tied_move
  wire [1:0] tied_expert_move = counter_f(tied_move);

  // prev_result interpret
  wire is_draw  = (prev_result == PREV_DRAW);
  
  // 選擇最終電腦出拳 (純組合邏輯實現優先級：平手 > 模式策略)
  // 變更：使用巢狀三元運算符實現邏輯
  assign com_move = is_draw ? 
                      (prev_mode_sel == MODE_EXPERT) ? tied_expert_move : // 平手時，如果前一局是專家，出 tied_expert
                      (prev_mode_sel == MODE_GENERAL) ? tied_move :      // 平手時，如果前一局是一般，出 tied_move
                      hell_move :                                        // 平手時，如果前一局是地獄，出 hell_move (防呆)
                      // 非平手時，根據當前 mode_sel 出拳 (適用於所有非平手局，包含第一局)
                      (mode_sel == MODE_HELL) ? hell_move :
                      (mode_sel == MODE_EXPERT) ? expert_move :
                      base_move; 
  

  // 判斷勝負 (player perspective)
  wire player_beats_com = (player_move==R && com_move==S) ||
                          (player_move==S && com_move==P) ||
                          (player_move==P && com_move==R);
  wire com_beats_player = (com_move==R && player_move==S) ||
                          (com_move==S && player_move==P) ||
                          (com_move==P && player_move==R);
                          
  assign round_result = player_beats_com ? WIN :
                        com_beats_player  ? LOSE : DRAW;
endmodule