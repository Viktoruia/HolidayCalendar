import SwiftUI

struct DeletedWishlistsView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: WishlistViewModel
    @State private var isLoading = false
    @State private var deletedWishlists: [Wishlist] = []
    @State private var errorMessage: String?
    @State private var showingClearAlert = false
    
    init() {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeWishlistViewModel())
    }
    
    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Загрузка...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if deletedWishlists.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "archivebox")
                            .font(.system(size: 70))
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 8) {
                            Text("Корзина пуста")
                                .font(.title2)
                                .fontWeight(.semibold)
                            
                            Text("Удаленные вишлисты появятся здесь")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(deletedWishlists) { wishlist in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(wishlist.title)
                                        .font(.body)
                                        .fontWeight(.medium)
                                    
                                    if let description = wishlist.description {
                                        Text(description)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    
                                    HStack {
                                        Text(wishlist.theme.rawValue)
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                        
                                        Spacer()
                                        
                                        Text("Удален: \(wishlist.updatedAt, style: .date)")
                                            .font(.caption2)
                                            .foregroundColor(.red)
                                    }
                                }
                                
                                Spacer()

                                Button {
                                    Task {
                                        await restoreWishlist(wishlist)
                                    }
                                } label: {
                                    Image(systemName: "arrow.uturn.backward.circle")
                                        .foregroundColor(.green)
                                        .font(.title2)
                                }
                                .buttonStyle(BorderlessButtonStyle())
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete(perform: deletePermanently)
                    }
                    .listStyle(InsetGroupedListStyle())
                }
            }
            .navigationTitle("Корзина")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Закрыть") {
                        dismiss()
                    }
                }
                
                if !deletedWishlists.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Очистить") {
                            showingClearAlert = true
                        }
                        .foregroundColor(.red)
                    }
                }
            }
            .alert("Ошибка", isPresented: .constant(errorMessage != nil)) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                }
            }
            .alert("Очистить корзину?", isPresented: $showingClearAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Очистить", role: .destructive) {
                    clearAllDeleted()
                }
            } message: {
                Text("Все вишлисты будут удалены навсегда. Это действие нельзя отменить.")
            }
            .onAppear {
                loadDeletedWishlists()
            }
            .refreshable {
                await loadDeletedWishlistsAsync()
            }
        }
    }
    
    private func loadDeletedWishlists() {
        Task {
            await loadDeletedWishlistsAsync()
        }
    }
    
    private func loadDeletedWishlistsAsync() async {
        isLoading = true
        errorMessage = nil
        
        do {
            deletedWishlists = try await viewModel.fetchDeletedWishlists()
        } catch {
            errorMessage = "Ошибка загрузки: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func restoreWishlist(_ wishlist: Wishlist) async {
        do {
            try await viewModel.restoreWishlist(wishlist)
            await loadDeletedWishlistsAsync()
        } catch {
            errorMessage = "Ошибка восстановления: \(error.localizedDescription)"
        }
    }
    
    private func deletePermanently(at offsets: IndexSet) {
        for index in offsets {
            let wishlist = deletedWishlists[index]
            Task {
                do {
                    try await viewModel.deleteWishlistPermanently(wishlist)
                    await loadDeletedWishlistsAsync()
                } catch {
                    errorMessage = "Ошибка удаления: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func clearAllDeleted() {
        Task {
            for wishlist in deletedWishlists {
                do {
                    try await viewModel.deleteWishlistPermanently(wishlist)
                } catch {
                    errorMessage = "Ошибка удаления: \(error.localizedDescription)"
                }
            }
            await loadDeletedWishlistsAsync()
        }
    }
}
