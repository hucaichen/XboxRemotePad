# XboxRemotePad (單一按鍵獨立自訂版 + 免 Mac 雲端編譯 IPA)

專為 iPadOS 設計的 Xbox Remote Play 客戶端，針對虛擬手把做到**每一顆按鍵完全獨立客製化**：
- **19 個控制項全部獨立調整**：`LS`、`RS`、`L3`、`R3`、`LT`、`LB`、`RT`、`RB`、`十字鍵 ▲▼◀▶`、`A/B/X/Y`、`View/Xbox/Menu` 皆可單獨拖曳位置、單獨縮放大小（60%–160%）、單獨設定透明度（20%–100%），並自動儲存於本機。
- **原生多點觸控**：可左手推搖桿同時右手滑動視角與連按按鍵。
- **免 Mac 雲端打包 IPA**：內建 `.github/workflows/build-ipa.yml`，上傳到 GitHub 後即可在雲端產出 `XboxRemotePad-unsigned.ipa`，直接用 iPad 上的 SideStore 安裝！

## 免 Mac 取得 IPA 並安裝到 iPad 步驟

1. 在 GitHub 建立一個新倉庫（建議設為 Public，免費無限分鐘數）。
2. 把本資料夾內的所有檔案（包含 `.github` 隱藏資料夾）上傳到該倉庫的 `main` 分支。
3. 點擊 GitHub 倉庫上方的 **Actions** 分頁，等待「Build Unsigned IPA」工作流程跑完（約 1–2 分鐘）。
4. 點進該次執行紀錄，在最下方 **Artifacts** 下載 `XboxRemotePad-unsigned-ipa`，解壓出 `XboxRemotePad-unsigned.ipa`。
5. 在 iPad 開啟 **LocalDevVPN（連線）** → 打開 **SideStore** → 點左上角 `+` 匯入該 `.ipa` 即可安裝完成！
