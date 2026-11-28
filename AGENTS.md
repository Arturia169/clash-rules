# AGENTS.md

个人 Clash / Mihomo / Loon 远程分流规则集，外加一份公开脱敏的主配置模板。客户端通过 `rule-providers` 远程引用 `rules/*.list`。

> **这是数据仓库。** 没有构建、没有依赖、没有服务端。CI 只做一件事：跑 `tools/validate_rules.sh` 确认规则文件没写错。
> 改动只有两个意义：让客户端的 `RULE-SET` 命中正确的域名；让 `configs/` 的模板仍能被 mihomo 直接加载。

## 仓库结构

```
rules/custom_*.list         # 规则数据，一个文件 = 一个策略组（9 个）
configs/configV 3.0.yaml    # 主配置公开脱敏模板
tools/validate_rules.sh     # 唯一校验入口（CI 与本地共用）
.github/workflows/validate.yml
README.md                   # 清单表 + 头部规范 + 客户端示例 + 维护坑（改规则时要同步）
.gitignore                  # 忽略 configs/*.local.yaml
```

现有 9 个规则文件：

| 文件 | 管什么 | 策略组 | 消费者 |
| :--- | :--- | :--- | :--- |
| `custom_proxy.list` | 自用开发、搜索、MCP 工具链（Tavily / Firecrawl / Context7 / Cline） | 🚀 默认代理 | mihomo · Loon |
| `custom_ai.list` | 自用 AI 镜像与 API 补充 | 🤖 AI | mihomo · Loon |
| `custom_crypto_extra.list` | 加密货币**差集**：geosite 未收录的钱包 / RPC / 浏览器 / DeFi / 公链 / 资讯（37 条） | 💰 加密交易所 | mihomo |
| `custom_crypto.list` | 主流交易所补充（币安 / OKX / Bybit / Gate / MEXC） | 💰 加密交易所 | Loon |
| `custom_web3.list` | Web3 全集（钱包、RPC、浏览器、DeFi、跨链、行情、资讯） | 🌐 Web3链上 | Loon |
| `custom_speedtest.list` | 节点测速平台 + 运营商自建测速主机关键词 | 🚀 节点测速 | mihomo · Loon |
| `custom_telegram.list` | **仅**第三方客户端补充（Nicegram） | 📲 Telegram | mihomo · Loon |
| `custom_google.list` | Google Play 与国区特殊加速域名 | 🍀 Google | mihomo · Loon |
| `custom_dmm.list` | DMM 全系与艦これ（含各镇守府域名） | 🇯🇵 日本节点 | mihomo · Loon |

### 加密货币三个文件为什么并存

mihomo 侧已合并成**一个**策略组（💰 加密交易所）：交易所域名用公共 geosite `category-cryptocurrency`（233 条，持续跟新），只手工补它没有的 37 条 → `custom_crypto_extra.list`。
Loon 侧仍是「💰 加密交易所 + 🌐 Web3链上」两个组 → `custom_crypto.list` + `custom_web3.list`。

**这两个旧路径不能改名、不能删**：Loon 配置直接引用 URL，改名即 404、规则集拉空。因此 `custom_web3.list` 与 `custom_crypto_extra.list` 的域名重叠是**设计内的**，`validate_rules.sh` 对跨文件重复只提示不阻断。

## ⛔ 安全红线：`configs/` 是公开仓库

`configs/configV 3.0.yaml` 全世界都能看到。

1. **绝不**把真实订阅 URL、节点服务器地址、UUID、密码、Reality `public-key` / `short-id`、个人资产直连规则写进去。
2. 占位值保持原样：IP 用 `192.0.2.x`（RFC 5737）、UUID 用 `00000000-0000-4000-8000-000000000001`、`public-key` 全 `A`。
3. 真实配置放 `configs/*.local.yaml`，已被忽略。**永远不要** `git add -f`。
4. 改完模板自查：第一条列凭据行（只允许全 0 uuid / 全 `A` public-key / 全 0 short-id / 含 `REPLACE` 的 password）；第二条**必须零输出**：

```bash
grep -nE '^\s*(uuid|password|public-key|short-id):' "configs/configV 3.0.yaml"

grep -nE '^\s*(url|server):' "configs/configV 3.0.yaml" \
  | grep -vE '192\.0\.2\.|example\.com|gstatic\.com|generate_204'
```

> 别用 `grep -i reality` 查脱敏 —— 策略组名字里就带 `Reality` / `HY2`，会刷几十行噪音把真凭据行淹掉。

## 硬性规则（动手前必读）

1. **每行只有规则本身，行尾绝不写策略组。**
   错：`DOMAIN-SUFFIX,binance.com,💰 加密交易所` ／ 对：`DOMAIN-SUFFIX,binance.com`
   组是在主配置的 `RULE-SET` 处绑定的，写进 `.list` 会解析失败。

2. **头部固定五行，`validate_rules.sh` 会检查：**
   ```
   # <文件名> — <一句话用途>
   # 策略组: <组名>
   # 引用: RULE-SET,<文件名去后缀>,<组名>
   # 消费者: <mihomo / Loon / 两者>
   # 说明: <边界、不覆盖什么、为什么这么切>
   ```
   组名必须与 README 表格一致。新建文件时第一行写成 `# custom_xxx.list — ...`（脚本按此断言）。

