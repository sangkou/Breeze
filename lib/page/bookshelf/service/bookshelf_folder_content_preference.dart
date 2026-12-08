import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zephyr/page/bookshelf/models/shelf_page_mode.dart';

/// 书架「隐藏文件夹及内容」偏好：收藏与下载各存一份。
///
/// 书架其他本机偏好（网格列数、条漫限速等）已统一进 LocalPreferenceCubit，
/// 这里单独用一个键：不进 SQLite 全局设置，也不参与同步。
///
/// 语义与「不显示文件夹」不同：开启后文件夹本身和它内部的漫画都不展示，
/// 列表里只剩**未归入任何文件夹**的漫画；「不显示文件夹」只是把文件夹
/// 卡片藏起来，其中的漫画会平铺到列表里。
class BookshelfFolderContentPreference {
  BookshelfFolderContentPreference._();

  static const String _keyFavorite = 'bookshelf_hide_folder_contents_favorite';
  static const String _keyDownload = 'bookshelf_hide_folder_contents_download';

  static final ValueNotifier<bool> favorite = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> download = ValueNotifier<bool>(false);

  static Future<void>? _loading;

  /// 历史没有文件夹体系，恒为 false。
  static bool of(ShelfPageMode mode) => switch (mode) {
    ShelfPageMode.favorite => favorite.value,
    ShelfPageMode.download => download.value,
    ShelfPageMode.history => false,
  };

  /// 供 ValueListenableBuilder 监听的开关；历史模式请勿使用（无文件夹体系）。
  static ValueNotifier<bool> notifierOf(ShelfPageMode mode) =>
      mode == ShelfPageMode.download ? download : favorite;

  static Future<void> ensureLoaded() => _loading ??= _load();

  @visibleForTesting
  static void resetForTest() {
    _loading = null;
    favorite.value = false;
    download.value = false;
  }

  static Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    favorite.value = prefs.getBool(_keyFavorite) ?? false;
    download.value = prefs.getBool(_keyDownload) ?? false;
  }

  /// 先同步更新 ValueNotifier（UI 立即响应），再异步落盘。
  static Future<void> save(ShelfPageMode mode, bool value) async {
    if (mode == ShelfPageMode.history) return;
    notifierOf(mode).value = value;
    final key = mode == ShelfPageMode.download ? _keyDownload : _keyFavorite;
    final prefs = await SharedPreferences.getInstance();
    if (value) {
      await prefs.setBool(key, value);
    } else {
      await prefs.remove(key);
    }
  }
}
