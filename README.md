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
`*.local.konomi.tv` 登録、UFW の 7000/tcp 許可、起動と検証まで行う。
冪等なので再実行可。上書きは `docker-compose.override.yaml` という
自動で読み込まれる名前で置くため、Dockge などの GUI から起動しても
特別イメージが使われる。手動で行う場合も、Dockerfile で
`docker build -t konomitv-rx570:vaapi .` し、上書きを本体側に置けば
あとは普通に `docker compose up -d` でよい。

## 注意

- **KonomiTV のアップデート直後は要注意。** アップデータが上書きファイルを
  消してコンテナを再作成すると、素のイメージで起動して失敗する。
  その場合はインストーラーを再実行すれば直る。
- 2026-12-05 時点の実績: 本番は 2026-11-27 時点の本体ベースで稼働中。
  0.14.1 の `konomitv:latest` にラッパーを被せたイメージは、現物では
  VCEEncC 検証を通らず未採用 (原因未調査)。
- HTTPS (7000/tcp) は `*.local.konomi.tv` 名前提 (SNI)。IP 直打ちは不可。
  直結側などの名前 (例: `192-168-250-1.local.konomi.tv`) が引けない環境では
  /etc/hosts に足す。ファイアウォールでは 7000/tcp の許可が要る。
