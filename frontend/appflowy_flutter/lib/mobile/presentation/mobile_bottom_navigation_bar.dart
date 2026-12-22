import 'dart:io';
import 'dart:ui';

import 'package:appflowy/generated/flowy_svgs.g.dart';
import 'package:appflowy/generated/locale_keys.g.dart';
import 'package:appflowy/mobile/presentation/notifications/mobile_notifications_screen.dart';
import 'package:appflowy/mobile/presentation/widgets/navigation_bar_button.dart';
import 'package:appflowy/shared/liquid_glass_button.dart';
import 'package:appflowy/shared/popup_menu/appflowy_popup_menu.dart';
import 'package:appflowy/startup/startup.dart';
import 'package:appflowy/user/application/reminder/reminder_bloc.dart';
import 'package:appflowy/util/theme_extension.dart';
import 'package:appflowy/workspace/presentation/notifications/number_red_dot.dart';
import 'package:appflowy/workspace/presentation/widgets/dialogs.dart';
import 'package:appflowy_backend/protobuf/flowy-folder/view.pb.dart';
import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flowy_infra_ui/flowy_infra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'home/mobile_home_page.dart';
import 'search/mobile_search_page.dart';

enum BottomNavigationBarActionType {
  home,
  notificationMultiSelect,
}

final PropertyValueNotifier<ViewLayoutPB?> mobileCreateNewPageNotifier =
    PropertyValueNotifier(null);
final ValueNotifier<BottomNavigationBarActionType> bottomNavigationBarType =
    ValueNotifier(BottomNavigationBarActionType.home);
final ValueNotifier<String?> bottomNavigationBarItemType =
    ValueNotifier(BottomNavigationBarItemType.home.label);

enum BottomNavigationBarItemType {
  home,
  search,
  add,
  notification;

  String get label => name;
  String? get routeName {
    return switch (this) {
      home => MobileHomeScreen.routeName,
      search => MobileSearchScreen.routeName,
      notification => MobileNotificationsScreenV2.routeName,
      add => null,
    };
  }

  ValueKey get valueKey {
    return ValueKey(label);
  }

  Widget get iconWidget {
    return switch (this) {
      home => const FlowySvg(FlowySvgs.m_home_unselected_m),
      search => const FlowySvg(FlowySvgs.m_home_search_icon_m),
      add => const FlowySvg(FlowySvgs.m_home_add_m),
      notification => const _NotificationNavigationBarItemIcon(),
    };
  }

  Widget? get activeIcon {
    return switch (this) {
      home => const FlowySvg(FlowySvgs.m_home_selected_m, blendMode: null),
      search =>
        const FlowySvg(FlowySvgs.m_home_search_icon_active_m, blendMode: null),
      add => null,
      notification => const _NotificationNavigationBarItemIcon(isActive: true),
    };
  }

  BottomNavigationBarItem get navigationItem {
    return BottomNavigationBarItem(
      key: valueKey,
      label: label,
      icon: iconWidget,
      activeIcon: activeIcon,
    );
  }
}

final _items =
    BottomNavigationBarItemType.values.map((e) => e.navigationItem).toList();

class _MornyeSpringCurve extends Curve {
  _MornyeSpringCurve(SpringDescription spring)
      : _sim = SpringSimulation(spring, 0, 1, 0);
  final SpringSimulation _sim;

  @override
  double transformInternal(double t) => _sim.x(t * 0.48);
}

