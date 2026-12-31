import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class VanepPalette extends ThemeExtension<VanepPalette> with Equatable {
  const VanepPalette({
    required this.surface,
    required this.card,
    required this.raisedSurface,
    required this.iconSurface,
    required this.brandCard,
    required this.brandCardSheen,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.avatarPlaceholder,
    required this.danger,
    required this.dangerSurface,
    required this.dangerBorder,
    required this.dangerText,
    required this.warning,
    required this.warningSurface,
    required this.warningSurfaceSoft,
    required this.warningBorder,
    required this.warningText,
    required this.warningInk,
    required this.infoSurface,
    required this.infoBorder,
    required this.infoInk,
    required this.infoText,
    required this.disabledSurface,
    required this.disabledText,
    required this.action,
    required this.actionSurface,
    required this.actionHalo,
    required this.actionTint,
    required this.actionBorder,
    required this.onAction,
    required this.success,
    required this.successSurface,
    required this.successBorder,
    required this.successText,
    required this.inputBorder,
    required this.cardBorder,
    required this.placeholder,
    required this.avatarAmberSurface,
    required this.avatarAmberText,
    required this.avatarBlueSurface,
    required this.avatarBlueText,
    required this.avatarGreenSurface,
    required this.avatarGreenText,
    required this.avatarGraySurface,
    required this.avatarGrayText,
    required this.scheduleEmpty,
    required this.schedulePartTime,
    required this.scheduleFullTime,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.deckNear,
    required this.deckFar,
    required this.deckDot,
    required this.shadow,
    required this.mapGround,
    required this.mapStreet,
    required this.illustrationShadow,
    required this.illustrationNavy,
    required this.illustrationInk,
  });

  final Color surface;
  final Color card;
  final Color raisedSurface;
  final Color iconSurface;
  final Color brandCard;
  final Color brandCardSheen;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color avatarPlaceholder;
  final Color danger;
  final Color dangerSurface;
  final Color dangerBorder;
  final Color dangerText;
  final Color warning;
  final Color warningSurface;
  final Color warningSurfaceSoft;
  final Color warningBorder;
  final Color warningText;
  final Color warningInk;
  final Color infoSurface;
  final Color infoBorder;
  final Color infoInk;
  final Color infoText;
  final Color disabledSurface;
  final Color disabledText;
  final Color action;
  final Color actionSurface;
  final Color actionHalo;
  final Color actionTint;
  final Color actionBorder;
  final Color onAction;
  final Color success;
  final Color successSurface;
  final Color successBorder;
  final Color successText;
  final Color inputBorder;
  final Color cardBorder;
  final Color placeholder;
  final Color avatarAmberSurface;
  final Color avatarAmberText;
  final Color avatarBlueSurface;
  final Color avatarBlueText;
  final Color avatarGreenSurface;
  final Color avatarGreenText;
  final Color avatarGraySurface;
  final Color avatarGrayText;
  final Color scheduleEmpty;
  final Color schedulePartTime;
  final Color scheduleFullTime;
  final Color skeletonBase;
  final Color skeletonHighlight;
  // The cards behind the front one of a VanepCardDeck.
  final Color deckNear;
  final Color deckFar;
  final Color deckDot;
  final Color shadow;
  final Color mapGround;
  final Color mapStreet;
  final Color illustrationShadow;
  final Color illustrationNavy;
  final Color illustrationInk;

  static const VanepPalette light = VanepPalette(
    surface: Color(0xFFF4F6F8),
    card: Color(0xFFFFFFFF),
    raisedSurface: Color(0xFFFFFFFF),
    iconSurface: Color(0xFFF1F4F7),
    brandCard: Color(0xFF022856),
    brandCardSheen: Color(0xFF5AA0FF),
    textPrimary: Color(0xFF0B2038),
    textSecondary: Color(0xFF6B7A8C),
    textMuted: Color(0xFF9AA7B4),
    divider: Color(0xFFE1E7ED),
    avatarPlaceholder: Color(0xFFE8EAED),
    danger: Color(0xFFC4564A),
    dangerSurface: Color(0xFFFDF3F2),
    dangerBorder: Color(0xFFF0CDC8),
    dangerText: Color(0xFFB3443A),
    warning: Color(0xFFC98A1F),
    warningSurface: Color(0xFFFBF0DA),
    warningSurfaceSoft: Color(0xFFFFFAEE),
    warningBorder: Color(0xFFF1DDB3),
    warningText: Color(0xFF8A5A00),
    warningInk: Color(0xFF5C3D00),
    infoSurface: Color(0xFFEEF5FD),
    infoBorder: Color(0xFFC9DDF5),
    infoInk: Color(0xFF0A3F7A),
    infoText: Color(0xFF3B5470),
    disabledSurface: Color(0xFFE7EBEF),
    disabledText: Color(0xFF5A6878),
    action: Color(0xFF0B6BD3),
    actionSurface: Color(0x140B6BD3),
    actionHalo: Color(0x2E0B6BD3),
    actionTint: Color(0xFFF5F9FE),
    actionBorder: Color(0xFFB9D3F2),
    onAction: Color(0xFFFFFFFF),
    success: Color(0xFF1E8E5A),
    successSurface: Color(0x1A1E8E5A),
    successBorder: Color(0xFFC6E6D3),
    successText: Color(0xFF187A4C),
    inputBorder: Color(0xFFDFE3E7),
    cardBorder: Color(0xFFE4E5E7),
    placeholder: Color(0xFF9AA0A6),
    avatarAmberSurface: Color(0xFFFBF0DA),
    avatarAmberText: Color(0xFF8A5A00),
    avatarBlueSurface: Color(0xFFDCE6F5),
    avatarBlueText: Color(0xFF022856),
    avatarGreenSurface: Color(0xFFE3F3EA),
    avatarGreenText: Color(0xFF187A4C),
    avatarGraySurface: Color(0xFFEDF0F3),
    avatarGrayText: Color(0xFF4A5867),
    scheduleEmpty: Color(0xFFE7EBEF),
    schedulePartTime: Color(0xFF0B6BD3),
    scheduleFullTime: Color(0xFF022856),
    skeletonBase: Color(0xFFE6EAEF),
    skeletonHighlight: Color(0xFFF5F7F9),
    deckNear: Color(0xFFC9DEF6),
    deckFar: Color(0xFFE1EDFA),
    deckDot: Color(0xFFBCC7D2),
    shadow: Color(0xFF0B2038),
    mapGround: Color(0xFFE6EAEF),
    mapStreet: Color(0xFFFFFFFF),
    illustrationShadow: Color(0xFF022856),
    illustrationNavy: Color(0xFF022856),
    illustrationInk: Color(0xFF0B2038),
  );

  static const VanepPalette dark = VanepPalette(
    surface: Color(0xFF0B1420),
    card: Color(0xFF152232),
    raisedSurface: Color(0xFF2E3F55),
    iconSurface: Color(0xFF22303F),
    brandCard: Color(0xFF0E3B73),
    brandCardSheen: Color(0xFF78B4FF),
    textPrimary: Color(0xFFE8EEF5),
    textSecondary: Color(0xFF9DAABA),
    textMuted: Color(0xFF7F90A3),
    divider: Color(0xFF243346),
    avatarPlaceholder: Color(0xFF22303F),
    danger: Color(0xFFDC685C),
    dangerSurface: Color(0xFF2A1715),
    dangerBorder: Color(0xFF5A302B),
    dangerText: Color(0xFFF0A69C),
    warning: Color(0xFFE0A84A),
    warningSurface: Color(0xFF2E2410),
    warningSurfaceSoft: Color(0xFF241D10),
    warningBorder: Color(0xFF5C4718),
    warningText: Color(0xFFF0C36A),
    warningInk: Color(0xFFF6E3B8),
    infoSurface: Color(0xFF14263B),
    infoBorder: Color(0xFF2D5585),
    infoInk: Color(0xFFD6E6F8),
    infoText: Color(0xFFA9C1DC),
    disabledSurface: Color(0xFF2B3C51),
    disabledText: Color(0xFF9DAABA),
    action: Color(0xFF3D8BE8),
    actionSurface: Color(0x333D8BE8),
    actionHalo: Color(0x473D8BE8),
    actionTint: Color(0xFF14263B),
    actionBorder: Color(0xFF2D5585),
    onAction: Color(0xFFFFFFFF),
    success: Color(0xFF26A56A),
    successSurface: Color(0xFF17352A),
    successBorder: Color(0xFF24513D),
    successText: Color(0xFF6FD19C),
    inputBorder: Color(0xFF33465C),
    cardBorder: Color(0xFF223144),
    placeholder: Color(0xFF8B9AAB),
    avatarAmberSurface: Color(0xFF3A2D12),
    avatarAmberText: Color(0xFFF0C36A),
    avatarBlueSurface: Color(0xFF1C3350),
    avatarBlueText: Color(0xFFB9D3F2),
    avatarGreenSurface: Color(0xFF17352A),
    avatarGreenText: Color(0xFF6FD19C),
    avatarGraySurface: Color(0xFF243346),
    avatarGrayText: Color(0xFFB7C3D0),
    scheduleEmpty: Color(0xFF2B3C51),
    schedulePartTime: Color(0xFF3D8BE8),
    scheduleFullTime: Color(0xFFB9D3F2),
    skeletonBase: Color(0xFF1C2A3A),
    skeletonHighlight: Color(0xFF26364A),
    deckNear: Color(0xFF24456D),
    deckFar: Color(0xFF182F4B),
    deckDot: Color(0xFF3A4D64),
    shadow: Color(0xFF000000),
    mapGround: Color(0xFF101C2A),
    mapStreet: Color(0xFF4B5F78),
    illustrationShadow: Color(0xFF000000),
    illustrationNavy: Color(0xFF3B6EA8),
    illustrationInk: Color(0xFF3A4D64),
  );

  @override
  VanepPalette copyWith() => this;

  @override
  VanepPalette lerp(VanepPalette? other, double t) {
    if (other == null) return this;
    return VanepPalette(
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      raisedSurface: Color.lerp(raisedSurface, other.raisedSurface, t)!,
      iconSurface: Color.lerp(iconSurface, other.iconSurface, t)!,
      brandCard: Color.lerp(brandCard, other.brandCard, t)!,
      brandCardSheen: Color.lerp(brandCardSheen, other.brandCardSheen, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      avatarPlaceholder: Color.lerp(
        avatarPlaceholder,
        other.avatarPlaceholder,
        t,
      )!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      warningSurfaceSoft: Color.lerp(
        warningSurfaceSoft,
        other.warningSurfaceSoft,
        t,
      )!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      warningInk: Color.lerp(warningInk, other.warningInk, t)!,
      infoSurface: Color.lerp(infoSurface, other.infoSurface, t)!,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t)!,
      infoInk: Color.lerp(infoInk, other.infoInk, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
      disabledSurface: Color.lerp(disabledSurface, other.disabledSurface, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      action: Color.lerp(action, other.action, t)!,
      actionSurface: Color.lerp(actionSurface, other.actionSurface, t)!,
      actionHalo: Color.lerp(actionHalo, other.actionHalo, t)!,
      actionTint: Color.lerp(actionTint, other.actionTint, t)!,
      actionBorder: Color.lerp(actionBorder, other.actionBorder, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      successBorder: Color.lerp(successBorder, other.successBorder, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      placeholder: Color.lerp(placeholder, other.placeholder, t)!,
      avatarAmberSurface: Color.lerp(
        avatarAmberSurface,
        other.avatarAmberSurface,
        t,
      )!,
      avatarAmberText: Color.lerp(avatarAmberText, other.avatarAmberText, t)!,
      avatarBlueSurface: Color.lerp(
        avatarBlueSurface,
        other.avatarBlueSurface,
        t,
      )!,
      avatarBlueText: Color.lerp(avatarBlueText, other.avatarBlueText, t)!,
      avatarGreenSurface: Color.lerp(
        avatarGreenSurface,
        other.avatarGreenSurface,
        t,
      )!,
      avatarGreenText: Color.lerp(avatarGreenText, other.avatarGreenText, t)!,
      avatarGraySurface: Color.lerp(
        avatarGraySurface,
        other.avatarGraySurface,
        t,
      )!,
      avatarGrayText: Color.lerp(avatarGrayText, other.avatarGrayText, t)!,
      scheduleEmpty: Color.lerp(scheduleEmpty, other.scheduleEmpty, t)!,
      schedulePartTime: Color.lerp(
        schedulePartTime,
        other.schedulePartTime,
        t,
      )!,
      scheduleFullTime: Color.lerp(
        scheduleFullTime,
        other.scheduleFullTime,
        t,
      )!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight: Color.lerp(
        skeletonHighlight,
        other.skeletonHighlight,
        t,
      )!,
      deckNear: Color.lerp(deckNear, other.deckNear, t)!,
      deckFar: Color.lerp(deckFar, other.deckFar, t)!,
      deckDot: Color.lerp(deckDot, other.deckDot, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      mapGround: Color.lerp(mapGround, other.mapGround, t)!,
      mapStreet: Color.lerp(mapStreet, other.mapStreet, t)!,
      illustrationShadow: Color.lerp(
        illustrationShadow,
        other.illustrationShadow,
        t,
      )!,
      illustrationNavy: Color.lerp(
        illustrationNavy,
        other.illustrationNavy,
        t,
      )!,
      illustrationInk: Color.lerp(illustrationInk, other.illustrationInk, t)!,
    );
  }

  @override
  List<Object?> get props => [
    surface,
    card,
    raisedSurface,
    iconSurface,
    brandCard,
    brandCardSheen,
    textPrimary,
    textSecondary,
    textMuted,
    divider,
    avatarPlaceholder,
    danger,
    dangerSurface,
    dangerBorder,
    dangerText,
    warning,
    warningSurface,
    warningSurfaceSoft,
    warningBorder,
    warningText,
    warningInk,
    infoSurface,
    infoBorder,
    infoInk,
    infoText,
    disabledSurface,
    disabledText,
    action,
    actionSurface,
    actionHalo,
    actionTint,
    actionBorder,
    onAction,
    success,
    successSurface,
    successBorder,
    successText,
    inputBorder,
    cardBorder,
    placeholder,
    avatarAmberSurface,
    avatarAmberText,
    avatarBlueSurface,
    avatarBlueText,
    avatarGreenSurface,
    avatarGreenText,
    avatarGraySurface,
    avatarGrayText,
    scheduleEmpty,
    schedulePartTime,
    scheduleFullTime,
    skeletonBase,
    skeletonHighlight,
    deckNear,
    deckFar,
    deckDot,
    shadow,
    mapGround,
    mapStreet,
    illustrationShadow,
    illustrationNavy,
    illustrationInk,
  ];
}
