# Verilog Rock Paper Scissors

以 Verilog 實作的石頭、布、剪刀單回合遊戲引擎，提供一般、專家與地獄三種模式，以及依前一回合結果切換的平手策略。專案包含 RTL、兩組自動比對 testbench、測試向量與 G05 課程成果簡報《你猜啊！》。

## 功能與架構

`single_round` 為頂層模組，使用純組合邏輯產生電腦出拳與玩家視角的勝負結果。前一回合狀態和隨機值都由外部輸入提供，整合時需由控制器保存狀態並產生隨機數。

| 模組 | 用途 |
| --- | --- |
| `bias_rps_7` | 將 7-bit 隨機輸入映射為偏向式出拳 |
| `tie_strategy` | 選擇保持、順向或逆向變換 |
| `transform_move` | 對上一回合電腦出拳套用變換 |
| `single_round` | 整合模式、平手策略與勝負判斷 |

## 遊戲模式

| `mode_sel` | 模式 | 非平手回合的電腦策略 |
| --- | --- | --- |
| `00` | 一般 | 依 `rand7` 產生偏向式出拳 |
| `01` | 專家 | 將一般模式的出拳轉換為能克制該拳的出拳 |
| `10` | 地獄 | 根據目前玩家輸入，產生能克制玩家的出拳 |

`rand7` 若均勻分布於 0–127，一般模式的石頭、布、剪刀機率分別為 46/128、42/128、40/128。模組本身只做映射，機率成立的條件是外部輸入分布均勻。

上一回合為平手時，策略優先依 `prev_mode_sel` 決定。一般模式對上一拳套用變換，專家模式再克制變換後的拳，其他模式值則採用地獄策略。`rand2` 為 0 或 1 時保持原拳，為 2 時依石頭→布→剪刀→石頭變換，為 3 時反向變換。

## 頂層介面

| 訊號 | 方向與位寬 | 說明 |
| --- | --- | --- |
| `mode_sel` | input `[1:0]` | 本回合模式 |
| `player_move_in` | input `[1:0]` | 玩家出拳 |
| `prev_com_move_in` | input `[1:0]` | 上一回合電腦出拳 |
| `prev_result` | input `[1:0]` | 玩家視角的上一回合結果，`11` 表示第一回合 |
| `prev_mode_sel` | input `[1:0]` | 上一回合模式，供平手分支選擇策略 |
| `rand7` | input `[6:0]` | 一般出拳的隨機輸入 |
| `rand2` | input `[1:0]` | 平手變換的隨機輸入 |
| `com_move` | output `[1:0]` | 電腦出拳 |
| `round_result` | output `[1:0]` | 玩家視角的本回合結果 |

出拳編碼為 `00` 石頭、`01` 布、`10` 剪刀。玩家與前一回合電腦出拳輸入為 `11` 時，頂層會轉為剪刀。結果編碼為 `00` 玩家勝、`01` 玩家負、`10` 平手。

非平手分支的 `mode_sel=11` 會使用一般策略，平手分支的 `prev_mode_sel=11` 則使用地獄策略，整合時應使用已定義的模式值。

## 檔案

| 檔案 | 內容 |
| --- | --- |
| `rps.v` | 四個組合邏輯模組 |
| `rps_rand_tb.v` | 隨機資料自動比對 testbench |
| `rps_exhu_tb.v` | 輸入組合資料自動比對 testbench，沿用原檔名 |
| `stimulus.txt`、`golden_pattern.txt` | 10,000 筆輸入及對應預期輸出 |
| `stimulus_exhaustive.txt`、`golden_exhaustive.txt` | 576,000 筆輸入及對應預期輸出 |
| `GE_G05.pptx` | 遊戲設計、硬體架構、驗證流程與參考資料 |

## 模擬方式

需要支援 SystemVerilog testbench 語法的 HDL 模擬器。測試檔雖使用 `.v` 副檔名，內容包含 `break` 與 `++`，編譯時應啟用 SystemVerilog 模式。

兩個測試檔的頂層名稱都為 `rps_tb`，請分別編譯與執行。以 Questa／ModelSim 風格指令為例，在專案根目錄執行以下流程，實際工具版本與指令相容性待環境驗證。

```text
vlib work_random
vlog -sv -work work_random rps.v rps_rand_tb.v
vsim -c work_random.rps_tb -do "run -all; quit -f"

vlib work_exhaustive
vlog -sv -work work_exhaustive rps.v rps_exhu_tb.v
vsim -c work_exhaustive.rps_tb -do "run -all; quit -f"
```

模擬執行目錄需能讀取上述 TXT 檔。兩個 testbench 都會將波形寫至 `rps.fsdb`，連續執行時後一次可能覆寫前一次輸出。波形使用 `$dumpfile`／`$dumpvars` 產生，閱讀時需確認模擬器輸出的實際格式。

檢查摘要中的 `Total Tests Run` 與 `Total Failures`。隨機組應讀取 10,000 筆，組合資料組應讀取 576,000 筆，並確認失敗數為 0。讀檔失敗或資料提早結束時，既有 testbench 可能直接結束或只比對部分資料，因此也應核對實際測試筆數。

## 驗證範圍與目前狀態

本次已確認測試輸入與 golden 檔案的筆數相符，HDL 模擬尚未執行。

簡報說明第二組資料涵蓋 576 種模式、出拳與歷史狀態組合，每組搭配 1,000 筆隨機資料。此組檔名沿用 `exhaustive`，隨機輸入仍採抽樣。簡報與 testbench 提及的 C pattern generator 與 golden model 原始碼目前未包含於專案。

## 開發成員與參考資料

依 G05 簡報列名，開發成員為曾育睿、徐文献、邱鵬逸、曾沛橋。

- Wang, Zhijian, Bin Xu, and Hai-Jun Zhou. 2014. “Social Cycling and Conditional Responses in the Rock-Paper-Scissors Game.” Scientific Reports 4, 5830。來源列於專案簡報。[論文連結](https://www.nature.com/articles/srep05830)
- 簡報列出的 testbench ASCII Art 工具。[生成器](https://zh-tw.rakko.tools/tools/68/)
