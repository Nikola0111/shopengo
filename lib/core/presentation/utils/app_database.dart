import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spiskalica/feature/category/domain/model/category_model.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';

part '../../../generated/core/presentation/utils/app_database.g.dart';

@DriftDatabase(
  tables: [StoreTable, CategoryTable, ProductTable, CartItemTable, ShoppingHistoryTable, ShoppingHistoryItemTable],
)
class AppDatabase extends _$AppDatabase {
  new([QueryExecutor? executor]) : super(executor ?? _openConnection());

  // Named constructor for creating in-memory database
  new forTesting(super.e);

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'spiskalica_database',
      native: const DriftNativeOptions(databaseDirectory: getApplicationDocumentsDirectory),
    );
  }

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedDefaultCategory();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(productTable);
      }
      if (from < 3) {
        await m.createTable(cartItemTable);
      }
      if (from < 4) {
        await m.createTable(categoryTable);
        await _seedDefaultCategory();
        // Existing products land in the default category through the column's default value.
        await m.addColumn(productTable, productTable.categoryId);
      }
      if (from < 5) {
        await m.addColumn(storeTable, storeTable.isShopping);
        await m.addColumn(cartItemTable, cartItemTable.isChecked);
      }
      if (from < 6) {
        await m.createTable(shoppingHistoryTable);
        await m.createTable(shoppingHistoryItemTable);
      }
      if (from < 7) {
        // Quantities became decimal, e.g. 1,5 kg. Recreating the tables copies the whole numbers over.
        await m.alterTable(TableMigration(cartItemTable));
        await m.alterTable(TableMigration(shoppingHistoryItemTable));
      }
    },
    // SQLite ignores foreign keys unless they're enabled per connection.
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _seedDefaultCategory() {
    return into(categoryTable).insert(
      CategoryTableCompanion.insert(
        id: const Value(CategoryModel.defaultCategoryId),
        title: CategoryModel.defaultCategoryTitle,
        color: CategoryModel.defaultCategoryColor,
      ),
    );
  }
}

class StoreTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get storeName => text().withLength(min: 0, max: 32)();
  TextColumn get currency => text().withLength(min: 0, max: 10).nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get previousShoppingDate => dateTime().nullable()();
  RealColumn get previousShoppingAmountSpent => real().nullable()();
  IntColumn get previousShoppingArticlesBought => integer().nullable()();
  // Whether the store's list is being shopped, as opposed to prepared.
  BoolColumn get isShopping => boolean().withDefault(const Constant(false))();
}

class CategoryTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 32)();
  // ARGB color value.
  IntColumn get color => integer()();
}

class ProductTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 64)();
  TextColumn get amountType => textEnum<AmountType>()();
  // Products of a deleted category fall back to the default one.
  IntColumn get categoryId => integer()
      .references(CategoryTable, #id, onDelete: KeyAction.setDefault)
      .withDefault(const Constant(CategoryModel.defaultCategoryId))();
}

/// How many of a product are in a store's cart. Products are shared by all stores.
class CartItemTable extends Table {
  IntColumn get storeId => integer().references(StoreTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get productId => integer().references(ProductTable, #id, onDelete: KeyAction.cascade)();
  // Zero once the product's unit changes, until a new amount is set.
  // Drift's check constraints reference the column's own getter.
  // ignore: recursive_getters
  RealColumn get quantity => real().check(quantity.isBiggerOrEqualValue(0))();
  // Whether the product was put in the basket while shopping.
  BoolColumn get isChecked => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {storeId, productId};
}

/// A finished shopping at a store, kept in its shopping history.
class ShoppingHistoryTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().references(StoreTable, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get date => dateTime()();
  RealColumn get amountSpent => real().nullable()();
}

/// A product bought in a shopping, as kept in the shopping history.
///
/// Its name and amount type are copied from the product, so history stays the same when the product changes or is
/// deleted.
class ShoppingHistoryItemTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get shoppingHistoryId => integer().references(ShoppingHistoryTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get productName => text().withLength(min: 1, max: 64)();
  TextColumn get amountType => textEnum<AmountType>()();
  RealColumn get quantity => real()();
  // Not filled in yet.
  RealColumn get price => real().withDefault(const Constant(0))();
}
