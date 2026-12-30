# 《奇异龙岛》Alpha-0.05 RC2 真机包一键导出指南

## 方式 A：GitHub Actions 零本地配置一键出三端包（推荐）
1. 在 GitHub 新建仓库，解压本压缩包后将 `odd_dragon_island/` 目录内所有文件推送到 `main` 分支。
2. 打开仓库的 **Actions** 标签页，等待 `Odd Dragon Island CI & Multi-Platform Export` 自动跑完（约 3–5 分钟）。
3. 在页面底部 **Artifacts** 直接下载三端真机包：
   - `OddDragonIsland-Windows-exe`（含 `OddDragonIsland.exe`，已内嵌 PCK）
   - `OddDragonIsland-macOS-app`（含 `OddDragonIsland_macOS.zip`）
   - `OddDragonIsland-Android-apk`（含 `OddDragonIsland.apk`，arm64-v8a）

## 方式 B：本机 Godot 4 直接运行与导出
1. 下载免费开源的 **Godot 4.3 Standard**（约 50MB）。
2. 导入 `project.godot` 后按 `F5` 直接运行主岛，或打开 `apps/desktop_pet/PetMain.tscn` 按 `F6` 体验透明置顶桌宠。
3. 点击菜单 `Project → Export`，已预置 Windows Desktop / macOS / Android 三套导出配置，一键导出即可。
