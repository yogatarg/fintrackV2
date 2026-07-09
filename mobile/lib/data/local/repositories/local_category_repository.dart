// lib/data/local/repositories/local_category_repository.dart

import '../../../core/database/app_database.dart';
import '../daos/category_dao.dart';

class LocalCategoryRepository {
  final CategoryDao _dao;

  LocalCategoryRepository(this._dao);

  Stream<List<Category>> watchAll() => _dao.watchAllCategories();

  Stream<List<Category>> watchByType(String type) =>
      _dao.watchCategoriesByType(type);

  Future<List<Category>> getAll() => _dao.getAllCategories();

  Future<int> create(CategoriesCompanion data) => _dao.createCategory(data);

  Future<void> update(int id, CategoriesCompanion data) =>
      _dao.updateCategory(id, data);

  Future<void> delete(int id) => _dao.deleteCategory(id);
}
