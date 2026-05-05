import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'languages.dart';
import 'translate_service.dart';

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key});

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();

  String _sourceLang = 'auto';
  String _targetLang = 'ta'; // Tamil default

  String _translatedText = '';
  String? _detectedLang;
  bool _isTranslating = false;
  String _errorMessage = '';

  late final AnimationController _swapController;
  late final Animation<double> _swapRotation;

  final List<MapEntry<String, String>> _sourceEntries = [
    const MapEntry('auto', 'Detect Language'),
    ...kSortedLanguages,
  ];

  @override
  void initState() {
    super.initState();
    _swapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _swapRotation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _swapController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocus.dispose();
    _swapController.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isTranslating = true;
      _errorMessage = '';
      _translatedText = '';
      _detectedLang = null;
    });

    try {
      final result = await TranslateService.translate(
        text: text,
        sourceLang: _sourceLang,
        targetLang: _targetLang,
      );
      if (mounted) {
        setState(() {
          _translatedText = result.translatedText;
          _detectedLang = result.detectedSourceLang;
          _isTranslating = false;
        });
      }
    } on TranslationException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isTranslating = false;
        });
      }
    }
  }

  void _swapLanguages() {
    if (_sourceLang == 'auto') return;

    _swapController.forward(from: 0);

    setState(() {
      final prev = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = prev;

      if (_translatedText.isNotEmpty) {
        _inputController.text = _translatedText;
        _translatedText = '';
        _detectedLang = null;
      }
    });
  }

  void _clearAll() {
    setState(() {
      _inputController.clear();
      _translatedText = '';
      _detectedLang = null;
      _errorMessage = '';
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Copied to clipboard'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _showLanguagePicker({
    required String currentCode,
    required bool isSource,
  }) async {
    final entries = isSource ? _sourceEntries : kSortedLanguages;
    final searchController = TextEditingController();
    List<MapEntry<String, String>> filtered = List.from(entries);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModal) {
          void onSearch(String q) {
            setModal(() {
              filtered = entries
                  .where((e) =>
                      e.value.toLowerCase().contains(q.toLowerCase()) ||
                      e.key.toLowerCase().contains(q.toLowerCase()))
                  .toList();
            });
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            builder: (_, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    // Handle
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Text(
                            isSource ? 'Source Language' : 'Target Language',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${entries.length} languages',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Search bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: searchController,
                        onChanged: onSearch,
                        autofocus: true,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search languages…',
                          hintStyle: const TextStyle(
                              color: AppColors.textMuted, fontSize: 14),
                          prefixIcon: const Icon(Icons.search_rounded,
                              color: AppColors.textMuted, size: 20),
                          filled: true,
                          fillColor: AppColors.surface2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Language list
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final entry = filtered[i];
                          final isSelected = entry.key == currentCode;
                          return InkWell(
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                if (isSource) {
                                  _sourceLang = entry.key;
                                } else {
                                  _targetLang = entry.key;
                                }
                                _translatedText = '';
                                _detectedLang = null;
                                _errorMessage = '';
                              });
                            },
                            child: Container(
                              color: isSelected
                                  ? AppColors.accent.withOpacity(0.12)
                                  : Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 13),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.value,
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: isSelected
                                            ? AppColors.accent
                                            : AppColors.textPrimary,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  if (isSelected) ...[
                                    const SizedBox(width: 8),
                                    const Icon(Icons.check_rounded,
                                        size: 16, color: AppColors.accent),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildLanguageBar(),
                    const SizedBox(height: 14),
                    _buildInputCard(),
                    const SizedBox(height: 12),
                    _buildTranslateButton(),
                    if (_errorMessage.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildErrorBanner(),
                    ],
                    if (_translatedText.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _buildOutputCard(),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface1,
        border: Border(
          bottom: BorderSide(color: AppColors.outline, width: 1),
        ),
      ),
      child: Row(
        children: [
          // App icon + title
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.translate_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Google Translate',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                '${kAllLanguages.length} languages · Online',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Online indicator
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppColors.success.withOpacity(0.3), width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                const Text(
                  'Online',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageBar() {
    final sourceName = _sourceLang == 'auto'
        ? 'Detect Language'
        : (kAllLanguages[_sourceLang] ?? _sourceLang);
    final targetName = kAllLanguages[_targetLang] ?? _targetLang;
    final canSwap = _sourceLang != 'auto';

    return Row(
      children: [
        // Source
        Expanded(
          child: _LanguagePill(
            label: sourceName,
            onTap: () => _showLanguagePicker(
                currentCode: _sourceLang, isSource: true),
            isAuto: _sourceLang == 'auto',
          ),
        ),

        // Swap button
        const SizedBox(width: 8),
        GestureDetector(
          onTap: canSwap ? _swapLanguages : null,
          child: AnimatedBuilder(
            animation: _swapRotation,
            builder: (_, child) => Transform.rotate(
              angle: _swapRotation.value * 3.14159,
              child: child,
            ),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: canSwap ? AppColors.surface2 : AppColors.surface1,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outline),
              ),
              child: Icon(
                Icons.swap_horiz_rounded,
                size: 20,
                color: canSwap ? AppColors.textSecondary : AppColors.outline,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Target
        Expanded(
          child: _LanguagePill(
            label: targetName,
            onTap: () => _showLanguagePicker(
                currentCode: _targetLang, isSource: false),
          ),
        ),
      ],
    );
  }

  Widget _buildInputCard() {
    final hasText = _inputController.text.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _inputFocus.hasFocus
              ? AppColors.accent.withOpacity(0.5)
              : AppColors.outline,
          width: _inputFocus.hasFocus ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 0),
            child: Row(
              children: [
                Text(
                  _sourceLang == 'auto'
                      ? 'Enter text'
                      : (kAllLanguages[_sourceLang] ?? ''),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                if (hasText) ...[
                  _IconButton(
                    icon: Icons.copy_rounded,
                    onTap: () => _copyToClipboard(_inputController.text),
                    tooltip: 'Copy',
                  ),
                  const SizedBox(width: 4),
                  _IconButton(
                    icon: Icons.close_rounded,
                    onTap: _clearAll,
                    tooltip: 'Clear',
                  ),
                ],
              ],
            ),
          ),

          // Text field
          TextField(
            controller: _inputController,
            focusNode: _inputFocus,
            maxLines: 6,
            minLines: 4,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textPrimary,
              height: 1.55,
            ),
            decoration: const InputDecoration(
              hintText: 'Enter text to translate…',
              hintStyle: TextStyle(
                color: AppColors.textMuted,
                fontSize: 15,
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.fromLTRB(14, 8, 14, 14),
            ),
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.newline,
          ),

          // Character count
          if (hasText)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Text(
                '${_inputController.text.length} characters',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTranslateButton() {
    final enabled =
        !_isTranslating && _inputController.text.trim().isNotEmpty;

    return SizedBox(
      height: 52,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: enabled
              ? const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: enabled ? null : AppColors.surface2,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: enabled ? _translate : null,
            borderRadius: BorderRadius.circular(14),
            child: Center(
              child: _isTranslating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.translate_rounded,
                          size: 18,
                          color: enabled
                              ? Colors.white
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Translate',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: enabled
                                ? Colors.white
                                : AppColors.textMuted,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded,
              size: 16, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.error, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutputCard() {
    final targetName = kAllLanguages[_targetLang] ?? _targetLang;
    String detectedLabel = '';
    if (_detectedLang != null && _sourceLang == 'auto') {
      detectedLabel = kAllLanguages[_detectedLang] ?? _detectedLang!;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.outline),
              ),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targetName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (detectedLabel.isNotEmpty)
                      Text(
                        'Detected: $detectedLabel',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                _IconButton(
                  icon: Icons.copy_rounded,
                  onTap: () => _copyToClipboard(_translatedText),
                  tooltip: 'Copy translation',
                  tinted: true,
                ),
              ],
            ),
          ),

          // Translated text
          Padding(
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              _translatedText,
              style: const TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
                height: 1.6,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isAuto;

  const _LanguagePill({
    required this.label,
    required this.onTap,
    this.isAuto = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isAuto
              ? AppColors.accent.withOpacity(0.1)
              : AppColors.surface2,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isAuto
                ? AppColors.accent.withOpacity(0.4)
                : AppColors.outline,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isAuto ? AppColors.accent : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: isAuto ? AppColors.accent : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool tinted;

  const _IconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.tinted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 17,
            color: tinted ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

abstract class AppColors {
  static const background = Color(0xFF0F1117);
  static const surface1 = Color(0xFF1A1D27);
  static const surface2 = Color(0xFF22263A);
  static const outline = Color(0xFF2D3148);

  static const textPrimary = Color(0xFFEEF0F8);
  static const textSecondary = Color(0xFF8B90A8);
  static const textMuted = Color(0xFF555A72);

  static const accent = Color(0xFF4B7BF5);
  static const success = Color(0xFF34D399);
  static const error = Color(0xFFFF6B6B);
}
