import { productService, cartService } from './api/service.js';
import { useStore } from './store/index.js';

// Initialize store
const store = useStore;

// DOM Elements
const header = document.getElementById('header');
const productsGrid = document.getElementById('products');
const hero = document.getElementById('hero');
const cartModal = document.getElementById('cart-modal');

let currentProducts = [];
let allProducts = [];

// Initialize App
async function init() {
  try {
    // Load products
    const response = await productService.getAll({ limit: 12 });
    allProducts = response.data.results || response.data;
    currentProducts = allProducts;
    
    // Update product grid with sample data
    productsGrid.products = allProducts.map(product => ({
      name: product.name,
      price: parseFloat(product.current_price),
      originalPrice: parseFloat(product.price),
      image: product.main_image,
      category: product.category_name,
      rating: product.rating || 0,
      reviewCount: product.review_count || 0,
      stockStatus: product.stock_status,
      discount: product.discount_percentage || 0,
      id: product.id
    }));
    
    // Setup event listeners
    setupEventListeners();
    
  } catch (error) {
    console.error('Error loading products:', error);
    
    // Use sample data for demo
    const sampleProducts = [
      {
        name: 'Arduino Uno R3',
        price: 24.99,
        originalPrice: 29.99,
        image: '/images/harrison-broadbent-f2S93diaVn0-unsplash.jpg',
        category: 'Microcontrollers',
        rating: 5,
        reviewCount: 128,
        stockStatus: 'in_stock',
        discount: 17,
        id: '1'
      },
      {
        name: 'Arduino Mega 2560',
        price: 39.99,
        originalPrice: 49.99,
        image: '/images/harrison-broadbent-fZB51omnY_Y-unsplash.jpg',
        category: 'Microcontrollers',
        rating: 4.8,
        reviewCount: 95,
        stockStatus: 'in_stock',
        discount: 20,
        id: '2'
      },
      {
        name: 'DHT22 Sensor',
        price: 14.99,
        originalPrice: null,
        image: '/images/harrison-broadbent-__LXdDYiL-w-unsplash.jpg',
        category: 'Sensors',
        rating: 4.6,
        reviewCount: 67,
        stockStatus: 'in_stock',
        discount: 0,
        id: '3'
      },
      {
        name: 'OLED Display 128x64',
        price: 12.99,
        originalPrice: 16.99,
        image: '/images/niclas-illg-PlGxLYGhIDg-unsplash.jpg',
        category: 'Displays',
        rating: 4.7,
        reviewCount: 156,
        stockStatus: 'in_stock',
        discount: 24,
        id: '4'
      },
      {
        name: 'Servo Motor SG90',
        price: 3.99,
        originalPrice: 5.99,
        image: '/images/nizzah-khusnunnisa-1ZlfGq1PGJc-unsplash.jpg',
        category: 'Motors',
        rating: 4.9,
        reviewCount: 234,
        stockStatus: 'in_stock',
        discount: 33,
        id: '5'
      },
      {
        name: 'Ultrasonic Sensor HC-SR04',
        price: 2.99,
        originalPrice: null,
        image: '/images/om-kamath-F6ZzNVN1kOE-unsplash.jpg',
        category: 'Sensors',
        rating: 4.8,
        reviewCount: 189,
        stockStatus: 'low_stock',
        discount: 0,
        id: '6'
      },
      {
        name: 'Relay Module 5V',
        price: 6.99,
        originalPrice: 9.99,
        image: '/images/sahand-babali-gavODTHG36Y-unsplash.jpg',
        category: 'Modules',
        rating: 4.5,
        reviewCount: 112,
        stockStatus: 'in_stock',
        discount: 30,
        id: '7'
      },
      {
        name: 'LCD Keypad Shield',
        price: 18.99,
        originalPrice: 24.99,
        image: '/images/sahand-babali-Oc9wZnEiamI-unsplash.jpg',
        category: 'Shields',
        rating: 4.6,
        reviewCount: 78,
        stockStatus: 'in_stock',
        discount: 24,
        id: '8'
      }
    ];
    
    productsGrid.products = sampleProducts;
    currentProducts = sampleProducts;
    setupEventListeners();
  }
}

