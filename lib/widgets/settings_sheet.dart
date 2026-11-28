import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/tesbih_theme.dart';
import '../services/storage_service.dart';
import 'sheet_theme.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.strings,
    required this.theme,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.tapToCountEnabled,
    required this.patinaEnabled,
    required this.zenModeEnabled,
    required this.tiltLightEnabled,
    required this.volumeKeyCountEnabled,
    required this.lifetimeCount,
    required this.dailyCounts,
    required this.onChanged,
    this.onEnterPocketMode,
    this.onExportBackup,
    this.onImportBackup,
    this.onBackupFeedback,
  });

  final AppStrings strings;
  final TesbihTheme theme;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool tapToCountEnabled;
  final bool patinaEnabled;
  final bool zenModeEnabled;
  final bool tiltLightEnabled;
  final bool volumeKeyCountEnabled;
  final int lifetimeCount;
  final Map<String, int> dailyCounts;
  final void Function({
    required AppLanguage language,
    required bool soundEnabled,
    required bool hapticsEnabled,
    required bool tapToCountEnabled,
    required bool patinaEnabled,
    required bool zenModeEnabled,
    required bool tiltLightEnabled,
    required bool volumeKeyCountEnabled,
  }) onChanged;
  final VoidCallback? onEnterPocketMode;
  final Future<String> Function()? onExportBackup;
  final Future<bool> Function(String rawJson)? onImportBackup;
  final void Function(String message, {bool isError})? onBackupFeedback;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late AppLanguage _lang;
  late bool _sound;
  late bool _haptics;
  late bool _tapToCount;
  late bool _patina;
  late bool _zen;
  late bool _tilt;
  late bool _volumeKey;
  bool _showRestoreField = false;
  bool _busyBackup = false;
  String? _backupStatus;
  bool _backupIsError = false;
  final TextEditingController _restoreCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _lang = widget.strings.lang;
    _sound = widget.soundEnabled;
    _haptics = widget.hapticsEnabled;
    _tapToCount = widget.tapToCountEnabled;
    _patina = widget.patinaEnabled;
    _zen = widget.zenModeEnabled;
    _tilt = widget.tiltLightEnabled;
    _volumeKey = widget.volumeKeyCountEnabled;
  }

  @override
  void dispose() {
    _restoreCtrl.dispose();
    super.dispose();
  }

  Future<void> _copyBackup(AppStrings s) async {
    final exporter = widget.onExportBackup;
    if (exporter == null || _busyBackup) return;
    setState(() {
      _busyBackup = true;
      _backupStatus = null;
    });
    try {
      final jsonStr = await exporter();
      await Clipboard.setData(ClipboardData(text: jsonStr));
      if (!mounted) return;
      setState(() {
        _backupStatus = s.backupCopiedMsg;
        _backupIsError = false;
        _busyBackup = false;
      });
      widget.onBackupFeedback?.call(s.backupCopiedMsg, isError: false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _backupStatus = s.backupErrorMsg;
        _backupIsError = true;
        _busyBackup = false;
      });
      widget.onBackupFeedback?.call(s.backupErrorMsg, isError: true);
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text != null && mounted) {
        _restoreCtrl.text = data!.text!;
      }
    } catch (_) {}
  }

  Future<void> _applyRestore(AppStrings s) async {
    final importer = widget.onImportBackup;
    if (importer == null || _busyBackup) return;
    setState(() {
      _busyBackup = true;
      _backupStatus = null;
    });
    var ok = false;
    try {
      ok = await importer(_restoreCtrl.text);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _busyBackup = false;
      _backupStatus = ok ? s.backupRestoredMsg : s.backupErrorMsg;
      _backupIsError = !ok;
      if (ok) {
        _showRestoreField = false;
        _restoreCtrl.clear();
      }
    });
    widget.onBackupFeedback?.call(
      ok ? s.backupRestoredMsg : s.backupErrorMsg,
      isError: !ok,
    );
  }

  void _emit() {
    widget.onChanged(
      language: _lang,
      soundEnabled: _sound,
      hapticsEnabled: _haptics,
      tapToCountEnabled: _tapToCount,
      patinaEnabled: _patina,
      zenModeEnabled: _zen,
      tiltLightEnabled: _tilt,
      volumeKeyCountEnabled: _volumeKey,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(_lang);
    final t = widget.theme;
    final accent = ImameSheetTheme.softAccent(t);

    final now = DateTime.now();
    final todayKey = StorageService.dateKey(now);
    final todayCount = widget.dailyCounts[todayKey] ?? 0;
    final last7 = <int>[];
    var sevenDaySum = 0;
    for (var i = 6; i >= 0; i--) {
      final key = StorageService.dateKey(now.subtract(Duration(days: i)));
      final val = widget.dailyCounts[key] ?? 0;
      last7.add(val);
      sevenDaySum += val;
    }
    final maxBar = math.max(1, last7.reduce(math.max));
    final patinaPct =
        (_patina ? (widget.lifetimeCount / 500.0).clamp(0.0, 1.0) * 100 : 0.0)
            .round();

    return ImameSheetTheme.wrapFrostedSheet(
      accent: accent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ImameSheetTheme.grabHandle(),
              Row(
                children: [
                  Text(
                    s.settingsTitle,
                    style: TextStyle(
                      fontFamily: 'Marcellus',
                      fontSize: 12,
                      letterSpacing: 2.2,
                      color: accent,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close,
                      color: ImameSheetTheme.mutedInk,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Local OLED Dhikr & Patina Stats Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white.withValues(alpha: 0.03),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.18),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.statsTitle,
                      style: TextStyle(
                        fontFamily: 'Marcellus',
                        fontSize: 10,
                        letterSpacing: 1.8,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _StatMetric(
                          label: s.todayLabel,
                          value: '$todayCount',
                        ),
                        _StatMetric(
                          label: s.sevenDaysLabel,
                          value: '$sevenDaySum',
                        ),
                        _StatMetric(
                          label: s.lifetimeLabel,
                          value: '${widget.lifetimeCount}',
                        ),
                        _StatMetric(
                          label: s.patinaLevelLabel,
                          value: '%$patinaPct',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 26,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(7, (i) {
                          final frac = last7[i] / maxBar;
                          final isToday = i == 6;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: Container(
                                height: math.max(3.0, 24.0 * frac),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: isToday
                                      ? accent
                                      : ImameSheetTheme.mutedInk.withValues(
                                          alpha: last7[i] > 0 ? 0.55 : 0.16,
                                        ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: _patina
                            ? (widget.lifetimeCount / 500.0).clamp(0.0, 1.0)
                            : 0.0,
                        minHeight: 3,
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onEnterPocketMode != null) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onEnterPocketMode!();
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white.withValues(alpha: 0.03),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.22),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 20,
                          color: accent,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.pocketModeTitle,
                                style: const TextStyle(
                                  color: ImameSheetTheme.ivoryInk,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.pocketModeDesc,
                                style: const TextStyle(
                                  color: ImameSheetTheme.mutedInk,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: accent.withValues(alpha: 0.14),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            s.pocketModeStart,
                            style: const TextStyle(
                              fontFamily: 'Marcellus',
                              fontSize: 11,
                              letterSpacing: 1.0,
                              color: ImameSheetTheme.ivoryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (widget.onExportBackup != null &&
                  widget.onImportBackup != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white.withValues(alpha: 0.03),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.18),
                      width: 0.8,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.backupSectionTitle,
                        style: TextStyle(
                          fontFamily: 'Marcellus',
                          fontSize: 10,
                          letterSpacing: 1.8,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.backupDesc,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ImameSheetTheme.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  _busyBackup ? null : () => _copyBackup(s),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ImameSheetTheme.ivoryInk,
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.36),
                                  width: 0.8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                              ),
                              icon: Icon(
                                Icons.copy_all_outlined,
                                size: 16,
                                color: accent,
                              ),
                              label: Text(
                                s.backupCopyBtn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busyBackup
                                  ? null
                                  : () => setState(() {
                                        _showRestoreField = !_showRestoreField;
                                        _backupStatus = null;
                                      }),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ImameSheetTheme.ivoryInk,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  width: 0.8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                              ),
                              icon: const Icon(
                                Icons.restore_outlined,
                                size: 16,
                                color: ImameSheetTheme.ivoryInk,
                              ),
                              label: Text(
                                s.backupRestoreBtn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_showRestoreField) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _restoreCtrl,
                          minLines: 3,
                          maxLines: 5,
                          style: const TextStyle(
                            color: ImameSheetTheme.ivoryInk,
                            fontSize: 11.5,
                            fontFamily: 'monospace',
                          ),
                          decoration: InputDecoration(
                            hintText: s.backupHint,
                            hintStyle: TextStyle(
                              color: ImameSheetTheme.mutedInk
                                  .withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.04),
                            contentPadding: const EdgeInsets.all(10),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: accent),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _pasteFromClipboard,
                              child: Text(
                                s.backupPasteBtn,
                                style: TextStyle(fontSize: 12, color: accent),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: const Color(0xFF0A0C10),
                              ),
                              onPressed:
                                  _busyBackup ? null : () => _applyRestore(s),
                              child: Text(
                                s.backupApplyBtn,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (_backupStatus != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _backupStatus!,
                          style: TextStyle(
                            fontSize: 12,
                            color: _backupIsError
                                ? const Color(0xFFE07A7A)
                                : accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                s.languageLabel,
                style: const TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.8,
                  color: ImameSheetTheme.mutedInk,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: AppLanguage.values.map((l) {
                  final active = l == _lang;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: active,
                      showCheckmark: false,
                      label: Text(
                        l.label,
                        style: TextStyle(
                          fontSize: 12,
                          color: active
                              ? ImameSheetTheme.ivoryInk
                              : ImameSheetTheme.mutedInk,
                        ),
                      ),
                      backgroundColor: Colors.white.withValues(alpha: 0.04),
                      selectedColor: accent.withValues(alpha: 0.16),
                      side: BorderSide(
                        color: active
                            ? accent.withValues(alpha: 0.72)
                            : Colors.white.withValues(alpha: 0.12),
                        width: 0.8,
                      ),
                      onSelected: (_) {
                        setState(() => _lang = l);
                        _emit();
                      },
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.zenModeTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  s.zenModeDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _zen,
                onChanged: (v) {
                  setState(() => _zen = v);
                  _emit();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.tiltLightTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  s.tiltLightDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _tilt,
                onChanged: (v) {
                  setState(() => _tilt = v);
                  _emit();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.volumeKeyTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  s.volumeKeyDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _volumeKey,
                onChanged: (v) {
                  setState(() => _volumeKey = v);
                  _emit();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.tapToCountTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  s.tapToCountDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _tapToCount,
                onChanged: (v) {
                  setState(() => _tapToCount = v);
                  _emit();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.patinaTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  '${s.patinaDesc}\n${s.lifetimeStats(widget.lifetimeCount)}',
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _patina,
                onChanged: (v) {
                  setState(() => _patina = v);
                  _emit();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.soundTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  s.soundDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _sound,
                onChanged: (v) {
                  setState(() => _sound = v);
                  _emit();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: accent,
                title: Text(s.hapticsTitle,
                    style: const TextStyle(color: ImameSheetTheme.ivoryInk)),
                subtitle: Text(
                  s.hapticsDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                value: _haptics,
                onChanged: (v) {
                  setState(() => _haptics = v);
                  _emit();
                },
              ),
              const SizedBox(height: 8),
              Divider(
                color: Colors.white.withValues(alpha: 0.08),
                height: 18,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.privacy_tip_outlined,
                  color: accent,
                  size: 20,
                ),
                title: Text(
                  s.privacyPolicyTitle,
                  style: const TextStyle(color: ImameSheetTheme.ivoryInk),
                ),
                subtitle: Text(
                  s.privacyPolicyDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: ImameSheetTheme.mutedInk,
                  size: 18,
                ),
                onTap: () => _showPrivacyPolicyDialog(context, s, accent),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.description_outlined,
                  color: accent,
                  size: 20,
                ),
                title: Text(
                  s.openSourceLicensesTitle,
                  style: const TextStyle(color: ImameSheetTheme.ivoryInk),
                ),
                subtitle: Text(
                  s.openSourceLicensesDesc,
                  style: const TextStyle(
                    color: ImameSheetTheme.mutedInk,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: ImameSheetTheme.mutedInk,
                  size: 18,
                ),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'İmame',
                  applicationVersion: '1.0.0',
                  applicationLegalese: '© 2026 İmame',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.privacyFooter,
                style: TextStyle(
                  fontFamily: 'Marcellus',
                  fontSize: 10,
                  letterSpacing: 1.4,
                  color: ImameSheetTheme.mutedInk.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPrivacyPolicyDialog(
    BuildContext context,
    AppStrings s,
    Color accent,
  ) {
    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF101310),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: accent.withValues(alpha: 0.30)),
        ),
        title: Text(
          s.privacyPolicyTitle,
          style: TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 15,
            color: accent,
          ),
        ),
        content: SelectableText(
          s.privacyPolicyBody,
          style: const TextStyle(
            color: ImameSheetTheme.ivoryInk,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: AppStrings.privacyPolicyUrl),
              );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              widget.onBackupFeedback?.call(
                s.privacyUrlCopiedMsg,
                isError: false,
              );
            },
            child: Text(
              s.copyPrivacyUrlBtn,
              style: TextStyle(color: accent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(
              s.closeLabel,
              style: const TextStyle(color: ImameSheetTheme.mutedInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  const _StatMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'CormorantGaramond',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ImameSheetTheme.ivoryInk,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Marcellus',
            fontSize: 9.5,
            letterSpacing: 1.0,
            color: ImameSheetTheme.mutedInk,
          ),
        ),
      ],
    );
  }
}
