# imgbed — 豆包图片外链图床

本地生成的图片放这里，转成公网直链给豆包对话框渲染。

## 用法

```powershell
# 单张
& "C:\Users\19437\AgentTools\imgbed\imgup.ps1" -Path "C:\path\a.png"

# 批量 + 只保留最近 20 张
& "C:\Users\19437\AgentTools\imgbed\imgup.ps1" -Path "C:\a.png","C:\b.jpg" -Keep 20

# 不裁剪历史
& "C:\Users\19437\AgentTools\imgbed\imgup.ps1" -Path "C:\a.png" -NoPrune
```

输出 JSON：

```json
{
  "ok": true,
  "images": [
    {
      "file": "20261130-182235-4d67ur.png",
      "raw": "https://raw.githubusercontent.com/MrZh2025/imgbed/main/images/20261130-182235-4d67ur.png",
      "jsdelivr": "https://cdn.jsdelivr.net/gh/MrZh2025/imgbed@main/images/20261130-182235-4d67ur.png"
    }
  ]
}
```

## 说明

- 文件统一落在 `images/`，命名 `时间戳-随机6位.扩展名`
- 默认保留最近 50 张，超出自动 `git rm` 清理（`-Keep` / `-NoPrune` 可调）
- 依赖本机已登录的 `gh`（`gh auth status` 可查）
- 仓库是**公开**的：不要放证件、合同、客户资料等隐私图片
