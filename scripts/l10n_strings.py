#!/usr/bin/env python3
"""Generates Resources/<lang>.lproj/{Localizable,InfoPlist}.strings.
Edit the tables here, then run: python3 scripts/l10n_strings.py"""
import os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# key -> {lang: text}; en defaults to the key itself unless given
T = {
"Switching to %@…": {"ko":"%@(으)로 전환 중…","ja":"%@ に切り替え中…","zh-Hans":"正在切换到 %@…"},
"Connected to %@": {"ko":"%@에 연결됨","ja":"%@ に接続しました","zh-Hans":"已连接到 %@"},
"Close": {"ko":"닫기","ja":"閉じる","zh-Hans":"关闭"},
"✅ Checking %d networks every 30 seconds": {"ko":"✅ %d개 네트워크를 30초마다 확인 중","ja":"✅ %d 個のネットワークを30秒ごとに確認中","zh-Hans":"✅ 每 30 秒检查 %d 个网络"},
"⚠️ Switch stopped": {"ko":"⚠️ 전환 중단","ja":"⚠️ 切り替えを中止しました","zh-Hans":"⚠️ 已停止切换"},
"%@ · password not saved": {"ko":"%@ · 비밀번호 저장 필요","ja":"%@ · パスワード未保存","zh-Hans":"%@ · 未保存密码"},
"%@ appears as an unencrypted network. It may be a fake network using the same name, so WifiNudge did not connect.": {
  "ko":"%@가 암호 없는 네트워크로 보여요. 같은 이름의 가짜 Wi-Fi일 수 있어서 연결하지 않았어요.",
  "ja":"%@ が暗号化されていないネットワークとして見えています。同じ名前の偽 Wi-Fi の可能性があるため、接続しませんでした。",
  "zh-Hans":"%@ 显示为未加密网络。它可能是同名的伪造 Wi-Fi，因此没有连接。"},
"%@ is not in range.": {"ko":"%@가 안 보여요.","ja":"%@ が見つかりません。","zh-Hans":"找不到 %@。"},
"Account login · no password needed": {"ko":"계정 로그인 방식 · 비밀번호 필요 없음","ja":"アカウントログイン方式 · パスワード不要","zh-Hans":"账号登录 · 无需密码"},
"Account login · switch away only": {"ko":"계정 로그인 · 빠져나오기만","ja":"アカウントログイン · 離脱のみ","zh-Hans":"账号登录 · 仅切出"},
"Allow WifiNudge in System Settings → Login Items": {"ko":"시스템 설정 → 로그인 항목에서 WifiNudge를 허용해 주세요","ja":"システム設定 → ログイン項目で WifiNudge を許可してください","zh-Hans":"请在 系统设置 → 登录项 中允许 WifiNudge"},
"Allow": {"ko":"허용하기","ja":"許可する","zh-Hans":"允许"},
"Background checking is off": {"ko":"백그라운드 확인이 꺼져 있어요","ja":"バックグラウンド確認はオフです","zh-Hans":"后台检查已关闭"},
"Background Checking": {"ko":"백그라운드 확인","ja":"バックグラウンド確認","zh-Hans":"后台检查"},
"Cancel": {"ko":"취소","ja":"キャンセル","zh-Hans":"取消"},
"Cancelled, or no password saved on this Mac": {"ko":"취소됐거나 이 Mac에 저장된 비밀번호가 없어요","ja":"キャンセルされたか、この Mac にパスワードが保存されていません","zh-Hans":"已取消，或此 Mac 上没有保存密码"},
"Check Again": {"ko":"다시 확인","ja":"再確認","zh-Hans":"重新检查"},
"Checks signal and response time every 30 seconds and shows a prompt when a threshold is hit. Shows even in Focus mode.": {
  "ko":"30초마다 신호와 응답 시간을 확인하고, 기준에 걸리면 선택 창을 띄워요. 집중 모드여도 떠요.",
  "ja":"30秒ごとに信号と応答時間を確認し、基準に達すると選択ウインドウを表示します。集中モード中でも表示されます。",
  "zh-Hans":"每 30 秒检查信号和响应时间，达到阈值时弹出选择窗口。专注模式下也会显示。"},
"Closes in %d s · Return to switch · Esc to ignore": {"ko":"%d초 후 자동으로 닫혀요 · Return 전환 · Esc 무시","ja":"%d 秒後に自動で閉じます · Return で切り替え · Esc で無視","zh-Hans":"%d 秒后自动关闭 · Return 切换 · Esc 忽略"},
"Connection is dropping (%d%% loss)": {"ko":"연결이 끊겨요 (손실 %d%%)","ja":"接続が途切れています（ロス %d%%）","zh-Hans":"连接不稳定（丢包 %d%%）"},
"Couldn't switch Wi-Fi": {"ko":"Wi-Fi 전환 실패","ja":"Wi-Fi を切り替えられませんでした","zh-Hans":"无法切换 Wi-Fi"},
"Done": {"ko":"완료","ja":"完了","zh-Hans":"完成"},
"Get nudged to switch when you're stuck on a weak Wi-Fi network": {"ko":"약한 Wi-Fi에 붙어 있으면 더 센 네트워크로 바꾸라고 알려줘요","ja":"弱い Wi-Fi につながったままのとき、強いネットワークへの切り替えを促します","zh-Hans":"卡在弱 Wi-Fi 上时，提醒你切换到更强的网络"},
"Hide networks not in range": {"ko":"근처에 없는 네트워크 숨기기","ja":"圏外のネットワークを隠す","zh-Hans":"隐藏不在范围内的网络"},
"Ignore": {"ko":"무시","ja":"無視","zh-Hans":"忽略"},
"Import %d": {"ko":"%d개 가져오기","ja":"%d 件を読み込む","zh-Hans":"导入 %d 个"},
"Import Passwords": {"ko":"비밀번호 가져오기","ja":"パスワードの読み込み","zh-Hans":"导入密码"},
"Import Wi-Fi passwords": {"ko":"Wi-Fi 비밀번호 가져오기","ja":"Wi-Fi パスワードの読み込み","zh-Hans":"导入 Wi-Fi 密码"},
"Imports the Wi-Fi passwords already saved on this Mac. macOS asks for your login password once per network.": {
  "ko":"Mac에 저장된 Wi-Fi 비밀번호를 가져와요. 네트워크마다 Mac 로그인 비밀번호를 한 번씩 물어봐요.",
  "ja":"この Mac に保存済みの Wi-Fi パスワードを読み込みます。ネットワークごとにログインパスワードを1回求められます。",
  "zh-Hans":"导入此 Mac 上已保存的 Wi-Fi 密码。每个网络会要求输入一次登录密码。"},
"Location Permission": {"ko":"위치 권한","ja":"位置情報の許可","zh-Hans":"定位权限"},
"macOS only shows Wi-Fi names to apps with location permission. Your location itself is never used.": {
  "ko":"macOS는 위치 권한이 있어야 Wi-Fi 이름을 보여줘요. 위치 자체는 쓰지 않아요.",
  "ja":"macOS は位置情報の許可がないアプリに Wi-Fi 名を見せません。位置情報そのものは使用しません。",
  "zh-Hans":"macOS 只向拥有定位权限的应用显示 Wi-Fi 名称。本应用不会使用你的位置。"},
"Networks": {"ko":"관리할 네트워크","ja":"ネットワーク","zh-Hans":"网络"},
"No saved password for %@. Open WifiNudge and import it.": {"ko":"%@ 비밀번호가 없어요. WifiNudge를 열어서 비밀번호를 가져와 주세요.","ja":"%@ のパスワードがありません。WifiNudge を開いて読み込んでください。","zh-Hans":"没有 %@ 的密码。请打开 WifiNudge 导入。"},
"Not in range": {"ko":"근처에 없음","ja":"圏外","zh-Hans":"不在范围内"},
"Now": {"ko":"지금","ja":"現在","zh-Hans":"当前"},
"On": {"ko":"켜짐","ja":"オン","zh-Hans":"已开启"},
"Pick the networks to switch between (2 or more). School/work login networks are only switched away from.": {
  "ko":"서로 바꿔 탈 네트워크를 골라 주세요 (2개 이상). 학교/회사 계정 네트워크는 거기서 빠져나오는 용도로만 쓰여요.",
  "ja":"切り替え対象のネットワークを選んでください（2つ以上）。学校/会社のアカウント認証ネットワークは、そこから離れる用途にのみ使われます。",
  "zh-Hans":"选择要互相切换的网络（2 个以上）。学校/公司账号登录网络仅用于从中切出。"},
"Recommended": {"ko":"추천","ja":"おすすめ","zh-Hans":"推荐"},
"Rescan": {"ko":"다시 스캔","ja":"再スキャン","zh-Hans":"重新扫描"},
"Scanning…": {"ko":"스캔 중…","ja":"スキャン中…","zh-Hans":"扫描中…"},
"Show %d more networks not in range": {"ko":"근처에 없는 네트워크 %d개 더 보기","ja":"圏外のネットワークをあと %d 件表示","zh-Hans":"显示另外 %d 个不在范围内的网络"},
"Slow response (avg %d ms)": {"ko":"응답이 느려요 (평균 %dms)","ja":"応答が遅いです（平均 %d ms）","zh-Hans":"响应缓慢（平均 %d 毫秒）"},
"Switch to %@": {"ko":"%@(으)로 전환","ja":"%@ に切り替え","zh-Hans":"切换到 %@"},
"Switched Wi-Fi": {"ko":"Wi-Fi 전환 완료","ja":"Wi-Fi を切り替えました","zh-Hans":"已切换 Wi-Fi"},
"This turns off background checking, deletes the saved password copies and settings, and moves the app to the Trash. Wi-Fi networks saved in macOS are not affected.": {
  "ko":"백그라운드 확인을 끄고, 저장한 Wi-Fi 비밀번호 사본과 설정을 지운 뒤 앱을 휴지통으로 옮겨요. macOS에 원래 저장된 Wi-Fi 정보는 그대로예요.",
  "ja":"バックグラウンド確認をオフにし、保存したパスワードのコピーと設定を削除してから、アプリをゴミ箱に移動します。macOS に保存された Wi-Fi 情報はそのまま残ります。",
  "zh-Hans":"这将关闭后台检查，删除已保存的密码副本和设置，并把应用移到废纸篓。macOS 中保存的 Wi-Fi 信息不受影响。"},
"Turn Off": {"ko":"끄기","ja":"オフにする","zh-Hans":"关闭"},
"Turn On": {"ko":"켜기","ja":"オンにする","zh-Hans":"开启"},
"Unencrypted": {"ko":"암호 없음","ja":"暗号化なし","zh-Hans":"未加密"},
"Uninstall WifiNudge?": {"ko":"WifiNudge를 제거할까요?","ja":"WifiNudge をアンインストールしますか？","zh-Hans":"要卸载 WifiNudge 吗？"},
"Uninstall WifiNudge…": {"ko":"WifiNudge 제거…","ja":"WifiNudge をアンインストール…","zh-Hans":"卸载 WifiNudge…"},
"Uninstall": {"ko":"제거","ja":"アンインストール","zh-Hans":"卸载"},
"View Log": {"ko":"로그 보기","ja":"ログを表示","zh-Hans":"查看日志"},
"Weak Wi-Fi signal": {"ko":"Wi-Fi 신호가 약해요","ja":"Wi-Fi の信号が弱いです","zh-Hans":"Wi-Fi 信号弱"},
"WifiNudge Settings": {"ko":"WifiNudge 설정","ja":"WifiNudge 設定","zh-Hans":"WifiNudge 设置"},
# 규칙 문장 조각: [prefix] [값 Stepper] [suffix]
"rule.weak.prefix":   {"en":"Prompt when current signal is below","ko":"지금 연결이","ja":"現在の接続が","zh-Hans":"当前信号低于"},
"rule.weak.suffix":   {"en":"","ko":"보다 약하고","ja":"より弱く","zh-Hans":"时，"},
"rule.margin.prefix": {"en":"and another network is","ko":"다른 네트워크가","ja":"他のネットワークが","zh-Hans":"且其他网络强出"},
"rule.margin.suffix": {"en":"or more stronger","ko":"이상 세면 알려줘요","ja":"以上強ければ通知","zh-Hans":"以上则提醒"},
"rule.band24.prefix": {"en":"Treat 2.4GHz as","ko":"2.4GHz는","ja":"2.4GHz は","zh-Hans":"将 2.4GHz 降低"},
"rule.band24.suffix": {"en":"weaker (more interference)","ko":"낮게 쳐서 판단 (간섭이 많아서)","ja":"低く見なす（干渉が多いため）","zh-Hans":"判断（干扰较多）"},
"rule.or":            {"en":"OR","ko":"또는","ja":"または","zh-Hans":"或者"},
"rule.ping.prefix":   {"en":"router response is","ko":"공유기 응답이","ja":"ルーターの応答が","zh-Hans":"路由器响应 ≥"},
"rule.ping.suffix":   {"en":"or slower, or","ko":"이상이거나","ja":"以上、または","zh-Hans":"或"},
"rule.loss.prefix":   {"en":"packet loss is","ko":"손실이","ja":"パケットロスが","zh-Hans":"丢包率 ≥"},
"rule.loss.suffix":   {"en":"or more, twice in a row","ko":"이상인 게 두 번 연속이면 알려줘요","ja":"以上が2回続けば通知","zh-Hans":"连续两次时提醒"},
}

