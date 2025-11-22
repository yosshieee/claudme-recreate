# デザインからアプリのフロントを起こす処理
```
/Users/tsuyoshi.nagahashi/dev/iPhoneApps/screen/1_home.png
/Users/tsuyoshi.nagahashi/dev/iPhoneApps/screen/2_list.png
/Users/tsuyoshi.nagahashi/dev/iPhoneApps/screen/3_menu.png
/Users/tsuyoshi.nagahashi/dev/iPhoneApps/screen/4_login.png
上記画像を参考にSwift言語でアプリを作成してください。
/Users/tsuyoshi.nagahashi/dev/iPhoneApps/kabeuchi/kabeuchi/の下に、ContentView.swiftが存在しますので、それを1_home.pngとして開発してください。

SwiftやiPhone標準のライブラリを使用し標準的な実装を心がけてください。

想定端末・利用シーンとしては、以下を考えています。
# 対応端末
- iPhoneSE2, 14,17
- iPad
- iPad mini

## 想定する利用シーン
- 普段はiPhone/ipadで音声入力を行います。
- 音声入力に従い10秒に1回の感覚でリアルタイムに要約が行われます。

# 技術構成
- 音声入力は、OpenAIのWhisperを使用予定です。※ただし後ほどプログラム上で設定するので、画面にKey設定などは表示不要です。
- 要約も、OpenAIのAPIを使用します。
- 将来的には、GCPのサーバを使用し、一部はサーバ側で処理をさせる予定です。ただし、今回はすべてiPhoneアプリ上で完結させ、音声入力と要約のみAPIを使用し、サーバ上で行わせます。
```