class MobileBottomNavigationBar extends StatefulWidget {
  const MobileBottomNavigationBar({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  @override
  State<MobileBottomNavigationBar> createState() =>
      _MobileBottomNavigationBarState();
}

class _MobileBottomNavigationBarState extends State<MobileBottomNavigationBar> {
  Widget? _bottomNavigationBar;
  static final Curve _morphCurve =
      _MornyeSpringCurve(MornyeMotion.glassMorphSpring);

  @override
  void initState() {
    super.initState();
    bottomNavigationBarType.addListener(_animate);
  }

  @override
  void dispose() {
    bottomNavigationBarType.removeListener(_animate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _bottomNavigationBar = switch (bottomNavigationBarType.value) {
      BottomNavigationBarActionType.home =>
        _buildHomePageNavigationBar(context),
      BottomNavigationBarActionType.notificationMultiSelect =>
        _buildNotificationNavigationBar(context),
    };

    return Scaffold(
      body: widget.navigationShell,
      extendBody: true,
      bottomNavigationBar: AnimatedSwitcher(
        duration: const Duration(milliseconds: 480),
        switchInCurve: _morphCurve,
        switchOutCurve: _morphCurve.flipped,
        transitionBuilder: _transitionBuilder,
        child: _bottomNavigationBar,
      ),
    );
  }

  Widget _buildHomePageNavigationBar(BuildContext context) {
    return _HomePageNavigationBar(
      navigationShell: widget.navigationShell,
    );
  }

  Widget _buildNotificationNavigationBar(BuildContext context) {
    return const _NotificationNavigationBar();
  }

  Widget _transitionBuilder(
    Widget child,
    Animation<double> animation,
  ) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(animation),
      child: child,
    );
  }

  void _animate() {
    setState(() {});
  }
}

class _NotificationNavigationBarItemIcon extends StatelessWidget {
  const _NotificationNavigationBarItemIcon({
    this.isActive = false,
  });

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: getIt<ReminderBloc>(),
      child: BlocBuilder<ReminderBloc, ReminderState>(
        builder: (context, state) {
          final hasUnreads = state.reminders.any(
            (reminder) => !reminder.isRead,
          );
          return SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              children: [
                Center(
                  child: isActive
                      ? const FlowySvg(
                          FlowySvgs.m_home_active_notification_m,
                          blendMode: null,
                        )
                      : const FlowySvg(
                          FlowySvgs.m_home_notification_m,
                        ),
                ),
                if (hasUnreads)
                  const Align(
                    alignment: Alignment.topRight,
                    child: NumberedRedDot.mobile(),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HomePageNavigationBar extends StatelessWidget {
  const _HomePageNavigationBar({
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).isLightMode;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    const radius = 30.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset > 0 ? bottomInset : 12),
      child: MornyeGlassPress(
        radius: radius,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            children: [
              Positioned.fill(
                child: MornyeMotionGlass(
                  sigma: 16,
                  tint: isLight
                      ? Colors.white.withValues(alpha: 0.49)
                      : const Color(0xFF1C1C1E).withValues(alpha: 0.36),
                  saturation: 1.35,
                  bodyShade: isLight ? 0.04 : 0.14,
                  fallback: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: context.backgroundColor),
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: isLight
                        ? Colors.black.withValues(alpha: 0.10)
                        : Colors.white.withValues(alpha: 0.18),
                    width: 0.8,
                  ),
                ),
                child: Theme(
                  data: _getThemeData(context),
                  child: BottomNavigationBar(
                    showSelectedLabels: false,
                    showUnselectedLabels: false,
                    enableFeedback: false,
                    type: BottomNavigationBarType.fixed,
                    elevation: 0,
                    items: _items,
                    backgroundColor: Colors.transparent,
                    currentIndex: navigationShell.currentIndex,
                    onTap: (int bottomBarIndex) =>
                        _onTap(context, bottomBarIndex),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ThemeData _getThemeData(BuildContext context) {
    if (Platform.isAndroid) {
      return Theme.of(context).copyWith(
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      );
    }

    return Theme.of(context).copyWith(
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
    );
  }

  void _onTap(BuildContext context, int bottomBarIndex) {
    closePopupMenu();

    final label = _items[bottomBarIndex].label;
    if (label == BottomNavigationBarItemType.add.label) {
      mobileCreateNewPageNotifier.value = ViewLayoutPB.Document;
      return;
    } else if (label == BottomNavigationBarItemType.notification.label) {
      getIt<ReminderBloc>().add(const ReminderEvent.refresh());
    }
    bottomNavigationBarItemType.value = label;
    navigationShell.goBranch(
      bottomBarIndex,
      initialLocation: bottomBarIndex == navigationShell.currentIndex,
    );
  }
}

class _NotificationNavigationBar extends StatelessWidget {
  const _NotificationNavigationBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 90,
      decoration: BoxDecoration(
        border: context.border,
        color: context.backgroundColor,
      ),
      padding: const EdgeInsets.only(bottom: 20),
      child: ValueListenableBuilder(
        valueListenable: mSelectedNotificationIds,
        builder: (context, value, child) {
          if (value.isEmpty) {
            return IgnorePointer(
              child: Opacity(
                opacity: 0.3,
                child: child,
              ),
            );
          }

          return child!;
        },
        child: Row(
          children: [
            const HSpace(20),
            Expanded(
              child: NavigationBarButton(
                icon: FlowySvgs.m_notification_action_mark_as_read_s,
                text: LocaleKeys.settings_notifications_action_markAsRead.tr(),
                onTap: () => _onMarkAsRead(context),
              ),
            ),
            const HSpace(16),
            Expanded(
              child: NavigationBarButton(
                icon: FlowySvgs.m_notification_action_archive_s,
                text: LocaleKeys.settings_notifications_action_archive.tr(),
                onTap: () => _onArchive(context),
              ),
            ),
            const HSpace(20),
          ],
        ),
      ),
    );
  }

  void _onMarkAsRead(BuildContext context) {
    if (mSelectedNotificationIds.value.isEmpty) {
      return;
    }

    showToastNotification(
      message: LocaleKeys
          .settings_notifications_markAsReadNotifications_allSuccess
          .tr(),
    );

    getIt<ReminderBloc>()
        .add(ReminderEvent.markAsRead(mSelectedNotificationIds.value));

    mSelectedNotificationIds.value = [];
  }

  void _onArchive(BuildContext context) {
    if (mSelectedNotificationIds.value.isEmpty) {
      return;
    }

    showToastNotification(
      message: LocaleKeys.settings_notifications_archiveNotifications_allSuccess
          .tr(),
    );

    getIt<ReminderBloc>()
        .add(ReminderEvent.archive(mSelectedNotificationIds.value));

    mSelectedNotificationIds.value = [];
  }
}

extension on BuildContext {
  Color get backgroundColor {
    return Theme.of(this).isLightMode
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF1C1C1E).withValues(alpha: 0.72);
  }

  Color get borderColor {
    return Theme.of(this).isLightMode
        ? const Color(0x141F2329)
        : const Color(0xFF23262B).withValues(alpha: 0.5);
  }

  Border? get border {
    return Theme.of(this).isLightMode
        ? Border(top: BorderSide(color: borderColor))
        : null;
  }
}
