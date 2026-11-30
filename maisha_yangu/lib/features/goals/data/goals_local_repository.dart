import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';

const _uuid = Uuid();

class VisionBoardElementData {
  VisionBoardElementData({required this.id, required this.boardId, required this.type, required this.content, required this.position});
  final String id;
  final String boardId;
  final String type; // image|goal|text
  final Map<String, dynamic> content;
  final int position;

  factory VisionBoardElementData.fromRow(VisionBoardElement row) =>
      VisionBoardElementData(id: row.id, boardId: row.boardId, type: row.type, content: jsonDecode(row.contentJson) as Map<String, dynamic>, position: row.position);
}

/// §16 Vision Board (local-only — images are device files, there is no
/// object storage configured to sync them) and §22 reminders, reusing the
/// same generic [HabitModuleReminders] table the Habits module uses, keyed
/// by entityType 'goal' | 'goal_milestone' | 'goal_action_step' | 'goal_review'.
class GoalsLocalRepository {
  GoalsLocalRepository(this._db);
  final AppDatabase _db;

  // --- Vision boards ---

  Future<List<VisionBoard>> listBoards() {
    return (_db.select(_db.visionBoards)..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
  }

  Future<String> createBoard(String name) async {
    final id = _uuid.v4();
    await _db.into(_db.visionBoards).insert(VisionBoardsCompanion.insert(id: id, name: name));
    return id;
  }

  Future<void> renameBoard(String boardId, String name) {
    return (_db.update(_db.visionBoards)..where((t) => t.id.equals(boardId)))
        .write(VisionBoardsCompanion(name: Value(name), updatedAt: Value(DateTime.now())));
  }

  Future<void> deleteBoard(String boardId) async {
    await (_db.delete(_db.visionBoardElements)..where((t) => t.boardId.equals(boardId))).go();
    await (_db.delete(_db.visionBoards)..where((t) => t.id.equals(boardId))).go();
  }

  Future<List<VisionBoardElementData>> listElements(String boardId) async {
    final rows = await (_db.select(_db.visionBoardElements)
          ..where((t) => t.boardId.equals(boardId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    return rows.map(VisionBoardElementData.fromRow).toList();
  }

  Future<String> addElement(String boardId, {required String type, required Map<String, dynamic> content, required int position}) async {
    final id = _uuid.v4();
    await _db.into(_db.visionBoardElements).insert(
          VisionBoardElementsCompanion.insert(id: id, boardId: boardId, type: type, contentJson: Value(jsonEncode(content)), position: Value(position)),
        );
    await (_db.update(_db.visionBoards)..where((t) => t.id.equals(boardId))).write(VisionBoardsCompanion(updatedAt: Value(DateTime.now())));
    return id;
  }

  Future<void> updateElement(String elementId, {Map<String, dynamic>? content, int? position}) {
    return (_db.update(_db.visionBoardElements)..where((t) => t.id.equals(elementId))).write(
      VisionBoardElementsCompanion(
        contentJson: content != null ? Value(jsonEncode(content)) : const Value.absent(),
        position: position != null ? Value(position) : const Value.absent(),
      ),
    );
  }

  Future<void> deleteElement(String elementId) {
    return (_db.delete(_db.visionBoardElements)..where((t) => t.id.equals(elementId))).go();
  }

  // --- Reminders (shared generic table with Habits) ---

  Future<HabitModuleReminder?> getReminder(String entityType, String entityId) {
    return (_db.select(_db.habitModuleReminders)..where((t) => t.entityType.equals(entityType) & t.entityId.equals(entityId))).getSingleOrNull();
  }

  Future<void> saveReminder(
    String entityType,
    String entityId, {
    required bool enabled,
    required int hour,
    required int minute,
    List<int> repeatDays = const [],
  }) {
    return _db.into(_db.habitModuleReminders).insertOnConflictUpdate(
          HabitModuleRemindersCompanion.insert(
            entityType: entityType,
            entityId: entityId,
            enabled: Value(enabled),
            hour: Value(hour),
            minute: Value(minute),
            repeatDaysJson: Value(jsonEncode(repeatDays)),
          ),
        );
  }

  Future<List<HabitModuleReminder>> listReminders(String entityType) {
    return (_db.select(_db.habitModuleReminders)..where((t) => t.entityType.equals(entityType) & t.enabled.equals(true))).get();
  }
}
