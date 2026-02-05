//
//  ContentView.swift
//  MusettiApp
//
//  Created by Тамерлан Уалихайим on 05.02.2026.
//

import SwiftUI

// MARK: - Models

/// Тип категории меню: кофе или десерт.
enum MenuCategory: String, CaseIterable, Identifiable {
    case coffee = "Coffee"
    case dessert = "Dessert"

    var id: String { rawValue }

    var systemImageName: String {
        switch self {
        case .coffee: return "cup.and.saucer.fill"
        case .dessert: return "birthday.cake.fill"
        }
    }
}

/// Позиция в меню кафе.
struct MenuItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let description: String
    let price: Double
    let category: MenuCategory
    let emoji: String
}

/// Позиция в корзине.
struct CartItem: Identifiable {
    let id = UUID()
    let item: MenuItem
    var quantity: Int

    var totalPrice: Double {
        Double(quantity) * item.price
    }
}

// MARK: - ViewModel

/// ViewModel корзины и заказа.
final class CartViewModel: ObservableObject {
    @Published private(set) var cartItems: [CartItem] = []
    @Published var lastOrderMessage: String?

    var totalItemsCount: Int {
        cartItems.reduce(0) { $0 + $1.quantity }
    }

    var totalPrice: Double {
        cartItems.reduce(0) { $0 + $1.totalPrice }
    }

    func addToCart(_ menuItem: MenuItem) {
        if let index = cartItems.firstIndex(where: { $0.item == menuItem }) {
            cartItems[index].quantity += 1
        } else {
            let newItem = CartItem(item: menuItem, quantity: 1)
            cartItems.append(newItem)
        }
    }

    func removeFromCart(_ cartItem: CartItem) {
        cartItems.removeAll { $0.id == cartItem.id }
    }

    func decreaseQuantity(_ cartItem: CartItem) {
        guard let index = cartItems.firstIndex(where: { $0.id == cartItem.id }) else { return }
        if cartItems[index].quantity > 1 {
            cartItems[index].quantity -= 1
        } else {
            removeFromCart(cartItem)
        }
    }

    func clearCart() {
        cartItems.removeAll()
    }

    func placeOrder(tableName: String) {
        guard !cartItems.isEmpty else {
            lastOrderMessage = "Cart is empty. Please add something first."
            return
        }
        lastOrderMessage = "Order placed for \(tableName). Total: \(totalPrice, specifier: "%.2f") $"
        clearCart()
    }
}

// MARK: - Root View

struct ContentView: View {
    @EnvironmentObject var cart: CartViewModel

    private var menuItems: [MenuItem] {
        [
            MenuItem(
                name: "Espresso",
                description: "Rich and intense single shot.",
                price: 2.50,
                category: .coffee,
                emoji: "☕️"
            ),
            MenuItem(
                name: "Cappuccino",
                description: "Espresso with steamed milk and foam.",
                price: 3.50,
                category: .coffee,
                emoji: "🥐"
            ),
            MenuItem(
                name: "Latte",
                description: "Smooth espresso with lots of milk.",
                price: 3.80,
                category: .coffee,
                emoji: "🥛"
            ),
            MenuItem(
                name: "Cheesecake",
                description: "Classic New York style cheesecake.",
                price: 4.20,
                category: .dessert,
                emoji: "🍰"
            ),
            MenuItem(
                name: "Chocolate Brownie",
                description: "Warm, fudgy brownie with nuts.",
                price: 3.80,
                category: .dessert,
                emoji: "🍫"
            ),
            MenuItem(
                name: "Tiramisu",
                description: "Coffee‑flavoured Italian dessert.",
                price: 4.50,
                category: .dessert,
                emoji: "🍮"
            )
        ]
    }

