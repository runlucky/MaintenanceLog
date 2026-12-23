nonisolated extension InspectionItem {
    /// 自動車点検基準の別表第七の順。点検方法は「自動車の点検及び整備に関する手引」の文章
    static let all: [InspectionItem] = [
        InspectionItem(
            id: "steering.handlebar.movement", device: "かじ取り装置", part: "ハンドル", name: "操作具合",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("フロント・ホイールを浮かせて、手でハンドルを左右に動かし、左右の動きがスムーズであるかを点検します。"),
                Method("ハンドルに対して前輪の曲がり（ひねり）がないかを目視などにより点検します。"),
                Method("走行して、ハンドルが異状に振れたり、取られないか、また、操作が異常に重くないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "steering.stemBearing.play", device: "かじ取り装置", part: "フロント・フォーク", name: "ステアリング・ステムの軸受部のがた",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("ホイールを浮かした状態で、手でフロント・フォークの下部を前後に動かし、軸受部にがたがないかを点検し、又はフロント・ブレーキを作動させた状態で、ハンドルを前後、上下に動かし、軸受部にがたがないかを点検します。"),
                Method("必要がある場合には、ステアリング・ステムを取り外し、摩耗、亀裂、曲がりなどがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "steering.fork.damage", device: "かじ取り装置", part: "フロント・フォーク", name: "損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("フロント・フォークに損傷及び曲がりなどがないかを目視により点検します。"),
                Method("フロント・フォークを上下に作動させて、フロント・フォークに異音、油漏れなどがないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "steering.stem.mounting", device: "かじ取り装置", part: "フロント・フォーク", name: "ステアリング・ステムの取付状態",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ステアリング・ステムの締付ボルト及びナットに緩みがないかをスパナなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.lever.play", device: "制動装置", part: "ブレーキ・ペダル及びブレーキ・レバー", name: "遊び",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("ブレーキ・ペダルを手で抵抗を感じるまで押し、遊びの量が規定の範囲にあるかをスケールなどにより点検します。なお、ペダルの下に床板を有するものにあってもペダルの遊びを点検します。"),
                Method("ブレーキ・レバーを手で抵抗を感じるまで引き、遊びの量が規定の範囲にあるかをスケールなどにより点検します。"),
                Method("油圧式のものにあっては、ブレーキ・レバーの引き具合により、又はペダルの踏みごたえにより、エアが混入していないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.lever.effectiveness", device: "制動装置", part: "ブレーキ・ペダル及びブレーキ・レバー", name: "ブレーキの効き具合",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("乾燥した路面を走行して、フロント・ブレーキ及びリヤ・ブレーキを別々に作動させ、効き具合が十分であるかを点検し、又はブレーキ・テスタを用いて、制動力が規定値以上であるかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.cable.looseness", device: "制動装置", part: "ロッド及びケーブル類", name: "緩み、がた及び損傷",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("ブレーキを作動させ、ロッド及びケーブル類に損傷、曲がりなどがないか、取付部及び連結部に緩み、がた及び損傷がないかをスパナなどにより点検します。"),
                Method("ブレーキを作動させたとき、異常に重くないかを点検します。また、割ピン類に欠損がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.hose.leak", device: "制動装置", part: "ホース及びパイプ", name: "漏れ、損傷及び取付状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("ブレーキを作動させ、ホース、パイプ及び接続部からブレーキ液の漏れがないかを点検します。"),
                Method("ホース、パイプ及び接続部に劣化、損傷などがないかを点検します。また、結合部及びクランプに緩みがないか、ハンドルを左右に切ったとき又は走行中の振動によりホース及びパイプが他の機構部分に干渉しないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.cylinder.leak", device: "制動装置", part: "マスタ・シリンダ、ホイール・シリンダ及びディスク・キャリパ", name: "液漏れ",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("マスタ・シリンダ、ディスク・キャリパ及びその周辺から液漏れがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.cylinder.function", device: "制動装置", part: "マスタ・シリンダ、ホイール・シリンダ及びディスク・キャリパ", name: "機能、摩耗及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ブレーキを作動させ、マスタ・シリンダ及びディスク・キャリパの作動具合を外部からパッドの動きにより点検します。"),
                Method("マスタ・シリンダ及びディスク・キャリパに損傷がないかを目視などにより点検します。"),
                Method("マスタ・シリンダ及びディスク・キャリパ・アセンブリを分解したときは、ピストン・カップ、ピストン・シール、ブーツなどに摩耗、損傷、腐食、劣化などがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.drum.clearance", device: "制動装置", part: "ブレーキ・ドラム及びブレーキ・シュー", name: "ドラムとライニングとのすき間",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("ブレーキを数回作動させ、シューを安定させた後、ホイールを浮かせて手で回したとき、引きずりがないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.shoe.wear", device: "制動装置", part: "ブレーキ・ドラム及びブレーキ・シュー", name: "シューの摺動部分及びライニングの摩耗",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("ブレーキを作動させ、ブレーキ・アームとブレーキ・パネル部のウェア・インジケータ（摩耗限度ライン）により、シューの摺動部分及びライニングに摩耗がないかを目視などにより点検します。ただし、ウェア・インジケータが規定値を超えている場合、又はウェア・インジケータが付いていない場合には、ブレーキ・パネルを取り外し、シューの作動状態に異状がないか、ライニングに異状な摩耗、損傷及び剥離がないかを目視などにより点検します。また、ライニングの厚みをスケールなどにより点検します。"),
                Method("必要がある場合には、ブレーキ・シューを取り外し、シューの摺動部分の摩耗及び損傷、アンカ・ピンの摩耗及びさび付状態、リターン・スプリングのへたり、ブレーキ・カム面の摩耗並びにセレーション部のねじれを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.drum.wear", device: "制動装置", part: "ブレーキ・ドラム及びブレーキ・シュー", name: "ドラムの摩耗及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ブレーキを作動させ、ブレーキ・アーム及びブレーキ・パネル部のウェア・インジケータ（摩耗限度ライン）によりドラムの摩耗状況を点検し、かつ、ドラムの外観に損傷がないかを点検します。"),
                Method("ブレーキ作動時に異音がある場合、ウェア・インジケータが規定値を超えている場合、又はウェア・インジケータが付いていない場合には、ホイールを取り外しドラム内面に異状な摩耗、損傷などがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.disc.clearance", device: "制動装置", part: "ブレーキ・ディスク及びパッド", name: "ディスクとパッドとのすき間",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("ブレーキを数回作動させパッドを安定させた後、ホイールを浮かせて手で回し、ブレーキの引きずりがないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.pad.wear", device: "制動装置", part: "ブレーキ・ディスク及びパッド", name: "パッドの摩耗",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("キャリパ・ボディーの点検孔からウェア・インジケータ（摩耗限度ライン）によりパッドの厚みを点検します。また、必要に応じてスケールなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "brake.disc.wear", device: "制動装置", part: "ブレーキ・ディスク及びパッド", name: "ディスクの摩耗及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ディスクに摩耗及び損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "wheel.tire.condition", device: "走行装置", part: "ホイール", name: "タイヤの状態",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("タイヤ・ゲージを用いて、空気圧が規定値であるか点検します。"),
                Method("タイヤの全周にわたり、亀裂及び損傷がないか、釘、石及びその他の異物が刺さったり、かみ込んだりしていないか、又は偏摩耗などの異状な摩耗がないかを目視などにより点検します。"),
                Method("タイヤの接地面に設けられているウェア・インジケータ（スリップ・サイン）の表示により点検するか、又はタイヤの接地面の全周にわたり、溝の深さが規定値以上あるかをディプス・ゲージなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "wheel.nut.looseness", device: "走行装置", part: "ホイール", name: "ホイール・ナット及びホイール・ボルトの緩み",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("アクスル・シャフトとアクスル・ホルダの締付ナット及びボルトに緩みがないか並びにホイール・ナット及びホイール・ボルトに緩みがないかをスパナなどにより点検します。また、割ピン類に欠損がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "wheel.frontBearing.play", device: "走行装置", part: "ホイール", name: "フロント・ホイール・ベアリングのがた",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("フロント・フォークを動かないようにして、タイヤの両端に手をかけて動かし、フロント・ホイール・ベアリングにがたがないかを点検します。また、ホイールを浮かせて手で回したとき、スムーズに回転し異音がないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "wheel.rearBearing.play", device: "走行装置", part: "ホイール", name: "リヤ・ホイール・ベアリングのがた",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("タイヤの両端に手をかけて動かし、リヤ・ホイール・ベアリングにがたがないかを点検します。また、ホイールを浮かせて手で回したとき、スムーズに回転し異音がないかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "suspension.arm.play", device: "緩衝装置", part: "サスペンション・アーム", name: "連結部のがた及びアームの損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("スイング・アーム、リンクなどの連結部に、がたがないかを手で揺するなどして目視などにより点検します。"),
                Method("スイング・アームに損傷などがないかを目視などにより点検します。また、スイング・アームの取付ボルトに緩みがないかをスパナなどにより点検します。"),
                Method("ボトム・リンク式のフロント・フォークを採用している場合は、フォーク・ロッカ・アームの連結部にがたがないかを手で揺するなどして点検します。また、フォーク・ロッカ・アームの損傷及び取付部に緩みがないかをスパナなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "suspension.absorber.leak", device: "緩衝装置", part: "ショック・アブソーバ", name: "油漏れ及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("フロント・フォーク及びリヤ・ショック・アブソーバに油漏れ及び損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.clutchLever.play", device: "動力伝達装置", part: "クラッチ", name: "クラッチ・レバーの遊び",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("クラッチ・レバーを手で抵抗を感じるまで引き、遊びの量が規定の範囲にあるかをスケールなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.clutch.action", device: "動力伝達装置", part: "クラッチ", name: "作用",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("アイドリング状態で、クラッチ・レバーを一杯に引いたときに異音がないか及び異常に重くないかを点検します。また、変速操作がスムーズにできるか点検します。"),
                Method("クラッチ・レバーを徐々に離して発進したとき、滑りがなく、かつ、接続がスムーズであるかを点検します。"),
                Method("自動クラッチにあっては、走行するなどして接続が滑らかであるかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.transmission.oil", device: "動力伝達装置", part: "トランスミッション", name: "油漏れ及び油量",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("トランスミッション周辺から油漏れがないかを目視などにより点検します。"),
                Method("車両を水平な状態にして、エンジンを停止させ、数分後に油量が規定の範囲にあるかをオイル・レベル・ゲージなどにより点検します"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.shaft.play", device: "動力伝達装置", part: "プロペラ・シャフト及びドライブ・シャフト", name: "継手部のがた",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("エンジンを止めた状態で、リヤ・ホイールを浮かせて１速の位置に変速した後、ホイールを手で回したとき、異状ながたがないかを点検します。"),
                Method("ブーツに亀裂及び損傷がないか目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.chain.slack", device: "動力伝達装置", part: "チェーン及びスプロケット", name: "チェーンの緩み",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("リヤ・ホイールを浮かせて、ホイールを低速で回しながらチェーンに緩みがないかを点検します。また、チェーンのさび付き、給油脂状態を目視などにより点検します。"),
                Method("スプロケット間のチェーンの中央部を上下に動かし、チェーンのたわみが規定の範囲にあるかをスケールなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.sprocket.wear", device: "動力伝達装置", part: "チェーン及びスプロケット", name: "スプロケットの取付状態及び摩耗",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("スプロケットの取付ナット及びボルトに緩みがないかをスパナなどにより点検します。"),
                Method("スプロケットに摩耗及び損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "drivetrain.belt.wear", device: "動力伝達装置", part: "ドライブ・ベルト", name: "摩耗及び損傷",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("アイドリング又は空ぶかしの状態で異音がないかを点検します。"),
                Method("走行して、変速が円滑にできるかを点検します。"),
            ]
        ),
        InspectionItem(
            id: "electrical.sparkPlug.condition", device: "電気装置", part: "点火装置", name: "点火プラグの状態",
            isTwoYearOnly: false, omissions: [.distance, .sparkPlug],
            methods: [
                Method("スパーク・プラグ（白金プラグ及びイリジウム・プラグを除く。）を取り外し、次の点検を行います。", details: [
                    "電極に汚れ、損傷及び摩耗がないか並びに絶縁碍子に焼損がないかを目視などにより点検します。",
                    "中心電極と接地電極とのすき間（プラグ・ギャップ）が規定の範囲にあるかをプラグ・ギャップ・ゲージなどにより点検します。",
                ]),
            ]
        ),
        InspectionItem(
            id: "electrical.ignition.timing", device: "電気装置", part: "点火装置", name: "点火時期",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("エンジン暖機後、アイドリング状態でタイミング・ライトなどを用いて、点火時期が適切であるかを規定の合わせマークを見て点検します。"),
            ]
        ),
        InspectionItem(
            id: "electrical.battery.terminal", device: "電気装置", part: "バッテリ", name: "ターミナル部の接続状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("ターミナル部に、緩み及び腐食がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "electrical.wiring.looseness", device: "電気装置", part: "電気配線", name: "接続部の緩み及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("電気配線の接続部に緩みがないかを手で動かすなどして点検します。"),
                Method("ハンドルを動かしたときにフレームとフロント・フォークとの間にかみ込みがないかを目視などにより点検します。"),
                Method("電気配線に損傷がないか及びクランプに緩みがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.airCleaner.condition", device: "原動機", part: "本体", name: "エア・クリーナ・エレメントの状態",
            isTwoYearOnly: false, omissions: [.distance],
            methods: [
                Method("エレメントを取り外し、汚れ、詰まり、損傷などがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.idling.condition", device: "原動機", part: "本体", name: "低速及び加速の状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("エンジンを暖機させた状態で、アイドリング時の回転がスムーズに続くかを点検します。また、回転計を用いて点検する場合は、アイドリング時の回転数が規定の範囲にあるかを点検します。"),
                Method("エンジンを徐々に加速したとき、スロットル・グリップに引っ掛かりがないか、かつ、エンスト、ノッキングなどを起こすことなくスムーズに回転するかを走行するなどして点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.exhaustGas.condition", device: "原動機", part: "本体", name: "排気の状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("エンジンを十分に暖機させた状態で、回転計を用いてアイドリング回転数が規定の範囲にあるかを点検します。"),
                Method("排気ガスの色が白煙及び黒煙でないかを目視などにより点検します。"),
                Method("以下の項目に異状がないことを確認するか、又はアイドリング時のＣＯ（一酸化炭素）及びＨＣ（炭化水素）の排出濃度をＣＯ・ＨＣテスタにより点検します。", details: [
                    "エンジンオイルの汚れ及び量",
                    "スロットル・バルブ及びチョークバルブの作動",
                    "燃料装置のリンク機構の状態",
                    "エグゾースト・パイプ、マフラの緩み及び損傷",
                    "原動機のかかり具合及び異音",
                    "キャブレータの同調",
                    "原動機本体の弁すき間",
                    "低速及び加速の状態",
                    "点火時期",
                    "ブローバイ・ガス還元装置の配管の損傷",
                    "一酸化炭素等発散防止装置の配管の損傷及び取付状態",
                    "一酸化炭素等発散防止装置の二次空気供給装置の機能",
                    "マフラの機能",
                ]),
            ]
        ),
        InspectionItem(
            id: "engine.lubrication.leak", device: "原動機", part: "潤滑装置", name: "油漏れ",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("シリンダ、クランク・ケース、オイル・パイプ、オイル・ホースなどから油漏れがないかを目視などにより点検します。"),
                Method("2サイクル・エンジンにあっては、オイル・ポンプの取付部、オイル・タンクなどから油漏れがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.fuel.leak", device: "原動機", part: "燃料装置", name: "燃料漏れ",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("フューエル・タンク、フューエル・コック、ホース、パイプ及びキャブレータなどから燃料漏れがないかを、フューエル・コックのすべての切替位置で目視などにより点検します。"),
                Method("フューエル・ホース及びパイプに損傷及び劣化がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.throttleLink.condition", device: "原動機", part: "燃料装置", name: "リンク機構の状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("リンク機構がスムーズに動くかをスロットル・グリップの操作により点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.throttleValve.action", device: "原動機", part: "燃料装置", name: "スロットル・バルブ及びチョーク・バルブの作動状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("スロットル・バルブ及びチョーク・バルブがスムーズに動くかをスロットル・グリップ、チョーク・レバーなどを操作して点検します。"),
            ]
        ),
        InspectionItem(
            id: "engine.cooling.leak", device: "原動機", part: "冷却装置", name: "水漏れ",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("アイドリング状態又はラジエータ・キャップ・テスタで加圧した状態で、ラジエータ、ウォータ・ポンプ、ラジエータ・ホースなどから水漏れがないかを目視などにより点検します。"),
                Method("ラジエータ・ホースに損傷及び劣化がないか、かつ、ホースのクランプ類に緩みがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "emission.blowby.pipe", device: "ばい煙、悪臭のあるガス、有害なガス等の発散防止装置", part: "ブローバイ・ガス還元装置", name: "配管の損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("目視などにより、次の点検を行います。", details: [
                    "ホース、パイプなどの配管に劣化及び損傷がないか。",
                    "クランプの取付状態に異状がないか。",
                ]),
            ]
        ),
        InspectionItem(
            id: "emission.evaporation.pipe", device: "ばい煙、悪臭のあるガス、有害なガス等の発散防止装置", part: "燃料蒸発ガス排出抑止装置", name: "配管等の損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ホース、パイプなどに損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "emission.evaporation.canister", device: "ばい煙、悪臭のあるガス、有害なガス等の発散防止装置", part: "燃料蒸発ガス排出抑止装置", name: "チャコール・キャニスタの詰まり及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("チャコール・キャニスタのフューエル・タンク側のホースを取り外しエアを送り、詰まりがないかを点検します。"),
                Method("パージ・コントロール・バルブのフューエル・タンクからきているホース側を強く吹いたとき通気し、吸気側マニホールドからきているホース側を強く吹いたとき通気しないこと、また、大気開放側から強く吹いたとき通気することを点検します。"),
                Method("チャコール・キャニスタ本体に損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "emission.evaporation.checkValve", device: "ばい煙、悪臭のあるガス、有害なガス等の発散防止装置", part: "燃料蒸発ガス排出抑止装置", name: "チェック・バルブの機能",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("チェック・バルブを取り外すなどして、チェック・バルブの両側から交互にエアを送り、通気状態に差があるかを手を当てるなどして点検します。"),
            ]
        ),
        InspectionItem(
            id: "emission.carbonMonoxide.secondaryAir", device: "ばい煙、悪臭のあるガス、有害なガス等の発散防止装置", part: "一酸化炭素等発散防止装置", name: "二次空気供給装置の機能",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("二次空気供給装置用フィルタの詰まり及び損傷を点検します。また、アイドリング状態で、二次空気供給装置のエア・ホースをエア・クリーナ側で外し、ホースからの空気の吸い込みを点検します。\n(ただし、規定の方法により点検を行うこととされている場合には、その方法により点検します。)"),
                Method("Ｊ－ＯＢＤⅡが装着されている自動車にあっては、「四輪自動車など」の表中「その他」の「車載式故障診断装置の診断の結果」の欄に示された方法により点検することができます。", details: [
                    "＜スキャンツールを用いる場合＞スキャンツールの接続部を車載式故障診断装置と接続し診断の結果を読み取ることにより点検します。",
                    "＜識別表示を用いる場合＞イグニッション電源をオンにした状態で診断の対象となる識別表示が点灯することを確認し、原動機を始動させます。そして、診断の対象となる識別表示が点灯又は点滅し続けないかを目視により点検します。（ただし、自動車メーカー等の作成するユーザーマニュアル等により点検を行うこととされている場合には、その方法により点検します。）",
                ]),
            ]
        ),
        InspectionItem(
            id: "emission.carbonMonoxide.pipe", device: "ばい煙、悪臭のあるガス、有害なガス等の発散防止装置", part: "一酸化炭素等発散防止装置", name: "配管の損傷及び取付状態",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ホース及びパイプに損傷、外れなどがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "exhaust.mount.looseness", device: "エグゾースト・パイプ及びマフラ", part: "", name: "取付けの緩み及び損傷",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("エグゾースト・パイプとマフラの接続部及び取付部に緩みがないかをスパナなどにより点検します。"),
                Method("損傷、排気ガスの漏れ及び他の部分との接触のおそれがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "exhaust.muffler.function", device: "エグゾースト・パイプ及びマフラ", part: "", name: "マフラの機能",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("エンジンの回転数を変化させて、排気音に異状がないかを聴くことなどにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "gas.pipe.leak", device: "高圧ガスを燃料とする燃料装置等", part: "", name: "導管及び継手部のガス漏れ及び損傷",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("ベーパライザ、導管及び継手部に石けん水などを塗って、ガス漏れがないかを目視などにより点検します。"),
                Method("導管及び継手部に損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "gas.container.damage", device: "高圧ガスを燃料とする燃料装置等", part: "", name: "ガス容器及びガス容器附属品の損傷",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("目視などにより、次の点検を行います。", details: [
                    "容器の一部又は全部に膨張又は変形を生じていないか。",
                    "容器表面に変色又は局所的な損傷がないか。",
                    "継目なし容器の場合は、凹みなどの衝撃を受けた痕跡がないか。",
                    "複合容器の場合は、樹脂層表面の割れ又は繊維の破断がないか。",
                    "ネックリングがある容器の場合は、保護キャップ及びセミコンテナケースに屈曲又は歪みなどの変形がないか。",
                ]),
            ]
        ),
        InspectionItem(
            id: "gas.container.mounting", device: "高圧ガスを燃料とする燃料装置等", part: "", name: "ガス容器取付部の緩み及び損傷",
            isTwoYearOnly: true, omissions: [],
            methods: [
                Method("ガス容器又はコンテナ取付部及びクランプに緩みがないかをスパナなどにより点検します。また、損傷がないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "frame.bolt.looseness", device: "フレーム", part: "", name: "緩み及び損傷",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("フレームなどのボルト及びナットに緩みがないかをスパナなどにより点検します。また、フレームなどに損傷などがないかを目視などにより点検します。"),
            ]
        ),
        InspectionItem(
            id: "chassis.lubrication.condition", device: "その他", part: "", name: "シャシ各部の給油脂状態",
            isTwoYearOnly: false, omissions: [],
            methods: [
                Method("シャシ各部の給油脂状態が十分であるかを目視などにより点検します。"),
            ]
        ),
    ]
}
