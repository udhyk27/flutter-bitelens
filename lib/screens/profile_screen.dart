import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bitelens/l10n/app_locale.dart';
import '../services/database_service.dart';
import '../widgets/profile_components.dart';
import '../widgets/profile_metabolism_summary.dart';
import '../widgets/profile_macro_goals.dart';
import '../widgets/profile_weight_log_history.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _selectedGender = '남성';
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  String _selectedActivity = '보통 (주 3~5회 운동)';

  double? _bmi;
  double? _bmr;
  double? _tdee;
  String? _ageError;
  String? _heightError;
  String? _weightError;
  String? _weightLogError;

  String _selectedMacroPreset = '밸런스';
  double? _carbGoal; // g
  double? _proteinGoal; // g
  double? _fatGoal; // g

  // 프리셋별 칼로리 비율 [탄수화물, 단백질, 지방]
  final Map<String, List<double>> _macroPresets = {
    '밸런스': [0.50, 0.20, 0.30],
    '고단백': [0.40, 0.30, 0.30],
    '저탄수': [0.25, 0.35, 0.40],
  };

  List<Map<String, dynamic>> _weightLog = [];
  final _logWeightController = TextEditingController();

  final List<String> _activityOptions = [
    '거의 안 함 (사무직)',
    '가벼운 활동 (주 1~2회)',
    '보통 (주 3~5회 운동)',
    '활동적 (주 6~7회 운동)',
    '매우 활동적 (운동선수)',
  ];

  final Map<String, double> _activityMultiplier = {
    '거의 안 함 (사무직)': 1.2,
    '가벼운 활동 (주 1~2회)': 1.375,
    '보통 (주 3~5회 운동)': 1.55,
    '활동적 (주 6~7회 운동)': 1.725,
    '매우 활동적 (운동선수)': 1.9,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadWeightLog();
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _logWeightController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPreset = prefs.getString('macro_ratio');
    setState(() {
      _selectedGender = prefs.getString('gender') ?? '남성';
      _selectedActivity = prefs.getString('activity') ?? '보통 (주 3~5회 운동)';
      _ageController.text = prefs.getString('age') ?? '';
      _heightController.text = prefs.getString('height') ?? '';
      _weightController.text = prefs.getString('weight') ?? '';
      if (savedPreset != null && _macroPresets.containsKey(savedPreset)) {
        _selectedMacroPreset = savedPreset;
      }
    });
    _calculate();
    // 기존 사용자(매크로 목표 미저장)도 프로필 진입 시 목표가 저장되도록
    if (_tdee != null) await _saveBodyInfo();
  }

  Future<void> _loadWeightLog() async {
    final log = await DatabaseHelper.instance.getWeightLog();
    setState(() => _weightLog = log);
  }

  Future<void> _saveBodyInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gender', _selectedGender);
    await prefs.setString('age', _ageController.text);
    await prefs.setString('height', _heightController.text);
    await prefs.setString('weight', _weightController.text);
    await prefs.setString('activity', _selectedActivity);
    await prefs.setString('macro_ratio', _selectedMacroPreset);
    if (_tdee != null) await prefs.setDouble('tdee', _tdee!);
    if (_carbGoal != null) await prefs.setDouble('carb_goal', _carbGoal!);
    if (_proteinGoal != null) {
      await prefs.setDouble('protein_goal', _proteinGoal!);
    }
    if (_fatGoal != null) await prefs.setDouble('fat_goal', _fatGoal!);
  }

  String? _rangeError(String value, double min, double max, String message) {
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    return parsed == null || parsed < min || parsed > max ? message : null;
  }

  bool get _hasValidBodyInfo =>
      _rangeError(_ageController.text, 1, 120, '') == null &&
      _rangeError(_heightController.text, 50, 250, '') == null &&
      _rangeError(_weightController.text, 2, 400, '') == null;

  Future<void> _onBodyFieldChanged(String field, String value) async {
    setState(() {
      switch (field) {
        case 'age':
          _ageError = _rangeError(value, 1, 120, '1~120세 범위로 입력해주세요');
        case 'height':
          _heightError = _rangeError(value, 50, 250, '50~250cm 범위로 입력해주세요');
        case 'weight':
          _weightError = _rangeError(value, 2, 400, '2~400kg 범위로 입력해주세요');
      }
    });
    _calculate();
    if (_hasValidBodyInfo) await _saveBodyInfo();
  }

  void _calculate() {
    final age = double.tryParse(
      _ageController.text.trim().replaceAll(',', '.'),
    );
    final height = double.tryParse(
      _heightController.text.trim().replaceAll(',', '.'),
    );
    final weight = double.tryParse(
      _weightController.text.trim().replaceAll(',', '.'),
    );

    // 현실적 범위를 벗어난 입력은 계산하지 않음(극단값으로 인한 왜곡 방지)
    final valid =
        age != null &&
        height != null &&
        weight != null &&
        age >= 1 &&
        age <= 120 &&
        height >= 50 &&
        height <= 250 &&
        weight >= 2 &&
        weight <= 400;

    if (!valid) {
      setState(() {
        _bmi = null;
        _bmr = null;
        _tdee = null;
        _carbGoal = null;
        _proteinGoal = null;
        _fatGoal = null;
      });
      return;
    }

    final bmi = weight / ((height / 100) * (height / 100));
    final bmr = _selectedGender == '남성'
        ? 88.362 + (13.397 * weight) + (4.799 * height) - (5.677 * age)
        : 447.593 + (9.247 * weight) + (3.098 * height) - (4.330 * age);
    final multiplier = _activityMultiplier[_selectedActivity] ?? 1.55;
    final tdee = bmr * multiplier;

    final ratios = _macroPresets[_selectedMacroPreset] ?? _macroPresets['밸런스']!;

    setState(() {
      _bmi = bmi;
      _bmr = bmr;
      _tdee = tdee;
      // 칼로리 비율 → 그램 (탄·단 4kcal/g, 지방 9kcal/g)
      _carbGoal = tdee * ratios[0] / 4;
      _proteinGoal = tdee * ratios[1] / 4;
      _fatGoal = tdee * ratios[2] / 9;
    });
  }

  Future<void> _setMacroPreset(String preset) async {
    if (preset == _selectedMacroPreset) return;
    setState(() => _selectedMacroPreset = preset);
    _calculate();
    if (_hasValidBodyInfo) await _saveBodyInfo();
  }

  Future<void> _addWeightLog() async {
    final raw = _logWeightController.text.trim().replaceAll(',', '.');
    final val = double.tryParse(raw);
    if (val == null || val < 2 || val > 400) {
      setState(() => _weightLogError = '2~400kg 범위로 입력해주세요');
      return;
    }
    setState(() => _weightLogError = null);
    await DatabaseHelper.instance.insertWeight(val);
    _logWeightController.clear();
    await _loadWeightLog();
    // 현재 몸무게도 갱신
    _weightController.text = val.toString();
    _calculate();
    await _saveBodyInfo();
  }

  Future<void> _deleteWeightLog(int id) async {
    await DatabaseHelper.instance.deleteWeight(id);
    await _loadWeightLog();
  }

  @override
  Widget build(BuildContext context) {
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
            context.tr('MY PROFILE'),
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
              // 안내 배너
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.deepOrange.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.deepOrange.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.deepOrange,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr('입력한 정보를 기반으로 칼로리 분석 기준이 설정됩니다'),
                        style: TextStyle(
                          color: Colors.deepOrange,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ─── 신체 정보 ────────────────────────────────
              ProfileSectionHeader(title: context.tr('신체 정보')),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          color: Colors.white38,
                          size: 20,
                        ),
                        const SizedBox(width: 14),
                        Text(
                          context.tr('성별'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        GenderToggle(
                          value: _selectedGender,
                          onChanged: (val) async {
                            setState(() => _selectedGender = val);
                            _calculate();
                            if (_hasValidBodyInfo) await _saveBodyInfo();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ProfileHairLine(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: BodyInputField(
                            controller: _ageController,
                            label: context.tr('나이'),
                            unit: context.tr('세'),
                            errorText: _ageError == null
                                ? null
                                : context.tr(_ageError!),
                            onChanged: (value) =>
                                _onBodyFieldChanged('age', value),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BodyInputField(
                            controller: _heightController,
                            label: context.tr('키'),
                            unit: 'cm',
                            errorText: _heightError == null
                                ? null
                                : context.tr(_heightError!),
                            onChanged: (value) =>
                                _onBodyFieldChanged('height', value),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BodyInputField(
                            controller: _weightController,
                            label: context.tr('몸무게'),
                            unit: 'kg',
                            errorText: _weightError == null
                                ? null
                                : context.tr(_weightError!),
                            onChanged: (value) =>
                                _onBodyFieldChanged('weight', value),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ProfileHairLine(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.directions_run_outlined,
                          color: Colors.white38,
                          size: 20,
                        ),
                        const SizedBox(width: 14),
                        Text(
                          context.tr('활동량'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        DropdownButton<String>(
                          value: _selectedActivity,
                          dropdownColor: const Color(0xFF1A1A1A),
                          underline: const SizedBox(),
                          icon: const Icon(
                            Icons.chevron_right,
                            color: Colors.white24,
                            size: 18,
                          ),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                          items: _activityOptions
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(context.tr(e)),
                                ),
                              )
                              .toList(),
                          onChanged: (val) async {
                            if (val != null) {
                              setState(() => _selectedActivity = val);
                              _calculate();
                              if (_hasValidBodyInfo) await _saveBodyInfo();
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ─── BMI / BMR 결과 ───────────────────────────
              if (_bmi != null && _bmr != null && _tdee != null) ...[
                ProfileMetabolismSummary(bmi: _bmi!, bmr: _bmr!, tdee: _tdee!),

                ProfileMacroGoals(
                  presets: _macroPresets.keys.toList(),
                  selectedPreset: _selectedMacroPreset,
                  carbs: _carbGoal,
                  protein: _proteinGoal,
                  fat: _fatGoal,
                  onPresetSelected: _setMacroPreset,
                ),
                const SizedBox(height: 24),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.calculate_outlined,
                        color: Colors.white12,
                        size: 40,
                      ),
                      SizedBox(height: 12),
                      Text(
                        context.tr('신체 정보를 입력하면\nBMI와 기초대사량이 계산됩니다'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white24,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // ─── 몸무게 기록 ──────────────────────────────
              ProfileSectionHeader(title: context.tr('몸무게 기록')),
              const SizedBox(height: 12),

              // 입력 행
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF111111),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _weightLogError == null
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.deepOrange.withValues(alpha: 0.7),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          color: _weightLogError == null
                              ? Colors.white38
                              : Colors.deepOrange,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _logWeightController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: context.tr('오늘 몸무게 입력 (kg)'),
                              hintStyle: TextStyle(
                                color: Colors.white24,
                                fontSize: 14,
                              ),
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (_) {
                              if (_weightLogError != null) {
                                setState(() => _weightLogError = null);
                              }
                            },
                            onSubmitted: (_) => _addWeightLog(),
                          ),
                        ),
                        GestureDetector(
                          onTap: _addWeightLog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.deepOrange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              context.tr('기록'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_weightLogError != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 8),
                      child: Text(
                        context.tr(_weightLogError!),
                        style: const TextStyle(
                          color: Colors.deepOrange,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              ProfileWeightLogHistory(
                logs: _weightLog,
                onDelete: _deleteWeightLog,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
