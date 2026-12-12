import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/app_repository.dart';

class NotificationsState extends Equatable {
  const NotificationsState({this.items = const [], this.loading = false});

  final List<AppNotification> items;
  final bool loading;

  int get unread => items.where((n) => !n.read).length;

  @override
  List<Object?> get props => [items, loading];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repo) : super(const NotificationsState());

  final AppRepository _repo;
  String? _userId;

  Future<void> load(String userId) async {
    _userId = userId;
    emit(NotificationsState(items: state.items, loading: true));
    final items = await _repo.notifications(userId);
    if (isClosed) return;
    emit(NotificationsState(items: items));
  }

  /// Reloads for the current user (e.g. when the Alerts tab is opened).
  Future<void> refresh() async {
    final id = _userId;
    if (id != null) await load(id);
  }

  Future<void> markAllRead() async {
    final id = _userId;
    if (id == null) return;
    await _repo.markAllNotificationsRead(id);
    if (isClosed) return;
    emit(NotificationsState(
      items: [for (final n in state.items) n.copyWith(read: true)],
    ));
  }

  void clear() => emit(const NotificationsState());
}
