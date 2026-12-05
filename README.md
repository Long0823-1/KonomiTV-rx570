# KonomiTV RX 570 (VAAPI) build

KonomiTV を AMD Radeon RX 570 (Polaris) で動かすための特別ビルド。再設定用。

## なぜ必要か

- 素の KonomiTV イメージでは VCEEncC が AMF バックエンド前提で、RX 570 では
  `--check-hw` が失敗し、KonomiTV の設定検証でサーバーが起動を拒否する
  (restart ループになる)。
- このイメージは VCEEncC をラッパー (`wrap.sh`) に差し替えるだけ:
  1. 実バイナリを `--backend vaapi` で実行する (VAAPI / mesa なら動く)。
  2. アナモフィック出力 (1440x1080 + `--dar 16:9` 等) を正方形ピクセル
     (1920x1080) に変換する。Web プレイヤーが SAR を無視して 4:3 に
     潰れて見えるため。

## 再設定手順 (インストーラー)

```sh
git clone https://github.com/Long0823-1/KonomiTV-rx570
cd KonomiTV-rx570
sudo ./install.sh
```

インストーラーがビルド、compose 上書きの配置、/etc/hosts への
`*.local.konomi.tv` 登録、UFW の 7000/tcp 許可、2ファイルでの起動と
検証まで行う。冪等なので再実行可。手動で行う場合は Dockerfile で
`docker build -t konomitv-rx570:vaapi .` し、compose 上書きを本体側に
置いて必ず2ファイルで起動する。

## 注意

- **KonomiTV のアップデート直後は要注意。** アップデータが
  `konomitv:latest` だけでコンテナを再作成すると起動しなくなる。
  その場合はこのイメージを新しい `konomitv:latest` からビルドし直し、
  2ファイルで起動し直す。
- 2026-12-05 時点の実績: 本番は 2026-11-27 時点の本体ベースで稼働中。
  0.14.1 の `konomitv:latest` にラッパーを被せたイメージは、現物では
  VCEEncC 検証を通らず未採用 (原因未調査)。
- HTTPS (7000/tcp) は `*.local.konomi.tv` 名前提 (SNI)。IP 直打ちは不可。
  直結側などの名前 (例: `192-168-250-1.local.konomi.tv`) が引けない環境では
  /etc/hosts に足す。ファイアウォールでは 7000/tcp の許可が要る。
