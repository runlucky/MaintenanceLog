# リリースの手順

TestFlightやApp Storeに出すとき、コードのほかに必要な作業をまとめる。

## 最初の1回だけ

1. **Teamを選ぶ**: XcodeのSigning & CapabilitiesでTeamを選ぶと、iCloudのコンテナ`iCloud.jp.kakeru.maintenancelog`が作られる。コンテナは、作ったあとに名前の変更も削除もできない。
2. **アイコンを用意する**: アプリのアイコンはまだない。
3. **プライバシーポリシーのURLを用意する**: App Store Connectで求められる。

## `@Model`の型や属性を増やしたとき

iCloudには開発環境と本番環境があり、TestFlightとApp Storeのアプリは本番環境を使う。型や属性(スキーマ)が本番環境にないと、その記録は同期されない。

開発環境のスキーマは、アプリを使っているうちに自動で作られる。ただし、一度も値の入っていない属性は作られない。漏れがないように、次の手順ですべて作ってから本番環境へ反映する。

1. iCloudにサインインしたシミュレータか実機で、起動引数`-create-cloudkit-schema`を付けて1回起動する。起動引数は、XcodeのEdit Scheme → Run → Argumentsで付ける。
2. [CloudKit Console](https://icloud.developer.apple.com/)の開発環境に、`CD_VehicleEntity`など6つの型があることを確かめる。
3. Deploy Schema Changesで、本番環境へ反映する。反映したあとは、型や属性を消したり変えたりできない。

この手順は、iCloudアカウントの確認の手前まで動くことしか確かめていない(2026年12月、サインインしていないシミュレータ)。
