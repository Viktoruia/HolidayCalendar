import SwiftUI

struct FriendsView: View {
    @StateObject private var viewModel: FriendViewModel
    @State private var showingAddFriend = false
    @State private var showingAddFriendByEmail = false
    @State private var searchText = ""
    @State private var selectedCategory: Friend.FriendCategory? = nil
    
    init(viewModel: FriendViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    private var filteredFriends: [Friend] {
        var friends = viewModel.friends
        
        if !searchText.isEmpty {
            friends = friends.filter { friend in
                friend.name.localizedCaseInsensitiveContains(searchText) ||
                (friend.email?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        if let category = selectedCategory {
            friends = friends.filter { $0.category == category }
        }
        
        return friends
    }
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading && viewModel.friends.isEmpty {
                    ProgressView("Загрузка друзей...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredFriends.isEmpty {
                    EmptyFriendsView()
                } else {
                    List {
                        Section(header: Text("Мои друзья (\(filteredFriends.count))")) {
                            ForEach(filteredFriends) { friend in
                                NavigationLink(destination: FriendWishlistsView(friend: friend)) {
                                    FriendRow(friend: friend)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        Task {
                                            await viewModel.deleteFriend(friend)
                                        }
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(InsetGroupedListStyle())
                }
            }
            .navigationTitle("Друзья")
            .searchable(text: $searchText, prompt: "Поиск друзей")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            showingAddFriend = true
                        } label: {
                            Label("Добавить вручную", systemImage: "person.badge.plus")
                        }
                        
                        Button {
                            showingAddFriendByEmail = true
                        } label: {
                            Label("Добавить по email", systemImage: "envelope.badge")
                        }
                        
                        Divider()
                        
                        Menu {
                            ForEach(Friend.FriendCategory.allCases, id: \.self) { category in
                                Button {
                                    selectedCategory = selectedCategory == category ? nil : category
                                } label: {
                                    HStack {
                                        Image(systemName: category.icon)
                                            .foregroundColor(.secondary)
                                        Text(category.rawValue)
                                        Spacer()
                                        if selectedCategory == category {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                            
                            Button {
                                selectedCategory = nil
                            } label: {
                                HStack {
                                    Text("Сбросить фильтр")
                                    Spacer()
                                    if selectedCategory == nil {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        } label: {
                            Label("Фильтр по категории", systemImage: "line.3.horizontal.decrease.circle")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddFriend) {
                AddFriendView(onFriendAdded: {
                    Task {
                        await viewModel.loadFriends()
                    }
                })
            }
            .sheet(isPresented: $showingAddFriendByEmail) {
                AddFriendByEmailView(onFriendAdded: {
                    Task {
                        await viewModel.loadFriends()
                    }
                })
            }
            .refreshable {
                await viewModel.loadFriends()
            }
            .onAppear {
                Task {
                    await viewModel.loadFriends()
                }
            }
        }
    }
}