3. **只用这几种类型**（`behavior: classical`）：
   `DOMAIN` / `DOMAIN-SUFFIX` / `DOMAIN-KEYWORD` / `IP-CIDR` / `IP-CIDR6` / `DST-PORT` / `PROCESS-NAME`。
   引入其他类型前先确认目标 mihomo 版本支持，并同步 README 语法表。

4. **域名只写裸域名**：不带协议、不带路径、不带 `*.`。
   错：`DOMAIN-SUFFIX,https://binance.com/api` ／ `DOMAIN-SUFFIX,*.binance.com`

5. **`IP-CIDR` / `IP-CIDR6` 一律带 `,no-resolve`**，否则每条请求都要先走 DNS。

6. **排版：组内字母序，新增按序插入，不整文件重排。**
   大文件用 `# ── 分类 ──` 分块，块内字母序。这样 review 时 diff 只落在真实改动上；规范化重排要单独开一个 commit，别和内容改动混在一起。

7. **一个域名只出现在一个文件里** —— 唯一例外是上面说的 `custom_web3` ↔ `custom_crypto_extra` 设计性重叠。新增前先 `grep -r` 全仓确认。

8. **不写注释掉的历史规则。** 删就删干净，留痕用 git history。

9. **不提交 `configs/*.local.yaml`**，哪怕只是临时调试。凭据进了 git history，删文件也抹不掉。

## 现行分工（别把已经交给公共规则的域名加回来）

- **Telegram**：只补第三方客户端（`nicegram.app`）。官方域名与 IPv4/IPv6 网段由主配置的公共 `telegram_domain` / `telegram_ip` 维护。
- **测速**：`DOMAIN-KEYWORD,speedtest` / `,ookla` 覆盖运营商自建主机（匹配域名，不限端口）。`fast.com` 交给 Netflix 公共规则，`www.gstatic.com` 交给 Google 规则。
- **AI / 开发工具**：公共 AI 规则已覆盖的官方域名不重复添加；个人明确要求走默认代理的（如 `typesafe.ai`）才进 `custom_proxy`。
- **交易所**：`gate.io` 与 `gate.com` 都留。
- **Web3**：官网与 API/RPC 常是不同后缀（`quicknode.com` / `quiknode.pro`、`1inch.io` / `1inch.com`、`defillama.com` / `llama.fi`），分别收录。
- **加密货币差集**：`custom_crypto_extra.list` 只收 geosite **没有**的。加新域名前先查
  `https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-cryptocurrency.list`，
  已在里面的不要重复加。

**优先级**：`rules:` 越靠前越先匹配。个人明确规则排在对应公共大类之前；加密货币 / Web3 排在 Telegram 公共分类、`category-cryptocurrency`、Google 服务 IP 规则**之前**。

## 新增一个规则文件

1. 新建 `rules/custom_<name>.list`，带五行头部
2. README「规则文件清单」表格加一行
3. README 的 `rule-providers` 示例与 `rules:` 示例各加一条
4. 若要在 `configs/` 模板里生效，模板的 `rule-providers` 与 `rules:` 同步加，位置按优先级规矩定
5. `bash tools/validate_rules.sh` 通过

## 提交前自检

```bash
bash tools/validate_rules.sh
```

它查 7 项：规则类型与字段数、域名通配符/协议/路径、文件内重复、跨文件重复（提示）、头部规范、行尾空格/Tab、`configs/` 能否 YAML 解析。**全绿才提交**，CI 跑的是同一个脚本。

> 别用 `grep -v '^前缀'` 自己另写一套：它只看行首，`DOMAIN-SUFFIX,evil.com,💰 加密交易所` 这种最典型的错误会直接漏过去。字段数必须用 awk 数。

## 发布与生效

- 引用走 jsdelivr：`https://testingcf.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/<file>.list`
- **推到 `main` 即生效，没有预览和灰度。** 不确定的规则先在本地客户端测。
- jsdelivr 有边缘缓存（`s-maxage=43200`，最长 12 小时）。要立刻生效就清：
  `https://purge.jsdelivr.net/gh/Arturia169/clash-rules@main/rules/<file>.list`
- 备用直链（绕过 jsdelivr）：`https://raw.githubusercontent.com/Arturia169/clash-rules/main/rules/<file>.list`
- 手动测订阅时 **UA 要用 `clash.meta`**：部分面板（如宝可梦）按 UA 分发格式，裸 `clash` 会 403、`mihomo` 会拿到 base64 而不是 YAML。
- 家庭网关（mihomo）刷新单个规则集：`curl -X PUT http://192.168.100.50:9090/providers/rules/<provider 名>` → 204。
- 出差路由器（OpenClash）配置由 N100 的 `sync-openclash.sh` 单向覆盖，改规则集不需要动它；改**配置**必须改 TR3000 那一份，否则下次同步被覆盖。

## 提交信息

Conventional Commits：

```
feat: 新增 <域名> 到 custom_<组>
fix: 修正 custom_<组> 中错误的匹配类型
chore: 规范化头部与排版（无内容变更）
docs: 更新 README / AGENTS 说明
```
