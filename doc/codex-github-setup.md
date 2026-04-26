# Codex 独立 GitHub 环境快速创建

## 前置条件

1. 生成 fine-grained Personal Access Token（建议只授权目标仓库）。
2. 设置环境变量：

```bash
export GITHUB_TOKEN=<your_token>
export GITHUB_OWNER=<your_github_user_or_org>
```

## 一键创建仓库与环境

```bash
./scripts/create_codex_github_repo.sh codex-workspace private
```

脚本将完成：

- 在 GitHub 创建独立仓库（默认 private）。
- 克隆到当前目录下同名文件夹。
- 写入 Dev Container 配置（`.devcontainer/devcontainer.json`）。
- 写入基础 GitHub Actions（`.github/workflows/ci.yml`）。
- 提交初始化 commit。

## 推荐安全策略

- Token 仅使用 fine-grained，权限最小化。
- 仓库启用 branch protection，至少要求 PR 合并。
- 单独维护该仓库 secrets，不与其他项目共享。
