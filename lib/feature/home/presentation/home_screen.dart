import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:spiskalica/core/domain/repository/di.dart' show container;
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/feature/history/presentation/history_screen.dart';
import 'package:spiskalica/feature/home/data/repository/store_repository_impl.dart';
import 'package:spiskalica/feature/home/domain/cubit/home_bloc.dart';
import 'package:spiskalica/feature/home/domain/cubit/home_event.dart';
import 'package:spiskalica/feature/home/domain/cubit/home_state.dart';
import 'package:spiskalica/feature/home/domain/model/store_model.dart';
import 'package:spiskalica/feature/home/presentation/widgets/empty_stores.dart';
import 'package:spiskalica/feature/home/presentation/widgets/home_app_bar.dart';
import 'package:spiskalica/feature/home/presentation/widgets/home_text_field.dart';
import 'package:spiskalica/feature/home/presentation/widgets/new_store_sheet.dart';
import 'package:spiskalica/feature/home/presentation/widgets/store_card.dart';
import 'package:spiskalica/feature/home/presentation/widgets/store_sheet.dart';
import 'package:spiskalica/feature/shopping/presentation/shopping_screen.dart';

class HomeScreen extends StatefulWidget {
  const new({super.key});
  static const path = 'home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _homeTextFieldController = TextEditingController();
  final _homeTextFieldFocusNode = FocusNode();

  @override
  void dispose() {
    _homeTextFieldController.dispose();
    _homeTextFieldFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CustomColors.of(context).primary,
      body: BlocProvider<HomeBloc>(
        create: (context) => HomeBloc(container.resolve<StoreRepositoryImpl>())..add(LoadStoresEvent()),
        child: BlocConsumer<HomeBloc, HomeState>(
          listener: (context, state) {
            if (state is HomeCreatingStoreState) {
              _homeTextFieldController.clear();
            }
            if ((state is HomeCreatingStoreState || state is HomeSearchingStoresState) &&
                !_homeTextFieldFocusNode.hasFocus) {
              // The field only becomes focusable once this state is built, so focus it after the frame.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _homeTextFieldFocusNode.requestFocus();
              });
            }
          },
          builder: (context, state) {
            if (state is HomeStoresReadyState || state is HomeCreatingStoreState || state is HomeSearchingStoresState) {
              final hasNoStores = state is HomeStoresReadyState && state.stores.isEmpty;
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      HomeAppBar(
                        totalStores: state.stores.length,
                        isCreating: state is HomeCreatingStoreState,
                        isSearching: state is HomeSearchingStoresState,
                        onAddPressed: () => hasNoStores
                            ? _showNewStoreSheet(context)
                            : context.read<HomeBloc>().add(HomeCreatingStoreEvent()),
                        onSearchPressed: () => context.read<HomeBloc>().add(HomeQueryStoresEvent(query: null)),
                        onCancel: () => _onCancel(context),
                        onCreateStore: () => _onCreateStore(context),
                      ),
                      if (hasNoStores)
                        Expanded(child: EmptyStores(onAddStorePressed: () => _showNewStoreSheet(context)))
                      else ...[
                        const SizedBox(height: 12),
                        HomeTextField(
                          isVisible: state is HomeCreatingStoreState || state is HomeSearchingStoresState,
                          onDone: () {
                            if (context.read<HomeBloc>().state is HomeCreatingStoreState) {
                              _onCreateStore(context);
                            }
                          },
                          controller: _homeTextFieldController,
                          focusNode: _homeTextFieldFocusNode,
                          onChanged: (value) {
                            final bloc = context.read<HomeBloc>();
                            if (bloc.state is HomeSearchingStoresState) {
                              bloc.add(HomeQueryStoresEvent(query: value));
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: ListView.builder(
                            itemCount: state.stores.length,
                            itemBuilder: (context, index) {
                              final store = state.stores[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: StoreCard(
                                  store: store,
                                  onOpenStore: () => _openStore(context, store),
                                  onHistoryPressed: () => context.pushNamed(HistoryScreen.path, extra: store),
                                  onMorePressed: () => _showStoreSheet(context, store),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Future<void> _openStore(BuildContext context, StoreModel store) async {
    final bloc = context.read<HomeBloc>();
    await context.pushNamed(ShoppingScreen.path, extra: store);
    // Shopping may have started or finished, changing the store's phase and previous shopping.
    bloc.add(LoadStoresEvent());
  }

  Future<void> _showStoreSheet(BuildContext context, StoreModel store) async {
    final bloc = context.read<HomeBloc>();
    if (await StoreSheet.show(context, store: store)) {
      bloc.add(HomeDeleteStoreEvent(storeId: store.id));
    }
  }

  Future<void> _showNewStoreSheet(BuildContext context) async {
    final bloc = context.read<HomeBloc>();
    final storeName = await NewStoreSheet.show(context);
    if (storeName != null) {
      bloc.add(HomeSubmitNewStoreEvent(storeName: storeName));
    }
  }

  void _onCancel(BuildContext context) {
    _onFieldCollapse();
    context.read<HomeBloc>().add(LoadStoresEvent());
  }

  void _onCreateStore(BuildContext context) {
    final storeName = _homeTextFieldController.text.trim();
    if (storeName.isEmpty) return;

    context.read<HomeBloc>().add(HomeSubmitNewStoreEvent(storeName: storeName));
    _onFieldCollapse();
  }

  void _onFieldCollapse() {
    _homeTextFieldController.clear();
    _homeTextFieldFocusNode.unfocus();
  }
}
