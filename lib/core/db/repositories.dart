import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/db/app_database.dart';
import 'package:ledger/core/utils/date_utils.dart';

/// Domain validation exception surfaced cleanly in the UI.
class ValidationException implements Exception {
  const ValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract final class EntryType {
  static const String expense = 'expense';
  static const String income = 'income';
}

abstract final class AppSettingKeys {
  static const String themeMode = 'themeMode';
  static const String optionalNoteEnabled = 'optionalNoteEnabled';
}

/// Manages homes with soft deletion and default-home reassignment.
class HomeRepository {
  HomeRepository(this._db);
  final AppDatabase _db;

  static const int maxNameLength = 40;

  Stream<List<Home>> watchActiveHomes() {
    return (_db.select(_db.homes)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Stream<List<Home>> watchAllHomes() {
    return (_db.select(_db.homes)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<List<Home>> getAllHomes() => _db.select(_db.homes).get();

  Future<Home> addHome(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw const ValidationException('Please enter a home name.');
    }
    if (name.length > maxNameLength) {
      throw const ValidationException(
        'Home name must be $maxNameLength characters or fewer.',
      );
    }

    return _db.transaction(() async {
      final active = await (_db.select(_db.homes)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      final duplicate = active.any(
        (h) => h.name.trim().toLowerCase() == name.toLowerCase(),
      );
      if (duplicate) {
        throw ValidationException('"$name" already exists.');
      }

      final shouldBeDefault = active.isEmpty;
      return _db.into(_db.homes).insertReturning(
            HomesCompanion.insert(
              name: name,
              isDefault: Value(shouldBeDefault),
            ),
          );
    });
  }

  Future<void> setDefaultHome(int homeId) async {
    await _db.transaction(() async {
      await (_db.update(_db.homes)).write(
        const HomesCompanion(isDefault: Value(false)),
      );
      await (_db.update(_db.homes)..where((t) => t.id.equals(homeId))).write(
        const HomesCompanion(isDefault: Value(true)),
      );
    });
  }

  Future<void> softDeleteHome(int homeId) async {
    await _db.transaction(() async {
      final target = await (_db.select(_db.homes)
            ..where((t) => t.id.equals(homeId)))
          .getSingleOrNull();
      if (target == null || target.isDeleted) return;

      final wasDefault = target.isDefault;
      await (_db.update(_db.homes)..where((t) => t.id.equals(homeId))).write(
        const HomesCompanion(
          isDeleted: Value(true),
          isDefault: Value(false),
        ),
      );

      if (wasDefault) {
        final remaining = await (_db.select(_db.homes)
              ..where((t) => t.isDeleted.equals(false))
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.id),
              ])
              ..limit(1))
            .getSingleOrNull();
        if (remaining != null) {
          await (_db.update(_db.homes)
                ..where((t) => t.id.equals(remaining.id)))
              .write(const HomesCompanion(isDefault: Value(true)));
        }
      }
    });
  }
}

/// Manages people with soft deletion. "All (Everyone)" is represented by null.
class PersonRepository {
  PersonRepository(this._db);
  final AppDatabase _db;

  static const int maxNameLength = 40;

