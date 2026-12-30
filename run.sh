#!/usr/bin/env bash
# 🍅 蕃茄鐘啟動器
#
#   ./run.sh          啟動（沒建置過會自動建置）
#   ./run.sh build    重新建置後啟動（套用最新程式碼）
#   ./run.sh stop     結束蕃茄鐘
set -e
cd "$(dirname "$0")"

APP="build/macos/Build/Products/Debug/tomato_timer.app"

stop() {
  if pgrep -f tomato_timer.app > /dev/null; then
    pkill -f tomato_timer.app
    echo "🍅 蕃茄鐘已結束"
  else
    echo "蕃茄鐘沒有在執行"
  fi
}

case "${1:-}" in
  stop)
    stop
    exit 0
    ;;
  build)
    echo "🔨 重新建置中..."
    flutter build macos --debug
    ;;
  "")
    if [ ! -d "$APP" ]; then
      echo "🔨 第一次啟動：建置中（約 1-3 分鐘）..."
      flutter build macos --debug
    fi
    ;;
  *)
    echo "用法：./run.sh [build|stop]"
    exit 1
    ;;
esac

# 已在執行就先結束，確保跑的是最新建置
pgrep -f tomato_timer.app > /dev/null && stop
sleep 0.5
open "$APP"
echo "🍅 蕃茄鐘已啟動（釘在螢幕最上方）"
