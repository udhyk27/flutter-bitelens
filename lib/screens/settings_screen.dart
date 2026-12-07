import 'package:bitelens/screens/webview_screen.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/export_service.dart';
import '../l10n/app_locale.dart';
import '../widgets/settings_components.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _saveHistory = true; // 분석 기록 저장
  bool _detailedAnalysis = false; // 상세 분석
  String _selectedLanguage = '한국어';
  String _appLanguage = 'ko';

  String get _appLanguageName => switch (_appLanguage) {
    'en' => 'English',
    'ja' => '日本語',
    _ => '한국어',
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // 불러오기
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _saveHistory = prefs.getBool('save_history') ?? true;
      _detailedAnalysis = prefs.getBool('detailed_analysis') ?? false;
      _selectedLanguage = prefs.getString('response_language') ?? '한국어';
      _appLanguage = prefs.getString('app_language') ?? 'ko';
    });
  }

  // 저장
  Future<void> _saveSetting(String key, bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, val);
  }

  @override
  Widget build(BuildContext context) {
    final privacyUrl = Api().privacyUrl;
    final termsUrl = Api().termsUrl;
    final hasPrivacyUrl = _isWebUrl(privacyUrl);
    final hasTermsUrl = _isWebUrl(termsUrl);

    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            context.tr('SETTINGS'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 6,
            ),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 앱 정보 카드
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.deepOrange,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.restaurant,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BITE LENS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '${context.tr('Version')} ${Api().appVersion}',
                          style: TextStyle(color: Colors.white30, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // 분석 설정
              SettingsSectionHeader(title: context.tr('분석 설정')),
              const SizedBox(height: 12),
              SettingsCard(
                children: [
                  SettingsToggleItem(
                    icon: Icons.history_outlined,
                    title: context.tr('분석 기록 저장'),
                    subtitle: context.tr('분석 결과를 기기에 저장합니다'),
                    value: _saveHistory,
                    onChanged: (val) async {
                      setState(() => _saveHistory = val);
                      await _saveSetting('save_history', val); // 기기 저장
                    },
                  ),
                  SettingsDivider(),
                  SettingsToggleItem(
                    icon: Icons.hd_outlined,
                    title: context.tr('상세분석'),
                    subtitle: context.tr('응답이 느려질 수 있습니다'),
                    value: _detailedAnalysis,
                    onChanged: (val) async {
                      setState(() => _detailedAnalysis = val);
                      await _saveSetting('detailed_analysis', val); // 저장
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 언어 설정
              SettingsSectionHeader(title: context.tr('언어')),
              const SizedBox(height: 12),
              SettingsCard(
                children: [
                  SettingsSelectItem(
                    icon: Icons.language_outlined,
                    title: context.tr('앱 언어'),
                    value: _appLanguageName,
                    options: const ['한국어', 'English', '日本語'],
                    onChanged: (val) async {
                      final code = languageCodeForName(val);
                      setState(() => _appLanguage = code);
                      appLocale.value = localeForLanguage(code);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('app_language', code);
                    },
                  ),
                  SettingsDivider(),
                  SettingsSelectItem(
                    icon: Icons.translate,
                    title: context.tr('응답 언어'),
                    value: _selectedLanguage,
                    options: ['한국어', 'English', '日本語'],
                    onChanged: (val) async {
                      setState(() => _selectedLanguage = val);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('response_language', val);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.white30,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(
                              '앱 언어는 메뉴와 버튼에 적용되고, 응답 언어는 AI 음식 분석 설명에 적용돼요.',
                            ),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 데이터
              SettingsSectionHeader(title: context.tr('데이터')),
              const SizedBox(height: 12),
              SettingsCard(
                children: [
                  SettingsActionItem(
                    icon: Icons.file_download_outlined,
                    title: context.tr('데이터 내보내기 (CSV)'),
                    subtitle: context.tr('분석 기록을 CSV 파일로 공유'),
                    onTap: _exportCsv,
                  ),
                  SettingsDivider(),
                  SettingsActionItem(
                    icon: Icons.delete_sweep_outlined,
                    title: context.tr('분석 기록 전체 삭제'),
                    titleColor: Colors.red.shade300,
                    iconColor: Colors.red.shade300,
                    onTap: () => _showClearHistoryDialog(),
                  ),
                  SettingsDivider(),
                  SettingsActionItem(
                    icon: Icons.delete_forever_outlined,
                    title: context.tr('앱 데이터 전체 삭제'),
                    subtitle: context.tr('프로필, 체중 기록, 분석 기록, 설정을 모두 삭제'),
                    titleColor: Colors.red.shade300,
                    iconColor: Colors.red.shade300,
                    onTap: () => _showClearAllDataDialog(),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 앱 정보
              SettingsSectionHeader(title: context.tr('앱 정보')),
              const SizedBox(height: 12),
              SettingsCard(
                children: [
                  SettingsActionItem(
                    icon: Icons.description_outlined,
                    title: context.tr('개인정보 처리방침'),
                    subtitle: hasPrivacyUrl ? null : context.tr('링크를 준비 중이에요'),
                    onTap: hasPrivacyUrl
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WebViewScreen(
                                  url: privacyUrl,
                                  title: context.tr('개인정보 처리방침'),
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                  SettingsDivider(),
                  SettingsActionItem(
                    icon: Icons.policy_outlined,
                    title: context.tr('이용약관'),
                    subtitle: hasTermsUrl ? null : context.tr('링크를 준비 중이에요'),
                    onTap: hasTermsUrl
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WebViewScreen(
                                  url: termsUrl,
                                  title: context.tr('이용약관'),
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                  SettingsDivider(),
                  SettingsActionItem(
                    icon: Icons.info_outline,
                    title: context.tr('오픈소스 라이선스'),
                    onTap: () {
                      showLicensePage(
                        context: context,
                        applicationName: 'BiteLens',
                        applicationVersion: Api().appVersion,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    final exportSubject = context.tr('BiteLens 분석 기록');
    final rows = await DatabaseHelper.instance.getAnalysisHistory();
    if (!mounted) return;

    if (rows.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(context.tr('내보낼 기록이 없어요'))),
      );
      return;
    }

    try {
      final csv = ExportService.buildHistoryCsv(rows);
      final fileName = ExportService.defaultFileName(DateTime.now());
      final file = await ExportService.writeCsvToTemp(csv, fileName);
      await Share.shareXFiles([
        XFile(file.path, mimeType: 'text/csv'),
      ], subject: exportSubject);
    } catch (e) {
      debugPrint('CSV 내보내기 오류: $e');
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(context.tr('내보내기 중 오류가 발생했습니다.'))),
      );
    }
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          context.tr('기록 전체 삭제'),
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        content: Text(
          context.tr('모든 분석 기록이 삭제됩니다.\n이 작업은 되돌릴 수 없어요.'),
          style: TextStyle(color: Colors.white54, fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.tr('취소'),
              style: const TextStyle(color: Colors.white38),
            ),
          ),
          TextButton(
            onPressed: () async {
              // async gap 이후 context 사용을 피하려 Navigator를 미리 캡처
              final navigator = Navigator.of(context);
              await DatabaseHelper.instance.clearAll();
              navigator.pop();
            },
            child: Text(
              context.tr('삭제'),
              style: TextStyle(color: Colors.red.shade300),
            ),
          ),
        ],
      ),
    );
  }

  void _showClearAllDataDialog() {
    final clearedMessage = context.tr('모든 앱 데이터를 삭제했어요.');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          context.tr('앱 데이터 전체 삭제'),
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        content: Text(
          context.tr(
            '분석 사진과 기록, 체중 기록, 프로필, 앱 설정이 모두 삭제됩니다.\n이 작업은 되돌릴 수 없어요.',
          ),
          style: TextStyle(color: Colors.white54, fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.tr('취소'),
              style: const TextStyle(color: Colors.white38),
            ),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(this.context);
              await _clearAllUserData();
              if (!mounted) return;
              navigator.pop();
              messenger.showSnackBar(SnackBar(content: Text(clearedMessage)));
            },
            child: Text(
              context.tr('모두 삭제'),
              style: TextStyle(color: Colors.red.shade300),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllUserData() async {
    await DatabaseHelper.instance.clearAllUserData();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    setState(() {
      _saveHistory = true;
      _detailedAnalysis = false;
      _selectedLanguage = '한국어';
      _appLanguage = 'ko';
    });
    appLocale.value = const Locale('ko');
  }

  bool _isWebUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }
}
