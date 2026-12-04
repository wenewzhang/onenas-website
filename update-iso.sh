#!/usr/bin/env bash
set -euo pipefail

# 用法: ./update-iso.sh OneNAS-SCALE-zuti261201.iso
# 将 index.html 和 index-en.html 里所有 OneNAS-SCALE-*.iso 替换为传入的文件名

if [ "$#" -ne 1 ]; then
    echo "用法: $0 <ISO文件名>" >&2
    echo "例如: $0 OneNAS-SCALE-zuti261201.iso" >&2
    exit 1
fi

ISO_NAME="$1"

# 校验传入的是合法的 ISO 文件名
if [[ ! "$ISO_NAME" =~ ^OneNAS-SCALE-.*\.iso$ ]]; then
    echo "错误: 文件名必须是 OneNAS-SCALE-*.iso 格式" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for file in index.html index-en.html; do
    target="$SCRIPT_DIR/$file"
    if [ ! -f "$target" ]; then
        echo "警告: 未找到 $file，跳过" >&2
        continue
    fi

    # macOS 与 Linux 的 sed -i 写法不同，统一用临时文件方式处理
    tmp="$(mktemp)"
    sed -E "s/OneNAS-SCALE-[^\"'<[:space:]]*\.iso/$ISO_NAME/g" "$target" > "$tmp"
    mv "$tmp" "$target"

    echo "已更新 $file"
done