    var body: some View {
        NavigationStack {
            TabView {
                MenuListView(menuItems: menuItems)
                    .tabItem {
                        Label("Menu", systemImage: "list.bullet")
                    }

                CartView()
                    .tabItem {
                        Label("Cart", systemImage: "cart")
                    }
                    .badge(cart.totalItemsCount)
            }
            .navigationTitle("Musetti Café")
        }
    }
}

// MARK: - Menu List

struct MenuListView: View {
    let menuItems: [MenuItem]
    @EnvironmentObject var cart: CartViewModel
    @State private var selectedCategory: MenuCategory = .coffee

    private var filteredItems: [MenuItem] {
        menuItems.filter { $0.category == selectedCategory }
    }

    var body: some View {
        VStack(spacing: 0) {
            categoryPicker
                .padding(.horizontal)
                .padding(.top, 8)

            List {
                ForEach(filteredItems) { item in
                    MenuRowView(item: item) {
                        cart.addToCart(item)
                    }
                    .listRowSeparator(.visible)
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private var categoryPicker: some View {
        HStack(spacing: 12) {
            ForEach(MenuCategory.allCases) { category in
                Button {
                    selectedCategory = category
                } label: {
                    HStack {
                        Image(systemName: category.systemImageName)
                        Text(category.rawValue)
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(selectedCategory == category ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct MenuRowView: View {
    let item: MenuItem
    let addToCart: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(item.emoji)
                .font(.largeTitle)
                .frame(width: 48, height: 48)
                .background(
                    Circle()
                        .fill(Color(.secondarySystemBackground))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                Text(item.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                Text(String(format: "$%.2f", item.price))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.accentColor)
                    .padding(.top, 4)
            }

            Spacer()

            Button {
                addToCart()
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundColor(.accentColor)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Cart View

struct CartView: View {
    @EnvironmentObject var cart: CartViewModel
    @State private var tableName: String = ""
    @State private var showConfirmation: Bool = false

    var body: some View {
        VStack {
            if cart.cartItems.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "cart")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("Your cart is empty.")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    Text("Add some coffee or desserts from the menu.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
            } else {
                List {
                    ForEach(cart.cartItems) { cartItem in
                        CartRowView(
                            cartItem: cartItem,
                            increase: { cart.addToCart(cartItem.item) },
                            decrease: { cart.decreaseQuantity(cartItem) },
                            remove: { cart.removeFromCart(cartItem) }
                        )
                    }
                }
                .listStyle(.insetGrouped)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Total:")
                            .font(.headline)
                        Spacer()
                        Text(String(format: "$%.2f", cart.totalPrice))
                            .font(.title2.bold())
                    }

                    TextField("Table or customer name", text: $tableName)
                        .textFieldStyle(.roundedBorder)

                    Button {
                        cart.placeOrder(tableName: tableName.isEmpty ? "Guest" : tableName)
                        showConfirmation = true
                        tableName = ""
                    } label: {
                        Text("Place Order")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(cart.cartItems.isEmpty)
                }
                .padding()
            }
        }
        .alert(isPresented: $showConfirmation) {
            Alert(
                title: Text("Order"),
                message: Text(cart.lastOrderMessage ?? "Your order has been placed."),
                dismissButton: .default(Text("OK"))
            )
        }
    }
}

struct CartRowView: View {
    let cartItem: CartItem
    let increase: () -> Void
    let decrease: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(cartItem.item.emoji)
                .font(.title2)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(cartItem.item.name)
                    .font(.headline)
                Text(String(format: "$%.2f each", cartItem.item.price))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack(spacing: 8) {
                Button(action: decrease) {
                    Image(systemName: "minus.circle.fill")
                }
                Text("\(cartItem.quantity)")
                    .font(.body.monospacedDigit())
                    .frame(minWidth: 24)
                Button(action: increase) {
                    Image(systemName: "plus.circle.fill")
                }
            }
            .foregroundColor(.accentColor)

            Button(action: remove) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
            .padding(.leading, 4)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    let cart = CartViewModel()
    return ContentView()
        .environmentObject(cart)
}
