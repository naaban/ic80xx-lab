import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/feature_flags/feature_flag_service.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/learn/presentation/instruction_ref_screen.dart';
import '../features/learn/presentation/internal_diagram_screen.dart';
import '../features/learn/presentation/learn_hub_screen.dart';
import '../features/learn/presentation/modes_guide_screen.dart';
import '../features/learn/presentation/pinout_explorer_screen.dart';
import '../features/learn/presentation/quiz_hub_screen.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/feature_flags_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/simulator/presentation/asm_debugger_screen.dart';
import '../features/simulator/presentation/bus_timing_screen.dart';
import '../features/simulator/presentation/calculators_screen.dart';
import '../features/simulator/presentation/interrupt_lab_screen.dart';
import '../features/simulator/presentation/lab_hub_screen.dart';
import '../features/simulator/presentation/saved_experiments_screen.dart';
import '../features/simulator/presentation/scenarios_screen.dart';
import '../features/simulator/presentation/timer_lab_screen.dart';
import '../features/simulator/presentation/uart_lab_screen.dart';
import '../features/simulator_8085/presentation/i8085_lab_screen.dart';
import '../features/simulator_8255/presentation/i8255_lab_screen.dart';
import '../features/simulator_8253/presentation/i8253_lab_screen.dart';
import '../ui_kit/shell/ic80xx_shell.dart';
import '../ui_kit/widgets/primitives.dart';

class AppRouter {
  AppRouter._();

  static String _r(String id) => FeatureFlagService.instance.resolveRoute(id);

  static Widget _guard(String featureId, Widget child) {
    return ListenableBuilder(
      listenable: FeatureFlagService.instance,
      builder: (context, _) {
        if (!FeatureFlagService.instance.isEnabled(featureId)) {
          return Scaffold(
            appBar: AppBar(title: const Text('Feature Disabled')),
            body: AppEmptyState(
              icon: Icons.block_rounded,
              title: 'Feature Disabled',
              message:
                  '"$featureId" is currently disabled in Feature Flags & Config.',
            ),
          );
        }
        return child;
      },
    );
  }

  static GoRouter createRouter({String initialLocation = '/'}) {
    const destinations = [
      ShellDestinationItem(
        id: 'home',
        label: 'Home',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      ShellDestinationItem(
        id: 'learn',
        label: 'Learn',
        icon: Icons.school_outlined,
        selectedIcon: Icons.school_rounded,
      ),
      ShellDestinationItem(
        id: 'lab',
        label: 'Lab',
        icon: Icons.developer_board_outlined,
        selectedIcon: Icons.developer_board_rounded,
      ),
      ShellDestinationItem(
        id: 'settings',
        label: 'Settings',
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
    ];

    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Ic80xxShell(
            destinations: destinations,
            currentIndex: shell.currentIndex,
            onSelect: (index) => shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            ),
            child: shell,
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: _r('home'),
                  builder: (_, __) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: _r('learn'),
                  builder: (_, __) => const LearnHubScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: _r('lab'),
                  builder: (_, __) => const LabHubScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: _r('settings'),
                  builder: (_, __) => const SettingsScreen(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: _r('pinout_explorer'),
          builder: (_, __) =>
              _guard('pinout_explorer', const PinoutExplorerScreen()),
        ),
        GoRoute(
          path: _r('internal_diagram'),
          builder: (_, __) =>
              _guard('internal_diagram', const InternalDiagramScreen()),
        ),
        GoRoute(
          path: _r('instruction_ref'),
          builder: (_, __) =>
              _guard('instruction_ref', const InstructionRefScreen()),
        ),
        GoRoute(
          path: _r('modes_guide'),
          builder: (_, __) => _guard('modes_guide', const ModesGuideScreen()),
        ),
        GoRoute(
          path: _r('quiz_hub'),
          builder: (_, __) => _guard('quiz_hub', const QuizHubScreen()),
        ),
        GoRoute(
          path: _r('asm_debugger'),
          builder: (_, __) => _guard('asm_debugger', const AsmDebuggerScreen()),
        ),
        GoRoute(
          path: _r('timer_lab'),
          builder: (_, __) => _guard('timer_lab', const TimerLabScreen()),
        ),
        GoRoute(
          path: _r('uart_lab'),
          builder: (_, __) => _guard('uart_lab', const UartLabScreen()),
        ),
        GoRoute(
          path: _r('interrupt_lab'),
          builder: (_, __) =>
              _guard('interrupt_lab', const InterruptLabScreen()),
        ),
        GoRoute(
          path: _r('bus_timing'),
          builder: (_, __) => _guard('bus_timing', const BusTimingScreen()),
        ),
        GoRoute(
          path: _r('i8085_lab'),
          builder: (_, __) => _guard('i8085_lab', const I8085LabScreen()),
        ),
        GoRoute(
          path: _r('i8255_lab'),
          builder: (_, __) => _guard('i8255_lab', const I8255LabScreen()),
        ),
        GoRoute(
          path: _r('i8253_lab'),
          builder: (_, __) => _guard('i8253_lab', const I8253LabScreen()),
        ),
        GoRoute(
          path: _r('scenarios'),
          builder: (_, __) => _guard('scenarios', const ScenariosScreen()),
        ),
        GoRoute(
          path: _r('saved_experiments'),
          builder: (_, __) =>
              _guard('saved_experiments', const SavedExperimentsScreen()),
        ),
        GoRoute(
          path: _r('calculators'),
          builder: (_, __) => _guard('calculators', const CalculatorsScreen()),
        ),
        GoRoute(
          path: _r('feature_flags'),
          builder: (_, __) => const FeatureFlagsScreen(),
        ),
        GoRoute(
          path: _r('about'),
          builder: (_, __) => const AboutScreen(),
        ),
      ],
    );
  }
}
