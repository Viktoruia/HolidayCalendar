import SwiftUI

struct EmptyFriendsView: View {
    var body: some View {
        VStack(spacing: 25) {
            Image(systemName: "person.2.slash")
                .font(.system(size: 70))
                .foregroundColor(.secondary)
                .padding(.top, 50)
            
            VStack(spacing: 8) {
                Text("Нет друзей")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("Добавьте друзей, чтобы отслеживать их дни рождения и вишлисты")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            VStack(spacing: 15) {
                Text("Как добавить друзей:")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "envelope.badge")
                            .foregroundColor(.blue)
                            .font(.title3)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("По email")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("Добавьте друга по email, даже если он не зарегистрирован в приложении")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack(spacing: 12) {
                        Image(systemName: "person.badge.plus")
                            .foregroundColor(.green)
                            .font(.title3)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Вручную")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("Добавьте друга вручную, указав имя и дату рождения")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack(spacing: 12) {
                        Image(systemName: "person.2.fill")
                            .foregroundColor(.orange)
                            .font(.title3)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Друзья из приложения")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("Найдите друзей, которые уже зарегистрированы в приложении")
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
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 50)
    }
}
