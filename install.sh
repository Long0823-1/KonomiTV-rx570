#!/bin/sh
# KonomiTV RX 570 (VAAPI) build — installer.
#
# やること:
#   1. 特別イメージ konomitv-rx570:vaapi をビルドする
#      (ベースは動作実績のあるローカルイメージを優先。BASE_IMAGE で上書き可)
#   2. docker-compose.rx570.yaml を KonomiTV 本体フォルダへ置く
#   3. *.local.konomi.tv 名を /etc/hosts に登録する (このPCの全IPv4分)
#   4. UFW が有効なら 7000/tcp を許可する
#   5. 必ず compose 2ファイルでコンテナを再作成し、起動と疎通を検証する
# 冪等。再実行しても同じ結果になる。失敗時は元のイメージが
# konomitv-rx570:vaapi-prev に残るので、それを :vaapi に戻せば復旧できる。
set -eu
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

if [ "$(id -u)" != "0" ]; then
  echo "root で実行してください: sudo ./install.sh" >&2
  exit 1
fi
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
KONOMITV_DIR=${KONOMITV_DIR:-/opt/KonomiTV}

command -v docker >/dev/null 2>&1 || { echo "docker がありません。" >&2; exit 1; }
[ -f "$KONOMITV_DIR/docker-compose.yaml" ] || { echo "$KONOMITV_DIR/docker-compose.yaml が見つかりません。KONOMITV 本体を先に用意してください。" >&2; exit 1; }

# --- ベースイメージ選択 ---
if [ -z "${BASE_IMAGE:-}" ]; then
  if docker image inspect konomitv-rx570:vaapi-20261127 >/dev/null 2>&1; then
    BASE_IMAGE=konomitv-rx570:vaapi-20261127
  elif docker image inspect konomitv:latest >/dev/null 2>&1; then
    BASE_IMAGE=konomitv:latest
    echo "注意: ベースに konomitv:latest を使います。新しめの版では VCEEncC 検証を通らないことがあります (README 参照)。"
  else
    echo "ベースイメージがありません。KonomiTV 本体イメージを先に用意してください。" >&2
    exit 1
  fi
fi
echo "ベースイメージ: $BASE_IMAGE"

# --- 既存イメージの退避 ---
if docker image inspect konomitv-rx570:vaapi >/dev/null 2>&1; then
  docker tag konomitv-rx570:vaapi konomitv-rx570:vaapi-prev
fi

# --- ビルド ---
docker build --build-arg BASE_IMAGE="$BASE_IMAGE" -t konomitv-rx570:vaapi "$SCRIPT_DIR"

# --- compose 上書きを配置 ---
install -m 644 "$SCRIPT_DIR/docker-compose.rx570.yaml" "$KONOMITV_DIR/docker-compose.rx570.yaml"

# --- /etc/hosts に *.local.konomi.tv を登録 ---
for ip in $(ip -4 -o addr show scope global | awk '{print $4}' | cut -d/ -f1); do
  name=$(printf '%s' "$ip" | tr '.' '-').local.konomi.tv
  if ! grep -q " $name" /etc/hosts; then
    echo "$ip $name" >> /etc/hosts
    echo "/etc/hosts 追加: $ip $name"
  fi
done

# --- UFW ---
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q '^Status: active'; then
  ufw allow 7000/tcp >/dev/null || true
  echo "UFW: 7000/tcp を許可しました。"
fi

# --- 起動 (必ず2ファイル) ---
cd "$KONOMITV_DIR"
docker compose -f docker-compose.yaml -f docker-compose.rx570.yaml up -d

# --- 検証 ---
echo "起動を待っています..."
ok=0
for i in $(seq 1 15); do
  sleep 4
  state=$(docker inspect -f '{{.State.Status}}' KonomiTV 2>/dev/null || echo none)
  img=$(docker inspect -f '{{.Config.Image}}' KonomiTV 2>/dev/null || echo none)
  if [ "$state" = "running" ] && [ "$img" = "konomitv-rx570:vaapi" ]; then ok=1; break; fi
done
[ "$ok" = "1" ] || { echo "コンテナが正常起動しませんでした。docker logs KonomiTV を確認してください。復旧: docker tag konomitv-rx570:vaapi-prev konomitv-rx570:vaapi してから再作成。" >&2; exit 1; }

hw=$(docker exec KonomiTV /code/server/thirdparty/VCEEncC/VCEEncC.elf --check-hw 2>/dev/null | head -1 || true)
echo "VCEEncC --check-hw: ${hw:-（出力なし）}"
code=$(curl -sk -m 8 -o /dev/null -w '%{http_code}' https://my.local.konomi.tv:7000/ || echo 000)
echo "Web UI: https://my.local.konomi.tv:7000/ -> $code"
[ "$code" = "200" ] || { echo "Web UI に繋がりませんでした。" >&2; exit 1; }
echo "完了: KonomiTV (RX 570 / VAAPI) が起動しています。"
