import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/load_status.dart';
import '../domain/forum_repository.dart';
import '../domain/post.dart';

part 'forum_cubits.freezed.dart';

@freezed
abstract class ForumState with _$ForumState {
  const factory ForumState({
    @Default(LoadStatus.loading) LoadStatus status,
    String? error,
    @Default(<Post>[]) List<Post> posts,
    @Default('') String query,
  }) = _ForumState;

  const ForumState._();

  String authorOf(Post post) {
    final name = (post.authorName ?? '').trim();
    final base = name.isEmpty ? 'Vecino' : name;
    return post.unitNumber == null ? base : '$base · Dpto. ${post.unitNumber}';
  }

  /// Administrador, Propietario o Inquilino (mismo criterio que la web).
  String roleOf(Post post) => switch (post.authorRole?.toUpperCase().replaceFirst('ROLE_', '')) {
        'ADMIN' => 'Administrador',
        'OWNER' => 'Propietario',
        'TENANT' => 'Inquilino',
        _ => 'Residente',
      };

  List<Post> get visible {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return posts;
    return posts.where((p) => '${p.title} ${p.content} ${authorOf(p)}'.toLowerCase().contains(q)).toList();
  }
}

/// Mockup 10 · Comunidades (muro del edificio).
class ForumCubit extends Cubit<ForumState> {
  ForumCubit(this._forum, {required this.buildingId}) : super(const ForumState());

  final ForumRepository _forum;
  final int buildingId;

  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading, error: null));
    try {
      final posts = (await _forum.getPosts(buildingId))
        ..sort((a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''));
      emit(state.copyWith(status: LoadStatus.ready, posts: posts));
    } on ApiException catch (error) {
      emit(state.copyWith(status: LoadStatus.failure, error: error.message));
    }
  }

  void search(String query) => emit(state.copyWith(query: query));
}

@freezed
abstract class NewPostState with _$NewPostState {
  const factory NewPostState({
    @Default(false) bool submitting,
    String? error,
    Post? created,
  }) = _NewPostState;
}

/// Mockup 12 · Nueva publicación.
class NewPostCubit extends Cubit<NewPostState> {
  NewPostCubit(this._forum) : super(const NewPostState());

  final ForumRepository _forum;

  // Mismos límites que valida el servicio Forum.
  static const minTitle = 5;
  static const maxTitle = 100;
  static const minContent = 10;
  static const maxContent = 1000;

  Future<void> publish({required String title, required String content}) async {
    final t = title.trim();
    final c = content.trim();
    if (t.isEmpty || c.isEmpty) {
      emit(state.copyWith(error: 'Escribe un título y un mensaje.'));
      return;
    }
    if (t.length < minTitle || t.length > maxTitle) {
      emit(state.copyWith(error: 'El título debe tener entre $minTitle y $maxTitle caracteres.'));
      return;
    }
    if (c.length < minContent || c.length > maxContent) {
      emit(state.copyWith(error: 'El mensaje debe tener entre $minContent y $maxContent caracteres.'));
      return;
    }
    emit(state.copyWith(submitting: true, error: null));
    try {
      final post = await _forum.createPost(title: t, content: c);
      emit(state.copyWith(submitting: false, created: post));
    } on ApiException catch (error) {
      emit(state.copyWith(submitting: false, error: error.message));
    }
  }
}
