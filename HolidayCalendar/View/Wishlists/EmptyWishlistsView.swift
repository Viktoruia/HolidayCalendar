import SwiftUI

struct EmptyWishlistsView: View {
    let filterOption: WishlistsView.FilterOption
    
    var body: some View {
        VStack(spacing: 25) {
            Image(systemName: filterOption.icon)
                .font(.system(size: 70))
                .foregroundColor(.secondary)
                .padding(.top, 50)
            
            VStack(spacing: 8) {
                Text(getTitle())
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(getMessage())
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            if filterOption == .all {
                VStack(spacing: 15) {
                    Text("Как начать:")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.blue)
                                .font(.title3)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Создайте свой первый вишлист")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("Нажмите на кнопку меню и выберите 'Создать вишлист'")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        HStack(spacing: 12) {
                            Image(systemName: "person.2.fill")
                                .foregroundColor(.green)
                                .font(.title3)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Добавьте друзей")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("Вишлисты друзей появятся здесь автоматически")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        HStack(spacing: 12) {
                            Image(systemName: "gift.fill")
                                .foregroundColor(.orange)
                                .font(.title3)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Добавьте товары")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("В вишлисте можно добавлять товары с ссылками и описанием")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                .padding(.horizontal, 30)
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 50)
    }
    
    private func getTitle() -> String {
        switch filterOption {
        case .all:
            return "Нет вишлистов"
        case .mine:
            return "У вас еще нет вишлистов"
        case .friends:
            return "У друзей нет вишлистов"
        }
    }
    
    private func getMessage() -> String {
        switch filterOption {
        case .all:
            return "Создайте свой первый вишлист или добавьте друзей, чтобы увидеть их вишлисты"
        case .mine:
            return "Нажмите на кнопку меню и выберите 'Создать вишлист', чтобы начать"
        case .friends:
            return "Когда ваши друзья создадут вишлисты, они появятся здесь"
        }
    }
}
