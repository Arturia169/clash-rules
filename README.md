# Clash / Mihomo 个人远程分流规则集 (clash-rules)

[![validate-rules](https://github.com/Arturia169/clash-rules/actions/workflows/validate.yml/badge.svg)](https://github.com/Arturia169/clash-rules/actions/workflows/validate.yml)

个人 Clash / Mihomo / Loon 客户端的手动分流规则，通过 GitHub 远程引用。仓库只放**数据**：域名清单、一份脱敏主配置模板，和一个校验脚本。

## 规则文件清单

每个文件对应**一个策略组**，在客户端的 `rules:` 里用 `RULE-SET,<文件名>,<策略组>` 绑定。

| 文件 | 用途 | 策略组 | 消费者 |
| :--- | :--- | :--- | :--- |
| [`custom_proxy.list`](rules/custom_proxy.list) | 自用开发 / 搜索 / MCP 工具链（Tavily、Firecrawl、Context7、Cline 等） | `🚀 默认代理` | mihomo · Loon |
| [`custom_ai.list`](rules/custom_ai.list) | 自用 AI 平台与镜像补充 | `🤖 AI` | mihomo · Loon |
| [`custom_crypto_extra.list`](rules/custom_crypto_extra.list) | 加密货币补充：geosite **未收录**的钱包 / RPC / 浏览器 / DeFi / 公链 / 资讯 | `💰 加密交易所` | mihomo |
| [`custom_crypto.list`](rules/custom_crypto.list) | 主流交易所补充（币安 / OKX / Bybit / Gate / MEXC） | `💰 加密交易所` | Loon |
| [`custom_web3.list`](rules/custom_web3.list) | Web3 全家桶（钱包、RPC、浏览器、DeFi、跨链、行情、资讯） | `🌐 Web3链上` | Loon |
| [`custom_speedtest.list`](rules/custom_speedtest.list) | 节点测速平台 + 运营商自建测速主机关键词 | `🚀 节点测速` | mihomo · Loon |
| [`custom_telegram.list`](rules/custom_telegram.list) | Telegram 第三方客户端补充（Nicegram） | `📲 Telegram` | mihomo · Loon |
| [`custom_google.list`](rules/custom_google.list) | Google Play 与国区特殊加速域名 | `🍀 Google` | mihomo · Loon |
| [`custom_dmm.list`](rules/custom_dmm.list) | DMM 全系与艦これ（含各镇守府 `w0X*.kancolle-server.com`） | `🇯🇵 日本节点` | mihomo · Loon |

CDN 直链（引用时用这个，不要用 github.com/blob 地址）：

```
https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/<文件名>.list
```

## 加密货币 / Web3 三个文件的关系

这里不是重复，是三个不同消费者的三种切法。改之前先读这张表：

| 消费者 | 用什么 | 为什么 |
| :--- | :--- | :--- |
| mihomo（家庭网关 / 出差路由器） | `custom_crypto_extra.list` + 主配置里的 `crypto_exchange`（MetaCubeX geosite `category-cryptocurrency`，`.mrs`） | 交易所域名交给公共地理库（233 条，持续跟新），只手工补它**没有**的 37 条：钱包、RPC、区块浏览器、DeFi、公链官网、资讯 |
| Loon | `custom_crypto.list` + `custom_web3.list` | Loon 侧仍是「💰 加密交易所」+「🌐 Web3链上」两个组，沿用原有清单 |

- `custom_crypto_extra.list` 是 **2026-11-29 从旧的两份清单里筛出来的差集**：65 条候选中有 28 条已被 geosite 覆盖，已剔除。
- `custom_crypto.list` 与 `custom_web3.list` 的路径**不能改也不能删** —— Loon 配置直接引用这两个 URL，改名即 404、规则集拉空。
- 因此 `custom_web3.list` 与 `custom_crypto_extra.list` 存在刻意的域名重叠（前者是 Loon 的全集，后者是 mihomo 的差集）。`tools/validate_rules.sh` 对跨文件重复只提示、不阻断。

## 文件头部规范

每个 `.list` 开头固定五行（`custom_*` 全部遵守，CI 会检查）：

```
# <文件名> — <一句话用途>
# 策略组: <策略组名>
# 引用: RULE-SET,<文件名去后缀>,<策略组名>
# 消费者: mihomo · Loon        ← 或只写实际引用它的客户端
# 说明: <边界、不覆盖什么、为什么这么切>
```

后接空行，再是规则。规则按「`DOMAIN-SUFFIX` → `DOMAIN` → `DOMAIN-KEYWORD` → `IP-CIDR`」顺序、组内字母序；大文件（crypto_extra、web3）用 `# ── 分类 ──` 分块，块内同样字母序。

## 语法规范

采用 `classical`（传统混合）格式，只支持这几种：

| 类型 | 写法 | 说明 |
| :--- | :--- | :--- |
| `DOMAIN-SUFFIX` | `DOMAIN-SUFFIX,binance.com` | 匹配该域名及其子域名（首选） |
| `DOMAIN` | `DOMAIN,speed.cloudflare.com` | 精确匹配单主机 |
| `DOMAIN-KEYWORD` | `DOMAIN-KEYWORD,ookla` | 关键字，慎用（易误伤） |
| `IP-CIDR` / `IP-CIDR6` | `IP-CIDR,1.2.3.0/24,no-resolve` | **必须带 `,no-resolve`**，否则每条请求都要走 DNS |
| `DST-PORT` | `DST-PORT,443` | 目标端口，不要用来当兜底 |

- **规则行只有两段**，行尾**不要**写策略组名：`DOMAIN-SUFFIX,binance.com` ✅ ／ `DOMAIN-SUFFIX,binance.com,💰 加密交易所` ❌
- 域名只写裸域名：不带协议、不带路径、不带 `*.` 通配符。
- 注释可以随便写，`#` 开头的行客户端会忽略。

## 客户端配置示例

```yaml
rule-anchor:
  class: &class {type: http, interval: 86400, behavior: classical, format: text}

rule-providers:
  custom_proxy:        { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_proxy.list",        path: ./rules/custom_proxy.list }
  custom_ai:           { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_ai.list",           path: ./rules/custom_ai.list }
  custom_crypto_extra: { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_crypto_extra.list", path: ./rules/custom_crypto_extra.list }
  custom_speedtest:    { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_speedtest.list",    path: ./rules/custom_speedtest.list }
  custom_telegram:     { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_telegram.list",     path: ./rules/custom_telegram.list }
  custom_google:       { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_google.list",       path: ./rules/custom_google.list }
  custom_dmm:          { <<: *class, url: "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/custom_dmm.list",          path: ./rules/custom_dmm.list }

rules:
  - RULE-SET,custom_proxy,🚀 默认代理
  - RULE-SET,custom_ai,🤖 AI
  - RULE-SET,custom_crypto_extra,💰 加密交易所
  - RULE-SET,custom_dmm,🇯🇵 日本节点
  - RULE-SET,custom_telegram,📲 Telegram
  - RULE-SET,custom_google,🍀 Google
  - RULE-SET,custom_speedtest,🚀 节点测速
```

## 校验

```bash
bash tools/validate_rules.sh      # 本地，与 CI 完全同一套判据
```

查 7 项：规则类型与字段数、域名是否带通配符/协议/路径、文件内重复、跨文件重复（提示）、头部规范、行尾空格/Tab、`configs/` 模板能否被 YAML 解析。CI（`.github/workflows/validate.yml`）在每次 push 到 `main` 时跑同一脚本。

## 改完怎么生效

```bash
bash tools/validate_rules.sh                       # 1. 本地校验
git add -A && git commit -m "feat: ..." && git push origin main
curl -s "https://purge.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/<file>.list"  # 2. 清边缘缓存
curl -s -A clash.meta "https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/<file>.list" | head -3  # 3. 确认新内容已下发
```

客户端侧再让规则集重新拉取（客户端 UI 手动更新，或等 `interval` 到期）。家庭网关是 mihomo，可以直接热重载单个规则集：

```bash
curl -X PUT http://192.168.100.50:9090/providers/rules/<provider 名>   # 204 = 已刷新
```

## 3.0 主配置模板

[`configs/configV 3.0.yaml`](configs/configV%203.0.yaml) 是经过规则审计的公开脱敏版，保留 DNS、TUN、策略组、规则顺序及远程规则集引用。

- 真实订阅 URL、节点服务器地址、UUID、密码和 Reality 参数已替换为占位值；个人资产直连规则已移除。
- 使用前复制为 `configs/configV 3.0.local.yaml`，填入自己的订阅与自建节点参数。`*.local.yaml` 已被忽略，**绝不要** `git add -f`。
- 模板通过 Mihomo v1.19.32 语法校验；`tools/validate_rules.sh` 每次 CI 都会重新检查它能否被 YAML 解析。

## 维护说明（踩过的坑）

- **测速**：`DOMAIN-KEYWORD,speedtest` / `,ookla` 覆盖运营商自建主机（如 `losangeles.ca.speedtest.frontier.com:8080`），匹配域名不限端口。`fast.com` 交给 Netflix 公共规则、`www.gstatic.com` 交给 Google 规则，不要再加回来。`measurementlab.net` 是 M-Lab 站点，`measurement-lab.org` 是实际测速服务器。
- **Telegram**：只补 Nicegram（`nicegram.app`）。官方域名与 IPv4/IPv6 网段由主配置的公共 `telegram_domain` / `telegram_ip` 维护。
- **Web3**：官网与 API/RPC 常是不同后缀（`quicknode.com` / `quiknode.pro`、`1inch.io` / `1inch.com`、`defillama.com` / `llama.fi`），要分别收录；已覆盖的子域名不重复加。
- **交易所**：`gate.io` 与 `gate.com` 都留（新旧官域）。
- **AI / 开发工具**：公共 AI 规则已覆盖的官方域名不重复添加；个人明确要求走默认代理的（如 `typesafe.ai`）才写进 `custom_proxy`。
- **优先级**：`rules:` 里越靠前越先匹配。个人明确规则排在对应公共大类之前；加密货币/Web3 排在 Telegram 公共分类、`category-cryptocurrency`、Google 服务 IP 规则之前。

补充域名依据：[Phantom 文档](https://docs.phantom.com/introduction)、[WalletConnect SDK](https://walletconnect.network/sdk)、[公共加密货币域名清单](https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-cryptocurrency.list)、[链元数据仓库](https://github.com/ethereum-lists/chains)、[TON Center 文档](https://docs.ton.org/ecosystem/api/toncenter/v3/overview)、[DefiLlama API](https://github.com/DefiLlama/api-docs/blob/main/llms-free.txt)。
