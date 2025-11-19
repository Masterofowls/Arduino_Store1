import axios from 'axios';

const API_BASE_URL = '/api';

const api = axios.create({
  baseURL: API_BASE_URL,
  headers: {
    'Content-Type': 'application/json',
  }
});

// Add token to requests if available
api.interceptors.request.use(config => {
  const token = localStorage.getItem('authToken');
  if (token) {
    config.headers.Authorization = `Token ${token}`;
  }
  return config;
});

export const productService = {
  getAll: (params) => api.get('/products/', { params }),
  getById: (id) => api.get(`/products/${id}/`),
  getFeatured: () => api.get('/products/featured/'),
  getBestSellers: () => api.get('/products/best_sellers/'),
  getReviews: (productId) => api.get(`/products/${productId}/reviews/`),
  addReview: (productId, data) => api.post(`/products/${productId}/add_review/`, data),
};

export const categoryService = {
  getAll: () => api.get('/categories/'),
  getById: (id) => api.get(`/categories/${id}/`),
};

export const cartService = {
  getCart: () => api.get('/cart/'),
  addItem: (productId, quantity) => api.post('/cart/', { product_id: productId, quantity }),
  updateItem: (cartItemId, quantity) => api.post('/cart/update_item/', { cart_item_id: cartItemId, quantity }),
  removeItem: (cartItemId) => api.post('/cart/remove_item/', { cart_item_id: cartItemId }),
  clear: () => api.post('/cart/clear/'),
};

export const orderService = {
  getAll: (params) => api.get('/orders/', { params }),
  getById: (id) => api.get(`/orders/${id}/`),
  create: (data) => api.post('/orders/create_from_cart/', data),
  cancel: (id) => api.post(`/orders/${id}/cancel/`),
};

export const authService = {
  login: (email, password) => api.post('/auth/login/', { email, password }),
  register: (data) => api.post('/auth/register/', data),
  logout: () => api.post('/auth/logout/'),
  getCurrentUser: () => api.get('/auth/user/'),
};

export default api;
