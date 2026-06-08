import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'client/client_form_page.dart';
import 'client/client_list_page.dart';
import 'common/main_shell.dart';
import 'design/design_page.dart';
import 'showcase/case_detail_page.dart';
import 'showcase/showcase_page.dart';
import 'task/task_board_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/showcase',
    routes: [
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/showcase',
            builder: (context, state) => const ShowcasePage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => CaseDetailPage(
                  showcaseId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/clients',
            builder: (context, state) => const ClientListPage(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (context, state) => const ClientFormPage(),
              ),
              GoRoute(
                path: ':id/edit',
                builder: (context, state) => ClientFormPage(
                  clientId: state.pathParameters['id'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/tasks',
            builder: (context, state) => const TaskBoardPage(),
          ),
        ],
      ),
      GoRoute(
        path: '/design/:projectId',
        builder: (context, state) => DesignPage(
          projectId: state.pathParameters['projectId']!,
        ),
      ),
    ],
  );
});
