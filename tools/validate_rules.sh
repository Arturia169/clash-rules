#!/usr/bin/env bash
# 校验 rules/*.list 与 configs/ 模板。CI 与本地共用同一套判据，别在别处再抄一遍。
# 用法: bash tools/validate_rules.sh [--quiet]
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
fail=0
note() { printf '%s\n' "$*"; }
bad()  { printf 'FAIL  %s\n' "$*"; fail=1; }

note "== 1. 已知规则类型与字段数 =="
awk -F, '
  /^[[:space:]]*$/ || /^#/ { next }
  {
    t=$1
    if (t=="DOMAIN" || t=="DOMAIN-SUFFIX" || t=="DOMAIN-KEYWORD" || t=="DST-PORT" || t=="PROCESS-NAME") {
      if (NF!=2) { printf "FAIL  %s:%d 字段数 %d（%s 应为 2）: %s\n", FILENAME, FNR, NF, t, $0; bad=1 }
    } else if (t=="IP-CIDR" || t=="IP-CIDR6") {
      if (NF!=3 || $3!="no-resolve") { printf "FAIL  %s:%d IP 规则必须带 ,no-resolve: %s\n", FILENAME, FNR, $0; bad=1 }
    } else {
      printf "FAIL  %s:%d 未知规则类型 %s: %s\n", FILENAME, FNR, t, $0; bad=1
    }
  }
  END { exit bad }
' rules/*.list || fail=1

note "== 2. 域名不得带通配符 / 协议 / 路径 =="
if awk -F, '/^(DOMAIN|DOMAIN-SUFFIX|DOMAIN-KEYWORD),/ && ($2 ~ /[*\/: ]/) { printf "FAIL  %s:%d %s\n", FILENAME, FNR, $0; bad=1 } END { exit bad }' rules/*.list; then
  :
else fail=1; fi

note "== 3. 单文件内重复 =="
dups=$(for f in rules/*.list; do grep -E '^(DOMAIN|IP-CIDR|DST-PORT)' "$f" | sort | uniq -d | sed "s|^|$f: |"; done)
[ -n "$dups" ] && { printf 'FAIL  文件内重复:\n%s\n' "$dups"; fail=1; }

note "== 4. 跨文件重复（仅提示，不阻断：部分重叠是设计内的）=="
grep -rhE '^(DOMAIN[^,]*,|IP-CIDR)' rules/*.list | sort | uniq -d | sed 's/^/NOTE  多处出现: /' | head -20

note "== 5. 头部规范（首行必须是自述行）=="
for f in rules/*.list; do
  base=$(basename "$f")
  first=$(head -1 "$f")
  case "$first" in
    "# $base — "*) : ;;
    *) bad "$base 首行应为 '# $base — <一句话用途>'，实际: $first" ;;
  esac
  grep -q '^# 策略组: ' "$f" || bad "$base 缺少 '# 策略组: <组名>'"
  grep -q '^# 引用: RULE-SET,' "$f" || bad "$base 缺少 '# 引用: RULE-SET,...'"
done

note "== 6. 空白与行尾 =="
grep -rn ' $' rules/*.list && bad "存在行尾空格（见上）"
grep -rn $'\t' rules/*.list && bad "存在 Tab（见上）"

note "== 7. configs/ 模板可被 YAML 解析 =="
if command -v python3 >/dev/null 2>&1; then
  python3 -c "
import glob, sys, yaml
for p in glob.glob('configs/*.yaml'):
    try:
        yaml.safe_load(open(p, encoding='utf-8'))
    except Exception as e:
        print(f'FAIL  {p} YAML 解析失败: {e}'); sys.exit(1)
    print(f'ok    {p}')
" || fail=1
fi

if [ "$fail" -eq 0 ]; then note "== 全部通过 =="; else note "== 有问题，见上面的 FAIL =="; fi
exit "$fail"
