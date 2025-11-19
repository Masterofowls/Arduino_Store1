import { create } from 'zustand';

export const useStore = create((set, get) => ({
  // Cart State
  cart: {
    items: [],
    totalPrice: 0,
    totalItems: 0,
  },
  
  setCart: (cart) => set({ cart }),
  
  addToCart: (product) => set((state) => {
    const existingItem = state.cart.items.find(item => item.id === product.id);
    
    let items;
    if (existingItem) {
      items = state.cart.items.map(item =>
        item.id === product.id
          ? { ...item, quantity: item.quantity + 1 }
          : item
      );
    } else {
      items = [...state.cart.items, { ...product, quantity: 1 }];
    }
    
    const totalPrice = items.reduce((sum, item) => sum + (item.price * item.quantity), 0);
    const totalItems = items.reduce((sum, item) => sum + item.quantity, 0);
    
    return {
      cart: { items, totalPrice, totalItems }
    };
  }),
  
  removeFromCart: (productId) => set((state) => {
    const items = state.cart.items.filter(item => item.id !== productId);
    const totalPrice = items.reduce((sum, item) => sum + (item.price * item.quantity), 0);
    const totalItems = items.reduce((sum, item) => sum + item.quantity, 0);
    
    return {
      cart: { items, totalPrice, totalItems }
    };
  }),
  
  updateCartItem: (productId, quantity) => set((state) => {
    const items = state.cart.items.map(item =>
      item.id === productId ? { ...item, quantity } : item
    );
    const totalPrice = items.reduce((sum, item) => sum + (item.price * item.quantity), 0);
    const totalItems = items.reduce((sum, item) => sum + item.quantity, 0);
    
    return {
      cart: { items, totalPrice, totalItems }
    };
  }),
  
  clearCart: () => set({ cart: { items: [], totalPrice: 0, totalItems: 0 } }),
  
  // User State
  user: null,
  isAuthenticated: false,
  
  setUser: (user) => set({ user, isAuthenticated: !!user }),
  logout: () => set({ user: null, isAuthenticated: false }),
  
  // UI State
  showCart: false,
  showMenu: false,
  
  setShowCart: (show) => set({ showCart: show }),
  setShowMenu: (show) => set({ showMenu: show }),
  
  // Notifications
  notifications: [],
  
  addNotification: (notification) => set((state) => ({
    notifications: [...state.notifications, { ...notification, id: Date.now() }]
  })),
  
  removeNotification: (id) => set((state) => ({
    notifications: state.notifications.filter(n => n.id !== id)
  })),
}));
