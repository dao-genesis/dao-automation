#!/usr/bin/env bash
# 道自动化 · 把本体侧自动合并工作流批量安装到数据本体的各个仓库
#
# 用法:
#   ./install-automerge.sh <body_owner> repo1 repo2 ...
# 例:
#   ./install-automerge.sh zhouyoukang1122 windsurf-assistant ScreenStream campus-delivery
#
# 需要一个能推 body 仓的凭证（本体自己的 gh 登录，或临时 PAT）。
set -euo pipefail
BODY_OWNER="${1:?需要 body_owner}"; shift
WF_SRC="$(cd "$(dirname "$0")/.." && pwd)/.github/workflows/dao-automerge.yml"
CFG_SRC="$(cd "$(dirname "$0")/.." && pwd)/.dao/automation.yml"
TMP="$(mktemp -d)"

for REPO in "$@"; do
  echo "==> 安装 dao-automerge 到 $BODY_OWNER/$REPO"
  rm -rf "$TMP/$REPO"
  gh repo clone "$BODY_OWNER/$REPO" "$TMP/$REPO" -- -q
  mkdir -p "$TMP/$REPO/.github/workflows" "$TMP/$REPO/.dao"
  cp "$WF_SRC" "$TMP/$REPO/.github/workflows/dao-automerge.yml"
  [ -f "$TMP/$REPO/.dao/automation.yml" ] || cp "$CFG_SRC" "$TMP/$REPO/.dao/automation.yml"
  ( cd "$TMP/$REPO"
    git add .github/workflows/dao-automerge.yml .dao/automation.yml
    git commit -m "chore: 安装道自动化限速自动合并工作流" || { echo "无改动，跳过"; exit 0; }
    git push )
done
echo "全部完成。"
