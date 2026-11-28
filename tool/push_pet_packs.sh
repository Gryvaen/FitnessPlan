#!/usr/bin/env bash
# 本地调试：把 build/pet_packs/ 里的动画包直接推进手机上 App 的下载缓存，
# 不用先上传到 Gitee / GitHub。只对 debug 版有效（需要 run-as）。
#
# 用法（在仓库根目录）：
#   python3 -I tool/pet_clips.py     # 先生成 build/pet_packs/
#   tool/push_pet_packs.sh           # 推送全部级
#   tool/push_pet_packs.sh 2 5       # 只推团子 Lv.2 和 Lv.5
set -euo pipefail

PKG=com.fitnessplan.fitness_plan
SRC=build/pet_packs
TAG=$(grep -oE "kPetPackTag = '[^']+'" lib/data/pet/pet_clips.dart | cut -d"'" -f2)
TMP=/data/local/tmp/pet_packs

[ -d "$SRC" ] || { echo "没有 $SRC，先运行 python3 -I tool/pet_clips.py" >&2; exit 1; }

levels=("$@")
if [ ${#levels[@]} -eq 0 ]; then
  mapfile -t levels < <(ls "$SRC" | sed -nE 's/^baby_lv0*([0-9]+)_.*/\1/p' | sort -un)
fi

adb shell "rm -rf $TMP && mkdir -p $TMP"
for lv in "${levels[@]}"; do
  nn=$(printf '%02d' "$lv")
  dir="files/pet/$TAG/baby_$lv"
  files=("$SRC"/baby_lv${nn}_*.webp)
  [ -e "${files[0]}" ] || { echo "Lv.$lv 没有动画包，跳过"; continue; }
  adb push "${files[@]}" "$TMP/" >/dev/null
  adb shell "run-as $PKG mkdir -p $dir && run-as $PKG sh -c 'cp $TMP/baby_lv${nn}_*.webp $dir/'"
  echo "团子 Lv.$lv：${#files[@]} 个片段 → $dir"
done
adb shell "rm -rf $TMP"
echo "完成。重新进入卡卡主页（或 pet lab 切到对应级）即可看到动画。"
