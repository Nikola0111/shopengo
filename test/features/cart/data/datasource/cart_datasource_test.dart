import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spiskalica/core/presentation/utils/app_database.dart';
import 'package:spiskalica/feature/cart/data/datasource/cart_datasource.dart';
import 'package:spiskalica/feature/home/data/datasource/store_datasource.dart';
import 'package:spiskalica/feature/product/data/datasource/product_datasource.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';

void main() {
  late AppDatabase database;
  late CartDatasource datasource;
  late ProductDatasource productDatasource;
  late int maxiId;
  late int ideaId;
  late int milkId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    datasource = CartDatasource(database);
    productDatasource = ProductDatasource(database);
    final storeDatasource = StoreDatasource(database);
    maxiId = await storeDatasource.createStore('Maxi');
    ideaId = await storeDatasource.createStore('Idea');
    milkId = await productDatasource.createProduct(name: 'Mleko', amountType: AmountType.liter);
  });

  tearDown(() => database.close());

  test('adding a product twice increments its quantity', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);

    final items = await datasource.getCartItems(maxiId);

    expect(items.single.quantity, 2);
  });

  test('the same product has a separate quantity per store', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.addProduct(storeId: ideaId, productId: milkId, quantity: 1, step: 1);

    expect((await datasource.getCartItems(maxiId)).single.quantity, 2);
    expect((await datasource.getCartItems(ideaId)).single.quantity, 1);
  });

  test('updating and removing a cart item', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);

    expect(await datasource.updateQuantity(storeId: maxiId, productId: milkId, quantity: 5), isTrue);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 5);

    expect(await datasource.removeProduct(storeId: maxiId, productId: milkId), isTrue);
    expect(await datasource.getCartItems(maxiId), isEmpty);
  });

  test('decreasing takes one off and removes the item after the last one', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.addProduct(storeId: ideaId, productId: milkId, quantity: 1, step: 1);

    await datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 1);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 1);

    await datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 1);
    expect(await datasource.getCartItems(maxiId), isEmpty);
    expect((await datasource.getCartItems(ideaId)).single.quantity, 1);
  });

  test('quick successive decreases each take one off', () async {
    for (var i = 0; i < 3; i++) {
      await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    }

    await Future.wait([
      datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 1),
      datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 1),
    ]);

    expect((await datasource.getCartItems(maxiId)).single.quantity, 1);
  });

  test('deleting a product removes it from every cart', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.addProduct(storeId: ideaId, productId: milkId, quantity: 1, step: 1);

    await productDatasource.deleteProduct(milkId);

    expect(await datasource.getCartItems(maxiId), isEmpty);
    expect(await datasource.getCartItems(ideaId), isEmpty);
  });

  test('a cart item must point to an existing store and product', () async {
    expect(
      () => datasource.addProduct(storeId: 999, productId: milkId, quantity: 1, step: 1),
      throwsA(isA<SqliteException>()),
    );
  });

  test('toggling checks a product off and back on', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    expect((await datasource.getCartItems(maxiId)).single.isChecked, isFalse);

    await datasource.toggleChecked(storeId: maxiId, productId: milkId);
    expect((await datasource.getCartItems(maxiId)).single.isChecked, isTrue);

    await datasource.toggleChecked(storeId: maxiId, productId: milkId);
    expect((await datasource.getCartItems(maxiId)).single.isChecked, isFalse);
  });

  test('quick successive toggles each take effect', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);

    await Future.wait([
      datasource.toggleChecked(storeId: maxiId, productId: milkId),
      datasource.toggleChecked(storeId: maxiId, productId: milkId),
    ]);

    expect((await datasource.getCartItems(maxiId)).single.isChecked, isFalse);
  });

  test('adding puts the given quantity on the list, then adds a step each time', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1.5, step: 0.5);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 1.5);

    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1.5, step: 0.5);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 2);
  });

  test('decreasing takes a step off and removes the item when nothing would be left', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 0.8, step: 0.5);

    await datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 0.5);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 0.3);

    await datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 0.5);
    expect(await datasource.getCartItems(maxiId), isEmpty);
  });

  test('stepping a typed decimal quantity does not drift', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 0.5);
    await datasource.updateQuantity(storeId: maxiId, productId: milkId, quantity: 0.1);
    for (var i = 0; i < 3; i++) {
      await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 0.2);
    }

    expect((await datasource.getCartItems(maxiId)).single.quantity, 0.7);
  });

  test('resetting sets the quantity to zero on every list, and + then adds a step', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 3, step: 1);
    await datasource.addProduct(storeId: ideaId, productId: milkId, quantity: 2, step: 1);

    await datasource.resetQuantity(milkId);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 0);
    expect((await datasource.getCartItems(ideaId)).single.quantity, 0);

    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 0.5);
    expect((await datasource.getCartItems(maxiId)).single.quantity, 0.5);
  });

  test('decreasing a zero quantity removes the item', () async {
    await datasource.addProduct(storeId: maxiId, productId: milkId, quantity: 1, step: 1);
    await datasource.resetQuantity(milkId);

    await datasource.decreaseQuantity(storeId: maxiId, productId: milkId, step: 1);

    expect(await datasource.getCartItems(maxiId), isEmpty);
  });
}
