// lib/data/local/daos/category_dao.dart

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../tables/category_table.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.db);

  Stream<List<Category>> watchAllCategories() {
    return (select(categories)
          ..where((c) => c.isDeleted.equals(false))
          ..orderBy([
            (c) => OrderingTerm.desc(c.isDefault),
            (c) => OrderingTerm.asc(c.name),
          ]))
        .watch();
  }

  Stream<List<Category>> watchCategoriesByType(String type) {
    return (select(categories)
          ..where((c) => c.type.equals(type) & c.isDeleted.equals(false))
          ..orderBy([
            (c) => OrderingTerm.desc(c.isDefault),
            (c) => OrderingTerm.asc(c.name),
          ]))
        .watch();
  }

  Future<List<Category>> getAllCategories() {
    return select(categories).get();
  }

  Future<int> createCategory(CategoriesCompanion category) {
    return into(categories).insert(category);
  }

  Future<void> updateCategory(int id, CategoriesCompanion category) {
    return (update(categories)
          ..where((c) => c.id.equals(id) & c.isDefault.equals(false)))
        .write(category);
  }

  Future<void> deleteCategory(int id) {
    return (update(categories)
          ..where((c) => c.id.equals(id) & c.isDefault.equals(false)))
        .write(const CategoriesCompanion(isDeleted: Value(true)));
  }
}
