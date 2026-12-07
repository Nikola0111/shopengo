import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spiskalica/core/presentation/utils/app_database.dart';

/// The tables as schema version 6 created them, with whole number quantities, and some data in them.
const _schemaV6 = '''
CREATE TABLE "store_table" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "store_name" TEXT NOT NULL,
  "currency" TEXT NULL, "created_at" INTEGER NOT NULL, "previous_shopping_date" INTEGER NULL,
  "previous_shopping_amount_spent" REAL NULL, "previous_shopping_articles_bought" INTEGER NULL,
  "is_shopping" INTEGER NOT NULL DEFAULT 0 CHECK ("is_shopping" IN (0, 1)));
CREATE TABLE "category_table" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "title" TEXT NOT NULL,
  "color" INTEGER NOT NULL);
CREATE TABLE "product_table" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL,
  "amount_type" TEXT NOT NULL,
  "category_id" INTEGER NOT NULL DEFAULT 1 REFERENCES category_table (id) ON DELETE SET DEFAULT);
CREATE TABLE "cart_item_table" ("store_id" INTEGER NOT NULL REFERENCES store_table (id) ON DELETE CASCADE,
  "product_id" INTEGER NOT NULL REFERENCES product_table (id) ON DELETE CASCADE,
  "quantity" INTEGER NOT NULL CHECK("quantity" > 0),
  "is_checked" INTEGER NOT NULL DEFAULT 0 CHECK ("is_checked" IN (0, 1)), PRIMARY KEY ("store_id", "product_id"));
CREATE TABLE "shopping_history_table" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "store_id" INTEGER NOT NULL REFERENCES store_table (id) ON DELETE CASCADE, "date" INTEGER NOT NULL,
  "amount_spent" REAL NULL);
CREATE TABLE "shopping_history_item_table" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "shopping_history_id" INTEGER NOT NULL REFERENCES shopping_history_table (id) ON DELETE CASCADE,
  "product_name" TEXT NOT NULL, "amount_type" TEXT NOT NULL, "quantity" INTEGER NOT NULL,
  "price" REAL NOT NULL DEFAULT 0.0);

INSERT INTO category_table (id, title, color) VALUES (1, 'Other', 0);
INSERT INTO store_table (id, store_name, created_at) VALUES (1, 'Maxi', 0);
INSERT INTO product_table (id, name, amount_type) VALUES (1, 'Mleko', 'liter');
INSERT INTO cart_item_table (store_id, product_id, quantity, is_checked) VALUES (1, 1, 3, 1);
INSERT INTO shopping_history_table (id, store_id, date) VALUES (1, 1, 0);
INSERT INTO shopping_history_item_table (shopping_history_id, product_name, amount_type, quantity)
  VALUES (1, 'Mleko', 'liter', 2);
''';

void main() {
  test('upgrading from version 6 keeps quantities and allows decimal ones', () async {
    final database = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (db) {
          db
            ..execute(_schemaV6)
            ..userVersion = 6;
        },
      ),
    );
    addTearDown(database.close);

    final cartItem = await database.select(database.cartItemTable).getSingle();
    expect(cartItem.quantity, 3);
    expect(cartItem.isChecked, isTrue);
    expect((await database.select(database.shoppingHistoryItemTable).getSingle()).quantity, 2);

    await database.update(database.cartItemTable).write(const CartItemTableCompanion(quantity: Value(1.5)));
    expect((await database.select(database.cartItemTable).getSingle()).quantity, 1.5);
  });
}
