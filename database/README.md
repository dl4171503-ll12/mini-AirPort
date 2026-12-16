# 备份和恢复

网页使用当前站点的 IndexedDB 数据库 `mini-airport-saves`。每个机场保留最近 16 个版本，写入期间用 localStorage 暂存。启动时会比较数据库和游戏文件，选择最新的有效进度。桌面版在本地保留上一版文件。进入存档页点历史按钮，选择一版即可另存恢复。

浏览器无痕会话结束或站点数据被清除后，本机网页备份也可能消失。请提前在设置中导出 JSON。下载的离线版与在线版可能使用不同的存储空间。

## 将进度归档到 SQLite

在仓库根目录用 Python 3 运行以下命令。第一行导入网页导出的文件，第二行导入桌面存档目录。两种来源可单独使用。第三行校验并解出所有版本。

```sh
python database/vault.py ../airport.sqlite3 --json ../MiniAirport-2026-12-16.json
python database/vault.py ../airport.sqlite3 --add Desktop ../saves
python database/vault.py ../airport.sqlite3 --restore ../recovery
```

恢复文件按来源和 SHA-256 分目录存放。退出游戏后，把需要的 .save 文件复制到桌面游戏存档目录，重名时改用未占用的 airport_数字.save 文件名。Windows 默认目录为 `%APPDATA%\Godot\app_userdata\迷你机场`。请先保留原目录副本。

公开仓库只提供空库 empty.sqlite3 和建表脚本。个人数据库、导出文件和恢复目录请放在仓库之外。游戏不会自动上传存档或读取 GitHub 凭据。