LOC = {  # Info.plist 위치 권한 설명
 "en":"macOS only shows nearby Wi-Fi names to apps with location permission. WifiNudge never uses or stores your location.",
 "ko":"macOS는 위치 권한이 있어야 주변 Wi-Fi 이름을 보여줘요. WifiNudge는 위치 자체를 사용하거나 저장하지 않아요.",
 "ja":"macOS は位置情報の許可がないアプリに周囲の Wi-Fi 名を見せません。WifiNudge が位置情報を使用・保存することはありません。",
 "zh-Hans":"macOS 只向拥有定位权限的应用显示附近的 Wi-Fi 名称。WifiNudge 不会使用或存储你的位置。",
}

def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")

for lang in ["en", "ko", "ja", "zh-Hans"]:
    d = os.path.join(ROOT, "Resources", f"{lang}.lproj"); os.makedirs(d, exist_ok=True)
    lines = []
    for k, v in T.items():
        val = v.get(lang, k if lang == "en" else v.get("en", k))
        lines.append(f'"{esc(k)}" = "{esc(val)}";')
    open(os.path.join(d, "Localizable.strings"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    s = esc(LOC[lang])
    open(os.path.join(d, "InfoPlist.strings"), "w", encoding="utf-8").write(
        "".join(f'"{k}" = "{s}";\n' for k in ["NSLocationUsageDescription", "NSLocationWhenInUseUsageDescription", "NSLocationAlwaysAndWhenInUseUsageDescription"]))
    print(lang, len(lines))
