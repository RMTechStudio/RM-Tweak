# RM Tweak（骨架版 v0.1.0）

自己的 iOS tweak dylib。骨架版先驗證整條鏈：編譯 → 注入 → 簽名 → 打開不閃退 → 設定頁 → 開關保存。

## 骨架版包含

- 純 Objective-C + UIKit，不依賴 Substrate / Logos，任何宿主 App 都能載入
- 浮動「RM」按鈕：可拖曳、放開自動靠邊、位置會記住
- 設定頁：總開關、3 個功能預留開關、浮動按鈕半透明、版本／宿主 App／iOS 資訊、重置設定
- 設定存在宿主 App 的 NSUserDefaults（key 前綴 `com.rmstudio.tweak.`）
- arm64、iOS 15+，install name 為 `@executable_path/RMTweak.dylib`
  （配合 RM 簽名的注入方式：dylib 複製進 `.app` 根目錄）

尚未包含任何宿主 App 專屬功能（hook），功能開關目前只是預留。

## 編譯

GitHub Actions（macos-15）自動編譯，artifact 名稱 `RMTweak-dylib`。
本機有 Xcode 時也可直接跑：

```bash
bash build.sh
# 產出 build/RMTweak.dylib
```

## 測試步驟

1. 下載 artifact 裡的 `RMTweak.dylib`，存到 iPhone「檔案」
2. 用 RM 簽名選目標 IPA → 進階選項 → 加入注入 dylib → 選 `RMTweak.dylib` → 簽名安裝
3. 打開 App，確認：
   - 右側出現黑色圓形「RM」按鈕
   - 按鈕可拖曳，放開會靠邊；殺掉 App 重開，位置還在
   - 點按鈕跳出「RM Tweak」設定頁
   - 開關切換後殺掉 App 重開，狀態有保存
   - 「浮動按鈕半透明」開啟後按鈕立刻變淡
   - 設定頁資訊區顯示正確的宿主 App bundle ID
4. 以上都正常，代表骨架鏈通了，再往上加功能

## 結構

```
src/RMTweak.m               全部程式碼（單檔）
build.sh                    clang 編譯 + ad-hoc 簽名 + 檢查輸出
.github/workflows/build.yml GitHub Actions 編譯
```
