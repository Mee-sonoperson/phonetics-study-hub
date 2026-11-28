// =============================================================================
// settings_screen.dart - 設定
//   名前 / 1日の目標 / 週の目標 / Content URL(管理者が置いた content.json の場所)
//   + 管理者向けガイド(どこに何をアップすればいいか)
// =============================================================================

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_data.dart';
import '../helpers.dart';
import 'file_saver.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final nameCtrl =
      TextEditingController(text: context.read<AppData>().userName);
  late final idCtrl =
      TextEditingController(text: context.read<AppData>().studentId);
  late final classCtrl =
      TextEditingController(text: context.read<AppData>().className);
  late final urlCtrl =
      TextEditingController(text: context.read<AppData>().contentUrl);

  @override
  void dispose() {
    nameCtrl.dispose();
    idCtrl.dispose();
    classCtrl.dispose();
    urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>();
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---- プロフィール ----
            const SectionTitle('プロフィール'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: '名前',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      onChanged: (v) => data.saveSettings(name: v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: idCtrl,
                      decoration: const InputDecoration(
                        labelText: '学籍番号（必須）',
                        hintText: 'e.g. S2026-0142',
                        prefixIcon: Icon(Icons.badge_outlined),
                        helperText:
                            '先生から受け取った番号です。提出物とつなぐために必要です。',
                      ),
                      onChanged: (v) => data.saveSettings(studentIdValue: v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: classCtrl,
                      decoration: const InputDecoration(
                        labelText: 'クラス・コース',
                        hintText: '例：音声学 2026年度 後期',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                      onChanged: (v) =>
                          data.saveSettings(classNameValue: v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ---- 目標 ----
            const SectionTitle('目標'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('1日の目標：${data.dailyGoalMinutes}分',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Slider(
                      value: data.dailyGoalMinutes.toDouble(),
                      min: 10,
                      max: 180,
                      divisions: 17,
                      activeColor: kPrimary,
                      onChanged: (v) =>
                          data.saveSettings(dailyGoal: v.round()),
                    ),
                    Text('1週間の目標：${data.weeklyGoalDays}日',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Slider(
                      value: data.weeklyGoalDays.toDouble(),
                      min: 1,
                      max: 7,
                      divisions: 6,
                      activeColor: kPrimary,
                      onChanged: (v) =>
                          data.saveSettings(weeklyDays: v.round()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ---- コンテンツURL ----
            const SectionTitle('教材の読み込み先'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '先生から content.json のリンクを指定された場合だけ入力します。ふだんは空欄のままで、教材シートから読み込みます。',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlCtrl,
                      decoration: const InputDecoration(
                        labelText: '教材の URL（任意）',
                        hintText: 'https://.../content.json',
                        prefixIcon: Icon(Icons.link),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              await data.saveSettings(url: urlCtrl.text.trim());
                              await data.syncContent();
                              if (context.mounted) {
                                showMessage(context, data.lastSyncMessage);
                              }
                            },
                            icon: const Icon(Icons.sync),
                            label: const Text('保存して更新'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('前回：${data.lastSyncMessage}',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ---- 学習データの書き出し ----
            const SectionTitle('自分の学習データ'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'このアプリでの学習（学習記録・下書き・用語の確認・提出物）を1つの JSON ファイルに書き出します。'
                      '先生への提出や、自分のふり返りに使えます。',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          height: 1.5),
                    ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Tag('学習記録 ${data.logs.length}件', color: kFlame),
                      Tag('下書き ${data.drafts.length}件', color: kPrimary),
                      Tag('用語の確認 ${data.helperLogs.length}回',
                          color: kSecondary),
                      Tag('提出物 ${data.submissions.length}件',
                          color: kGreen),
                    ]),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final json = data.exportAllAsJson();
                          final name =
                              'phonetics_data_${DateTime.now().toIso8601String().substring(0, 10)}.json';
                          openOrSaveFile(context, name,
                              Uint8List.fromList(utf8.encode(json)));
                        },
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('学習データを書き出す（JSON）'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ---- 管理者ガイド ----
            const SectionTitle('先生・管理者の方へ'),
            Card(
              child: ExpansionTile(
                leading: const IconBox(Icons.admin_panel_settings_outlined,
                    color: kSecondary),
                title: const Text('授業とお知らせの載せ方',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('教材をどこに入れるか'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: const [AdminGuide()],
              ),
            ),
            const SizedBox(height: 16),

            // ---- リセット ----
            Card(
              child: ListTile(
                leading: const Icon(Icons.restart_alt, color: kRed),
                title: const Text('すべての学習データを消す'),
                subtitle: const Text(
                    '学習記録・提出物・進み具合を削除します'),
                onTap: () async {
                  if (await confirmDelete(context, 'すべての学習データ') &&
                      context.mounted) {
                    await data.resetAll();
                    if (context.mounted) showMessage(context, 'データを消しました');
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text('音声学 Study Hub v1.0',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 管理者向けの説明(アプリ内に表示)
class AdminGuide extends StatelessWidget {
  const AdminGuide({super.key});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 13, height: 1.6, color: Colors.grey.shade800);
    final bold = style.copyWith(fontWeight: FontWeight.w700, color: kTextDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('1. 教材はどこにあるか', style: bold),
        Text(
          '学生に見えるもの（授業・課題・テスト・お知らせ・用語）は、すべて Google スプレッドシート「PhoneticsStudyHub_教材入力シート」から読み込みます。'
          'シートを書き換えると、アプリを開き直したときに反映されます。',
          style: style,
        ),
        const SizedBox(height: 10),
        Text('2. 授業を追加する', style: bold),
        Text(
          '• 動画を YouTube（限定公開）にアップして、URL を lessons の videoUrl に貼る。\n'
          '• 1回の流れは steps タブに1行ずつ書く（聞いてみよう・動画・確認クイズ・聞き比べ・発音練習・レポート・発表）。\n'
          '• notices に relatedLessonId 付きで1行足すと、学生にお知らせが出る。',
          style: style,
        ),
        const SizedBox(height: 10),
        Text('3. 課題・テストを追加する', style: bold),
        Text(
          '• assignments に1行。type は「宿題」か「テスト」。\n'
          '• submitType：pdf / audio / image / any / none / essay（essay＝アプリでレポートを書き、音読を録音）。\n'
          '• 提出物は学生のポートフォリオに保存される。',
          style: style,
        ),
        const SizedBox(height: 10),
        Text('4. 用語（vocabulary）', style: bold),
        Text(
          '「用語」タブと「聞いてみよう」は、vocabulary に登録した語だけを表示する。'
          'hint には思い出す手がかりだけを書き、答えや例は書かない。',
          style: style,
        ),
        const SizedBox(height: 10),
        Text('5. 守ること', style: bold),
        Text(
          '• id は一度決めたら変えない（学生の記録が切れる）。\n'
          '• 日付は 2026-12-10 または 2026-12-10 23:59 の形。\n'
          '• シートは「リンクを知っている全員が閲覧可」にしておく。学生の名前や成績はシートに書かない。',
          style: style,
        ),
      ],
    );
  }
}
