import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:planify/models/Task.dart';
import 'package:planify/models/notification_model.dart';
import 'package:planify/models/category.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'tasks.db');

    return await openDatabase(
      path,
      version: 6, // bumped from 5

      onCreate: (db, version) async {
        // Tasks table
        await db.execute('''
          CREATE TABLE tasks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            description TEXT,
            date TEXT NOT NULL,
            time TEXT NOT NULL,
            priority TEXT NOT NULL,
            category TEXT NOT NULL,
            reminder INTEGER NOT NULL DEFAULT 1,
            isDone INTEGER NOT NULL DEFAULT 0,
            completedAt TEXT
          )
        ''');

        // User table
        await db.execute('''
          CREATE TABLE user(
            id INTEGER PRIMARY KEY,
            imagePath TEXT,
            name TEXT
          )
        ''');

        await db.execute('''
CREATE TABLE notifications(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  time TEXT NOT NULL,
  isRead INTEGER NOT NULL DEFAULT 0
)
''');

        // Categories table
        await db.execute('''
          CREATE TABLE categories(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            iconKey TEXT NOT NULL,
            colorValue INTEGER NOT NULL,
            isDefault INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await _seedDefaultCategories(db);
      },

      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE user(
              id INTEGER PRIMARY KEY,
              imagePath TEXT
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE tasks ADD COLUMN completedAt TEXT');
        }
        if (oldVersion < 4) {
          await db.execute('ALTER TABLE user ADD COLUMN name TEXT');
        }

        if (oldVersion < 5) {
          await db.execute('''
    CREATE TABLE notifications(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      time TEXT NOT NULL,
      isRead INTEGER NOT NULL DEFAULT 0
    )
  ''');
        }

        if (oldVersion < 6) {
          await db.execute('''
            CREATE TABLE categories(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL UNIQUE,
              iconKey TEXT NOT NULL,
              colorValue INTEGER NOT NULL,
              isDefault INTEGER NOT NULL DEFAULT 0
            )
          ''');

          await _seedDefaultCategories(db);
        }
      },
    );
  }

  /// Seeds the 5 original built-in categories into the categories table.
  /// Uses ConflictAlgorithm.ignore so it's safe to call more than once
  /// (e.g. if a future migration re-runs this).
  Future<void> _seedDefaultCategories(Database db) async {
    final defaults = [
      {'name': 'Work', 'iconKey': 'work', 'colorValue': 0xFF673AB7, 'isDefault': 1},
      {'name': 'Study', 'iconKey': 'study', 'colorValue': 0xFF673AB7, 'isDefault': 1},
      {'name': 'Personal', 'iconKey': 'personal', 'colorValue': 0xFF673AB7, 'isDefault': 1},
      {'name': 'Health', 'iconKey': 'health', 'colorValue': 0xFFF44336, 'isDefault': 1},
      {'name': 'Other', 'iconKey': 'other', 'colorValue': 0xFF2196F3, 'isDefault': 1},
    ];

    final batch = db.batch();
    for (final cat in defaults) {
      batch.insert('categories', cat, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  //==================== TASK CRUD ====================//

  Future<int> insertTask(Task task) async {
    final db = await database;
    return db.insert('tasks', task.toMap()..remove('id'));
  }

  Future<List<Task>> getAllTasks() async {
    final db = await database;

    final rows = await db.query(
      'tasks',
      orderBy: 'date ASC, time ASC',
    );

    return rows.map((e) => Task.fromMap(e)).toList();
  }

  Future<List<Task>> getTasksForDate(DateTime date) async {
    final db = await database;

    final dStr =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final rows = await db.query(
      'tasks',
      where: 'date=?',
      whereArgs: [dStr],
      orderBy: 'time ASC',
    );

    return rows.map((e) => Task.fromMap(e)).toList();
  }

  Future<List<Task>> getTasksByCategory(String category) async {
    final db = await database;

    if (category == "All Tasks") {
      return getAllTasks();
    }

    final rows = await db.query(
      "tasks",
      where: "category=?",
      whereArgs: [category],
      orderBy: "date ASC,time ASC",
    );

    return rows.map((e) => Task.fromMap(e)).toList();
  }

  Future<int> updateTask(Task task) async {
    final db = await database;

    return db.update(
      'tasks',
      task.toMap(),
      where: 'id=?',
      whereArgs: [task.id],
    );
  }

  /// Marks a task complete and stamps completedAt with the current time.
  Future<int> markTaskComplete(Task task) async {
    final db = await database;

    final updated = task.copyWith(isDone: true, completedAt: DateTime.now());

    return db.update(
      'tasks',
      updated.toMap(),
      where: 'id=?',
      whereArgs: [task.id],
    );
  }

  /// Toggles a task's done state to [newValue].
  /// Stamps completedAt with now() when marking done, and clears it
  /// back to null when un-marking, so on-time stats stay accurate
  /// if the user un-checks and re-checks a task later.
  Future<int> toggleTaskDone(Task task, bool newValue) async {
    final db = await database;

    // Build the map manually so we can force completedAt to null
    // when un-marking a task (copyWith patterns often can't express
    // "explicitly set to null" cleanly — see note in Task.dart).
    final map = task.toMap();
    map['isDone'] = newValue ? 1 : 0;
    map['completedAt'] = newValue ? DateTime.now().toIso8601String() : null;

    return db.update(
      'tasks',
      map,
      where: 'id=?',
      whereArgs: [task.id],
    );
  }

  Future<int> deleteTask(int id) async {
    final db = await database;

    return db.delete(
      'tasks',
      where: 'id=?',
      whereArgs: [id],
    );
  }

  //==================== CATEGORY CRUD ====================//

  /// Returns all categories (built-in + custom), in creation order —
  /// so the original 5 defaults always appear first, followed by
  /// user-created ones in the order they were added.
  Future<List<Category>> getAllCategories() async {
    final db = await database;

    final rows = await db.query('categories', orderBy: 'id ASC');

    return rows.map((e) => Category.fromMap(e)).toList();
  }

  /// Case-insensitive check so a user can't create "work" when "Work"
  /// already exists.
  Future<bool> categoryExists(String name) async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT id FROM categories WHERE LOWER(name) = LOWER(?)',
      [name.trim()],
    );

    return result.isNotEmpty;
  }

  /// Inserts a new custom category. Returns the new row id, or -1 if a
  /// category with that name already exists (safety net alongside the
  /// UNIQUE constraint — prefer checking categoryExists() before calling
  /// this so you can show a proper message to the user).
  Future<int> insertCategory(String name) async {
    final db = await database;

    return db.insert(
      'categories',
      {
        'name': name.trim(),
        'iconKey': 'custom',
        'colorValue': 0xFF7B61FF, // kPrimaryPurple
        'isDefault': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Deletes a category by name. Built-in categories (isDefault = 1)
  /// can never be deleted — the WHERE clause protects against that even
  /// if this is called by mistake on a default category name.
  /// Note: this does NOT touch existing tasks already assigned to this
  /// category — they'll keep their category text, they just won't have
  /// a matching entry in the categories list anymore.
  Future<int> deleteCategory(String name) async {
    final db = await database;

    return db.delete(
      'categories',
      where: 'name = ? AND isDefault = 0',
      whereArgs: [name],
    );
  }

  //==================== COUNTS ====================//

  Future<int> getCategoryCount(String category) async {
    final db = await database;

    final result = await db.rawQuery(
      "SELECT COUNT(*) FROM tasks WHERE category=?",
      [category],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalTaskCount() async {
    final db = await database;

    final result = await db.rawQuery(
      "SELECT COUNT(*) FROM tasks",
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  //==================== PROFILE STATS ====================//

  Future<int> getCompletedTaskCount() async {
    final db = await database;

    final result = await db.rawQuery(
      "SELECT COUNT(*) FROM tasks WHERE isDone = 1",
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Percentage of completed tasks finished on or before their due date/time.
  Future<double> getOnTimePercentage() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT 
        COUNT(*) as total,
        SUM(CASE WHEN completedAt <= (date || 'T' || time || ':00') THEN 1 ELSE 0 END) as on_time
      FROM tasks
      WHERE isDone = 1 AND completedAt IS NOT NULL
    ''');

    final total = result.first['total'] as int? ?? 0;
    final onTime = result.first['on_time'] as int? ?? 0;

    if (total == 0) return 0;
    return (onTime / total) * 100;
  }

  /// Consecutive-day streak of task completions, counting back from today.
  Future<int> getStreak() async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT DISTINCT date(completedAt) as day
      FROM tasks
      WHERE isDone = 1 AND completedAt IS NOT NULL
      ORDER BY day DESC
    ''');

    if (result.isEmpty) return 0;

    final dates = result.map((row) => DateTime.parse(row['day'] as String)).toList();

    int streak = 0;
    DateTime checkDate = DateTime.now();
    checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day);

    for (final date in dates) {
      if (date.isAtSameMomentAs(checkDate)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    return streak;
  }

  //==================== PROFILE IMAGE ====================//

  Future<void> saveProfileImage(String path) async {
    final db = await database;
    final existing = await db.query('user', where: 'id=?', whereArgs: [1]);

    if (existing.isNotEmpty) {
      await db.update('user', {'imagePath': path}, where: 'id=?', whereArgs: [1]);
    } else {
      await db.insert('user', {'id': 1, 'imagePath': path});
    }
  }

  Future<String?> getProfileImage() async {
    final db = await database;

    final result = await db.query(
      'user',
      where: 'id=?',
      whereArgs: [1],
    );

    if (result.isNotEmpty) {
      return result.first['imagePath'] as String?;
    }

    return null;
  }

  //==================== PROFILE NAME ====================//

  Future<void> saveUserName(String name) async {
    final db = await database;
    final existing = await db.query('user', where: 'id=?', whereArgs: [1]);

    if (existing.isNotEmpty) {
      await db.update('user', {'name': name}, where: 'id=?', whereArgs: [1]);
    } else {
      await db.insert('user', {'id': 1, 'name': name});
    }
  }

  Future<String?> getUserName() async {
    final db = await database;
    final result = await db.query('user', where: 'id=?', whereArgs: [1]);
    if (result.isNotEmpty) {
      return result.first['name'] as String?;
    }
    return null;
  }

  //==================== NOTIFICATIONS ====================//

  Future<int> insertNotification(NotificationModel notification) async {
    final db = await database;
    return await db.insert(
      'notifications',
      notification.toMap()..remove('id'),
    );
  }

  /// All notifications, regardless of whether their scheduled time has
  /// passed yet. Mostly useful for debugging — prefer
  /// getDeliveredNotifications() for the bell/history screen.
  Future<List<NotificationModel>> getNotifications() async {
    final db = await database;

    final result = await db.query(
      'notifications',
      orderBy: 'id DESC',
    );

    return result.map((e) => NotificationModel.fromMap(e)).toList();
  }

  /// Notifications whose scheduled time has already passed — i.e. ones
  /// the user has actually received. Use this for the bell/history screen.
  Future<List<NotificationModel>> getDeliveredNotifications() async {
    final db = await database;

    final result = await db.query(
      'notifications',
      where: 'time <= ?',
      whereArgs: [DateTime.now().toIso8601String()],
      orderBy: 'time DESC',
    );

    return result.map((e) => NotificationModel.fromMap(e)).toList();
  }

  /// Count of delivered-but-unread notifications, for a badge on the bell icon.
  Future<int> getUnreadNotificationCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM notifications WHERE isRead = 0 AND time <= ?',
      [DateTime.now().toIso8601String()],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Marks only already-delivered notifications as read. Never touches
  /// future/undelivered rows, so a notification scheduled for later keeps
  /// isRead = 0 (and keeps counting toward the unread badge) until it has
  /// actually fired.
  Future<void> markDeliveredNotificationsRead() async {
    final db = await database;

    await db.update(
      'notifications',
      {'isRead': 1},
      where: 'time <= ?',
      whereArgs: [DateTime.now().toIso8601String()],
    );
  }

  Future<void> markNotificationRead(int id) async {
    final db = await database;

    await db.update(
      'notifications',
      {'isRead': 1},
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<void> markAllNotificationsRead() async {
    final db = await database;

    await db.update(
      'notifications',
      {'isRead': 1},
    );
  }

  Future<void> deleteNotification(int id) async {
    final db = await database;

    await db.delete(
      'notifications',
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<void> clearNotifications() async {
    final db = await database;

    await db.delete('notifications');
  }
}