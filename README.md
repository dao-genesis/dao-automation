# 道自动化体系 · dao-automation

> **一句话**：让高频自动化 PR/CI-CD 全部发生在**可弃的执行手套账号**上，
> 数据本体账号 `zhouyoukang1122`（或 Org）只低频接收合并成果——
> 账号被封只是「换手套」，数据永不丢；任何 Devin/AI 即插即用，且不再需要 PAT。

详细原理见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 组成

| 文件 | 位置 | 作用 |
|------|------|------|
| `.dao/automation.yml` | 中央配置 | 声明数据本体、可信手套 allowlist、合并策略、限速 |
| `.github/workflows/dao-automerge.yml` | 装到**本体**每个仓 | 用仓库自带 `GITHUB_TOKEN`（免 PAT）限速合并可信手套的带标 PR |
| `scripts/dao-glove-bootstrap.sh` | **手套**侧运行 | 探测自身身份→fork→推分支→开带 `dao-auto` 标签的 PR |
| `scripts/install-automerge.sh` | 一次性 | 把自动合并工作流批量装到本体各仓 |

## 快速开始

**1. 本体侧（一次性，装自动合并闸门）**
```bash
./scripts/install-automerge.sh zhouyoukang1122 windsurf-assistant ScreenStream campus-delivery
```

**2. 编辑 `.dao/automation.yml`**，把每一只手套账号（每个 Devin 实例的 GitHub 登录名）加进 `gloves` allowlist。

**3. 手套侧（每个 Devin 实例，做完改动后）**
```bash
./scripts/dao-glove-bootstrap.sh zhouyoukang1122 windsurf-assistant devin/my-feature "本次改动标题"
```
之后本体侧工作流会在该 PR 的 CI 全绿、且未超限速时自动合并、删源分支。

## 为什么免 PAT
- 手套侧：用当前 Devin 实例**已持有**的 GitHub 身份（`gh`/`GH_TOKEN`/App 令牌 `ghs_`，短时自轮换）。
- 本体侧：合并由 GitHub Actions 用**仓库内置 `GITHUB_TOKEN`** 完成，天然存在、自动轮换、作用域仅限该仓。

## 合规与边界（诚实说明）
- 本体系**不保证手套账号不被封**——手套本就是消耗品，被封即弃，这正是设计目的。
- 它保证的是：**数据本体与数据永不受影响**，且换手套零成本。
- 仍应遵守 GitHub ToS 与限速（见 `automation.yml` 的 `rate_limit`）；靠无限囤号硬刚风控不可持续，本体系用「降低本体活动足迹 + 隔离风险落点」的正道替代之。
