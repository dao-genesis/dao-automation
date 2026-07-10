#!/usr/bin/env bash
# 道自动化 · 手套侧引导脚本（即插即用）
#
# 任何 Devin/AI 实例，无论自己挂的是哪个 GitHub 账号，跑这一个脚本即可：
#   1. 探测自己的 GitHub 身份（用当前实例已有的 gh 凭证，不需要 PAT）
#   2. fork 数据本体的目标仓到自己名下
#   3. 建工作分支，把本地改动推到 fork（高频/CI-CD 活动全发生在这里）
#   4. 开跨仓 PR 回本体，并打上 dao-auto 标签，交给本体侧限速自动合并
#
# 用法:
#   ./dao-glove-bootstrap.sh <body_owner> <repo> [branch] [pr_title]
# 例:
#   ./dao-glove-bootstrap.sh zhouyoukang1122 windsurf-assistant devin/feat-x "自动化改进"
set -euo pipefail

BODY_OWNER="${1:?需要 body_owner，例如 zhouyoukang1122}"
REPO="${2:?需要 repo 名}"
BRANCH="${3:-devin/auto-$(date +%s)}"
PR_TITLE="${4:-dao-auto: $BRANCH}"
LABEL="dao-auto"

command -v gh >/dev/null || { echo "缺少 gh CLI"; exit 1; }

# 1) 身份探测——用当前 Devin 实例已持有的凭证
GLOVE="$(gh api user -q .login 2>/dev/null || true)"
if [ -z "$GLOVE" ]; then
  # App 安装令牌拿不到 /user，则退回用安装账号名
  GLOVE="$(gh api /installation/repositories -q '.repositories[0].owner.login' 2>/dev/null || true)"
fi
[ -n "$GLOVE" ] || { echo "无法探测当前 GitHub 身份（凭证无效？）"; exit 1; }
echo "==> 手套身份: $GLOVE"

# 2) fork（已存在则跳过）
if ! gh repo view "$GLOVE/$REPO" >/dev/null 2>&1; then
  echo "==> fork $BODY_OWNER/$REPO -> $GLOVE/$REPO"
  gh repo fork "$BODY_OWNER/$REPO" --clone=false --remote=false
  sleep 5
fi

# 3) 推分支到 fork —— 假定当前目录就是工作树；否则先 clone fork
if [ ! -d .git ]; then
  gh repo clone "$GLOVE/$REPO" .
fi
git checkout -B "$BRANCH"
git push -f "https://github.com/$GLOVE/$REPO.git" "$BRANCH"

# 4) 开跨仓 PR 回本体，打标签
echo "==> 开 PR: $GLOVE:$BRANCH -> $BODY_OWNER/$REPO:main"
gh pr create \
  --repo "$BODY_OWNER/$REPO" \
  --head "$GLOVE:$BRANCH" \
  --base main \
  --title "$PR_TITLE" \
  --body "自动化提交，由手套 $GLOVE 生成。交本体侧 dao-automerge 限速合并。" \
  --label "$LABEL" || \
gh pr edit --repo "$BODY_OWNER/$REPO" "$GLOVE:$BRANCH" --add-label "$LABEL"

echo "==> 完成。本体侧 dao-automerge.yml 将在 CI 全绿后限速合并。"