  Stream<List<Person>> watchActivePeople() {
    return (_db.select(_db.people)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Stream<List<Person>> watchAllPeople() {
    return (_db.select(_db.people)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<List<Person>> getAllPeople() => _db.select(_db.people).get();

  Future<Person> addPerson(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw const ValidationException('Please enter a person\'s name.');
    }
    if (name.length > maxNameLength) {
      throw const ValidationException(
        'Name must be $maxNameLength characters or fewer.',
      );
    }
    final lower = name.toLowerCase();
    if (lower == 'all' || lower == 'all (everyone)') {
      throw const ValidationException(
        '"All (Everyone)" is already built in.',
      );
    }

    return _db.transaction(() async {
      final active = await (_db.select(_db.people)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      final duplicate =
          active.any((p) => p.name.trim().toLowerCase() == lower);
      if (duplicate) {
        throw ValidationException('"$name" already exists.');
      }

      return _db.into(_db.people).insertReturning(
            PeopleCompanion.insert(name: name),
          );
    });
  }

  Future<void> softDeletePerson(int personId) async {
    await (_db.update(_db.people)..where((t) => t.id.equals(personId))).write(
      const PeopleCompanion(isDeleted: Value(true)),
    );
  }
}

/// Represents a main category and its active sub-categories.
class CategoryGroup {
  const CategoryGroup({
    required this.main,
    required this.subCategories,
  });

  final Category main;
  final List<Category> subCategories;
}

/// Represents a flattened selectable category option in the Add Entry picker.
class SelectableCategoryOption {
  const SelectableCategoryOption({
    required this.category,
    required this.mainCategory,
    required this.displayLabel,
  });

  final Category category;
  final Category mainCategory;
  final String displayLabel;
}

/// Manages main & sub-categories with cascading soft deletion.
class CategoryRepository {
  CategoryRepository(this._db);
  final AppDatabase _db;

  static const int maxNameLength = 40;

  Stream<List<Category>> watchActiveCategories() {
    return (_db.select(_db.categories)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Stream<List<Category>> watchAllCategories() {
    return (_db.select(_db.categories)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<List<Category>> getAllCategories() => _db.select(_db.categories).get();

  static List<CategoryGroup> groupCategories(List<Category> categories) {
    final mains = categories.where((c) => c.parentId == null).toList();
    return mains
        .map(
          (m) => CategoryGroup(
            main: m,
            subCategories:
                categories.where((c) => c.parentId == m.id).toList(),
          ),
        )
        .toList();
  }

  /// Flattens active categories so mains with sub-categories are NOT selectable
  /// themselves, only their sub-categories are ("Main › Sub"). Main-only
  /// categories are selectable directly ("Main").
  static List<SelectableCategoryOption> flattenSelectable(
    List<Category> activeCategories,
  ) {
    final groups = groupCategories(activeCategories);
    final options = <SelectableCategoryOption>[];
    for (final group in groups) {
      if (group.subCategories.isEmpty) {
        options.add(
          SelectableCategoryOption(
            category: group.main,
            mainCategory: group.main,
            displayLabel: group.main.name,
          ),
        );
      } else {
        for (final sub in group.subCategories) {
          options.add(
            SelectableCategoryOption(
              category: sub,
              mainCategory: group.main,
              displayLabel: '${group.main.name} › ${sub.name}',
            ),
          );
        }
      }
    }
    return options;
  }

  Future<Category> addCategory(String rawName, {int? parentId}) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw const ValidationException('Please enter a category name.');
    }
    if (name.length > maxNameLength) {
      throw const ValidationException(
        'Category name must be $maxNameLength characters or fewer.',
      );
    }

    return _db.transaction(() async {
      if (parentId != null) {
        final parent = await (_db.select(_db.categories)
              ..where((t) => t.id.equals(parentId) & t.isDeleted.equals(false)))
            .getSingleOrNull();
        if (parent == null) {
          throw const ValidationException('Parent category no longer exists.');
        }
      }

      final siblingsQuery = _db.select(_db.categories)
        ..where((t) => t.isDeleted.equals(false));
      if (parentId == null) {
        siblingsQuery.where((t) => t.parentId.isNull());
      } else {
        siblingsQuery.where((t) => t.parentId.equals(parentId));
      }
      final siblings = await siblingsQuery.get();

      final duplicate = siblings.any(
        (c) => c.name.trim().toLowerCase() == name.toLowerCase(),
      );
      if (duplicate) {
        throw ValidationException('"$name" already exists.');
      }

      return _db.into(_db.categories).insertReturning(
            CategoriesCompanion.insert(
              name: name,
              parentId: Value(parentId),
            ),
          );
    });
  }

  /// Soft-deletes a category and (if it is a main category) all of its
  /// sub-categories.
  Future<void> softDeleteCategory(int categoryId) async {
    await _db.transaction(() async {
      await (_db.update(_db.categories)
            ..where(
              (t) => t.id.equals(categoryId) | t.parentId.equals(categoryId),
            ))
          .write(const CategoriesCompanion(isDeleted: Value(true)));
    });
  }

  Future<void> setNoteEnabled(int categoryId, bool enabled) async {
    await (_db.update(_db.categories)..where((t) => t.id.equals(categoryId)))
        .write(CategoriesCompanion(noteEnabled: Value(enabled)));
  }
}

/// Manages expense & income entries.
class EntryRepository {
  EntryRepository(this._db);
  final AppDatabase _db;

  static const int maxStoreLength = 60;
  static const int maxNoteLength = 200;

  Stream<List<Entry>> watchMonthEntries(DateTime month) {
    final start = AppDateUtils.toYyyymmdd(AppDateUtils.monthStart(month));
    final end = AppDateUtils.toYyyymmdd(AppDateUtils.monthEnd(month));
    return (_db.select(_db.entries)
          ..where(
            (t) =>
                t.date.isBiggerOrEqualValue(start) &
                t.date.isSmallerOrEqualValue(end),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.date),
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Future<List<Entry>> getEntriesInRange(DateTime from, DateTime to) {
    final start = AppDateUtils.toYyyymmdd(AppDateUtils.dateOnly(from));
    final end = AppDateUtils.toYyyymmdd(AppDateUtils.dateOnly(to));
    return (_db.select(_db.entries)
          ..where(
            (t) =>
                t.date.isBiggerOrEqualValue(start) &
                t.date.isSmallerOrEqualValue(end),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.date),
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<Entry?> getEntryById(int id) {
    return (_db.select(_db.entries)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<Entry> insertEntry({
    required String type,
    required int amountMinor,
    required DateTime date,
    String storeOrSource = '',
    int? categoryId,
    int? homeId,
    int? personId,
    String? note,
  }) async {
    _validateEntry(
      type: type,
      amountMinor: amountMinor,
      categoryId: categoryId,
      homeId: homeId,
    );

    final trimmedStore = _truncate(storeOrSource.trim(), maxStoreLength);
    final trimmedNote = _normalizeNote(note);
    final now = DateTime.now();

    return _db.into(_db.entries).insertReturning(
          EntriesCompanion.insert(
            type: type,
            amountMinor: amountMinor,
            date: AppDateUtils.dateOnly(date),
            storeOrSource: Value(trimmedStore),
            categoryId: Value(type == EntryType.expense ? categoryId : null),
            homeId: Value(type == EntryType.expense ? homeId : null),
            personId: Value(type == EntryType.expense ? personId : null),
            note: Value(trimmedNote),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> updateEntry({
    required int id,
    required String type,
    required int amountMinor,
    required DateTime date,
    String storeOrSource = '',
    int? categoryId,
    int? homeId,
    int? personId,
    String? note,
  }) async {
    _validateEntry(
      type: type,
      amountMinor: amountMinor,
      categoryId: categoryId,
      homeId: homeId,
    );

    final trimmedStore = _truncate(storeOrSource.trim(), maxStoreLength);
    final trimmedNote = _normalizeNote(note);

    await (_db.update(_db.entries)..where((t) => t.id.equals(id))).write(
      EntriesCompanion(
        amountMinor: Value(amountMinor),
        date: Value(AppDateUtils.dateOnly(date)),
        storeOrSource: Value(trimmedStore),
        categoryId: Value(type == EntryType.expense ? categoryId : null),
        homeId: Value(type == EntryType.expense ? homeId : null),
        personId: Value(type == EntryType.expense ? personId : null),
        note: Value(trimmedNote),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> restoreEntry(Entry entry) async {
    await _db.into(_db.entries).insertOnConflictUpdate(
          EntriesCompanion(
            id: Value(entry.id),
            type: Value(entry.type),
            amountMinor: Value(entry.amountMinor),
            date: Value(entry.date),
            storeOrSource: Value(entry.storeOrSource),
            categoryId: Value(entry.categoryId),
            homeId: Value(entry.homeId),
            personId: Value(entry.personId),
            note: Value(entry.note),
            createdAt: Value(entry.createdAt),
            updatedAt: Value(entry.updatedAt),
          ),
        );
  }

  Future<void> deleteEntry(int id) async {
    await (_db.delete(_db.entries)..where((t) => t.id.equals(id))).go();
  }

  static void _validateEntry({
    required String type,
    required int amountMinor,
    int? categoryId,
    int? homeId,
  }) {
    if (type != EntryType.expense && type != EntryType.income) {
      throw const ValidationException('Invalid entry type.');
    }
    if (amountMinor <= 0) {
      throw const ValidationException('Enter an amount greater than 0.');
    }
    if (type == EntryType.expense) {
      if (categoryId == null) {
        throw const ValidationException('Please select a category.');
      }
      if (homeId == null) {
        throw const ValidationException('Please select a home.');
      }
    }
  }

  static String _truncate(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);

  static String? _normalizeNote(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return _truncate(trimmed, maxNoteLength);
  }
}

/// Manages app-wide settings persisted in `app_settings`.
class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  Stream<ThemeMode> watchThemeMode() {
    return (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(AppSettingKeys.themeMode)))
        .watchSingleOrNull()
        .map((row) => _parseThemeMode(row?.value));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final val = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSetting(key: AppSettingKeys.themeMode, value: val),
        );
  }

  Stream<bool> watchOptionalNoteEnabled() {
    return (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(AppSettingKeys.optionalNoteEnabled)))
        .watchSingleOrNull()
        .map((row) => row?.value == 'true');
  }

  Future<void> setOptionalNoteEnabled(bool enabled) async {
    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSetting(
            key: AppSettingKeys.optionalNoteEnabled,
            value: enabled ? 'true' : 'false',
          ),
        );
  }

  static ThemeMode _parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
