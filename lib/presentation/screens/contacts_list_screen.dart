import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/contact.dart';
import '../bloc/contacts_bloc.dart';
import '../bloc/contacts_event.dart';
import '../bloc/contacts_state.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/contact_list_item.dart';
import '../widgets/empty_error_state.dart';

class ContactsListScreen extends StatefulWidget {
  const ContactsListScreen({super.key});

  @override
  State<ContactsListScreen> createState() => _ContactsListScreenState();
}

class _ContactsListScreenState extends State<ContactsListScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= maxScroll - 240) {
      context.read<ContactsBloc>().add(const LoadMoreContacts());
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ContactsBloc, ContactsState>(
      listenWhen: (previous, current) =>
          previous.actionMessage != current.actionMessage &&
          current.actionMessage != null,
      listener: (context, state) {
        final message = state.actionMessage;
        if (message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
          context.read<ContactsBloc>().add(const ClearActionMessage());
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Contacts'),
            actions: [
              if (state.contacts.any((c) => c.syncStatus == SyncStatus.failed))
                IconButton(
                  tooltip: 'Retry failed syncs',
                  onPressed: state.isSyncing
                      ? null
                      : () => context
                          .read<ContactsBloc>()
                          .add(const RetryFailedSyncRequested()),
                  icon: const Icon(Icons.sync_problem),
                ),
              IconButton(
                tooltip: 'Sync now',
                onPressed: state.isSyncing
                    ? null
                    : () => context
                        .read<ContactsBloc>()
                        .add(const SyncRequested()),
                icon: state.isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
              ),
            ],
          ),
          body: Column(
            children: [
              ConnectivityBanner(
                isOnline: state.isOnline,
                pendingSyncCount: state.pendingSyncCount,
                isSyncing: state.isSyncing,
                onSyncTap: () =>
                    context.read<ContactsBloc>().add(const SyncRequested()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: SearchBar(
                      controller: _searchController,
                      hintText: 'Search by name or email...',
                      leading: const Icon(Icons.search),
                      elevation: const WidgetStatePropertyAll(0),
                      side: WidgetStatePropertyAll(
                        BorderSide(
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant
                              .withValues(alpha: 0.7),
                        ),
                      ),
                      trailing: [
                        if (state.searchQuery.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              context
                                  .read<ContactsBloc>()
                                  .add(const SearchQueryChanged(''));
                            },
                          ),
                      ],
                      onChanged: (value) {
                        context
                            .read<ContactsBloc>()
                            .add(SearchQueryChanged(value));
                      },
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _buildBody(context, state),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => context.push('/contacts/new'),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add Contact'),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ContactsState state) {
    if (state.status == ContactsStatus.loading && state.contacts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == ContactsStatus.error && state.contacts.isEmpty) {
      return EmptyErrorState(
        icon: Icons.error_outline,
        title: 'Unable to load contacts',
        subtitle: state.errorMessage ?? 'Please try again.',
        actionLabel: 'Retry',
        onAction: () => context
            .read<ContactsBloc>()
            .add(const LoadContacts(forceRefresh: true)),
      );
    }

    if (state.contacts.isEmpty) {
      return EmptyErrorState(
        icon: state.isSearching ? Icons.search_off : Icons.contacts_outlined,
        title: state.isSearching ? 'No matching contacts' : 'No contacts yet',
        subtitle: state.isSearching
            ? 'Try a different name or email address.'
            : 'Pull down to refresh or tap Add Contact to create one.',
        actionLabel: state.isSearching ? null : 'Refresh',
        onAction: state.isSearching
            ? null
            : () => context
                .read<ContactsBloc>()
                .add(const LoadContacts(forceRefresh: true)),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<ContactsBloc>();
        bloc.add(const LoadContacts(forceRefresh: true));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= 640;
          final horizontalPadding = isTablet ? 24.0 : 16.0;

          if (!isTablet) {
            return ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                8,
                horizontalPadding,
                96,
              ),
              itemCount: state.contacts.length + (state.isLoadingMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index >= state.contacts.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final contact = state.contacts[index];
                return ContactListItem(
                  contact: contact,
                  onTap: () => context.push(
                    '/contacts/${contact.localId}',
                    extra: contact,
                  ),
                );
              },
            );
          }

          final crossAxisCount = constraints.maxWidth >= 1000 ? 3 : 2;
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final cardHeight = (94 * textScale).clamp(94.0, 150.0);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      8,
                      horizontalPadding,
                      24,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: cardHeight,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final contact = state.contacts[index];
                          return ContactListItem(
                            contact: contact,
                            onTap: () => context.push(
                              '/contacts/${contact.localId}',
                              extra: contact,
                            ),
                          );
                        },
                        childCount: state.contacts.length,
                      ),
                    ),
                  ),
                  if (state.isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 96),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else
                    const SliverToBoxAdapter(child: SizedBox(height: 80)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