function setupEventListeners() {
  // Cart icon click
  header.addEventListener('click', (e) => {
    if (e.target.closest('.cart-icon')) {
      cartModal.style.display = 'block';
      updateCartDisplay();
    }
  });
  
  // Add to cart
  document.addEventListener('add-to-cart', (e) => {
    handleAddToCart(e.detail);
  });
  
  // Filter changes
  productsGrid.addEventListener('filters-change', (e) => {
    applyFilters(e.detail);
  });
}

function handleAddToCart(product) {
  store.getState().addToCart(product);
  updateCartDisplay();
  
  // Show notification
  const notification = document.createElement('div');
  notification.style.cssText = `
    position: fixed;
    top: 20px;
    right: 20px;
    background: #10b981;
    color: white;
    padding: 1rem 1.5rem;
    border-radius: 0.5rem;
    box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
    z-index: 3000;
    animation: slideInRight 0.3s ease;
  `;
  notification.textContent = `Added "${product.name}" to cart`;
  document.body.appendChild(notification);
  
  setTimeout(() => {
    notification.remove();
  }, 3000);
}

function updateCartDisplay() {
  const state = store.getState();
  const cartItems = state.cart.items;
  const cartTotal = state.cart.totalPrice;
  
  // Update cart count in header
  header.cartCount = state.cart.totalItems;
  header.requestUpdate();
  
  // Update cart modal
  const cartItemsDiv = document.getElementById('cart-items');
  
  if (cartItems.length === 0) {
    cartItemsDiv.innerHTML = '<p style="color: #9ca3af; text-align: center;">Your cart is empty</p>';
  } else {
    cartItemsDiv.innerHTML = cartItems.map(item => `
      <div style="display: flex; justify-content: space-between; align-items: center; padding: 0.75rem; border-bottom: 1px solid #e5e7eb;">
        <div>
          <p style="margin: 0; font-weight: 600;">${item.name}</p>
          <p style="margin: 0; color: #6b7280; font-size: 0.875rem;">$${item.price.toFixed(2)} x ${item.quantity}</p>
        </div>
        <button onclick="removeFromCart('${item.id}')" style="background: #ef4444; color: white; border: none; padding: 0.25rem 0.75rem; border-radius: 0.25rem; cursor: pointer; font-size: 0.75rem;">Remove</button>
      </div>
    `).join('');
  }
  
  document.getElementById('cart-total').textContent = `$${cartTotal.toFixed(2)}`;
}

function removeFromCart(productId) {
  store.getState().removeFromCart(productId);
  updateCartDisplay();
}

function applyFilters(filters) {
  let filtered = allProducts;
  
  // Search filter
  if (filters.search) {
    filtered = filtered.filter(p =>
      p.name.toLowerCase().includes(filters.search.toLowerCase()) ||
      p.short_description.toLowerCase().includes(filters.search.toLowerCase())
    );
  }
  
  // Category filter
  if (filters.category) {
    filtered = filtered.filter(p => p.category_name === filters.category);
  }
  
  // Sorting
  switch (filters.sortBy) {
    case 'price-low':
      filtered.sort((a, b) => parseFloat(a.current_price) - parseFloat(b.current_price));
      break;
    case 'price-high':
      filtered.sort((a, b) => parseFloat(b.current_price) - parseFloat(a.current_price));
      break;
    case 'rating':
      filtered.sort((a, b) => b.rating - a.rating);
      break;
    default:
      filtered.sort((a, b) => new Date(b.created_at) - new Date(a.created_at));
  }
  
  currentProducts = filtered;
  productsGrid.products = currentProducts.map(product => ({
    name: product.name,
    price: parseFloat(product.current_price),
    originalPrice: parseFloat(product.price),
    image: product.main_image,
    category: product.category_name,
    rating: product.rating || 0,
    reviewCount: product.review_count || 0,
    stockStatus: product.stock_status,
    discount: product.discount_percentage || 0,
    id: product.id
  }));
}

// Initialize app when DOM is ready
if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', init);
} else {
  init();
}
