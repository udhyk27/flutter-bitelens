import 'dart:io';

import 'package:bitelens/models/food_analysis.dart';
import 'package:bitelens/screens/profile_screen.dart';
import 'package:bitelens/screens/result_screen.dart';
import 'package:bitelens/screens/settings_screen.dart';
import 'package:bitelens/services/database_service.dart';
import 'package:bitelens/widgets/profile_nudge_banner.dart';
import 'package:bitelens/widgets/home_components.dart';
import 'package:bitelens/l10n/app_locale.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomeScreen({super.key, required this.cameras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? controller;
  bool _isInitialized = false;
  bool _cameraPermissionDenied = false;
  bool _isProfileSet = false;
  int _todayCalories = 0;
  double? _tdee;
  double _todayCarbs = 0, _todayProtein = 0, _todayFat = 0;
  double? _carbGoal, _proteinGoal, _fatGoal;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.cameras.isEmpty) {
      // 사용 가능한 카메라가 없는 기기 → 크래시 방지
      _cameraPermissionDenied = true;
    } else {
      _initCamera();
    }

    _checkProfileSet();
    _loadTodayStats();
  }

  void _initCamera() {
    final cam = CameraController(
      widget.cameras[0],
      ResolutionPreset.max,
      enableAudio: false,
    );
    controller = cam;
    cam
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() => _isInitialized = true);
        })
        .catchError((Object e) {
          if (!mounted) return;
          if (e is CameraException) {
            const deniedCodes = [
              'CameraAccessDenied',
              'CameraAccessDeniedWithoutPrompt',
              'CameraAccessRestricted',
              'AudioAccessDenied',
              'AudioAccessDeniedWithoutPrompt',
            ];
            if (deniedCodes.contains(e.code)) {
              setState(() => _cameraPermissionDenied = true);
              return;
            }
          }
          debugPrint('카메라 초기화 오류: $e');
        });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// 앱 생명주기에 맞춰 카메라 자원을 관리한다.
  /// OS가 백그라운드에서 카메라를 회수하므로, 비활성 시 해제하고 복귀 시
  /// 재초기화하지 않으면 복귀 후 프리뷰가 검은 화면으로 멈춘다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cam = controller;
    // 카메라를 못 쓰는 상태(권한 거부/무카메라)면 관여하지 않음
    if (_cameraPermissionDenied || widget.cameras.isEmpty) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (cam != null) {
        controller = null;
        _isInitialized = false;
        cam.dispose();
        if (mounted) setState(() {});
      }
    } else if (state == AppLifecycleState.resumed) {
      if (controller == null) _initCamera();
    }
  }

  Future<void> _openAppSettings() async {
    final uri = Platform.isIOS
        ? Uri.parse('app-settings:')
        : Uri.parse('package:com.aiid.bitelens.bitelens');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _checkProfileSet() async {
    final prefs = await SharedPreferences.getInstance();
    final height = prefs.getString('height') ?? '';
    final weight = prefs.getString('weight') ?? '';
    final age = prefs.getString('age') ?? '';
    if (!mounted) return;
    setState(
      () => _isProfileSet =
          height.isNotEmpty && weight.isNotEmpty && age.isNotEmpty,
    );
  }

  Future<void> _loadTodayStats() async {
    final prefs = await SharedPreferences.getInstance();
    final tdee = prefs.getDouble('tdee');
    final carbGoal = prefs.getDouble('carb_goal');
    final proteinGoal = prefs.getDouble('protein_goal');
    final fatGoal = prefs.getDouble('fat_goal');
    final now = DateTime.now();
    final history = await DatabaseHelper.instance.getAnalysisHistoryForDay(now);
    int todayCal = 0;
    double carbs = 0, protein = 0, fat = 0;
    for (final r in history) {
      final a = FoodAnalysis.parse(r['result'] as String);
      todayCal += a.calories ?? 0;
      carbs += a.carbs ?? 0;
      protein += a.protein ?? 0;
      fat += a.fat ?? 0;
    }
    if (!mounted) return;
    setState(() {
      _todayCalories = todayCal;
      _tdee = tdee;
      _todayCarbs = carbs;
      _todayProtein = protein;
      _todayFat = fat;
      _carbGoal = carbGoal;
      _proteinGoal = proteinGoal;
      _fatGoal = fatGoal;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'BITE LENS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 6,
          ),
        ),
        centerTitle: true,
        leading: Builder(
          builder: (context) => Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
              // 프로필 미설정 시 빨간 점
              if (!_isProfileSet)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Colors.deepOrange,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),

      drawer: _buildDrawer(),

      body: _cameraPermissionDenied
          ? CameraPermissionDeniedView(onOpenSettings: _openAppSettings)
          : _isInitialized
          ? LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxHeight < 700;
                final frameSize = (constraints.maxWidth * 0.68)
                    .clamp(190.0, isCompact ? 235.0 : 280.0)
                    .toDouble();
                final horizontalPadding = constraints.maxWidth < 360
                    ? 20.0
                    : 32.0;
                final hasTodaySummary = _todayCalories > 0 || _tdee != null;

                return Stack(
                  children: [
                    Positioned.fill(child: CameraPreview(controller!)),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 160,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.7),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 220,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.85),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment(0, isCompact ? -0.18 : -0.08),
                      child: HomeScanFrame(size: frameSize),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            0,
                            horizontalPadding,
                            isCompact ? 16 : 28,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hasTodaySummary && !isCompact)
                                  HomeTodayCalBanner(
                                    todayCalories: _todayCalories,
                                    tdee: _tdee,
                                    carbs: _todayCarbs,
                                    protein: _todayProtein,
                                    fat: _todayFat,
                                    carbGoal: _carbGoal,
                                    proteinGoal: _proteinGoal,
                                    fatGoal: _fatGoal,
                                  ),
                                if (hasTodaySummary && !isCompact)
                                  const SizedBox(height: 12),
                                Text(
                                  context.tr('음식을 프레임에 맞춰주세요'),
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 13,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                SizedBox(height: isCompact ? 16 : 24),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    HomeGalleryButton(onTap: _pickFromGallery),
                                    SizedBox(width: isCompact ? 24 : 36),
                                    ScaleTransition(
                                      scale: _pulseAnimation,
                                      child: HomeShutterButton(
                                        onTap: _takePicture,
                                      ),
                                    ),
                                    SizedBox(width: isCompact ? 24 : 36),
                                    const SizedBox(width: 56),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  context.tr('분석 결과는 참고용입니다'),
                                  style: TextStyle(
                                    color: Colors.white24,
                                    fontSize: 11,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            )
          : const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 1,
              ),
            ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF0F0F0F),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.deepOrange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.restaurant,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'BITE LENS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('AI 음식 분석기'),
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ],
              ),
            ),

            // 프로필 미설정 유도 배너
            if (!_isProfileSet)
              ProfileNudgeBanner(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ).then((_) {
                    _checkProfileSet();
                    _loadTodayStats();
                  }); // 돌아왔을 때 재확인
                },
              ),

            if (!_isProfileSet) const SizedBox(height: 8),

            HomeDrawerItem(
              icon: Icons.home_outlined,
              label: context.tr('홈'),
              onTap: () => Navigator.pop(context),
            ),
            HomeDrawerItem(
              icon: Icons.history_outlined,
              label: context.tr('분석 기록'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              },
            ),
            HomeDrawerItem(
              icon: Icons.person_outline,
              label: context.tr('내 프로필'),
              trailing: !_isProfileSet
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        context.tr('미설정'),
                        style: const TextStyle(
                          color: Colors.deepOrange,
                          fontSize: 11,
                        ),
                      ),
                    )
                  : null,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ).then((_) {
                  _checkProfileSet();
                  _loadTodayStats();
                });
              },
            ),
            HomeDrawerItem(
              icon: Icons.settings_outlined,
              label: context.tr('설정'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFromGallery() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultScreen(imagePath: image.path)),
    );
    _loadTodayStats();
  }

  Future<void> _takePicture() async {
    final cam = controller;
    if (cam == null || !cam.value.isInitialized || cam.value.isTakingPicture) {
      return;
    }
    try {
      final XFile image = await cam.takePicture();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultScreen(imagePath: image.path)),
      );
      _loadTodayStats();
    } catch (e) {
      debugPrint('촬영 오류: $e');
    }
  }
}
